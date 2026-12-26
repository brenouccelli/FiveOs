# FiveM OS - tarefas automaticas do primeiro login (o extras.cmd chama, na parte 8b). Antes eram 6 PowerShell separados,
# um depois do outro, e cada um leva uns 3 segundos so para abrir na VM; agora e um so (voce pediu a instalacao mais
# rapida). Faz o mesmo de antes:
# - a tarefa "FiveM OS Limpeza" (o extras.cmd cria) passa a rodar tambem na bateria;
# - cria as tarefas "FiveM OS Inicializacao" (a cada login), "FiveM OS Rede" e "FiveM OS USB" (a cada boot), todas como
#   SYSTEM e escondidas; se o PowerShell nao conseguir criar, cria pelo schtasks, como antes;
# - ja roda agora o USB (como SYSTEM, pela tarefa; o extras.cmd espera o resultado), o inicializacao.ps1 e o rede.ps1.
# - se o Chrome nao instalou (faltou internet), cria a tarefa "FiveM OS Chrome", que tenta de novo sozinha (chrome.ps1).
# Os scripts ja foram copiados para C:\Windows\FiveMApps pelo extras.cmd. O que sai daqui vai para o FiveMExtras-log.txt.
$ErrorActionPreference = 'SilentlyContinue'
$fmApps = "$env:SystemRoot\FiveMApps"

# Limpeza: tambem na bateria (o schtasks cria a tarefa so para a tomada)
try { Set-ScheduledTask -TaskName 'FiveM OS Limpeza' -Settings (New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -ExecutionTimeLimit (New-TimeSpan -Minutes 30)) -ErrorAction Stop | Out-Null } catch { }

# uma tarefa como SYSTEM, escondida, que roda um script de C:\Windows\FiveMApps a cada login ou a cada boot
function Criar-Tarefa([string]$nome, [string]$script, [bool]$login, [string]$texto) {
    $arg = "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File $fmApps\$script"
    try {
        $gat = if ($login) { New-ScheduledTaskTrigger -AtLogOn } else { New-ScheduledTaskTrigger -AtStartup }
        Register-ScheduledTask -TaskName $nome -Action (New-ScheduledTaskAction -Execute 'powershell.exe' -Argument $arg) -Trigger $gat -Principal (New-ScheduledTaskPrincipal -UserId 'SYSTEM' -LogonType ServiceAccount -RunLevel Highest) -Settings (New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -ExecutionTimeLimit (New-TimeSpan -Minutes 5)) -Force -ErrorAction Stop | Out-Null
    } catch { }
    $null = schtasks.exe /query /tn $nome 2>$null
    if ($LASTEXITCODE -ne 0) {
        $sc = if ($login) { 'onlogon' } else { 'onstart' }
        $null = schtasks.exe /create /tn $nome /sc $sc /ru SYSTEM /rl highest /tr "powershell.exe $arg" /f 2>$null
        $null = schtasks.exe /query /tn $nome 2>$null
    }
    if ($LASTEXITCODE -eq 0) { "${texto}: tarefa `"$nome`" criada" } else { "AVISO: a tarefa `"$nome`" nao foi criada" }
}

Criar-Tarefa 'FiveM OS Inicializacao' 'inicializacao.ps1' $true 'Inicializacao'
Criar-Tarefa 'FiveM OS Rede' 'rede.ps1' $false 'Rede'
Criar-Tarefa 'FiveM OS USB' 'usb.ps1' $false 'USB'

# Chrome (voce pediu): se ele nao instalou agora (faltou internet), a tarefa "FiveM OS Chrome" tenta de novo sozinha a
# cada boot e a cada login (como SYSTEM, escondida), ate instalar; depois ela se apaga. Com o Chrome instalado, nada
# disso e criado. Sem limite curto: ela fica esperando a internet voltar (ate 3 dias; depois recomeca no proximo boot).
if ((Test-Path "$env:ProgramFiles\Google\Chrome\Application\chrome.exe") -or (Test-Path "${env:ProgramFiles(x86)}\Google\Chrome\Application\chrome.exe")) {
    'Chrome: instalado'
} else {
    $nome = 'FiveM OS Chrome'
    Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'chrome.ps1') -Destination "$fmApps\chrome.ps1" -Force
    $arg = "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File $fmApps\chrome.ps1"
    try {
        $gat = @((New-ScheduledTaskTrigger -AtStartup), (New-ScheduledTaskTrigger -AtLogOn))
        $cfg = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -MultipleInstances IgnoreNew -ExecutionTimeLimit (New-TimeSpan -Days 3)
        Register-ScheduledTask -TaskName $nome -Action (New-ScheduledTaskAction -Execute 'powershell.exe' -Argument $arg) -Trigger $gat -Principal (New-ScheduledTaskPrincipal -UserId 'SYSTEM' -LogonType ServiceAccount -RunLevel Highest) -Settings $cfg -Force -ErrorAction Stop | Out-Null
    } catch { }
    $null = schtasks.exe /query /tn $nome 2>$null
    if ($LASTEXITCODE -ne 0) {
        # pelo schtasks so da um gatilho: a cada login
        $null = schtasks.exe /create /tn $nome /sc onlogon /ru SYSTEM /rl highest /tr "powershell.exe $arg" /f 2>$null
        $null = schtasks.exe /query /tn $nome 2>$null
    }
    if ((Test-Path "$fmApps\chrome.ps1") -and $LASTEXITCODE -eq 0) { "Chrome: nao instalou agora (faltou internet?). Tarefa `"$nome`" criada: ele tenta de novo sozinho a cada boot e login, ate instalar (log: $fmApps\chrome-log.txt)" }
    else { "AVISO: o Chrome nao instalou e a tarefa `"$nome`" nao foi criada" }
}

# USB: ja roda agora, como SYSTEM (as chaves dos aparelhos sao do sistema); roda junto com o resto daqui
Remove-Item -LiteralPath "$fmApps\usb-resumo.txt" -Force
$null = schtasks.exe /run /tn 'FiveM OS USB' 2>$null

# Steam, Discord, Spotify e Rockstar: ja deixa marcado agora, antes do primeiro login de verdade
try { & "$fmApps\inicializacao.ps1" *> $null } catch { }
# Rede: ja desliga agora; o resultado vai para o log
try { & "$fmApps\rede.ps1" -Resumo } catch { "AVISO: o rede.ps1 parou: $($_.Exception.Message)" }
