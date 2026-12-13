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

## disco_config (referência: `cfg_volume`)

| Teste | Unidade | cfg_volume | cfg_camada | cfg_bind | cfg_volume2 |
|---|---|---:|---:|---:|---:|
| `fio_randread_4k_qd1` | IOPS | 3465.4756 | n. s. | -15,4 % ± 3,3 | +6,0 % ± 3,5 |
| `fio_randrw_4k_qd1` | IOPS | 3791.8005 | n. s. | -58,3 % ± 4,4 | n. s. |
| `fio_randrw_4k_qd32` | IOPS | 25639.8115 | n. s. | -90,3 % ± 0,9 | +11,9 % ± 8,9 |
| `fio_randwrite_4k_qd1` | IOPS | 4414.379 | -5,7 % ± 3,2 | -69,8 % ± 1,7 | n. s. |
| `fio_seqread_1m_qd16` | MiB/s | 1706.7111 | n. s. | -91,8 % ± 0,4 | n. s. |
| `fio_seqwrite_1m_qd16` | MiB/s | 1343.3405 | n. s. | -83,0 % ± 2,3 | n. s. |

## rede_config (referência: `cfg_bridge`)

| Teste | Unidade | cfg_bridge | cfg_host | cfg_anfitriao | cfg_lan |
|---|---|---:|---:|---:|---:|
| `net_ping` | ms | 0.082 | -37,0 % ± 3,8 | +1770,8 % ± 742,9 | +2251,2 % ± 575,5 |
| `net_tcp_down` | Mbit/s | 12278.4394 | +26,1 % ± 15,7 | -99,4 % ± 0,1 | -99,3 % ± 0,1 |
| `net_tcp_up` | Mbit/s | 12719.8786 | +21,7 % ± 16,0 | -97,9 % ± 0,3 | -97,7 % ± 0,4 |
| `net_tcp_up_p4` | Mbit/s | 21605.4538 | +30,1 % ± 13,8 | -98,9 % ± 0,1 | -98,7 % ± 0,1 |
| `net_udp_100m` | Mbit/s | 99.9932 | +0,02 % ± 0,00 | -0,29 % ± 0,22 | -0,07 % ± 0,06 |
| `net_udp_1g` | Mbit/s | 493.2046 | +102,3 % ± 6,3 | -71,9 % ± 1,5 | -66,9 % ± 1,1 |
| `net_udp_1m` | Mbit/s | 1.0493 | +2,4 % ± 0,0 | -0,02 % ± 0,00 | -0,01 % ± 0,00 |

## rede_live (referência: `nativo_live`)

| Teste | Unidade | nativo_live | docker_live_bridge | docker_live_host |
|---|---|---:|---:|---:|
| `net_ping` | ms | 0.0295 | +41,4 % ± 2,3 | +2,0 % ± 1,4 |
| `net_tcp_down` | Mbit/s | 28945.723 | -9,6 % ± 0,8 | n. s. |
| `net_tcp_up` | Mbit/s | 28596.1739 | -8,4 % ± 1,2 | n. s. |
| `net_tcp_up_p4` | Mbit/s | 45359.1526 | -18,6 % ± 0,7 | -10,8 % ± 0,6 |
| `net_udp_100m` | Mbit/s | 100.0204 | -0,02 % ± 0,00 | n. s. |
| `net_udp_1g` | Mbit/s | 999.9778 | n. s. | n. s. |
| `net_udp_1m` | Mbit/s | 1.0747 | -2,4 % ± 0,0 | n. s. |

## cloud (referência: `vm_nativo`)

| Teste | Unidade | vm_nativo | vm_nativo2 | vm_docker | aci |
|---|---|---:|---:|---:|---:|
| `fio_randread_4k_qd1` | IOPS | 7190.3806 | n. s. | n. s. | -50,0 % ± 1,3 |
| `fio_randrw_4k_qd1` | IOPS | 3930.6657 | -47,1 % ± 32,1 | n. s. | -76,2 % ± 10,0 |
| `fio_randrw_4k_qd32` | IOPS | 6130.6573 | n. s. | n. s. | -82,2 % ± 0,1 |
| `fio_randwrite_4k_qd1` | IOPS | 2296.704 | n. s. | n. s. | -76,8 % ± 9,8 |
| `fio_seqread_1m_qd16` | MiB/s | 122.2545 | -0,06 % ± 0,03 | n. s. | +536,8 % ± 0,7 |
| `fio_seqwrite_1m_qd16` | MiB/s | 122.2546 | -0,09 % ± 0,07 | n. s. | -21,8 % ± 0,7 |
| `cpu_t1` | eventos/s | 422.034 | — | n. s. | +147,3 % ± 4,4 |
| `cpu_t2` | eventos/s | 734.71 | — | -9,3 % ± 0,1 | +40,6 % ± 1,6 |
| `mem_1k_seq_w` | MiB/s | 7187.768 | — | -8,0 % ± 0,1 | +10,1 % ± 2,1 |
| `mem_1m_seq_r` | MiB/s | 34304.205 | — | n. s. | +2,3 % ± 1,8 |
| `mem_1m_seq_w` | MiB/s | 19375.296 | — | -2,4 % ± 0,1 | -9,4 % ± 3,4 |
| `mem_256m_rnd_r` | MiB/s | 322.054 | — | n. s. | +55,6 % ± 3,2 |
| `net_ping` | ms | 2.625 | — | n. s. | n. s. |
| `net_tcp_down` | Mbit/s | 7275.1585 | — | n. s. | +61,4 % ± 12,4 |
| `net_tcp_up` | Mbit/s | 4556.063 | — | -61,4 % ± 2,6 | +115,2 % ± 26,1 |
| `net_tcp_up_p4` | Mbit/s | 4576.8699 | — | -34,4 % ± 6,0 | +154,3 % ± 13,0 |
| `net_udp_100m` | Mbit/s | 99.9841 | — | n. s. | n. s. |
| `net_udp_1g` | Mbit/s | 998.8592 | — | n. s. | n. s. |
| `net_udp_1m` | Mbit/s | 1.049 | — | n. s. | n. s. |
