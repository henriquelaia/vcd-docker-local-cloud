# Containers vs. Máquinas Virtuais: Docker em Local e na Cloud

Materiais do 2.º Projeto Laboratorial de **Virtualização e Centros de Dados** (Departamento de Informática, Universidade da Beira Interior): instalação, configuração e análise de desempenho de containers Docker em ambiente local (Docker Desktop/WSL2 e Docker CE) e na cloud (Azure Container Instances e VM Azure com Docker Engine), com comparação com as máquinas virtuais Hyper-V e VMware do [1.º projeto](https://github.com/henriquelaia/vcd-hyperv-vs-vmware).

**Autores:** Henrique Laia (M16491) · Alexandre Santos (M16740) · Daniel Basílio (E11929)

## Conteúdo

| Caminho | Descrição |
|---|---|
| [`PLANO.md`](PLANO.md) | **Plano do trabalho**: requisitos, metodologia, o que é feito em cada máquina, cenários, fases, riscos e estrutura do relatório |
| [`COMANDOS.md`](COMANDOS.md) | **Todos os comandos**, passo a passo, para replicar os testes |
| [`docker/Dockerfile`](docker/Dockerfile) | imagem `vcd-bench` (Ubuntu 26.04.1, sysbench 1.0.20, fio 3.41, iperf3 3.20) |
| [`scripts/container/`](scripts/container) | `bench.sh` (CPU, memória, disco), `rede.sh` (TCP e ping), `rede_udp.sh` (UDP): os mesmos testes do 1.º projeto |
| [`scripts/windows/`](scripts/windows) | `correr_docker_local.ps1` (Docker Desktop com os limites das VMs), `servidor_rede.ps1`, `info_host.ps1` |
| [`scripts/linux/`](scripts/linux) | `docker_nativo.sh`: nativo vs. Docker CE na mesma sessão (*live* USB, turbo desligado) |
| [`scripts/cloud/`](scripts/cloud) | `azure_aci.sh` (ACI), `azure_vm.sh` + `cloud-init-docker.yaml` (VM com Docker Engine), `custos_azure.py` (preços oficiais) |
| [`scripts/analise/`](scripts/analise) | `parse_resultados.py`: média, desvio, IC95, CV, mediana e Δ% face a uma referência, com teste t de Welch; `tabela_overhead.py`: tabela única de *overhead* |
| [`resultados/`](resultados) | `brutos/` (saídas originais), `csv/`, `configuracao/` e `projeto1/` (dados do 1.º projeto, para comparação) |
| [`relatorio/`](relatorio) | relatório (formato IEEE conferência) |

## Cenários

| Etiqueta | Onde | O quê |
|---|---|---|
| `docker_desktop` | portátil do 1.º projeto (i5-9300H) | Docker Desktop (WSL2): CPU, memória, disco, rede |
| `docker_desktop_2cpu`, `anfitriao_dez` | portátil | controlos: VM do WSL2 limitada a 2 CPUs / 4 GB e referência do Windows atual |
| `nativo_live`, `docker_live` | portátil, Ubuntu *live* USB | nativo vs. Docker CE, mesma sessão e frequência |
| `ryzen_*` | outro PC (Ryzen 7 3800X) | configurações Docker: disco (volume/camada/*bind*) e rede (anfitrião/*bridge*/*host*/rede local) |
| `nativo_ryzen`, `docker_ryzen*` | Ryzen, Ubuntu *live* USB | nativo vs. Docker CE: CPU, memória e rede (*loopback*, *bridge*, *host*) |
| `aci` | Azure Container Instances | 2 vCPU / 4 GB |
| `vm_nativo`, `vm_docker`, `vm_nativo2` | VM Azure D2s_v5 | nativo vs. Docker Engine na mesma VM, com controlo do disco |

Todos os containers têm os limites das VMs do 1.º projeto: **2 CPUs em núcleos físicos diferentes e 4 GB sem swap**.

O que já está medido e o que falta está no [`PLANO.md`](PLANO.md), secção 0.

## Replicação rápida

```powershell
docker pull henriquelaia/vcd-bench:1.0                                                        # imagem publicada, usada por omissão
.\scripts\windows\correr_docker_local.ps1 -Teste bench -Etiqueta docker_desktop              # ~40 min
.\scripts\windows\correr_docker_local.ps1 -Teste rede  -Etiqueta docker_desktop -Servidor host.docker.internal
```
```bash
export IMAGEM=henriquelaia/vcd-bench:1.0
bash scripts/cloud/azure_aci.sh criar && bash scripts/cloud/azure_aci.sh bench
python3 scripts/analise/parse_resultados.py -o resultados/csv/cloud resultados/brutos/resultados_vm_nativo_* resultados/brutos/resultados_aci_*
bash scripts/cloud/azure_aci.sh apagar
```
Os detalhes de cada passo estão no [`COMANDOS.md`](COMANDOS.md).
