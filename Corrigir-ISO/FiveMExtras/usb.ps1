# FIVEM OS - USB sem economia de energia (voce pediu; igual a LEET)
# O que a ISO ja fazia: "Allow the computer to turn off this device to save power" desmarcado em todo aparelho USB a
# cada login (ajustes-fps.ps1) e a suspensao seletiva do USB desligada no plano de energia (entrada.ps1).
# O que este script faz (a parte da LEET que faltava), so nos aparelhos USB (teclado, mouse, hubs, headset...) e nos
# controladores USB:
# - os valores de economia de energia de cada um no registro (EnhancedPowerManagementEnabled, AllowIdleIrpInD3,
#   SelectiveSuspendEnabled, IdleInWorkingState, D3ColdSupported e parecidos) em 0, so onde o driver criou eles;
# - o "Allow the computer to turn off this device to save power" dos controladores USB desmarcado.
# Fica de fora o "acordar o PC pelo teclado ou mouse" (WaitWakeEnabled e WakeEnabled da LEET): nao e economia de
# energia, e sem ele o teclado e o mouse param de acordar o PC da suspensao.
# Roda em todo boot, como SYSTEM (tarefa "FiveM OS USB"): aparelho USB novo, ou o mesmo numa porta diferente, vem com a
# economia ligada. O que muda no registro vale a partir do boot seguinte.
# Log: C:\Windows\FiveMApps\usb-log.txt (so quando muda alguma coisa). Resultado do ultimo boot: usb-resumo.txt
$ErrorActionPreference = 'SilentlyContinue'
$pasta = "$env:SystemRoot\FiveMApps"
$log = "$pasta\usb-log.txt"
function Log($t) { Add-Content -LiteralPath $log -Value "$(Get-Date -Format 'dd/MM/yyyy HH:mm:ss')  $t" }
if ((Test-Path -LiteralPath $log) -and (Get-Item -LiteralPath $log).Length -gt 100KB) { Remove-Item -LiteralPath $log -Force }
$hklm = [Microsoft.Win32.Registry]::LocalMachine
$nomes = @('EnhancedPowerManagementEnabled', 'AllowIdleIrpInD3', 'EnableSelectiveSuspend', 'DeviceSelectiveSuspended',
           'SelectiveSuspendEnabled', 'SelectiveSuspendOn', 'D3ColdSupported', 'WdfDirectedPowerTransitionEnable',
           'EnableIdlePowerManagement', 'IdleInWorkingState')
$usbGuid = '{36fc9e60-c465-11cf-8056-444553540000}'   # classe "Universal Serial Bus controllers"
$classes = 'SYSTEM\CurrentControlSet\Control\Class'
$avisos = 0; $mudados = 0; $aparelhos = 0; $desmarcados = 0
$controladores = @()

# o valor existe e nao esta em 0 (DWORD, QWORD, binario ou texto)
function Test-Ligado($k, $nome) {
    $v = $k.GetValue($nome, $null)
    if ($null -eq $v) { return $false }
    switch ([string]$k.GetValueKind($nome)) {
        'DWord'  { return ([long]$v -ne 0) }
        'QWord'  { return ([long]$v -ne 0) }
        'Binary' { return [bool](@($v | Where-Object { $_ -ne 0 }).Count) }
        'String' { return ($v -ne '0') }
    }
    return $false
}

# poe 0 sem trocar o tipo do valor
function Set-Zero($k, $nome) {
    $v = $k.GetValue($nome, $null)
    switch ([string]$k.GetValueKind($nome)) {
        'DWord'  { $k.SetValue($nome, 0, [Microsoft.Win32.RegistryValueKind]::DWord) }
        'QWord'  { $k.SetValue($nome, [long]0, [Microsoft.Win32.RegistryValueKind]::QWord) }
        'Binary' { $k.SetValue($nome, (New-Object byte[] $v.Length), [Microsoft.Win32.RegistryValueKind]::Binary) }
        'String' { $k.SetValue($nome, '0', [Microsoft.Win32.RegistryValueKind]::String) }
    }
}

