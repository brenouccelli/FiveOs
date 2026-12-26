# FIVEM OS - rede (voce pediu; igual a LEET): Nagle desligado e economia de energia da placa de rede de cabo desligada
# - Nagle e ACK atrasado desligados em todas as interfaces de rede (TcpAckFrequency=1, TcpDelAckTicks=0, TCPNoDelay=1):
#   a resposta de cada pacote TCP sai na hora, sem esperar juntar. O FiveM e o GTA mandam o jogo por UDP, onde isso nao
#   existe; ajuda um pouco em jogos e programas que usam TCP.
# - Placa de rede de cabo (Ethernet): EEE, Green Ethernet, Power Saving Mode, Gigabit Lite e as outras opcoes de economia
#   de energia do driver em "Desligado" (so as que o driver tem), e "Permitir que o computador desligue este dispositivo
#   para economizar energia" desmarcado (PnPCapabilities=24; desmarca junto o "ligar o PC pela rede").
#   Wake on LAN, Flow Control, Jumbo Packet e o resto ficam como o driver deixou. Wi-Fi nao e mexido (bateria).
# Roda em todo boot, como SYSTEM (tarefa "FiveM OS Rede"), e uma vez no primeiro login: placa nova, ou driver novo ou
# reinstalado (o da Realtek, por exemplo), volta tudo ao padrao, e aqui desliga de novo. O que muda na placa vale a
# partir do boot seguinte.
# Log: C:\Windows\FiveMApps\rede-log.txt (so escreve quando muda alguma coisa)
param([switch]$Resumo)   # -Resumo: no primeiro login, escreve o resultado para o FiveMExtras-log.txt
$ErrorActionPreference = 'SilentlyContinue'
$log = "$env:SystemRoot\FiveMApps\rede-log.txt"
function Log($t) { Add-Content -LiteralPath $log -Value "$(Get-Date -Format 'dd/MM/yyyy HH:mm:ss')  $t" }
if ((Test-Path -LiteralPath $log) -and (Get-Item -LiteralPath $log).Length -gt 100KB) { Remove-Item -LiteralPath $log -Force }
$hklm = [Microsoft.Win32.Registry]::LocalMachine
$DW = [Microsoft.Win32.RegistryValueKind]::DWord
$SZ = [Microsoft.Win32.RegistryValueKind]::String
$avisos = 0

# grava o numero so se ainda nao estiver igual; devolve $true quando mudou
function Set-Numero($k, $nome, $valor) {
    $atual = $k.GetValue($nome, $null)
    if ($null -ne $atual -and $k.GetValueKind($nome) -eq $DW -and [int]$atual -eq $valor) { return $false }
    $k.SetValue($nome, $valor, $DW)
    return $true
}

# 1) Nagle e ACK atrasado: todas as interfaces (uma placa que aparecer depois entra no proximo boot)
$nInterfaces = 0
$ifs = 'SYSTEM\CurrentControlSet\Services\Tcpip\Parameters\Interfaces'
$raiz = $hklm.OpenSubKey($ifs)
if ($raiz) {
    foreach ($id in $raiz.GetSubKeyNames()) {
        try {
            $k = $hklm.OpenSubKey("$ifs\$id", $true)
            if (-not $k) { continue }
            try {
                $mudou = @()
                foreach ($par in @(@('TcpAckFrequency', 1), @('TcpDelAckTicks', 0), @('TCPNoDelay', 1))) {
                    if (Set-Numero $k $par[0] $par[1]) { $mudou += $par[0] }
                }
                $nInterfaces++
                if ($mudou.Count) { Log "Nagle desligado na interface $id ($($mudou -join ', '))" }
            } finally { $k.Close() }
        } catch { $avisos++; Log "AVISO: nao deu para desligar o Nagle na interface ${id}: $($_.Exception.Message)" }
    }
    $raiz.Close()
}

# 2) Economia de energia da placa de cabo (a lista da LEET, so a parte de energia)
$placas = @()
$rede = 'SYSTEM\CurrentControlSet\Control\Class\{4d36e972-e325-11ce-bfc1-08002be10318}'
$economia = @('*EEE', 'AdvancedEEE', 'EEELinkAdvertisement', 'EeePhyEnable', 'EnableGreenEthernet', 'GigaLite', 'PowerSavingMode',
              'EnablePowerManagement', 'AutoPowerSaveModeEnabled', 'SavePowerNowEnabled', 'EnableSavePowerNow', 'PowerDownPll',
              'ReduceSpeedOnPowerDown', 'AutoDisableGigabit', 'ULPMode', 'EnableDynamicPowerGating', 'EnableConnectedPowerGating',
              'EnableModernStandby', '*SelectiveSuspend', '*DeviceSleepOnDisconnect')
$raiz = $hklm.OpenSubKey($rede)
if ($raiz) {
    foreach ($n in @($raiz.GetSubKeyNames() | Where-Object { $_ -match '^\d{4}$' })) {
        try {
            $k = $hklm.OpenSubKey("$rede\$n", $true)
            if (-not $k) { continue }
            try {
                if ($null -eq $k.GetValue('*SpeedDuplex', $null)) { continue }   # so placa de cabo (Ethernet)
                $nome = [string]$k.GetValue('DriverDesc', "placa $n")
                $mudou = @()
                foreach ($v in $economia) {
                    $atual = $k.GetValue($v, $null)
                    if ($null -eq $atual -or [string]$atual -eq '0') { continue }
                    if ($k.GetValueKind($v) -eq $DW) { $k.SetValue($v, 0, $DW) } else { $k.SetValue($v, '0', $SZ) }
                    $mudou += $v
                }
                if (Set-Numero $k 'PnPCapabilities' 24) { $mudou += 'PnPCapabilities' }
                if ($null -ne $k.GetValue('DefaultPnPCapabilities', $null) -and (Set-Numero $k 'DefaultPnPCapabilities' 24)) { $mudou += 'DefaultPnPCapabilities' }
                $placas += $nome
                if ($mudou.Count) { Log "Economia de energia desligada (vale no proximo boot): $nome ($($mudou -join ', '))" }
            } finally { $k.Close() }
        } catch { $avisos++; Log "AVISO: nao deu para mexer na placa de rede ${n}: $($_.Exception.Message)" }
    }
    $raiz.Close()
}

if ($Resumo) {
    if ($nInterfaces) { "Nagle: desligado ($nInterfaces interfaces de rede)" } else { 'AVISO: nenhuma interface de rede achada para o Nagle (o proximo boot tenta de novo)' }
    if ($placas.Count) { 'Placa de rede: economia de energia desligada (' + ($placas -join ', ') + ')' } else { 'Placa de rede: nenhuma placa de cabo achada (o Wi-Fi fica como esta)' }
    if ($avisos) { "AVISO: $avisos itens de rede nao foram gravados (ver $log)" }
}
