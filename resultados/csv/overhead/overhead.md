# Overhead face à referência de cada análise

Δ% da média face à referência, com o IC95 do Δ%. "n. s." = diferença não significativa (teste t de Welch, p ≥ 0,05).

## cpu_mem_portatil (referência: `nativo_semturbo`)

| Teste | Unidade | nativo_semturbo | docker_desktop | hyperv | vmware |
|---|---|---:|---:|---:|---:|
| `cpu_t1` | eventos/s | 300.996 | -5,2 % ± 1,9 | -1,9 % ± 0,7 | -4,4 % ± 4,4 |
| `cpu_t2` | eventos/s | 602.104 | -11,4 % ± 3,7 | -8,2 % ± 1,1 | -10,9 % ± 2,6 |
| `mem_1k_seq_w` | MiB/s | 3632.99 | +14,0 % ± 4,3 | +16,3 % ± 6,3 | +19,6 % ± 5,0 |
| `mem_1m_seq_r` | MiB/s | 33198.605 | -14,2 % ± 2,8 | -12,2 % ± 1,9 | -13,1 % ± 4,6 |
| `mem_1m_seq_w` | MiB/s | 27881.644 | -29,9 % ± 6,2 | -19,3 % ± 3,0 | -20,4 % ± 7,3 |
| `mem_256m_rnd_r` | MiB/s | 830.729 | -54,8 % ± 1,9 | -26,8 % ± 2,9 | -46,9 % ± 3,2 |

## cpu_mem_live (referência: `nativo_live`)

| Teste | Unidade | nativo_live | docker_live |
|---|---|---:|---:|
| `cpu_t1` | eventos/s | 300.75 | n. s. |
| `cpu_t2` | eventos/s | 601.992 | +0,06 % ± 0,02 |
| `mem_1k_seq_w` | MiB/s | 3214.477 | n. s. |
| `mem_1m_seq_r` | MiB/s | 33189.721 | +0,09 % ± 0,05 |
| `mem_1m_seq_w` | MiB/s | 27848.82 | n. s. |
| `mem_256m_rnd_r` | MiB/s | 830.686 | n. s. |

## disco_portatil (referência: `anfitriao`)

| Teste | Unidade | anfitriao | docker_desktop | hyperv | vmware |
|---|---|---:|---:|---:|---:|
| `fio_randread_4k_qd1` | IOPS | 7758.3094 | -56,2 % ± 2,6 | -48,6 % ± 2,1 | -14,1 % ± 9,4 |
| `fio_randrw_4k_qd1` | IOPS | 10259.2361 | -62,9 % ± 2,5 | -54,6 % ± 2,2 | -39,7 % ± 6,8 |
| `fio_randrw_4k_qd32` | IOPS | 54493.9471 | -50,2 % ± 3,0 | +38,4 % ± 3,7 | -83,2 % ± 1,4 |
| `fio_randwrite_4k_qd1` | IOPS | 15382.0679 | -73,9 % ± 3,1 | -64,9 % ± 1,3 | -59,2 % ± 3,5 |
| `fio_seqread_1m_qd16` | MiB/s | 1218.0439 | +33,7 % ± 17,9 | +6,2 % ± 1,8 | -20,2 % ± 1,8 |
| `fio_seqwrite_1m_qd16` | MiB/s | 1909.9992 | -40,6 % ± 8,2 | -13,5 % ± 9,1 | -58,2 % ± 7,2 |

## bench_portatil_virt (referência: `hyperv`)

| Teste | Unidade | hyperv | docker_desktop | vmware |
|---|---|---:|---:|---:|
| `cpu_t1` | eventos/s | 295.212 | -3,3 % ± 2,0 | n. s. |
| `cpu_t2` | eventos/s | 552.772 | n. s. | n. s. |
| `fio_randread_4k_qd1` | IOPS | 3986.0143 | -14,7 % ± 5,4 | +67,3 % ± 18,7 |
| `fio_randrw_4k_qd1` | IOPS | 4656.0896 | -18,3 % ± 5,2 | +32,8 % ± 15,3 |
| `fio_randrw_4k_qd32` | IOPS | 75398.8201 | -64,0 % ± 2,2 | -87,8 % ± 1,1 |
| `fio_randwrite_4k_qd1` | IOPS | 5393.1338 | -25,7 % ± 9,2 | +16,5 % ± 10,8 |
| `fio_seqread_1m_qd16` | MiB/s | 1293.1908 | +26,0 % ± 16,9 | -24,9 % ± 1,9 |
| `fio_seqwrite_1m_qd16` | MiB/s | 1651.2934 | -31,3 % ± 10,9 | -51,7 % ± 9,1 |
| `mem_1k_seq_w` | MiB/s | 4225.663 | n. s. | n. s. |
| `mem_1m_seq_r` | MiB/s | 29139.954 | n. s. | n. s. |
| `mem_1m_seq_w` | MiB/s | 22499.154 | -13,1 % ± 7,9 | n. s. |
| `mem_256m_rnd_r` | MiB/s | 607.877 | -38,2 % ± 3,3 | -27,4 % ± 4,8 |

