# =============================================================================
# servidor_rede.ps1 — lado do Windows para os testes de rede (PowerShell como Administrador)
#   - abre a firewall do Windows para o iperf3 (TCP e UDP 5201) e para o ping
#   - mostra os IP do anfitrião
#   - arranca o servidor iperf3 (deixar esta janela aberta durante os testes)
# É o mesmo procedimento do 6_servidor_rede.ps1 do 1.º projeto.
#
# Uso:
#   powershell -ExecutionPolicy Bypass -File .\servidor_rede.ps1 -Iperf "C:\iperf3\iperf3.exe"
# No container, o anfitrião é  host.docker.internal  (ou um dos IP mostrados).
# Parar o servidor no fim: Ctrl+C
# =============================================================================
param([Parameter(Mandatory = $true)][string]$Iperf)

if (-not (Test-Path $Iperf)) {
  Write-Host "iperf3.exe não encontrado em $Iperf (descarregar o iperf3 para Windows e indicar o caminho em -Iperf)" -ForegroundColor Red
  exit 1
}

Write-Host "`n[1/3] Regras de firewall (VCD-iperf3, VCD-ping)" -ForegroundColor Cyan
if (-not (Get-NetFirewallRule -DisplayName "VCD-iperf3-TCP" -ErrorAction SilentlyContinue)) {
  New-NetFirewallRule -DisplayName "VCD-iperf3-TCP" -Direction Inbound -Protocol TCP -LocalPort 5201 -Action Allow -Profile Any | Out-Null
}
if (-not (Get-NetFirewallRule -DisplayName "VCD-iperf3-UDP" -ErrorAction SilentlyContinue)) {
  New-NetFirewallRule -DisplayName "VCD-iperf3-UDP" -Direction Inbound -Protocol UDP -LocalPort 5201 -Action Allow -Profile Any | Out-Null
}
if (-not (Get-NetFirewallRule -DisplayName "VCD-ping" -ErrorAction SilentlyContinue)) {
  New-NetFirewallRule -DisplayName "VCD-ping" -Direction Inbound -Protocol ICMPv4 -IcmpType 8 -Action Allow -Profile Any | Out-Null
}
Get-NetFirewallRule -DisplayName "VCD-*" | Select-Object DisplayName, Enabled | Format-Table -AutoSize

Write-Host "[2/3] IP do anfitrião:" -ForegroundColor Cyan
Get-NetIPAddress -AddressFamily IPv4 |
  Where-Object { $_.IPAddress -notmatch '^(127\.|169\.254\.)' } |
  Select-Object InterfaceAlias, IPAddress | Format-Table -AutoSize
Write-Host "  No container usar:  host.docker.internal"

Write-Host "`n[3/3] Servidor iperf3 a correr. NÃO feche esta janela até os testes acabarem. (Ctrl+C para parar)" -ForegroundColor Green
& $Iperf -s
