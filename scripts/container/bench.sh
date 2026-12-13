#!/usr/bin/env bash
# =============================================================================
# bench.sh — bateria de benchmarks de CPU, memória e disco (VCD, UBI)
#
# Os MESMOS testes e parâmetros do bench.sh do 1.º projeto (Hyper-V vs. VMware),
# para que os resultados sejam diretamente comparáveis. Corre:
#   - dentro do container vcd-bench (Docker Desktop, Docker CE, ACI, VM na cloud);
#   - ou diretamente num Linux (referência nativa), com sysbench e fio instalados.
#
#   uso:   bench.sh <etiqueta>
#          ex.: bench.sh docker_desktop | docker_live | aci | vm_docker | nativo_live
#
#   variáveis opcionais (os valores por omissão são os do 1.º projeto):
#          N=10              repetições medidas
#          THREADS=2         threads do sysbench (= 2 vCPU das VMs)
#          RESULTADOS=/resultados   pasta onde fica a pasta de resultados
#          FIO_DIR=/fio      pasta do ficheiro de teste do fio
#          FIO_SIZE=4G       tamanho do ficheiro de teste
#          FIO_DIRECT=1      O_DIRECT (como no 1.º projeto)
#          SKIP_FIO=1        não corre os testes de disco
#          ONLY_CPU=1        só corre os testes de CPU
#          ONLY_FIO=1        só corre os testes de disco (comparação de configurações)
#          T_SYS=10 T_FIO=15 T_RAMP=3   durações (só mudar em testes rápidos)
#
#   duração: cerca de 40 minutos (N=10).
#   No fim fica  $RESULTADOS/resultados_<etiqueta>_<data>/  e o respetivo .tar.gz
# =============================================================================
set -euo pipefail

TAG=${1:?"uso: bench.sh <etiqueta>   (ex.: docker_desktop, aci, vm_docker, nativo_live)"}
T_SYS=${T_SYS:-10}
T_FIO=${T_FIO:-15}
T_RAMP=${T_RAMP:-3}
N=${N:-10}
THREADS=${THREADS:-2}
RESULTADOS=${RESULTADOS:-/resultados}
FIO_DIR=${FIO_DIR:-/fio}
FIO_SIZE=${FIO_SIZE:-4G}
FIO_DIRECT=${FIO_DIRECT:-1}
SKIP_FIO=${SKIP_FIO:-0}
ONLY_CPU=${ONLY_CPU:-0}
ONLY_FIO=${ONLY_FIO:-0}
[ "$ONLY_CPU" = 1 ] && SKIP_FIO=1

# fora de um container (referência nativa) pode ser preciso sudo
# "sudo -v" exige um terminal; numa sessão sem terminal (VM na cloud, por SSH) usa-se "sudo -n"
if [ "$(id -u)" -ne 0 ]; then SUDO=sudo; sudo -n true 2>/dev/null || sudo -v; else SUDO=""; fi

for t in sysbench fio; do
  command -v "$t" >/dev/null || { echo "!! falta o $t  (sudo apt install sysbench fio)"; exit 1; }
done

mkdir -p "$RESULTADOS" "$FIO_DIR"
cd "$RESULTADOS"
OUT="resultados_${TAG}_$(date +%Y%m%d_%H%M)"
mkdir -p "$OUT"
INICIO=$(date +%s)

# ------------------------------------------------- limpeza da cache de páginas
# Num container só funciona com --cap-add SYS_ADMIN --security-opt systempaths=unconfined
# (ou --privileged). Em serviços geridos (ACI) não é possível: fica registado.
if sync && echo 3 | $SUDO tee /proc/sys/vm/drop_caches >/dev/null 2>&1; then
  DROP=1; DROP_INFO="disponível"
else
  DROP=0; DROP_INFO="INDISPONÍVEL (sem permissão para /proc/sys/vm/drop_caches)"
  echo "!! Aviso: não é possível limpar a cache de páginas; o fio usa O_DIRECT=$FIO_DIRECT."
fi
drop_caches() { if [ "$DROP" = 1 ]; then sync; echo 3 | $SUDO tee /proc/sys/vm/drop_caches >/dev/null; fi; sleep 3; }

