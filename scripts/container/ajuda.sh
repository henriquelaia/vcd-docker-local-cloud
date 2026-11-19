#!/usr/bin/env bash
# ajuda.sh — o que a imagem vcd-bench faz (comando por omissão)
cat <<'EOF'
vcd-bench — benchmarks de CPU, memória, disco e rede (VCD, UBI)
  ferramentas: sysbench 1.0.20 · fio 3.41 · iperf3 3.20 · ping   (Ubuntu 26.04.1)

Comandos dentro do container:
  bench.sh <etiqueta>                 CPU, memória e disco (~40 min)
  rede.sh <etiqueta> <servidor>       TCP (iperf3) e ping   (~9 min)
  rede_udp.sh <etiqueta> <servidor>   UDP: jitter e perda    (~7 min)
  iperf3 -s                           servidor para os testes de rede

Exemplo (2 CPUs e 4 GB, como as VMs do 1.º projeto):
  docker run --rm --cpuset-cpus=0,2 --memory=4g --memory-swap=4g \
    --cap-add SYS_ADMIN --security-opt systempaths=unconfined \
    -v "$PWD/resultados:/resultados" -v vcd-fio:/fio \
    IMAGEM bench.sh docker_desktop

Os resultados ficam em /resultados/resultados_<etiqueta>_<data>/
EOF
