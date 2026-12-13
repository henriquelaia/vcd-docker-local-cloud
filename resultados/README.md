# Resultados

| Pasta | Conteúdo |
|---|---|
| `brutos/` | saídas originais de cada corrida deste projeto, uma pasta por corrida |
| `configuracao/` | estado do anfitrião, do WSL2 e do Docker em cada corrida (`info_host_*`, `docker_*`) |
| `csv/` | `corridas.csv`, `resumo.csv` e `comparacao.csv` calculados a partir dos dados brutos, uma subpasta por análise |
| `projeto1/` | dados do 1.º projeto (Hyper-V, VMware e referências nativas no mesmo portátil), para comparação |

Os CSV nunca são editados à mão: saem dos dados brutos com `python scripts/analise/regenerar_csv.py`, e `--verificar` confirma que os do repositório coincidem com eles (ver o [`README.md`](../README.md) da raiz).

## Como está organizada uma corrida

Cada corrida é uma pasta `resultados_[rede_|rede_udp_]<etiqueta>_<AAAAMMDD>_<HHMM>`: a etiqueta identifica o cenário e a data e a hora são as do início da corrida.

| Ficheiro | Conteúdo |
|---|---|
| `ambiente.txt` (ou `ambiente_rede.txt`) | onde correu: etiqueta, data, N, kernel, sistema, limites do container (cgroup), processador, memória, versões das ferramentas |
| `cpu_t1_NN.txt`, `cpu_t2_NN.txt` | saída do `sysbench cpu` com 1 e 2 *threads*, corrida NN (01 a 10) |
| `mem_*_NN.txt` | saída do `sysbench memory` (4 perfis) |
| `fio_*_NN.json` | saída do `fio` em JSON (6 perfis) |
| `net_tcp_*_NN.json`, `net_udp_*_NN.json` | saída do `iperf3 -J` |
| `net_ping_NN.txt` | saída do `ping` (50 pacotes) |

A corrida de aquecimento de cada teste é descartada e não fica guardada. Os comandos exatos de cada teste estão no [`COMANDOS.md`](../COMANDOS.md), §10.

Em `configuracao/`, o ficheiro `docker_<teste>_<etiqueta>_<data>_<hora>.txt` é criado pelo `correr_docker_local.ps1` imediatamente antes da corrida com o mesmo nome (`docker version`, `docker info`, *digest* da imagem, `wsl --version`, `.wslconfig`, plano de energia), e o `info_host_<máquina>_<data>.txt` é o estado do Windows registado pelo `info_host.ps1`. Os quatro ficheiros de 25/11/2026 (`docker_bench_`, `docker_rede_` e `docker_rede_udp_docker_desktop_20261125_*` e `info_host_RUIVO_20261125_1433.txt`) misturam UTF-8 com UTF-16: o GitHub mostra-os como binários, mas leem-se num editor de texto. Ficam como foram gravados.

## Corridas deste projeto (`brutos/`)

