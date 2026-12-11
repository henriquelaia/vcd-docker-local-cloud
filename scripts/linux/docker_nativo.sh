#!/usr/bin/env bash
# =============================================================================
# docker_nativo.sh — custo do container face ao sistema nativo, NA MESMA MÁQUINA
#
# Num Ubuntu 26.04.1 a correr diretamente no hardware (live USB, como a
# referência do 1.º projeto), corre na mesma sessão e à mesma frequência:
#   1) CPU e memória: bench.sh nativo (nativo_<sufixo>) e no Docker CE (docker_<sufixo>)
#   2) rede, sempre dentro da máquina (iperf3 cliente e servidor nos mesmos 2 CPUs):
#        nativo_<sufixo>          loopback, sem container (referência)
#        docker_<sufixo>_bridge   container -> container numa bridge (veth + bridge)
#        docker_<sufixo>_host     container -> container com --network host
#   3) disco, só com DISCO=<pasta num disco real> (no live USB a raiz está em RAM):
#        nativo_<sufixo>          fio diretamente na pasta (referência)
#        docker_<sufixo>          fio no container, com a mesma pasta em bind mount
#        docker_<sufixo>_camada   fio na camada gravável do container (overlay), só se
#                                 os dados do Docker estiverem num disco real
# Tudo corre preso aos MESMOS 2 núcleos físicos diferentes.
#
#   uso (na pasta do repositório):
#     sudo bash scripts/linux/docker_nativo.sh live henriquelaia/vcd-bench:1.0               # portátil i5-9300H
#     sudo SEM_BENCH=1 bash scripts/linux/docker_nativo.sh live henriquelaia/vcd-bench:1.0   # só a rede
#
#   antes (ver COMANDOS.md, Secção 4):
#     - modo de energia "Desempenho"; ligado à corrente
#     - o script desliga o turbo (Intel: intel_pstate/no_turbo; AMD: cpufreq/boost)
#
#   variáveis: N=10   RESULTADOS=<repo>/resultados/brutos
#              SEM_BENCH=1   não repete CPU e memória (já medidos)
#              SEM_REDE=1    não faz os testes de rede
#              DISCO=/mnt/x  pasta num disco real (ext4, xfs…) para os testes de disco
#   precisa de Internet. Duração: CPU e memória ~50 min; rede ~50 min; disco ~1 h.
#   NO LIVE USB TUDO FICA EM RAM: copiar a pasta de resultados antes de desligar.
# =============================================================================
set -euo pipefail

SUF=${1:?"uso: sudo bash docker_nativo.sh <sufixo, por exemplo live> [imagem]"}
IMAGEM=${2:-henriquelaia/vcd-bench:1.0}   # imagem publicada; se não for possível descarregá-la, é construída do docker/Dockerfile
[ "$(id -u)" -eq 0 ] || { echo "!! correr com sudo"; exit 1; }

AQUI=$(cd "$(dirname "$0")" && pwd)
REPO=$(cd "$AQUI/../.." && pwd)
RES=${RESULTADOS:-$REPO/resultados/brutos}
N=${N:-10}
SEM_BENCH=${SEM_BENCH:-0}
SEM_REDE=${SEM_REDE:-0}
DISCO=${DISCO:-}
mkdir -p "$RES"
C="$REPO/scripts/container"

# a pasta dos testes de disco tem de estar num disco real
FS_DISCO=""
if [ -n "$DISCO" ]; then
  [ -d "$DISCO" ] || { echo "!! DISCO=$DISCO não é uma pasta"; exit 1; }
  FS_DISCO=$(findmnt -no FSTYPE -T "$DISCO")
  case "$FS_DISCO" in
    tmpfs|overlay|squashfs|ramfs) echo "!! DISCO=$DISCO está em $FS_DISCO (RAM): indicar uma pasta num disco real"; exit 1 ;;
  esac
fi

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
echo ">> A instalar o Docker CE (docker.io), sysbench, fio e iperf3…"
add-apt-repository -y universe >/dev/null 2>&1 || true
apt-get update -qq
DEBIAN_FRONTEND=noninteractive apt-get install -y -qq docker.io sysbench fio iperf3 >/dev/null
systemctl start docker
systemctl stop iperf3 2>/dev/null || true     # a porta 5201 tem de estar livre para os testes de rede

# ------------------------------- 2 processadores lógicos em núcleos diferentes
CPUS=$(lscpu -p=CPU,CORE | grep -v '^#' | sort -t, -k2,2n -k1,1n \
       | awk -F, '!visto[$2]++ {print $1}' | head -2 | paste -sd, -)
echo ">> Testes presos aos processadores lógicos: $CPUS"

