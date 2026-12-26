# FiveM OS - o Chrome tenta de novo (voce pediu). Se faltou internet no primeiro boot e o Google Chrome nao instalou,
# o tarefas.ps1 cria a tarefa "FiveM OS Chrome" (como SYSTEM, escondida), que roda este script a cada boot e a cada
# login. Ele espera a internet voltar, baixa o Chrome do site do Google e instala sem janela. Depois desliga o Google
# Updater e o Platform Experience Helper (o mesmo que a tarefa "FiveM OS Limpeza" faz em todo boot, porque o
# instalador do Chrome liga os dois) e apaga a tarefa e a si mesmo. Com o Chrome instalado, nao roda mais nada.
# O Chrome ja e o navegador padrao desde o primeiro boot (o extras.cmd marca ele mesmo antes de ele existir): os links
# passam a abrir nele assim que ele instala.
# Log: C:\Windows\FiveMApps\chrome-log.txt
$ErrorActionPreference = 'SilentlyContinue'
$ProgressPreference = 'SilentlyContinue'
$fmApps = "$env:SystemRoot\FiveMApps"
$tarefa = 'FiveM OS Chrome'
$log = Join-Path $fmApps 'chrome-log.txt'
$pasta = Join-Path $fmApps 'ChromeTemp'   # fora da Temp do Windows, que a tarefa "FiveM OS Limpeza" apaga no boot
$msi = Join-Path $pasta 'chrome.msi'
$url = 'https://dl.google.com/dl/chrome/install/googlechromestandaloneenterprise64.msi'

function Log([string]$t) { try { Add-Content -LiteralPath $log -Value "$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss') $t" -Encoding ASCII } catch { } }
function TemChrome { (Test-Path "$env:ProgramFiles\Google\Chrome\Application\chrome.exe") -or (Test-Path "${env:ProgramFiles(x86)}\Google\Chrome\Application\chrome.exe") }
function Fim([string]$t) {
    Log $t
    $lp = Join-Path $fmApps 'limpeza.cmd'
    if (Test-Path -LiteralPath $lp) {
        & cmd.exe /c $lp google | Out-Null
        Log 'Google Updater e Platform Experience Helper: desligados de novo'
    }
    Remove-Item -LiteralPath $pasta -Recurse -Force
    Unregister-ScheduledTask -TaskName $tarefa -Confirm:$false
    $null = schtasks.exe /query /tn $tarefa 2>$null
    if ($LASTEXITCODE -eq 0) { $null = schtasks.exe /delete /tn $tarefa /f 2>$null }
    Log "tarefa `"$tarefa`" apagada (nao precisa mais)"
    Remove-Item -LiteralPath $PSCommandPath -Force
    exit
}

if (TemChrome) { Fim 'o Chrome ja estava instalado' }
Log 'comecou: o Chrome nao esta instalado'
New-Item -ItemType Directory -Force -Path $pasta | Out-Null
$curl = Join-Path $env:SystemRoot 'System32\curl.exe'
$esperando = $false
$falhas = 0
while ($true) {
    if (TemChrome) { Fim 'o Chrome apareceu (instalado por fora)' }
    # internet: o endereco do download responde?
    $net = $false
    try { $net = @([Net.Dns]::GetHostAddresses('dl.google.com')).Count -gt 0 } catch { }
    if (-not $net) {
        if (-not $esperando) { Log 'sem internet: esperando ela voltar (confere a cada 20 segundos)'; $esperando = $true }
        Start-Sleep 20
        continue
    }
    if ($esperando) { Log 'a internet voltou'; $esperando = $false }
    Remove-Item -LiteralPath $msi, "$msi.part" -Force
    $relogio = [Diagnostics.Stopwatch]::StartNew()
    $cod = -1
    if (Test-Path -LiteralPath $curl) {
        # o mesmo jeito do download adiantado (baixar.ps1): se ficar abaixo de 50 KB/s por 60 s, desiste e tenta de novo
        $p = Start-Process $curl -WindowStyle Hidden -PassThru -Wait -ArgumentList "-L -f -s -S --ssl-no-revoke --connect-timeout 20 --speed-limit 51200 --speed-time 60 --max-time 1800 -o `"$msi.part`" `"$url`""
        if ($p) { $cod = $p.ExitCode }
    } else {
        try { Invoke-WebRequest -Uri $url -OutFile "$msi.part" -UseBasicParsing -TimeoutSec 1800 -ErrorAction Stop; $cod = 0 } catch { }
    }
    $tam = [double](Get-Item -LiteralPath "$msi.part").Length
    if ($cod -eq 0 -and $tam -gt 1MB) {
        Move-Item -LiteralPath "$msi.part" -Destination $msi -Force
        Log ('baixado ({0:N0} MB em {1} s)' -f ($tam / 1MB), [int]$relogio.Elapsed.TotalSeconds)
        $i = Start-Process msiexec.exe -ArgumentList "/i `"$msi`" /qn /norestart" -Wait -PassThru
        $ic = if ($i) { $i.ExitCode } else { '?' }
        if (TemChrome) { Fim "instalado (codigo do instalador: $ic)" }
        Log "AVISO: o instalador terminou (codigo $ic) e o Chrome nao apareceu; tenta de novo"
    } else {
        Log ('AVISO: o download falhou (codigo do curl: {0}; {1:N0} KB); tenta de novo' -f $cod, ($tam / 1KB))
    }
    $falhas++
    Start-Sleep ([Math]::Min(300, 30 * $falhas))   # 30 s, 60 s, 90 s... no maximo 5 minutos entre as tentativas
}
