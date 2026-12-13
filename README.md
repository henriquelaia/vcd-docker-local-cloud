# Containers vs. Máquinas Virtuais: Docker em Local e na Cloud

Materiais do 2.º Projeto Laboratorial de **Virtualização e Centros de Dados** (Departamento de Informática, Universidade da Beira Interior): instalação, configuração e análise de desempenho de containers Docker em ambiente local (Docker Desktop/WSL2 e Docker CE) e na cloud (Azure Container Instances e VM Azure com Docker Engine), com comparação com as máquinas virtuais Hyper-V e VMware do [1.º projeto](https://github.com/henriquelaia/vcd-hyperv-vs-vmware).

**Autores:** Henrique Laia (M16491) · Alexandre Santos (M16740) · Daniel Basílio (E11929)

Este repositório contém tudo o que é preciso para **ver o que foi feito, verificar os resultados e repetir as medições**: os comandos, os scripts, as saídas originais de cada corrida, a configuração das máquinas e os CSV calculados a partir delas.

## Por onde começar

| Quero… | Ver |
|---|---|
| saber o que foi medido e o que falta | [Cenários e estado](#cenários-e-estado), abaixo |
| confirmar que os números saem dos dados brutos, sem medir nada | [Verificar os resultados](#verificar-os-resultados) (um comando, ≈ 10 s) |
| seguir um número do relatório até à saída original da ferramenta | [De um número até ao ficheiro original](#de-um-número-até-ao-ficheiro-original) |
| repetir uma medição numa máquina | [Replicar as medições](#replicar-as-medições) e [`COMANDOS.md`](COMANDOS.md) |
| saber porque se mediu assim | [`PLANO.md`](PLANO.md), secções 1 a 4 |
| saber o que vem do 1.º projeto | [Comparação com o 1.º projeto](#comparação-com-o-1º-projeto) |

## Conteúdo

| Caminho | Descrição |
|---|---|
| [`PLANO.md`](PLANO.md) | requisitos do enunciado e onde são cumpridos, metodologia, cenários, fases, riscos e estrutura do relatório |
| [`COMANDOS.md`](COMANDOS.md) | **todos os comandos**, passo a passo, pela ordem em que são executados |
| [`docker/Dockerfile`](docker/Dockerfile) | imagem `vcd-bench` (Ubuntu 26.04.1, sysbench 1.0.20, fio 3.41, iperf3 3.20), publicada como `henriquelaia/vcd-bench:1.0` |
| [`scripts/container/`](scripts/container) | `bench.sh` (CPU, memória, disco), `rede.sh` (TCP e ping), `rede_udp.sh` (UDP): os mesmos testes do 1.º projeto |
| [`scripts/windows/`](scripts/windows) | `correr_docker_local.ps1` (Docker Desktop com os limites das VMs), `servidor_rede.ps1`, `info_host.ps1` |
| [`scripts/linux/`](scripts/linux) | `docker_nativo.sh`: nativo vs. Docker CE na mesma sessão (*live* USB, turbo desligado) |
| [`scripts/cloud/`](scripts/cloud) | `azure_aci.sh` (ACI), `azure_vm.sh` + `cloud-init-docker.yaml` (VM com Docker Engine), `custos_azure.py` (preços oficiais) |
| [`scripts/analise/`](scripts/analise) | `parse_resultados.py` (estatística), `tabela_overhead.py` (tabela única), `regenerar_csv.py` (refaz e verifica tudo) |
| [`resultados/`](resultados) | `brutos/` (saídas originais), `configuracao/`, `csv/` e `projeto1/` (dados do 1.º projeto); inventário em [`resultados/README.md`](resultados/README.md) |
| [`relatorio/`](relatorio) | relatório (formato IEEE conferência) |

## Cenários e estado

Todas as medições locais são feitas **no portátil do 1.º projeto** (Intel Core i5-9300H, 16 GB, NVMe Samsung PM981, Windows 11 Home), para os valores ficarem lado a lado com os das máquinas virtuais. Todos os containers têm os limites dessas máquinas virtuais: **2 CPUs em núcleos diferentes e 4 GB sem swap**. Cada teste tem uma corrida de aquecimento descartada e **N = 10** repetições.

| Etiqueta | Ambiente | O que mede | Estado | Comandos |
|---|---|---|---|---|
| `docker_desktop` | portátil, Docker Desktop 4.100.1 (WSL2) | CPU, memória, disco, rede até ao Windows | medido a 25/11/2026 | `COMANDOS.md` §3 |
| `nativo_live`, `docker_live` | portátil, Ubuntu 26.04.1 *live* USB, Docker CE 29.1.3 (pacote `docker.io` do Ubuntu) | CPU e memória, nativo vs. container na mesma sessão | medido a 1/12/2026 | §4 |
| `docker_live_bridge`, `docker_live_host` | o mesmo | rede de containers face ao nativo (*loopback*) | medido a 12/12/2026 | §4 |
| `cfg_volume`, `cfg_camada`, `cfg_bind`, `cfg_volume2` | portátil, Docker Desktop | disco: volume, camada do container, *bind mount* do Windows e controlo | medido a 12/12/2026 (Docker Desktop 4.102.0; repetição) | §5.1 |
| `cfg_bridge`, `cfg_host`, `cfg_anfitriao`, `cfg_lan` | portátil, Docker Desktop | rede: entre containers (*bridge*, *host*) e até ao Windows (nome, IP local) | medido a 11/12/2026 (Docker Desktop 4.102.0) | §5.2 |
| `docker_desktop_2cpu`, `anfitriao_dez` | portátil | controlos: VM do WSL2 limitada a 2 CPUs / 4 GB e referência do Windows atual | medido a 12/12/2026 | §3.4 |
| `aci` | Azure Container Instances, 2 vCPU / 4 GB | CPU, memória, disco, rede | medido a 11/12/2026 (`spaincentral`) | §6 |
| `vm_nativo`, `vm_docker`, `vm_nativo2` | VM Azure D2s_v4 (a D2s_v5 do plano não tinha quota) | nativo vs. Docker Engine na mesma VM, com controlo do disco | medido a 13/12/2026 (`spaincentral`, Docker Engine 29.10.2) | §7 |

O ponto de situação com datas e responsáveis está no [`PLANO.md`](PLANO.md), secção 0. As pastas de cada corrida estão listadas em [`resultados/README.md`](resultados/README.md).

## Verificar os resultados

Não é preciso repetir as medições para confirmar os números. Os CSV e a tabela de *overhead* do repositório são calculados a partir das saídas originais do sysbench, do fio, do iperf3 e do ping, que estão em `resultados/brutos/` e `resultados/projeto1/dados_brutos/`. Com o Python 3.8 ou superior (sem bibliotecas adicionais), na raiz do repositório:

```bash
python scripts/analise/regenerar_csv.py --verificar
```

O script refaz todas as análises numa pasta temporária e compara-as, ficheiro a ficheiro, com as de `resultados/csv/`. Tem de acabar com "Todos os CSV do repositório saem iguais dos dados brutos." Uma análise marcada "(sem dados)" indica que faltam as pastas de dados brutos correspondentes.

- `python scripts/analise/regenerar_csv.py --listar` mostra que pastas de dados brutos entram em cada análise e qual é a referência.
- `python scripts/analise/regenerar_csv.py` (sem opções) refaz os CSV em `resultados/csv/`.

No Linux e no macOS, `python3` em vez de `python`.

## De um número até ao ficheiro original

Exemplo: "no processador, com 1 *thread*, o Docker Desktop fica 5,2 % abaixo do nativo".

| Passo | Ficheiro | O que lá está |
|---|---|---|
| 1 | [`resultados/csv/overhead/overhead.md`](resultados/csv/overhead/overhead.md) | secção `cpu_mem_portatil`, linha `cpu_t1`, coluna `docker_desktop`: −5,2 % ± 1,9 |
| 2 | `resultados/csv/cpu_mem_portatil/comparacao.csv` | `cpu_t1, eventos_s`: referência `nativo_semturbo` 300,996; `docker_desktop` 285,401; Δ −5,18 %; IC95 ± 1,93; p = 0,00018; significativo |
| 3 | `resultados/csv/cpu_mem_portatil/resumo.csv` | média, desvio, IC95, CV, mediana, mínimo e máximo das 10 corridas de cada ambiente |
| 4 | `resultados/csv/cpu_mem_portatil/corridas.csv` | o valor de cada uma das 10 corridas |
| 5 | `resultados/brutos/resultados_docker_desktop_20261125_1434/cpu_t1_01.txt` … `_10.txt` | saída original do sysbench de cada corrida (linha `events per second`) |
| 6 | `…/ambiente.txt`, na mesma pasta | onde correu: kernel, limites do container (cgroup), processador, versões das ferramentas |
| 7 | `resultados/configuracao/docker_bench_docker_desktop_20261125_1434.txt` | `docker version`, `docker info`, imagem, WSL e plano de energia do anfitrião nessa corrida (abrir num editor de texto: ver a nota sobre a codificação em [`resultados/README.md`](resultados/README.md)) |

A referência (`nativo_semturbo`) segue o mesmo caminho em `resultados/projeto1/dados_brutos/resultados_nativo_semturbo_20261024_2151/`. O nome de cada pasta é `resultados_[rede_|rede_udp_]<etiqueta>_<data>_<hora>`, e o de cada ficheiro é `<teste>_<corrida>.txt` ou `.json`; os testes e os comandos exatos estão em [`COMANDOS.md`](COMANDOS.md), §10. As regras para ler os CSV (o que conta como diferença, o que não se compara) estão na §9.1.

## Replicar as medições

É preciso o Docker; a imagem com as ferramentas é pública e é descarregada pelos scripts.

**Teste rápido, em qualquer PC com Docker Desktop (≈ 3 min).** Confirma que a imagem e os scripts funcionam; os valores não são comparáveis com os do relatório, porque a máquina e as durações são outras:
```powershell
git clone https://github.com/henriquelaia/vcd-docker-local-cloud.git
cd vcd-docker-local-cloud
Set-ExecutionPolicy -Scope Process Bypass     # só nesta janela: o Windows bloqueia scripts .ps1 por omissão
docker pull henriquelaia/vcd-bench:1.0
.\scripts\windows\correr_docker_local.ps1 -Teste bench -Etiqueta teste -N 1 -Env "T_SYS=2","T_FIO=2","T_RAMP=1","FIO_SIZE=256M"
```
No Linux ou no macOS (ou sem o script), o mesmo teste com um só comando, na pasta do repositório:
```bash
docker run --rm -e N=1 -e T_SYS=2 -e T_FIO=2 -e T_RAMP=1 -e FIO_SIZE=256M -v "$PWD/resultados/brutos:/resultados" henriquelaia/vcd-bench:1.0 bench.sh teste
```
Este comando não limita os processadores nem a memória e o script avisa que não consegue limpar a *cache* de páginas; serve só para confirmar que tudo funciona.
O resultado fica em `resultados\brutos\resultados_teste_<data>\`, com a mesma estrutura das pastas do repositório.

**Medição completa, como no relatório.** As condições do anfitrião (plano de energia, hipervisor, exclusões, tempo de espera) estão em `COMANDOS.md`, §3.1; depois:
```powershell
.\scripts\windows\correr_docker_local.ps1 -Teste bench -Etiqueta docker_desktop                                    # CPU, memória e disco, ~40 min
.\scripts\windows\correr_docker_local.ps1 -Teste rede  -Etiqueta docker_desktop -Servidor host.docker.internal     # rede, com o servidor_rede.ps1 a correr
```
```bash
sudo bash scripts/linux/docker_nativo.sh live henriquelaia/vcd-bench:1.0      # Ubuntu live USB: nativo vs. Docker CE
bash scripts/cloud/azure_aci.sh criar && bash scripts/cloud/azure_aci.sh bench   # Azure (apagar no fim: azure_aci.sh apagar)
```
Cada cenário da tabela acima tem a sua secção em [`COMANDOS.md`](COMANDOS.md). Para comparar uma corrida nova com as do repositório, usar outra etiqueta e o `parse_resultados.py` (§9), com a pasta de referência em primeiro lugar. Noutra máquina os valores absolutos mudam; o que se espera reproduzir são as diferenças relativas entre ambientes medidos na mesma máquina.

## Comparação com o 1.º projeto

Os testes, os parâmetros, as versões das ferramentas e os recursos (2 CPUs, 4 GB) são os do 1.º projeto, e as medições locais são feitas na mesma máquina. Do 1.º projeto só entram os cenários necessários à comparação, copiados para `resultados/projeto1/dados_brutos/` para o repositório ser autónomo:

| Cenário do 1.º projeto | Serve de | Análises |
|---|---|---|
| `nativo_semturbo` (Ubuntu *live* USB, turbo desligado) | referência de CPU e memória | `cpu_mem_portatil` |
| `anfitriao` (Windows, fio e iperf3 em *loopback*) | referência de disco e de rede | `disco_portatil`, `rede_portatil` |
| `hyperv` e `vmware` (CPU, memória, disco, rede TCP e UDP) | termo de comparação dos containers | `cpu_mem_portatil`, `disco_portatil`, `rede_portatil`, `bench_portatil_virt`, `rede_portatil_virt` |

Os restantes cenários do 1.º projeto (`nativo_turbo`, `hypervcorenosmt`) estão na pasta mas não entram em nenhuma análise deste trabalho. A descrição dessas medições está no repositório do [1.º projeto](https://github.com/henriquelaia/vcd-hyperv-vs-vmware).