| Pasta | Cenário | Máquina e ambiente | Comandos |
|---|---|---|---|
| `resultados_docker_desktop_20261125_1434` | `docker_desktop`: CPU, memória e disco (volume) | portátil, Docker Desktop 4.100.1 (WSL2) | `COMANDOS.md` §3.2 |
| `resultados_rede_docker_desktop_20261125_1514` | `docker_desktop`: TCP e ping até ao Windows | o mesmo | §3.3 |
| `resultados_rede_udp_docker_desktop_20261125_1523` | `docker_desktop`: UDP até ao Windows | o mesmo | §3.3 |
| `resultados_nativo_live_20261201_1702` | `nativo_live`: CPU e memória, sem container | portátil, Ubuntu 26.04.1 *live* USB, turbo desligado | §4 |
| `resultados_docker_live_20261201_1718` | `docker_live`: CPU e memória, em container | o mesmo, Docker CE 29.1.3, na mesma sessão | §4 |
| `info_nativo_live_20261201_1702.txt` | configuração dessa sessão (`lscpu`, turbo, `docker version`, `docker info`) | — | §4 |
| `resultados_cfg_volume_20261212_2203`, `resultados_cfg_camada_20261212_2227`, `resultados_cfg_bind_20261212_2251`, `resultados_cfg_volume2_20261212_2315` | `cfg_*` de disco: volume, camada do container, *bind mount* do Windows e controlo (volume repetido). Repetição com o Windows Update em pausa; a sessão de 11/12 foi apagada (`PLANO.md` §0) | portátil, Docker Desktop 4.102.0 (WSL2) | §5.1 |
| `resultados_rede_cfg_bridge_20261211_1717`, `resultados_rede_cfg_host_20261211_1733`, `resultados_rede_cfg_anfitriao_20261211_1932`, `resultados_rede_cfg_lan_20261211_1948` | `cfg_*` de rede: TCP e ping entre containers (*bridge*, *host*) e até ao Windows (nome, IP local) | portátil, Docker Desktop 4.102.0 (WSL2), a 11/12 | §5.2 |
| `resultados_rede_udp_cfg_bridge_20261211_1726`, `resultados_rede_udp_cfg_host_20261211_1818`, `resultados_rede_udp_cfg_anfitriao_20261211_1941`, `resultados_rede_udp_cfg_lan_20261211_1957` | `cfg_*` de rede: UDP (o `cfg_host` pelo IP da VM, `192.168.65.3`; ver `PLANO.md` §0) | o mesmo | §5.2 |
| `resultados_docker_desktop_2cpu_20261212_2350`, `resultados_rede_docker_desktop_2cpu_20261212_1236`, `resultados_rede_udp_docker_desktop_2cpu_20261212_1245` | `docker_desktop_2cpu`: controlo com a VM do WSL2 limitada a 2 CPUs e 4 GB (o bench é a repetição com o Windows Update em pausa) | o mesmo, com `.wslconfig` | §3.4 |
| `resultados_anfitriao_dez_20261212_1437`, `resultados_rede_anfitriao_dez_20261212_1504` | `anfitriao_dez`: fio e iperf3 em *loopback* no Windows atual | portátil, Windows com o hipervisor desligado | §3.4 |
| `resultados_rede_nativo_live_20261212_1653`, `resultados_rede_udp_nativo_live_20261212_1701` | `nativo_live`: TCP, ping e UDP em *loopback*, sem container | portátil, Ubuntu 26.04.1 *live* USB, turbo desligado | §4 |
| `resultados_rede_docker_live_bridge_20261212_1707`, `resultados_rede_udp_docker_live_bridge_20261212_1715`, `resultados_rede_docker_live_host_20261212_1721`, `resultados_rede_udp_docker_live_host_20261212_1729` | `docker_live_bridge` e `docker_live_host`: rede entre containers | o mesmo, Docker CE 29.1.3, na mesma sessão | §4 |
| `info_nativo_live_20261212_1652.txt` | configuração dessa sessão | — | §4 |
| `resultados_aci_20261211_1833`, `resultados_rede_aci_20261211_1929`, `resultados_rede_udp_aci_20261211_1937` | `aci`: bench, TCP, ping e UDP entre dois grupos de containers na mesma VNet | Azure Container Instances, 2 vCPU / 4 GB, `spaincentral` | §6 |
| `resultados_vm_nativo_20261213_0013`, `resultados_vm_docker_20261213_0055`, `resultados_vm_nativo2_20261213_0135` | `vm_nativo`, `vm_docker` e controlo do disco `vm_nativo2`, na mesma VM | VM Azure `Standard_D2s_v4`, `spaincentral`, Ubuntu 26.04.1, Docker Engine 29.10.2 | §7 |
| `resultados_rede_vm_nativo_20261213_0200`, `resultados_rede_udp_vm_nativo_20261213_0208`, `resultados_rede_vm_docker_20261213_0214`, `resultados_rede_udp_vm_docker_20261213_0222` | rede da VM até ao servidor iperf3 no ACI, nativo e em container | o mesmo | §7 |
| `info_vm_20261213_0228.txt` | configuração do Docker na VM | — | §7 |

## Dados do 1.º projeto (`projeto1/`)

Medidos no mesmo portátil, de 22 a 24/10/2026, com os mesmos testes e parâmetros. `dados_brutos/` tem a mesma estrutura de `brutos/`; `configuracao/` tem o estado do anfitrião em cada modo; `csv/` e `resultados_vcd.xlsx` são os resultados tal como foram entregues no 1.º projeto.

| Pasta em `projeto1/dados_brutos/` | Cenário | Uso neste trabalho |
|---|---|---|
| `resultados_nativo_semturbo_20261024_2151` | Ubuntu *live* USB, turbo desligado | referência de CPU e memória |
| `resultados_anfitriao_20261024_2043`, `resultados_rede_anfitriao_20261024_2109` | Windows anfitrião: fio e iperf3 em *loopback* | referência de disco e de rede |
| `resultados_hyperv_20261022_2219`, `resultados_rede_hyperv_20261022_2300`, `resultados_rede_udp_hyperv_20261023_1401` | VM em Hyper-V | termo de comparação dos containers |
| `resultados_vmware_20261022_1622`, `resultados_rede_vmware_20261022_1703`, `resultados_rede_udp_vmware_20261023_1429` | VM em VMware Workstation | termo de comparação dos containers |
| `resultados_nativo_turbo_20261024_2041`, `resultados_hypervcorenosmt_20261023_0851` | variantes do 1.º projeto | não entram em nenhuma análise deste trabalho |