# zera os valores da lista nesta chave e nas de baixo (WDF, StorPort...), ate $nivel chaves para baixo
function Clear-Economia($caminho, $lista, $nivel) {
    $k = $null
    try {
        $k = $hklm.OpenSubKey($caminho)
        if (-not $k) { return }
        $falta = @($lista | Where-Object { Test-Ligado $k $_ })
        if ($falta.Count) {
            $w = $hklm.OpenSubKey($caminho, $true)
            try { foreach ($n in $falta) { Set-Zero $w $n } } finally { $w.Close() }
            $script:mudados += $falta.Count
            Log "Economia de energia desligada (vale no proximo boot): $caminho ($($falta -join ', '))"
        }
        if ($nivel -gt 0) { foreach ($s in $k.GetSubKeyNames()) { Clear-Economia "$caminho\$s" $lista ($nivel - 1) } }
    } catch { $script:avisos++; Log "AVISO: nao deu para mexer em ${caminho}: $($_.Exception.Message)" }
    finally { if ($k) { $k.Close() } }
}

# cada aparelho (Enum\<barramento>\<id>\<instancia>): Device Parameters e a chave do driver dele
# (WdkSelectiveSuspendEnable, que a LEET zera na chave da classe). So os controladores, no caso do PCI.
foreach ($bus in 'USB', 'PCI') {
    $enum = "SYSTEM\CurrentControlSet\Enum\$bus"
    $raiz = $hklm.OpenSubKey($enum)
    if (-not $raiz) { continue }
    foreach ($id in $raiz.GetSubKeyNames()) {
        $instancias = @()
        try { $kid = $hklm.OpenSubKey("$enum\$id"); if ($kid) { $instancias = $kid.GetSubKeyNames(); $kid.Close() } } catch { }
        foreach ($inst in $instancias) {
            $classe = ''; $drv = ''
            try {
                $ki = $hklm.OpenSubKey("$enum\$id\$inst")
                if (-not $ki) { continue }
                $classe = [string]$ki.GetValue('ClassGUID', ''); $drv = [string]$ki.GetValue('Driver', ''); $ki.Close()
            } catch { continue }
            if ($bus -eq 'PCI') {
                if ($classe -ne $usbGuid) { continue }   # placa de video, rede, disco...: fica como esta
                $controladores += "PCI\$id\$inst"
            } else { $aparelhos++ }
            Clear-Economia "$enum\$id\$inst\Device Parameters" $nomes 3
            if ($drv) { Clear-Economia "$classes\$drv" @('WdkSelectiveSuspendEnable') 0 }
        }
    }
    $raiz.Close()
}

# "Allow the computer to turn off this device to save power" dos controladores USB (os aparelhos USB a ISO ja faz)
if ($controladores.Count) {
    foreach ($p in @(Get-CimInstance -Namespace root\wmi -ClassName MSPower_DeviceEnable -ErrorAction SilentlyContinue)) {
        if (-not $p.Enable) { continue }
        $nome = [string]$p.InstanceName
        foreach ($c in $controladores) {
            if (-not $nome.StartsWith($c + '_', [StringComparison]::OrdinalIgnoreCase)) { continue }
            Set-CimInstance -InputObject $p -Property @{ Enable = $false } -ErrorAction SilentlyContinue
            if ($?) { $desmarcados++; Log "Allow the computer to turn off this device desmarcado: $c" }
            else { $avisos++; Log "AVISO: nao deu para desmarcar o Allow the computer to turn off this device em $c" }
        }
    }
}

$linhas = @("USB sem economia de energia: $aparelhos aparelhos USB e $($controladores.Count) controladores USB conferidos, $mudados valores desligados agora (vale no proximo boot)")
if ($desmarcados) { $linhas += "USB: Allow the computer to turn off this device desmarcado em $desmarcados controladores USB" }
if ($avisos) { $linhas += "AVISO: $avisos itens de USB nao foram gravados (ver $log)" }
Set-Content -LiteralPath "$pasta\usb-resumo.txt" -Value $linhas
