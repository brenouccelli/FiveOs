# FiveM OS - downloads adiantados do primeiro login (voce pediu a instalacao mais rapida).
# O setup.ps1 abre este script escondido logo no comeco do primeiro login, enquanto o Windows ainda prepara a area de
# trabalho (na VM essa parte leva mais de 1 minuto). Antes cada instalador so era baixado na hora de instalar; agora
# eles ja estao baixados quando chega a vez deles. Usa o curl.exe do Windows, 2 downloads de cada vez, na ordem em que
# vao ser usados: Spotify Lite, FiveM, Google Chrome, Steam, Discord e Rockstar Games Launcher.
# - cada arquivo baixa como <nome>.part e so ganha o nome certo quando chega inteiro (curl sem erro e mais de 100 KB);
# - ate 3 tentativas por arquivo, com 10 segundos entre elas; se nao der, cria <nome>.falhou e quem usa o arquivo
#   (setup.ps1, rockstar-fivem.ps1 e apps.ps1) baixa do jeito de antes;
# - sem internet: espera ate 90 segundos ela aparecer; se nao aparecer, desiste (cada passo ainda tenta do jeito de antes);
# - nao instala nada: a instalacao continua uma coisa de cada vez, na mesma ordem de antes.
# O que aconteceu vai para baixar-log.txt, que o apps.ps1 copia para o FiveMExtras-log.txt.
param([string]$Pasta = (Join-Path $env:TEMP 'FiveMApps'))
$ErrorActionPreference = 'SilentlyContinue'
New-Item -ItemType Directory -Force -Path $Pasta | Out-Null
$log = Join-Path $Pasta 'baixar-log.txt'
function Log($t) { Add-Content -LiteralPath $log -Value "$(Get-Date -Format 'HH:mm:ss')  $t" }

# na ordem em que vao ser usados. Pular: se esse arquivo ja existe, nao precisa baixar (o PC reiniciou no meio, por exemplo)
$lista = @(
    @{ Nome = 'Spotify-Lite.exe'; Url = 'https://github.com/TeamAntiLag/SpotifyLite/releases/download/v1.0.0/Spotify-Lite.exe'; Pular = 'C:\Windows\Setup\Scripts\Apps\Spotify-Lite.exe' },
    @{ Nome = 'FiveM.exe'; Url = 'https://runtime.fivem.net/client/FiveM.exe'; Pular = "$env:LOCALAPPDATA\FiveM\FiveM.exe" },
    @{ Nome = 'chrome.msi'; Url = 'https://dl.google.com/dl/chrome/install/googlechromestandaloneenterprise64.msi' },
    @{ Nome = 'SteamSetup.exe'; Url = 'https://cdn.cloudflare.steamstatic.com/client/installer/SteamSetup.exe' },
    @{ Nome = 'DiscordSetup.exe'; Url = 'https://discord.com/api/downloads/distributions/app/installers/latest?channel=stable&platform=win&arch=x64' },
    @{ Nome = 'Rockstar-Games-Launcher.exe'; Url = 'https://gamedownloads.rockstargames.com/public/installer/Rockstar-Games-Launcher.exe' }
)

$fila = @()
foreach ($i in $lista) {
    $f = Join-Path $Pasta $i.Nome
    Remove-Item -LiteralPath "$f.falhou", "$f.part", "$f.erro" -Force
    if ($i.Pular -and (Test-Path -LiteralPath $i.Pular)) { continue }
    if ((Test-Path -LiteralPath $f) -and (Get-Item -LiteralPath $f).Length -gt 100KB) { Log "$($i.Nome): ja estava baixado"; continue }
    $fila += [pscustomobject]@{ Nome = $i.Nome; Url = $i.Url; Arq = $f; Tentativa = 0; Proc = $null; Quando = [DateTime]::MinValue; Inicio = [DateTime]::MinValue; Fim = $false }
}

# desiste de um arquivo: quem usa ele ve o .falhou e baixa do jeito de antes
function Desistir($it, [string]$motivo) {
    Remove-Item -LiteralPath "$($it.Arq).part", "$($it.Arq).erro" -Force
    Set-Content -LiteralPath "$($it.Arq).falhou" -Value $motivo
    $it.Fim = $true
    Log "$($it.Nome): NAO baixou ($motivo); o passo dele baixa do jeito de antes"
}

