# Resultados

| Pasta | Conteúdo |
|---|---|
| `brutos/` | saídas originais de cada corrida: `resultados_<etiqueta>_<data>/` (sysbench `.txt`, fio e iperf3 `.json`, ping `.txt`, `ambiente.txt`) |
| `configuracao/` | estado do anfitrião, do WSL2 e do Docker em cada corrida (`info_host_*`, `docker_*`) |
| `csv/` | `corridas.csv`, `resumo.csv` e `comparacao.csv` gerados pelo `parse_resultados.py`, uma subpasta por análise |
| `projeto1/` | dados do 1.º projeto (Hyper-V, VMware e referências nativas no portátil i5-9300H), para comparação |

## Análises em `csv/`

| Subpasta | Cenários | Referência |
|---|---|---|
| `cpu_mem_portatil` | `hyperv`, `vmware`, `docker_desktop` (CPU e memória) | `nativo_semturbo` |
| `cpu_mem_live` | `docker_live` (CPU e memória) | `nativo_live` |
| `disco_portatil` | `hyperv`, `vmware`, `docker_desktop` (fio) | `anfitriao` |
| `rede_portatil` | `hyperv`, `vmware`, `docker_desktop` (TCP) | `anfitriao` (*loopback*) |
| `bench_portatil_virt` | `docker_desktop`, `vmware` (CPU, memória e disco) | `hyperv` |
| `rede_portatil_virt` | `docker_desktop`, `vmware` (TCP, UDP e ping) | `hyperv` |
| `overhead` | tabela única (`overhead.csv`, `overhead.md`) com a métrica principal de cada teste das análises acima, gerada pelo `tabela_overhead.py` | a de cada análise |

O `comparacao.csv` tem o Δ% face à referência, o IC95 desse Δ%, o valor p do teste t de Welch e a coluna `significativo`. As regras de leitura estão no `COMANDOS.md`, §9.1: o *loopback* não serve de base percentual para a rede e o disco acima do anfitrião é efeito de cache.

Por gerar, quando houver dados (comandos no `COMANDOS.md`, §9):

| Subpasta | Cenários | Referência |
|---|---|---|
| `disco_config` | `cfg_camada`, `cfg_bind`, `cfg_volume2` (fio, portátil) | `cfg_volume` |
| `rede_config` | `cfg_host`, `cfg_anfitriao`, `cfg_lan` (TCP, UDP e ping, portátil) | `cfg_bridge` |
| `rede_live` | `docker_live_bridge`, `docker_live_host` (TCP, UDP e ping, *live* USB) | `nativo_live` |
| `cloud` | `vm_docker`, `vm_nativo2`, `aci` | `vm_nativo` |

No `disco_config`, o `cfg_volume2` é o controlo (o volume medido outra vez no fim da sessão): a sua diferença face ao `cfg_volume` é o ruído da sessão.

Os `.tar.gz` criados pelos scripts não vão para o repositório (cópia das pastas).
