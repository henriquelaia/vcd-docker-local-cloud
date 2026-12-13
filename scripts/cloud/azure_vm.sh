#!/usr/bin/env bash
# =============================================================================
# azure_vm.sh — VM Azure com Docker Engine: nativo vs. container na cloud
#
# Cria uma VM de 2 vCPU NÃO burstable (Standard_D2s_v4) na mesma VNet do ACI,
# instala o Docker Engine (cloud-init-docker.yaml) e corre, na mesma VM:
#   bench.sh nativo (vm_nativo) e no container (vm_docker): CPU, memória, disco
#   rede.sh / rede_udp.sh nativo e no container até ao servidor iperf3 do ACI
#
# Pré-requisitos: azure_aci.sh criar  e  azure_aci.sh servidor
#
#   uso:  export IMAGEM=henriquelaia/vcd-bench:1.0
#         bash scripts/cloud/azure_vm.sh criar      # ~5 min
#         bash scripts/cloud/azure_vm.sh correr     # lança tudo em segundo plano (~2 h)
#         bash scripts/cloud/azure_vm.sh estado     # últimas linhas do registo
#         bash scripts/cloud/azure_vm.sh recolher   # copia os resultados
#         bash scripts/cloud/azure_vm.sh ssh
#         bash scripts/cloud/azure_vm.sh apagar     # apaga só a VM e os seus recursos
#
#   Na VM os 2 vCPU são, em regra, as 2 threads de UM núcleo físico (em local são
#   2 núcleos diferentes): o cpu_t2 não escala como em local. Só se compara
#   vm_docker com vm_nativo, dentro da mesma VM.
#
#   variáveis: RG=vcd2-rg  LOC=spaincentral  VM_SIZE=Standard_D2s_v4  N=10  DISCO_GB=64
#              VM_IMAGEM=Canonical:ubuntu-26_04-lts:server:latest
#              (confirmar com: az vm image list -p Canonical --all -o table | grep 26_04)
# =============================================================================
set -euo pipefail

RG=${RG:-vcd2-rg}
LOC=${LOC:-spaincentral}
VNET=${VNET:-vcd2-vnet}
SUB_VM=vms
VM=${VM:-vcd-vm}
# a subscrição Azure for Students não tem quota na família Dsv5 (medido com a D2s_v4)
VM_SIZE=${VM_SIZE:-Standard_D2s_v4}
VM_IMAGEM=${VM_IMAGEM:-Canonical:ubuntu-26_04-lts:server:latest}
UTIL=vcd
N=${N:-10}
# Disco do sistema (Premium SSD), onde corre o fio. O desempenho de um disco gerido é
# o que se paga, não o do hardware: com 64 GB (P6) são 240 IOPS e 50 MB/s garantidos,
# com rajadas até 3500 IOPS enquanto houver créditos (cerca de 30 min). A partir de
# 1024 GB (P30: 5000 IOPS, 200 MB/s) deixa de haver rajada por créditos, mas o disco é
# mais caro. Confirmar os valores na documentação da Azure e indicá-los no relatório.
DISCO_GB=${DISCO_GB:-64}

AQUI=$(cd "$(dirname "$0")" && pwd)
REPO=$(cd "$AQUI/../.." && pwd)
DESTINO=${DESTINO:-$REPO/resultados/brutos}
SSH_OPC=(-o StrictHostKeyChecking=accept-new -o ServerAliveInterval=30)

ip_vm()       { az vm show -d -g "$RG" -n "$VM" --query publicIps -o tsv; }
ip_servidor() { az container show -g "$RG" -n vcd-srv --query ipAddress.ip -o tsv; }

criar() {
  echo ">> A criar a VM $VM ($VM_SIZE, $VM_IMAGEM)…"
  az vm create -g "$RG" -n "$VM" -l "$LOC" --image "$VM_IMAGEM" --size "$VM_SIZE" \
    --vnet-name "$VNET" --subnet "$SUB_VM" \
    --admin-username "$UTIL" --generate-ssh-keys \
    --custom-data "$AQUI/cloud-init-docker.yaml" \
    --public-ip-sku Standard --os-disk-size-gb "$DISCO_GB" --storage-sku Premium_LRS -o none
  echo ">> À espera do cloud-init (Docker Engine)…"
  ssh "${SSH_OPC[@]}" "$UTIL@$(ip_vm)" 'cloud-init status --wait; docker --version && sysbench --version && fio --version' \
    || { echo "!! O cloud-init não instalou as ferramentas: ver /var/log/cloud-init-output.log na VM"; exit 1; }
}