# ---------------------------------------------------------------- ambiente ---
echo ">> A recolher informação do ambiente…"
{
  echo "== etiqueta: $TAG   data: $(date -Is)   N=$N   threads=$THREADS   (sysbench ${T_SYS}s, fio ${T_FIO}s+${T_RAMP}s, ${FIO_SIZE}, direct=${FIO_DIRECT})"
  echo "== limpeza da cache: $DROP_INFO"
  echo "== uname";              uname -a
  echo "== os-release";         cat /etc/os-release
  echo "== container";          if [ -f /.dockerenv ]; then echo "sim (/.dockerenv)"; else echo "não detetado"; fi
  echo "== cgroup";             cat /proc/1/cgroup 2>/dev/null || true
  echo "== limites cgroup (v2 e v1)"
  for f in cpu.max memory.max memory.swap.max cpuset.cpus.effective \
           cpu/cpu.cfs_quota_us cpu/cpu.cfs_period_us memory/memory.limit_in_bytes cpuset/cpuset.effective_cpus; do
    [ -e "/sys/fs/cgroup/$f" ] && printf '%s: %s\n' "$f" "$(cat /sys/fs/cgroup/$f)"
  done; true
  echo "== CPUs visíveis (nproc / afinidade)"; nproc; taskset -pc $$ 2>/dev/null || true
  echo "== lscpu";              lscpu
  echo "== lscpu -e";           lscpu -e 2>/dev/null || true
  echo "== memoria";            free -m
  echo "== discos";             lsblk -o NAME,SIZE,TYPE,FSTYPE,MOUNTPOINT,ROTA,MODEL 2>/dev/null || true
  echo "== fs do teste fio";    df -T "$FIO_DIR"; findmnt -T "$FIO_DIR" 2>/dev/null || true
  echo "== escalonador I/O";    for f in /sys/block/*/queue/scheduler; do [ -e "$f" ] && echo "$f: $(cat "$f")"; done; true
  echo "== governor CPU";       cat /sys/devices/system/cpu/cpu0/cpufreq/scaling_governor 2>/dev/null || echo "n/a"
  # o que distingue os kernels dos vários ambientes (Ubuntu, WSL2, cloud) e explica
  # diferenças de memória e de latência que não vêm do container nem do hipervisor
  echo "== páginas grandes (THP)"
  for f in enabled defrag shmem_enabled; do
    printf '%s: %s\n' "$f" "$(cat /sys/kernel/mm/transparent_hugepage/$f 2>/dev/null || echo n/a)"
  done
  grep -E 'AnonHugePages|HugePages_Total|Hugepagesize' /proc/meminfo 2>/dev/null || true
  echo "== linha de comandos do kernel"; cat /proc/cmdline 2>/dev/null || echo "n/a"
  echo "== fonte de relógio";   cat /sys/devices/system/clocksource/clocksource0/current_clocksource 2>/dev/null || echo "n/a"
  echo "== turbo";              printf 'intel_pstate/no_turbo: %s\n' "$(cat /sys/devices/system/cpu/intel_pstate/no_turbo 2>/dev/null || echo n/a)"
                                printf 'cpufreq/boost: %s\n' "$(cat /sys/devices/system/cpu/cpufreq/boost 2>/dev/null || echo n/a)"
  echo "== carga no arranque (loadavg)"; cat /proc/loadavg 2>/dev/null || true
  echo "== versoes";            sysbench --version; fio --version
  echo "inicio_epoch: $INICIO"
} > "$OUT/ambiente.txt" 2>&1

# ----------------------------------------------------------------- testes ---
# formato: nome|comando   (iguais ao 1.º projeto)
SYSBENCH_TESTS=(
  "cpu_t1|sysbench cpu --cpu-max-prime=20000 --threads=1 --time=$T_SYS run"
  "cpu_t2|sysbench cpu --cpu-max-prime=20000 --threads=$THREADS --time=$T_SYS run"
  "mem_1k_seq_w|sysbench memory --threads=$THREADS --memory-block-size=1K --memory-total-size=100G --time=$T_SYS run"
  "mem_1m_seq_w|sysbench memory --threads=$THREADS --memory-block-size=1M --memory-total-size=500G --memory-oper=write --time=$T_SYS run"
  "mem_1m_seq_r|sysbench memory --threads=$THREADS --memory-block-size=1M --memory-total-size=500G --memory-oper=read --time=$T_SYS run"
  "mem_256m_rnd_r|sysbench memory --threads=$THREADS --memory-block-size=256M --memory-total-size=500G --memory-access-mode=rnd --memory-oper=read --time=$T_SYS run"
)
if [ "$ONLY_CPU" = 1 ]; then SYSBENCH_TESTS=("${SYSBENCH_TESTS[@]:0:2}"); fi
if [ "$ONLY_FIO" = 1 ]; then SYSBENCH_TESTS=(); fi

FIO_FILE="$FIO_DIR/fio_teste.dat"
FIO_BASE="--ioengine=libaio --direct=$FIO_DIRECT --filename=$FIO_FILE --size=$FIO_SIZE --numjobs=1 --time_based --runtime=$T_FIO --ramp_time=$T_RAMP --group_reporting --output-format=json"
FIO_TESTS=(
  "fio_randread_4k_qd1|--name=rr  --rw=randread  --bs=4k --iodepth=1"
  "fio_randwrite_4k_qd1|--name=rw --rw=randwrite --bs=4k --iodepth=1"
  "fio_randrw_4k_qd1|--name=rrw  --rw=randrw --rwmixread=50 --bs=4k --iodepth=1"
  "fio_randrw_4k_qd32|--name=rrw32 --rw=randrw --rwmixread=50 --bs=4k --iodepth=32"
  "fio_seqread_1m_qd16|--name=sr --rw=read  --bs=1M --iodepth=16"
  "fio_seqwrite_1m_qd16|--name=sw --rw=write --bs=1M --iodepth=16"
)
if [ "$SKIP_FIO" = 1 ]; then FIO_TESTS=(); fi

if [ "${#FIO_TESTS[@]}" -gt 0 ]; then
  echo ">> A preparar o ficheiro de teste do fio ($FIO_SIZE, escrito uma vez)…"
  if ! fio --name=layout --filename="$FIO_FILE" --size="$FIO_SIZE" --rw=write --bs=1M \
           --direct="$FIO_DIRECT" --ioengine=libaio --iodepth=16 >/dev/null 2>"$OUT/fio_layout_erro.txt"; then
    echo "!! O fio não conseguiu criar o ficheiro em $FIO_DIR (ver $OUT/fio_layout_erro.txt)."
    echo "   Se o sistema de ficheiros não suportar O_DIRECT, use um volume (-v vcd-fio:/fio) ou FIO_DIRECT=0."
    exit 1
  fi
  rm -f "$OUT/fio_layout_erro.txt"
fi

# --------------------------------------------------------------- aquecimento -
echo ">> Corrida de aquecimento (descartada)…"
for t in "${SYSBENCH_TESTS[@]+"${SYSBENCH_TESTS[@]}"}"; do eval "${t#*|}" >/dev/null; done
for t in "${FIO_TESTS[@]+"${FIO_TESTS[@]}"}"; do drop_caches; eval fio $FIO_BASE ${t#*|} >/dev/null; done

# ---------------------------------------------------------------- medições ---
# em cada repetição correm CPU, memória e disco, por esta ordem
for i in $(seq 1 "$N"); do
  echo ">> Repetição $i/$N"
  for t in "${SYSBENCH_TESTS[@]+"${SYSBENCH_TESTS[@]}"}"; do
    name=${t%%|*}; cmd=${t#*|}
    sleep 5
    eval "$cmd" > "$OUT/${name}_$(printf %02d "$i").txt"
  done
  for t in "${FIO_TESTS[@]+"${FIO_TESTS[@]}"}"; do
    name=${t%%|*}; args=${t#*|}
    drop_caches
    eval fio $FIO_BASE $args --output="$OUT/${name}_$(printf %02d "$i").json"
  done
done

rm -f "$FIO_FILE"
FIM=$(date +%s)
{ echo "fim: $(date -Is)"; echo "fim_epoch: $FIM"; echo "duracao_s: $((FIM - INICIO))"; } >> "$OUT/ambiente.txt"
tar czf "$OUT.tar.gz" "$OUT"
echo ">> Concluído em $(( (FIM - INICIO) / 60 )) min:  $RESULTADOS/$OUT"
