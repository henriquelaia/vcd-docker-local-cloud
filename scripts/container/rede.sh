#!/usr/bin/env bash
# =============================================================================
# rede.sh — testes de rede TCP (iperf3) e latência (ping) até um servidor iperf3
# Os mesmos testes do rede.sh do 1.º projeto.
#
#   uso:   rede.sh <etiqueta> <IP_ou_nome_do_servidor>
#     ex.: rede.sh docker_desktop host.docker.internal   (servidor no Windows)
#          rede.sh docker_bridge  vcd-srv                (outro container)
#          rede.sh aci            10.20.1.4              (servidor ACI na mesma VNet)
#
#   O servidor é um  iperf3 -s  (no Windows: 6_servidor_rede.ps1 do 1.º projeto,
#   ou servidor_rede.ps1 deste repositório; num container: docker run IMAGEM iperf3 -s).
#
#   variáveis opcionais: N=10 (repetições)  T=10 (s por teste)  RESULTADOS=/resultados
#   Se o ping (ICMP) estiver bloqueado, os testes TCP correm na mesma e isso fica registado.
#   duração: cerca de 9 minutos.
# =============================================================================
set -euo pipefail

TAG=${1:?"uso: rede.sh <etiqueta> <servidor>"}
HOST=${2:?"falta o IP ou nome do servidor iperf3"}
N=${N:-10}
T=${T:-10}
RESULTADOS=${RESULTADOS:-/resultados}
command -v iperf3 >/dev/null || { echo "!! falta o iperf3 (sudo apt install iperf3)"; exit 1; }

mkdir -p "$RESULTADOS"; cd "$RESULTADOS"
OUT="resultados_rede_${TAG}_$(date +%Y%m%d_%H%M)"
mkdir -p "$OUT"
INICIO=$(date +%s)

if ping -c 3 -W 2 "$HOST" >/dev/null 2>&1; then PING=1; PING_INFO="disponível"; else PING=0; PING_INFO="SEM RESPOSTA (ICMP bloqueado?): testes de ping ignorados"; fi

IFACE=$(ip route 2>/dev/null | awk '/default/ {print $5; exit}' || true)
{
  echo "== etiqueta: $TAG   servidor: $HOST   N=$N   T=${T}s   data: $(date -Is)"
  echo "== ping: $PING_INFO"
  echo "== container";      if [ -f /.dockerenv ]; then echo "sim"; else echo "não detetado"; fi
  echo "== interfaces";     ip -br a
  echo "== rotas";          ip route
  echo "== resolução do servidor"; getent hosts "$HOST" || echo "$HOST"
  echo "== driver ($IFACE)"; readlink -f "/sys/class/net/$IFACE/device/driver" 2>/dev/null || echo "sem driver físico (veth/virtual)"
  echo "== MTU";            cat "/sys/class/net/$IFACE/mtu" 2>/dev/null || true
  echo "== limites cgroup"; for f in cpu.max memory.max cpuset.cpus.effective; do printf '%s: %s\n' "$f" "$(cat /sys/fs/cgroup/$f 2>/dev/null || echo n/a)"; done
  echo "== versoes";        iperf3 --version | head -1
  echo "inicio_epoch: $INICIO"
} > "$OUT/ambiente_rede.txt" 2>&1

echo ">> A verificar o servidor iperf3 em $HOST…"
if ! iperf3 -c "$HOST" -t 2 >/dev/null 2>&1; then
  echo "!! O iperf3 não liga a $HOST:5201. Confirme que 'iperf3 -s' está a correr e que a firewall deixa passar a porta 5201."
  exit 1
fi
[ "$PING" = 0 ] && echo "!! Aviso: $HOST não responde ao ping; só são feitos os testes TCP."

echo ">> Aquecimento (descartado)…"
iperf3 -c "$HOST" -t 3 >/dev/null

for i in $(seq -w 1 "$N"); do
  echo ">> Repetição $i/$N"
  iperf3 -c "$HOST" -t "$T" -J      > "$OUT/net_tcp_up_$i.json";    sleep 2   # cliente -> servidor
  iperf3 -c "$HOST" -t "$T" -R -J   > "$OUT/net_tcp_down_$i.json";  sleep 2   # servidor -> cliente
  iperf3 -c "$HOST" -t "$T" -P 4 -J > "$OUT/net_tcp_up_p4_$i.json"; sleep 2   # 4 ligações paralelas
  if [ "$PING" = 1 ]; then
    ping -c 50 -i 0.2 -q "$HOST"    > "$OUT/net_ping_$i.txt" || true; sleep 2 # latência (RTT)
  fi
done

FIM=$(date +%s)
{ echo "fim_epoch: $FIM"; echo "duracao_s: $((FIM - INICIO))"; } >> "$OUT/ambiente_rede.txt"
tar czf "$OUT.tar.gz" "$OUT"
echo ">> Concluído:  $RESULTADOS/$OUT"