INFO="$RES/info_nativo_${SUF}_$(date +%Y%m%d_%H%M).txt"
{
  echo "== sufixo: $SUF   imagem: $IMAGEM   cpus: $CPUS   N=$N   data: $(date -Is)"
  echo "== testes: CPU e memória=$([ "$SEM_BENCH" = 1 ] && echo não || echo sim)   rede=$([ "$SEM_REDE" = 1 ] && echo não || echo sim)   disco=${DISCO:-não} $FS_DISCO"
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
docker image inspect --format '{{.Id}} {{.RepoDigests}}' "$IMAGEM" >> "$INFO"

# limites iguais aos das VMs do 1.º projeto, em todos os containers
DR=(docker run --rm --cpuset-cpus="$CPUS" --memory=4g --memory-swap=4g -e N="$N" -v "$RES:/resultados")

# ------------------------------------------------------- 1) CPU e memória
if [ "$SEM_BENCH" != 1 ]; then
  echo ">> [CPU e memória 1/2] Nativo (etiqueta nativo_$SUF)"
  RESULTADOS="$RES" SKIP_FIO=1 N="$N" taskset -c "$CPUS" bash "$C/bench.sh" "nativo_$SUF"

  echo ">> [CPU e memória 2/2] Docker CE (etiqueta docker_$SUF)"
  "${DR[@]}" -e SKIP_FIO=1 "$IMAGEM" bench.sh "docker_$SUF"
fi

# ------------------------------------------------------------------ 2) rede
# Cliente e servidor na mesma máquina e nos mesmos 2 CPUs: o que muda entre os
# três casos é só o percurso dos pacotes (loopback, veth + bridge, rede do anfitrião).
SRV_PID=""
parar_srv() {
  if [ -n "$SRV_PID" ]; then kill "$SRV_PID" 2>/dev/null || true; SRV_PID=""; fi
  docker rm -f vcd-srv >/dev/null 2>&1 || true
}
trap parar_srv EXIT

if [ "$SEM_REDE" != 1 ]; then
  echo ">> [rede 1/3] Nativo, loopback (etiqueta nativo_$SUF)"
  taskset -c "$CPUS" iperf3 -s >/dev/null 2>&1 &
  SRV_PID=$!
  sleep 2
  RESULTADOS="$RES" N="$N" taskset -c "$CPUS" bash "$C/rede.sh"     "nativo_$SUF" 127.0.0.1
  RESULTADOS="$RES" N="$N" taskset -c "$CPUS" bash "$C/rede_udp.sh" "nativo_$SUF" 127.0.0.1
  parar_srv

  echo ">> [rede 2/3] Docker, bridge entre containers (etiqueta docker_${SUF}_bridge)"
  docker network inspect vcd-net >/dev/null 2>&1 || docker network create vcd-net >/dev/null
  docker run -d --name vcd-srv --network vcd-net --cpuset-cpus="$CPUS" "$IMAGEM" iperf3 -s >/dev/null
  sleep 2
  "${DR[@]}" --network vcd-net "$IMAGEM" bash -c "rede.sh docker_${SUF}_bridge vcd-srv && rede_udp.sh docker_${SUF}_bridge vcd-srv"
  parar_srv

  echo ">> [rede 3/3] Docker, rede do anfitrião (etiqueta docker_${SUF}_host)"
  docker run -d --name vcd-srv --network host --cpuset-cpus="$CPUS" "$IMAGEM" iperf3 -s >/dev/null
  sleep 2
  "${DR[@]}" --network host "$IMAGEM" bash -c "rede.sh docker_${SUF}_host 127.0.0.1 && rede_udp.sh docker_${SUF}_host 127.0.0.1"
  parar_srv
fi

# ----------------------------------------------------------------- 3) disco
if [ -n "$DISCO" ]; then
  FIO_NATIVO="$DISCO/vcd-fio"
  mkdir -p "$FIO_NATIVO"
  LIMPAR=(--cap-add SYS_ADMIN --security-opt systempaths=unconfined)   # limpar a cache de páginas, como no nativo

  echo ">> [disco 1/3] Nativo em $FIO_NATIVO ($FS_DISCO) (etiqueta nativo_$SUF)"
  RESULTADOS="$RES" ONLY_FIO=1 FIO_DIR="$FIO_NATIVO" N="$N" taskset -c "$CPUS" bash "$C/bench.sh" "nativo_$SUF"

  echo ">> [disco 2/3] Docker, a mesma pasta em bind mount (etiqueta docker_$SUF)"
  "${DR[@]}" "${LIMPAR[@]}" -e ONLY_FIO=1 -v "$FIO_NATIVO:/fio" "$IMAGEM" bench.sh "docker_$SUF"

  RAIZ_DOCKER=$(docker info --format '{{.DockerRootDir}}')
  FS_DOCKER=$(findmnt -no FSTYPE -T "$RAIZ_DOCKER")
  echo "== disco: pasta $FIO_NATIVO ($FS_DISCO)   dados do Docker: $RAIZ_DOCKER ($FS_DOCKER)" >> "$INFO"
  case "$FS_DOCKER" in
    tmpfs|overlay|squashfs|ramfs)
      echo ">> [disco 3/3] Ignorado: os dados do Docker estão em $FS_DOCKER (RAM), a camada do container não é um disco." ;;
    *)
      echo ">> [disco 3/3] Docker, camada gravável do container (etiqueta docker_${SUF}_camada)"
      "${DR[@]}" "${LIMPAR[@]}" -e ONLY_FIO=1 "$IMAGEM" bench.sh "docker_${SUF}_camada" ;;
  esac
  rmdir "$FIO_NATIVO" 2>/dev/null || true
fi

[ -n "${SUDO_USER:-}" ] && chown -R "$SUDO_USER" "$RES"
echo
echo ">> FEITO. Copiar para fora (pen ou disco) ANTES de desligar:"
ls -1d "$RES"/resultados_*"$SUF"_* "$INFO"
