#!/usr/bin/env bash
# =============================================================================
# azure_aci.sh — benchmarks em Azure Container Instances (ACI)
#
# Corre a imagem vcd-bench em container groups com 2 vCPU e 4 GB (como as VMs
# do 1.º projeto). Os resultados são escritos numa partilha Azure Files montada
# em /resultados e depois descarregados para resultados/brutos/.
# A rede é medida entre dois container groups na mesma VNet (IP privados).
#
# Pode correr no Azure Cloud Shell (bash), no WSL ou em Linux, com a CLI 'az'
# autenticada (az login) e a subscrição certa (az account set -s <id>).
#
#   uso:  export IMAGEM=henriquelaia/vcd-bench:1.0
#         bash scripts/cloud/azure_aci.sh criar      # grupo, VNet, Azure Files
#         bash scripts/cloud/azure_aci.sh bench      # CPU, memória, disco (~45 min)
#         bash scripts/cloud/azure_aci.sh servidor   # servidor iperf3 (fica a correr)
#         bash scripts/cloud/azure_aci.sh rede       # TCP, ping e UDP até ao servidor (~20 min)
#         bash scripts/cloud/azure_aci.sh recolher   # descarrega os resultados
#         bash scripts/cloud/azure_aci.sh estado
#         bash scripts/cloud/azure_aci.sh apagar_contentores
#         bash scripts/cloud/azure_aci.sh apagar     # APAGA TUDO (grupo de recursos)
#
#   variáveis: RG=vcd2-rg  LOC=spaincentral  CPU=2  MEM=4  N=10  ETIQ=aci
#              DOCKERHUB_USER / DOCKERHUB_TOKEN (opcional: evita limites de pull anónimo)
# =============================================================================
set -euo pipefail

RG=${RG:-vcd2-rg}
LOC=${LOC:-spaincentral}
VNET=${VNET:-vcd2-vnet}
SUB_ACI=aci
SUB_VM=vms
SHARE=resultados
CPU=${CPU:-2}
MEM=${MEM:-4}
N=${N:-10}
ETIQ=${ETIQ:-aci}

AQUI=$(cd "$(dirname "$0")" && pwd)
REPO=$(cd "$AQUI/../.." && pwd)
DESTINO=${DESTINO:-$REPO/resultados/brutos}

# nome da conta de armazenamento: único e estável para a mesma subscrição
conta() { echo "${SA:-vcd2$(az account show --query id -o tsv | tr -d '-' | cut -c1-12)}"; }
chave() { az storage account keys list -g "$RG" -n "$(conta)" --query '[0].value' -o tsv; }

registo() {
  REG=()
  if [ -n "${DOCKERHUB_USER:-}" ]; then
    REG=(--registry-login-server index.docker.io --registry-username "$DOCKERHUB_USER" --registry-password "${DOCKERHUB_TOKEN:?falta DOCKERHUB_TOKEN}")
  fi
}

volume() {
  VOL=(--azure-file-volume-account-name "$(conta)" --azure-file-volume-account-key "$(chave)"
       --azure-file-volume-share-name "$SHARE" --azure-file-volume-mount-path /resultados)
}

# cria um container group na VNet:  criar_ct <nome> <linha de comando> [com_volume]
criar_ct() {
  local nome=$1 cmd=$2
  : "${IMAGEM:?defina IMAGEM=henriquelaia/vcd-bench:1.0}"
  registo
  VOL=(); [ "${3:-}" = com_volume ] && volume
  az container delete -g "$RG" -n "$nome" --yes -o none 2>/dev/null || true
  echo ">> A criar o container group $nome ($CPU vCPU, $MEM GB)…"
  az container create -g "$RG" -n "$nome" --image "$IMAGEM" --os-type Linux \
    --cpu "$CPU" --memory "$MEM" --restart-policy Never \
    --vnet "$VNET" --subnet "$SUB_ACI" \
    --environment-variables N="$N" FIO_DIR=/fio \
    "${VOL[@]}" "${REG[@]}" \
    --command-line "$cmd" -o none
}

esperar() {
  local nome=$1 s
  echo ">> À espera de que $nome termine (verifica a cada minuto)…"
  while :; do
    s=$(az container show -g "$RG" -n "$nome" --query 'containers[0].instanceView.currentState.state' -o tsv 2>/dev/null || echo "?")
    echo "   $(date +%H:%M)  $nome: $s"
    [ "$s" = Terminated ] && break
    sleep 60
  done
  az container logs -g "$RG" -n "$nome" | tail -n 15
}

criar() {
  echo ">> A registar os fornecedores de recursos (necessário numa subscrição nova)…"
  for p in Microsoft.ContainerInstance Microsoft.Network Microsoft.Storage Microsoft.Compute; do
    az provider register --namespace "$p" --wait -o none
  done
  echo ">> Grupo de recursos $RG em $LOC"
  az group create -n "$RG" -l "$LOC" -o none
  echo ">> VNet $VNET (sub-rede '$SUB_ACI' delegada ao ACI e '$SUB_VM' para a VM)"
  az network vnet create -g "$RG" -n "$VNET" --address-prefixes 10.20.0.0/16 \
    --subnet-name "$SUB_ACI" --subnet-prefixes 10.20.1.0/24 -o none
  az network vnet subnet update -g "$RG" --vnet-name "$VNET" -n "$SUB_ACI" \
    --delegations Microsoft.ContainerInstance/containerGroups -o none
  az network vnet subnet create -g "$RG" --vnet-name "$VNET" -n "$SUB_VM" \
    --address-prefixes 10.20.2.0/24 -o none
  echo ">> Conta de armazenamento $(conta) e partilha '$SHARE'"
  az storage account create -g "$RG" -n "$(conta)" -l "$LOC" --sku Standard_LRS --kind StorageV2 -o none
  az storage share-rm create -g "$RG" --storage-account "$(conta)" -n "$SHARE" --quota 10 -o none
  echo ">> Pronto."
}

ip_servidor() { az container show -g "$RG" -n vcd-srv --query ipAddress.ip -o tsv; }

case "${1:-ajuda}" in
  criar)    criar ;;
  bench)    criar_ct vcd-bench "bench.sh $ETIQ" com_volume; esperar vcd-bench ;;
  servidor) criar_ct vcd-srv "iperf3 -s"; echo ">> Servidor iperf3 em $(ip_servidor)" ;;
  rede)
    SRV=$(ip_servidor)
    [ -n "$SRV" ] || { echo "!! Primeiro: azure_aci.sh servidor"; exit 1; }
    criar_ct vcd-rede "/bin/bash -c 'rede.sh $ETIQ $SRV && rede_udp.sh $ETIQ $SRV'" com_volume
    esperar vcd-rede ;;
  recolher)
    mkdir -p "$DESTINO"
    az storage file download-batch --account-name "$(conta)" --account-key "$(chave)" \
      -s "$SHARE" -d "$DESTINO" -o none
    echo ">> Resultados em $DESTINO:"; ls -1 "$DESTINO" ;;
  estado)   az container list -g "$RG" --query '[].{nome:name, estado:instanceView.state, ip:ipAddress.ip}' -o table ;;
  apagar_contentores)
    for n in vcd-bench vcd-rede vcd-srv; do az container delete -g "$RG" -n "$n" --yes -o none 2>/dev/null || true; done
    echo ">> Container groups apagados (a VNet e o armazenamento ficam)." ;;
  apagar)   az group delete -n "$RG" --yes; echo ">> Grupo $RG apagado: deixou de haver custos." ;;
  *)        sed -n '2,27p' "$0" ;;
esac
