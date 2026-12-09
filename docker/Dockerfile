# =============================================================================
# vcd-bench — imagem de benchmarks do 2.º Projeto Laboratorial de VCD (UBI)
#
# A base é a mesma distribuição dos convidados do 1.º projeto (Ubuntu 26.04.1),
# para que as ferramentas tenham exatamente as mesmas versões:
#     sysbench 1.0.20 · fio 3.41 · iperf3 3.20
#
# Construir (na raiz do repositório):
#     docker build -f docker/Dockerfile -t henriquelaia/vcd-bench:1.0 .
# Publicar no Docker Hub:
#     docker push henriquelaia/vcd-bench:1.0
# =============================================================================
FROM ubuntu:26.04

LABEL org.opencontainers.image.title="vcd-bench" \
      org.opencontainers.image.description="Benchmarks de CPU, memória, disco e rede (sysbench, fio, iperf3, ping) para comparar containers com máquinas virtuais" \
      org.opencontainers.image.licenses="MIT"

ENV DEBIAN_FRONTEND=noninteractive \
    LANG=C.UTF-8 \
    PATH=/opt/vcd:$PATH

RUN apt-get update \
 && apt-get install -y --no-install-recommends \
        sysbench fio iperf3 \
        iputils-ping iproute2 procps util-linux ca-certificates \
 && rm -rf /var/lib/apt/lists/*

# A construção falha se as versões deixarem de ser as do 1.º projeto (o apt instala
# sempre a mais recente do repositório): assim nenhuma máquina mede com outra versão.
RUN sysbench --version | grep -qF '1.0.20' \
 && fio --version      | grep -qF 'fio-3.41' \
 && iperf3 --version   | grep -qF 'iperf 3.20' \
 && grep -qF 'VERSION_ID="26.04"' /etc/os-release

COPY scripts/container/ /opt/vcd/
RUN chmod +x /opt/vcd/*.sh \
 && mkdir -p /resultados /fio

WORKDIR /resultados
EXPOSE 5201/tcp 5201/udp

# sem argumentos mostra a ajuda; exemplos:
#   docker run --rm IMAGEM bench.sh docker_desktop
#   docker run --rm IMAGEM iperf3 -s
CMD ["ajuda.sh"]