correr() {
  : "${IMAGEM:?defina IMAGEM=henriquelaia/vcd-bench:1.0}"
  local IP SRV
  IP=$(ip_vm); SRV=$(ip_servidor)
  [ -n "$SRV" ] || { echo "!! Primeiro: azure_aci.sh servidor"; exit 1; }
  echo ">> A copiar os scripts para a VM ($IP)…"
  ssh "${SSH_OPC[@]}" "$UTIL@$IP" 'mkdir -p ~/vcd ~/resultados'
  scp "${SSH_OPC[@]}" "$REPO"/scripts/container/*.sh "$UTIL@$IP:~/vcd/"

  # script da corrida, executado na VM em segundo plano (sobrevive a quedas do SSH)
  cat > /tmp/corrida_vm.sh <<EOF
#!/usr/bin/env bash
set -euo pipefail
export N=$N RESULTADOS=\$HOME/resultados
D="sudo docker run --rm --memory=4g --memory-swap=4g -e N=$N -v \$HOME/resultados:/resultados"
sudo docker pull $IMAGEM
echo "== 1/5 bench nativo";  FIO_DIR=\$HOME/fio bash \$HOME/vcd/bench.sh vm_nativo
echo "== 2/5 bench docker";  \$D --cap-add SYS_ADMIN --security-opt systempaths=unconfined -v vcd-fio:/fio $IMAGEM bench.sh vm_docker
# Controlo (desenho A-B-A): o disco gerido e a própria VM têm créditos de rajada que se
# gastam ao longo da sessão. Se vm_nativo2 for mais lento do que vm_nativo, a diferença
# entre vm_nativo e vm_docker no disco vem do estrangulamento da Azure e não do Docker.
echo "== 3/5 disco nativo (controlo)"; ONLY_FIO=1 FIO_DIR=\$HOME/fio bash \$HOME/vcd/bench.sh vm_nativo2
echo "== 4/5 rede nativo";   bash \$HOME/vcd/rede.sh vm_nativo $SRV && bash \$HOME/vcd/rede_udp.sh vm_nativo $SRV
echo "== 5/5 rede docker";   \$D $IMAGEM bash -c "rede.sh vm_docker $SRV && rede_udp.sh vm_docker $SRV"
{ echo "== docker version"; sudo docker version; echo "== docker info"; sudo docker info; echo "== lscpu"; lscpu; } > \$HOME/resultados/info_vm_\$(date +%Y%m%d_%H%M).txt 2>&1
echo "== FIM"
EOF
  scp "${SSH_OPC[@]}" /tmp/corrida_vm.sh "$UTIL@$IP:~/corrida_vm.sh"
  ssh "${SSH_OPC[@]}" "$UTIL@$IP" 'nohup bash ~/corrida_vm.sh > ~/corrida.log 2>&1 < /dev/null &'
  echo ">> A correr na VM. Acompanhar com:  bash $0 estado"
}

case "${1:-ajuda}" in
  criar)    criar ;;
  correr)   correr ;;
  estado)   ssh "${SSH_OPC[@]}" "$UTIL@$(ip_vm)" 'tail -n 8 ~/corrida.log' ;;
  recolher) mkdir -p "$DESTINO"
            scp -r "${SSH_OPC[@]}" "$UTIL@$(ip_vm):~/resultados/*" "$DESTINO/"
            echo ">> Resultados em $DESTINO" ;;
  ssh)      ssh "${SSH_OPC[@]}" "$UTIL@$(ip_vm)" ;;
  apagar)   az vm delete -g "$RG" -n "$VM" --yes -o none
            echo ">> VM apagada. Para apagar tudo (disco, IP, VNet, ACI): azure_aci.sh apagar" ;;
  *)        sed -n '2,24p' "$0" ;;
esac