if (-not $fila.Count) { Log 'nada para baixar'; exit }
$curl = "$env:SystemRoot\System32\curl.exe"
if (-not (Test-Path -LiteralPath $curl)) { foreach ($it in $fila) { Desistir $it 'o Windows nao tem o curl.exe' }; exit }

# internet: espera o nome github.com responder (no maximo 90 segundos). Sem ping: tem rede que bloqueia ping.
$relogio = [Diagnostics.Stopwatch]::StartNew()
$net = $false
while (-not $net -and $relogio.Elapsed.TotalSeconds -lt 90) {
    try { [void][Net.Dns]::GetHostAddresses('github.com'); $net = $true } catch { Start-Sleep 2 }
}
if (-not $net) { foreach ($it in $fila) { Desistir $it 'sem internet' }; exit }
if ($relogio.Elapsed.TotalSeconds -ge 3) { Log "internet: apareceu depois de $([int]$relogio.Elapsed.TotalSeconds) s" }

# o mesmo "nome de navegador" do download do PowerShell, que esses sites ja aceitavam antes
$ua = "Mozilla/5.0 (Windows NT; Windows NT 10.0; $([Globalization.CultureInfo]::CurrentCulture.Name)) WindowsPowerShell/$($PSVersionTable.PSVersion)"
$max = 2                                    # downloads ao mesmo tempo
$limite = (Get-Date).AddMinutes(30)         # no maximo 30 minutos para tudo
while ($true) {
    $agora = Get-Date
    $ativos = 0
    foreach ($it in $fila) {
        if ($it.Fim -or -not $it.Proc) { continue }
        if (-not $it.Proc.HasExited) { $ativos++; continue }
        # um download terminou: confere e poe o nome certo
        $cod = $it.Proc.ExitCode
        $it.Proc = $null
        $part = "$($it.Arq).part"
        $tam = [double](Get-Item -LiteralPath $part).Length
        if ($cod -eq 0 -and $tam -gt 100KB) {
            Move-Item -LiteralPath $part -Destination $it.Arq -Force
            if (Test-Path -LiteralPath $it.Arq) {
                $it.Fim = $true
                Log "$($it.Nome): ok ($([Math]::Round($tam / 1MB, 1)) MB em $([int]($agora - $it.Inicio).TotalSeconds) s)"
                continue
            }
        }
        $erro = ((Get-Content -LiteralPath "$($it.Arq).erro") -join ' ').Trim()
        Log "$($it.Nome): tentativa $($it.Tentativa) falhou (curl $cod; $([Math]::Round($tam / 1KB)) KB; $erro)"
        Remove-Item -LiteralPath $part, "$($it.Arq).erro" -Force
        if ($it.Tentativa -ge 3) { Desistir $it '3 tentativas'; continue }
        $it.Quando = $agora.AddSeconds(10)
    }
    # comeca os proximos da fila
    foreach ($it in $fila) {
        if ($it.Fim -or $it.Proc -or $ativos -ge $max -or $agora -lt $it.Quando) { continue }
        $it.Tentativa++
        $it.Inicio = $agora
        $linha = "-L -f -s -S --ssl-no-revoke --connect-timeout 20 --speed-limit 51200 --speed-time 60 --max-time 1800 -A `"$ua`" --stderr `"$($it.Arq).erro`" -o `"$($it.Arq).part`" `"$($it.Url)`""
        $p = $null
        try { $p = Start-Process -FilePath $curl -ArgumentList $linha -WindowStyle Hidden -PassThru -ErrorAction Stop } catch { }
        if ($p) {
            $null = $p.Handle   # sem isso o PowerShell 5.1 as vezes perde o codigo de saida
            $it.Proc = $p
            $ativos++
        } else {
            Log "$($it.Nome): o curl.exe nao abriu (tentativa $($it.Tentativa))"
            if ($it.Tentativa -ge 3) { Desistir $it 'o curl.exe nao abriu' } else { $it.Quando = $agora.AddSeconds(10) }
        }
    }
    if (-not @($fila | Where-Object { -not $_.Fim }).Count) { break }
    if ($agora -gt $limite) {
        foreach ($it in $fila) {
            if ($it.Fim) { continue }
            if ($it.Proc) { Stop-Process -Id $it.Proc.Id -Force; $it.Proc.WaitForExit(5000) | Out-Null }
            Desistir $it 'passou de 30 minutos'
        }
        break
    }
    Start-Sleep -Milliseconds 300
}
Log "fim ($([int]$relogio.Elapsed.TotalSeconds) s)"