## rede_portatil_virt (referência: `hyperv`)

| Teste | Unidade | hyperv | docker_desktop | vmware |
|---|---|---:|---:|---:|
| `net_ping` | ms | 0.4628 | +184,7 % ± 13,7 | n. s. |
| `net_tcp_down` | Mbit/s | 6165.0856 | -97,9 % ± 0,1 | -65,9 % ± 2,3 |
| `net_tcp_up` | Mbit/s | 3546.1269 | -88,1 % ± 0,7 | -33,0 % ± 4,5 |
| `net_tcp_up_p4` | Mbit/s | 4583.5772 | -91,4 % ± 1,1 | -50,2 % ± 6,3 |
| `net_udp_100m` | Mbit/s | 99.9928 | -0,02 % ± 0,02 | -0,01 % ± 0,01 |
| `net_udp_1g` | Mbit/s | 977.0769 | -78,2 % ± 0,7 | -69,4 % ± 0,8 |
| `net_udp_1m` | Mbit/s | 1.0493 | -0,01 % ± 0,00 | n. s. |

## disco_config (referência: `ryzen_volume`)

| Teste | Unidade | ryzen_volume | ryzen_camada | ryzen_bind | ryzen_volume2 |
|---|---|---:|---:|---:|---:|
| `fio_randread_4k_qd1` | IOPS | 7115.559 | +8,5 % ± 7,5 | -31,2 % ± 5,2 | +14,7 % ± 7,9 |
| `fio_randrw_4k_qd1` | IOPS | 7370.502 | +12,5 % ± 13,0 | -62,1 % ± 4,5 | n. s. |
| `fio_randrw_4k_qd32` | IOPS | 80093.4892 | n. s. | -94,6 % ± 0,8 | n. s. |
| `fio_randwrite_4k_qd1` | IOPS | 9680.774 | +16,7 % ± 15,4 | -78,4 % ± 2,9 | n. s. |
| `fio_seqread_1m_qd16` | MiB/s | 1985.5041 | n. s. | -87,4 % ± 2,3 | n. s. |
| `fio_seqwrite_1m_qd16` | MiB/s | 2093.9694 | -18,7 % ± 10,8 | -82,0 % ± 2,6 | -20,5 % ± 10,4 |

## rede_config (referência: `ryzen_bridge`)

| Teste | Unidade | ryzen_bridge | ryzen_host | ryzen_anfitriao | ryzen_lan |
|---|---|---:|---:|---:|---:|
| `net_ping` | ms | 0.0724 | -35,1 % ± 2,1 | +928,6 % ± 27,3 | +1420,0 % ± 35,4 |
| `net_tcp_down` | Mbit/s | 17473.8825 | +2,3 % ± 2,0 | -98,9 % ± 0,0 | -98,9 % ± 0,0 |
| `net_tcp_up` | Mbit/s | 16865.6092 | +5,2 % ± 1,6 | -93,7 % ± 0,1 | -93,6 % ± 0,1 |
| `net_tcp_up_p4` | Mbit/s | 31451.7622 | +6,1 % ± 1,8 | -95,7 % ± 0,1 | -95,7 % ± 0,1 |
| `net_udp_100m` | Mbit/s | 99.9967 | +0,02 % ± 0,00 | -0,01 % ± 0,00 | n. s. |
| `net_udp_1g` | Mbit/s | 496.3793 | +101,5 % ± 6,4 | +56,0 % ± 5,0 | +55,1 % ± 4,9 |
| `net_udp_1m` | Mbit/s | 1.0494 | +2,4 % ± 0,0 | -0,01 % ± 0,00 | n. s. |
