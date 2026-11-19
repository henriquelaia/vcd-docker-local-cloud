#!/usr/bin/env bash
# =============================================================================
# rede_udp.sh — testes de rede UDP (iperf3): débito, jitter e perda
# Os mesmos testes do rede_udp.sh do 1.º projeto (como em Louro, 2018).
#
#   uso:   rede_udp.sh <etiqueta> <IP_ou_nome_do_servidor>
#
#   Testes (N repetições, T s cada, com aquecimento):
#     net_udp_1m     -> iperf3 -u -c H            (1 Mbit/s, valor predefinido)
#     net_udp_100m   -> iperf3 -u -c H -b 100M    (carga moderada)
#     net_udp_1g     -> iperf3 -u -c H -b 1G      (carga elevada: perda)
#   O servidor tem de aceitar TCP e UDP na porta 5201.
#   duração: cerca de 7 minutos.
# =============================================================================
set -euo pipefail

TAG=${1:?"uso: rede_udp.sh <etiqueta> <servidor>"}
HOST=${2:?"falta o IP ou nome do servidor iperf3"}
N=${N:-10}
T=${T:-10}
RESULTADOS=${RESULTADOS:-/resultados}
command -v iperf3 >/dev/null || { echo "!! falta o iperf3 (sudo apt install iperf3)"; exit 1; }

mkdir -p "$RESULTADOS"; cd "$RESULTADOS"
OUT="resultados_rede_udp_${TAG}_$(date +%Y%m%d_%H%M)"
mkdir -p "$OUT"
INICIO=$(date +%s)

IFACE=$(ip route 2>/dev/null | awk '/default/ {print $5; exit}' || true)
{
  echo "== etiqueta: $TAG   servidor: $HOST   N=$N   T=${T}s   data: $(date -Is)   (UDP)"
  echo "== interfaces";     ip -br a
  echo "== driver ($IFACE)"; readlink -f "/sys/class/net/$IFACE/device/driver" 2>/dev/null || echo "sem driver físico (veth/virtual)"
  echo "== MTU";            cat "/sys/class/net/$IFACE/mtu" 2>/dev/null || true
  echo "== versoes";        iperf3 --version | head -1
  echo "inicio_epoch: $INICIO"
} > "$OUT/ambiente_rede.txt" 2>&1

if ! iperf3 -c "$HOST" -u -t 2 >/dev/null 2>&1; then
  echo "!! O iperf3 UDP não liga a $HOST:5201. Confirme 'iperf3 -s' e a regra de firewall UDP 5201."
  exit 1
fi

echo ">> Aquecimento (descartado)…"
iperf3 -c "$HOST" -u -b 100M -t 3 >/dev/null

for i in $(seq -w 1 "$N"); do
  echo ">> Repetição $i/$N"
  iperf3 -c "$HOST" -u -t "$T" -J          > "$OUT/net_udp_1m_$i.json";   sleep 2
  iperf3 -c "$HOST" -u -b 100M -t "$T" -J  > "$OUT/net_udp_100m_$i.json"; sleep 2
  iperf3 -c "$HOST" -u -b 1G -t "$T" -J    > "$OUT/net_udp_1g_$i.json";   sleep 2
done

FIM=$(date +%s)
{ echo "fim_epoch: $FIM"; echo "duracao_s: $((FIM - INICIO))"; } >> "$OUT/ambiente_rede.txt"
tar czf "$OUT.tar.gz" "$OUT"
echo ">> Concluído:  $RESULTADOS/$OUT"