## Análises em `csv/`

O que entra em cada análise está definido num só sítio, a lista `ANALISES` do `scripts/analise/regenerar_csv.py` (`--listar` mostra as pastas).

| Subpasta | Cenários | Referência | Estado |
|---|---|---|---|
| `cpu_mem_portatil` | `hyperv`, `vmware`, `docker_desktop` (CPU e memória) | `nativo_semturbo` | feita |
| `cpu_mem_live` | `docker_live` (CPU e memória) | `nativo_live` | feita |
| `disco_portatil` | `hyperv`, `vmware`, `docker_desktop` (fio) | `anfitriao` | feita |
| `rede_portatil` | `hyperv`, `vmware`, `docker_desktop` (TCP) | `anfitriao` (*loopback*) | feita |
| `bench_portatil_virt` | `docker_desktop`, `vmware` (CPU, memória e disco) | `hyperv` | feita |
| `rede_portatil_virt` | `docker_desktop`, `vmware` (TCP, UDP e ping) | `hyperv` | feita |
| `overhead` | tabela única (`overhead.csv`, `overhead.md`) com a métrica principal de cada teste das análises acima e de `disco_config`, `rede_config` e `rede_live` | a de cada análise | feita |
| `disco_config` | `cfg_camada`, `cfg_bind`, `cfg_volume2` (fio) | `cfg_volume` | feita |
| `rede_config` | `cfg_host`, `cfg_anfitriao`, `cfg_lan` (TCP, UDP e ping) | `cfg_bridge` | feita |
| `rede_live` | `docker_live_bridge`, `docker_live_host` (TCP, UDP e ping) | `nativo_live` | feita |
| `controlo_anfitriao` | `anfitriao_dez` (fio e *loopback* no Windows atual) | `anfitriao` | feita |
| `controlo_2cpu` | `docker_desktop_2cpu`, `docker_desktop` | `hyperv` | feita |
| `cloud` | `vm_docker`, `vm_nativo2`, `aci` | `vm_nativo` | feita |

Em cada subpasta:
- `corridas.csv`: um valor por corrida (`tag, teste, metrica, corrida, valor`);
- `resumo.csv`: N, média, desvio-padrão, IC95, CV, mediana, mínimo e máximo;
- `comparacao.csv`: Δ% face à referência, IC95 desse Δ%, valor p do teste t de Welch e a coluna `significativo` (p < 0,05).

As regras de leitura estão no `COMANDOS.md`, §9.1: o *loopback* não serve de base percentual para a rede, o disco acima do anfitrião é efeito de cache, e uma diferença só conta se for maior do que a do controlo (por exemplo, `cfg_volume2` face a `cfg_volume`).

## Regras para acrescentar resultados

Para o repositório continuar a poder ser verificado, quem faz uma medição:

1. **Usa os scripts e a etiqueta do `COMANDOS.md`**, sem mudar parâmetros (N = 10, durações, tamanhos). Uma etiqueta diferente não é reconhecida pelas análises.
2. **Envia a pasta da corrida inteira e sem alterações**, incluindo o `ambiente.txt`, e os ficheiros novos de `configuracao/`. Não se apagam corridas, não se editam ficheiros e não se renomeiam pastas.
3. **Uma corrida que correu mal repete-se inteira.** A pasta falhada apaga-se antes do envio e o motivo fica na mensagem do commit; não se juntam corridas de pastas diferentes.
4. **Regista o que não está nos ficheiros**: se algo fugiu ao procedimento (outra versão, uma opção diferente, uma interrupção), fica escrito no `PLANO.md`, secção 0, e nas notas da secção respetiva do `COMANDOS.md`.
5. **Envia logo no fim da sessão**, sobretudo na *live* USB e na cloud, onde os dados se perdem ao desligar.
6. **Depois de chegarem dados novos**, correr `python scripts/analise/regenerar_csv.py`, confirmar com `--verificar` e enviar os CSV no mesmo commit ou no seguinte; atualizar as tabelas de estado deste ficheiro e do `README.md` da raiz.

Os `.tar.gz` criados pelos scripts não vão para o repositório (são cópias das pastas).
