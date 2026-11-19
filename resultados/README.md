# Resultados

| Pasta | Conteúdo |
|---|---|
| `brutos/` | saídas originais de cada corrida: `resultados_<etiqueta>_<data>/` (sysbench `.txt`, fio e iperf3 `.json`, ping `.txt`, `ambiente.txt`) |
| `configuracao/` | estado do anfitrião, do WSL2 e do Docker em cada corrida (`info_host_*`, `docker_*`) |
| `csv/` | `corridas.csv`, `resumo.csv` e `comparacao.csv` gerados pelo `parse_resultados.py`, uma subpasta por análise |
| `projeto1/` | dados do 1.º projeto (Hyper-V, VMware e referências nativas no portátil i5-9300H), para comparação |

Os `.tar.gz` criados pelos scripts não vão para o repositório (cópia das pastas).
