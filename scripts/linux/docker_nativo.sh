#!/usr/bin/env bash
# =============================================================================
# docker_nativo.sh — custo do container face ao sistema nativo, NA MESMA MÁQUINA
#
# Num Ubuntu 26.04.1 a correr diretamente no hardware (live USB, como a
# referência do 1.º projeto), corre na mesma sessão e à mesma frequência:
#   1) bench.sh nativo           (etiqueta nativo_<sufixo>)
#   2) bench.sh no Docker CE     (etiqueta docker_<sufixo>)
# Só CPU e memória (no live USB a raiz está em RAM: o disco não é representativo).
# Os dois correm presos aos MESMOS 2 núcleos físicos diferentes.
#
#   uso (na pasta do repositório):
#     sudo bash scripts/linux/docker_nativo.sh live  <utilizador>/vcd-bench:1.0   # portátil i5-9300H
#     sudo bash scripts/linux/docker_nativo.sh ryzen <utilizador>/vcd-bench:1.0   # outro PC (opcional)
#
#   antes (ver COMANDOS.md, Fase 3):
#     - modo de energia "Desempenho"; ligado à corrente
#     - o script desliga o turbo (Intel: intel_pstate/no_turbo; AMD: cpufreq/boost)
#
#   variáveis: N=10   RESULTADOS=<repo>/resultados/brutos
#   precisa de Internet. Duração: cerca de 50 minutos.
#   NO LIVE USB TUDO FICA EM RAM: copiar a pasta de resultados antes de desligar.
# =============================================================================
set -euo pipefail

SUF=${1:?"uso: sudo bash docker_nativo.sh <sufixo: live|ryzen> [imagem]"}
IMAGEM=${2:-vcd-bench:local}   # sem imagem publicada, é construída a partir do docker/Dockerfile
[ "$(id -u)" -eq 0 ] || { echo "!! correr com sudo"; exit 1; }

AQUI=$(cd "$(dirname "$0")" && pwd)
REPO=$(cd "$AQUI/../.." && pwd)
RES=${RESULTADOS:-$REPO/resultados/brutos}
N=${N:-10}
mkdir -p "$RES"

# --------------------------------- impedir a suspensão (sessão do utilizador)
if [ -n "${SUDO_USER:-}" ]; then
  BUS="unix:path=/run/user/$(id -u "$SUDO_USER")/bus"
  for k in "org.gnome.settings-daemon.plugins.power sleep-inactive-ac-type 'nothing'" \
           "org.gnome.settings-daemon.plugins.power sleep-inactive-battery-type 'nothing'" \
           "org.gnome.desktop.session idle-delay 0"; do
    eval sudo -u "$SUDO_USER" DBUS_SESSION_BUS_ADDRESS="$BUS" gsettings set $k 2>/dev/null || true
  done
fi

# ------------------------------------------------------ turbo desligado
if [ -e /sys/devices/system/cpu/intel_pstate/no_turbo ]; then
  echo 1 > /sys/devices/system/cpu/intel_pstate/no_turbo
  TURBO="Intel no_turbo=$(cat /sys/devices/system/cpu/intel_pstate/no_turbo)"
elif [ -e /sys/devices/system/cpu/cpufreq/boost ]; then
  echo 0 > /sys/devices/system/cpu/cpufreq/boost
  TURBO="cpufreq boost=$(cat /sys/devices/system/cpu/cpufreq/boost)"
else
  TURBO="sem controlo de turbo disponível"
fi
echo ">> Turbo: $TURBO"
powerprofilesctl set performance 2>/dev/null || echo "!! powerprofilesctl indisponível: confirmar o modo Desempenho nas Definições"

# ------------------------------------------------------------ ferramentas
echo ">> A instalar o Docker CE (docker.io), sysbench e fio…"
add-apt-repository -y universe >/dev/null 2>&1 || true
apt-get update -qq
DEBIAN_FRONTEND=noninteractive apt-get install -y -qq docker.io sysbench fio >/dev/null
systemctl start docker

# ------------------------------- 2 processadores lógicos em núcleos diferentes
CPUS=$(lscpu -p=CPU,CORE | grep -v '^#' | sort -t, -k2,2n -k1,1n \
       | awk -F, '!visto[$2]++ {print $1}' | head -2 | paste -sd, -)
echo ">> Testes presos aos processadores lógicos: $CPUS"

INFO="$RES/info_nativo_${SUF}_$(date +%Y%m%d_%H%M).txt"
{
  echo "== sufixo: $SUF   imagem: $IMAGEM   cpus: $CPUS   N=$N   data: $(date -Is)"
  echo "== turbo: $TURBO"
  echo "== perfil de energia: $(powerprofilesctl get 2>/dev/null || echo n/a)"
  echo "== lscpu -e"; lscpu -e
  echo "== docker version"; docker version
  echo "== docker info"; docker info
} > "$INFO" 2>&1

if ! docker image inspect "$IMAGEM" >/dev/null 2>&1; then
  echo ">> A descarregar a imagem $IMAGEM…"
  if ! docker pull "$IMAGEM"; then
    echo ">> Imagem indisponível no registo: a construir $IMAGEM a partir do docker/Dockerfile…"
    docker build -f "$REPO/docker/Dockerfile" -t "$IMAGEM" "$REPO"
  fi
fi
docker image inspect --format '{{.Id}} {{join .RepoDigests " "}}' "$IMAGEM" >> "$INFO"

# ---------------------------------------------------------------- 1) nativo
echo ">> [1/2] Nativo (etiqueta nativo_$SUF)"
RESULTADOS="$RES" SKIP_FIO=1 N="$N" taskset -c "$CPUS" bash "$REPO/scripts/container/bench.sh" "nativo_$SUF"

# ---------------------------------------------------------------- 2) Docker
echo ">> [2/2] Docker CE (etiqueta docker_$SUF)"
docker run --rm --cpuset-cpus="$CPUS" --memory=4g --memory-swap=4g \
  -e SKIP_FIO=1 -e N="$N" -v "$RES:/resultados" "$IMAGEM" bench.sh "docker_$SUF"

[ -n "${SUDO_USER:-}" ] && chown -R "$SUDO_USER" "$RES"
echo
echo ">> FEITO. Copiar para fora (pen ou disco) ANTES de desligar:"
ls -1d "$RES"/resultados_nativo_"$SUF"_* "$RES"/resultados_docker_"$SUF"_* "$INFO"
