# FiveM OS - baixa e instala Google Chrome, Steam, Discord e Rockstar Games Launcher (precisa de internet).
# Nada fica abrindo com o Windows. Discord e Rockstar tem limite de tempo: se o instalador travar, ele e
# fechado e o resto continua (o log mostra o que aconteceu). O andamento vai para a barra do setup.ps1 (38 a 84%).
$ErrorActionPreference = 'Continue'
$ProgressPreference = 'SilentlyContinue'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
$tmp = Join-Path $env:TEMP 'FiveMApps'
New-Item -ItemType Directory -Force -Path $tmp | Out-Null

# andamento para a barra de 0 a 100% do setup.ps1
function Progresso([int]$n, [string]$t) { try { [IO.File]::WriteAllText("$env:SystemRoot\FiveMOS-progresso.txt", "$n $t") } catch { } }

# Download adiantado: o setup.ps1 abre o baixar.ps1 logo no comeco do primeiro login, e ele baixa todos os instaladores
# antes, nesta mesma pasta. Espera o arquivo chegar (enquanto o baixar.ps1 ainda roda) e devolve o caminho, ou
# nada. A barra mostra quantos MB ja vieram.
function Adiantado($arq, $n, $txt) {
    $f = Join-Path $tmp $arq
    while (-not (Test-Path $f) -and -not (Test-Path "$f.falhou")) {
        # o baixar.ps1 ainda esta rodando? (o setup.ps1 anotou o numero do processo dele)
        $vivo = $false
        try {
            $bp = [Diagnostics.Process]::GetProcessById([int][IO.File]::ReadAllText((Join-Path $tmp 'baixando.pid')))
            $vivo = -not $bp.HasExited -and $bp.ProcessName -eq 'powershell'
        } catch { }
        if (-not $vivo) { break }
        $mb = [Math]::Floor([double](Get-Item "$f.part" -ErrorAction SilentlyContinue).Length / 1MB)
        Progresso $n "$txt $mb MB"
        Start-Sleep -Milliseconds 500
    }
    if ((Test-Path $f) -and (Get-Item $f).Length -gt 100KB) { return $f }
    return $null
}

# Devolve so o caminho do arquivo baixado (ou nada). Os avisos de tentativa vao direto para o log: antes eles
# saiam junto com o caminho, e uma tentativa que falhava estragava o caminho das seguintes.
# Primeiro usa o download adiantado. So se ele falhou e que espera a internet (uma vez so) e baixa aqui, como antes.
$net = $null
function Baixar($url, $arq, $n, $txt) {
    $f = Adiantado $arq $n $txt
    if ($f) { [Console]::Out.WriteLine('  (veio no download adiantado)'); return $f }
    if ($null -eq $script:net) {
        Progresso $n 'Esperando a internet...'
        $script:net = $false
        for ($i = 0; $i -lt 24 -and -not $script:net; $i++) { $script:net = Test-Connection 1.1.1.1 -Count 1 -Quiet; if (-not $script:net) { Start-Sleep 5 } }
        if (-not $script:net) { [Console]::Out.WriteLine('  Sem internet: o que nao veio no download adiantado fica de fora.') }
        Progresso $n $txt
    }
    if (-not $script:net) { return $null }
    $dest = Join-Path $tmp $arq
    for ($i = 1; $i -le 3; $i++) {
        try {
            Invoke-WebRequest -Uri $url -OutFile $dest -UseBasicParsing -TimeoutSec 600 -ErrorAction Stop
            if ((Test-Path $dest) -and (Get-Item $dest).Length -gt 100KB) { return $dest }
        } catch { [Console]::Out.WriteLine("  tentativa $i falhou: $($_.Exception.Message)") }
        Start-Sleep 10
    }
    return $null
}

# Espera so o instalador (nao o programa que ele abrir no final), com limite de tempo
function Instalar($exe, $argumentos, $minutos) {
    $p = Start-Process $exe -ArgumentList $argumentos -PassThru
    $null = $p.Handle
    if ($p.WaitForExit($minutos * 60000)) { return "terminou (codigo $($p.ExitCode))" }
    Stop-Process -Id $p.Id -Force -ErrorAction SilentlyContinue
    return "passou de $minutos minutos e foi fechado"
}

# Janelas: minimiza as janelas visiveis de uma lista de processos (usado no Discord)
try {
Add-Type -ErrorAction Stop -TypeDefinition @'
using System;
using System.Collections.Generic;
using System.Runtime.InteropServices;

public static class JanelasApps {
    delegate bool EnumProc(IntPtr h, IntPtr l);
    [DllImport("user32.dll")] static extern bool EnumWindows(EnumProc cb, IntPtr l);
    [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
    [DllImport("user32.dll")] static extern bool IsWindowVisible(IntPtr h);
    [DllImport("user32.dll")] static extern bool IsIconic(IntPtr h);
    [DllImport("user32.dll")] static extern bool ShowWindowAsync(IntPtr h, int cmd);
    public static int Minimizar(int[] pids) {
        List<uint> alvo = new List<uint>();
        foreach (int p in pids) alvo.Add((uint)p);
        int n = 0;
        EnumWindows(delegate (IntPtr h, IntPtr l) {
            uint pid;
            GetWindowThreadProcessId(h, out pid);
            if (alvo.Contains(pid) && IsWindowVisible(h) && !IsIconic(h)) { ShowWindowAsync(h, 6); n++; }   // 6 = SW_MINIMIZE
            return true;
        }, IntPtr.Zero);
        return n;
    }
}
'@
} catch { Write-Output "  (o minimizador de janelas nao carregou: $($_.Exception.Message))" }

# Discord: o modo silencioso (-s) instala os arquivos mas nao registra o Discord no installer.db, e ai ele
# da "A fatal Javascript error occured (InconsistentInstallerState)" quando abre (o erro da VM). Por isso o
# instalador roda no modo normal, como usuario comum (sem admin, por uma tarefa agendada): ele instala e
# abre o Discord, que termina a primeira execucao sozinho.
# Na -6 ele abria em tela cheia, pedia o "Discord System Helper" (aviso de administrador) e o script ficava
# esperando ate voce fechar o Discord. Desde a -7 (voce pediu):
#  - as janelas do instalador e do Discord sao minimizadas assim que aparecem;
#  - o aviso de administrador e recusado sozinho: so durante o Discord, ele aparece na tela normal (e nao na
#    tela escura da UAC), onde o script consegue fechar ele (fechar = recusar). Depois volta ao normal;
#  - o Discord e fechado sozinho 5 segundos depois de terminar a primeira execucao (antes eram 10).
# Na -7 o Discord nao apareceu em Apps & features: o script fechava tudo 10 segundos depois de a primeira
# execucao comecar, e o instalador, que ainda estava criando os atalhos e a entrada em Apps & features, era
# fechado junto. Agora sao duas etapas:
#  1) instalacao: espera o instalador (DiscordSetup.exe e o Update.exe dele, na SquirrelTemp) terminar sozinho.
#     Ele nunca e fechado antes de 10 minutos;
#  2) primeira execucao: com a entrada em Apps & features (ou o atalho no Iniciar) ja criada, espera o
#     installer.db sair da pasta app-* ou a janela de login abrir, mais 5 segundos, e fecha o Discord.
#     Limite: 4 minutos. Se ela nao terminar, termina sozinha quando voce abrir o Discord.
function AppDiscord($dir) {
    Get-ChildItem $dir -Directory -Filter 'app-*' -ErrorAction SilentlyContinue |
        Where-Object { Test-Path (Join-Path $_.FullName 'Discord.exe') } |
        Sort-Object { try { [version]$_.Name.Substring(4) } catch { [version]'0.0' } } -Descending | Select-Object -First 1
}
function InstalarDiscord($setup) {
    $dir = Join-Path $env:LOCALAPPDATA 'Discord'
    $arp = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\Discord'
    $atalho = Join-Path $env:APPDATA 'Microsoft\Windows\Start Menu\Programs\Discord Inc\Discord.lnk'
    $tarefa = 'FiveM OS - Discord'
    $como = 'como usuario comum'
    $uac = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System'
    $runOnce = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\RunOnce'
    $telaSegura = (Get-ItemProperty $uac -ErrorAction SilentlyContinue).PromptOnSecureDesktop
    # se algo interromper o script no meio, o proximo login volta a UAC para a tela escura
    Set-ItemProperty $runOnce -Name 'FiveMOS-UAC' -Value 'reg.exe add HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System /v PromptOnSecureDesktop /t REG_DWORD /d 1 /f' -ErrorAction SilentlyContinue
    Set-ItemProperty $uac -Name PromptOnSecureDesktop -Value 0 -Type DWord -ErrorAction SilentlyContinue
    try { [Diagnostics.Process]::EnterDebugMode() } catch { }   # para conseguir fechar o aviso (ele roda como SYSTEM)
    $conta = @{ recusados = 0 }
    # so fecha o aviso se ele estiver na tela normal (com a UAC na tela escura, nao mexe: ai fica para voce)
    $recusar = {
        if ((Get-ItemProperty $uac -ErrorAction SilentlyContinue).PromptOnSecureDesktop -ne 0) { return }
        foreach ($c in @(Get-Process consent -ErrorAction SilentlyContinue)) {
            Stop-Process -Id $c.Id -Force -ErrorAction SilentlyContinue
            if (Get-Process -Id $c.Id -ErrorAction SilentlyContinue) { taskkill.exe /f /pid $c.Id 2>&1 | Out-Null }
            $conta.recusados++
        }
    }
    # (o Update.exe e o do Discord ou o da instalacao dele, na SquirrelTemp; o de outros programas fica quieto)
    $doDiscord = { @(Get-Process Discord, DiscordSetup, Update -ErrorAction SilentlyContinue | Where-Object { $_.Name -ne 'Update' -or $_.Path -like "$dir\*" -or $_.Path -like "$env:LOCALAPPDATA\SquirrelTemp\*" }) }
    # o instalador: DiscordSetup.exe e o Update.exe que ele roda na SquirrelTemp (e esse que cria a entrada em Apps & features)
    $ehInstalador = { param($p) $p.Name -eq 'DiscordSetup' -or ($p.Name -eq 'Update' -and $p.Path -like "$env:LOCALAPPDATA\SquirrelTemp\*") }
    $instalado = $null; $viuInstalador = $false; $pronto = $null; $parou = $false; $estourou = ''; $minimizadas = 0
    try {
        try {
            $acao = New-ScheduledTaskAction -Execute $setup
            $quem = New-ScheduledTaskPrincipal -UserId ([Security.Principal.WindowsIdentity]::GetCurrent().Name) -LogonType Interactive -RunLevel Limited
            $cfg = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -ExecutionTimeLimit (New-TimeSpan -Minutes 30)
            Register-ScheduledTask -TaskName $tarefa -Action $acao -Principal $quem -Settings $cfg -Force -ErrorAction Stop | Out-Null
            Start-ScheduledTask -TaskName $tarefa -ErrorAction Stop
        } catch {
            $como = "como administrador (a tarefa agendada falhou: $($_.Exception.Message))"
            Start-Process $setup
        }
        $inicio = Get-Date; $vivo = $inicio
        while ($true) {
            Start-Sleep -Milliseconds 300
            & $recusar
            $procs = & $doDiscord
            $pids = @($procs | ForEach-Object { $_.Id })
            if ($pids.Count -and ('JanelasApps' -as [type])) { try { $minimizadas += [JanelasApps]::Minimizar([int[]]$pids) } catch { } }
            $agora = Get-Date
            if (-not $instalado) {
                # 1) instalacao: so termina quando o instalador fechar sozinho (se ele nem aparecer em 30 s, segue)
                if (@($procs | Where-Object { & $ehInstalador $_ }).Count) { $viuInstalador = $true }
                elseif ($viuInstalador -or ($agora - $inicio).TotalSeconds -ge 30) {
                    $instalado = $agora; $vivo = $agora
                    Progresso 63 'Discord: primeira execucao (fica minimizado, nao precisa mexer)...'
                    continue
                }
                if (($agora - $inicio).TotalMinutes -ge 10) { $estourou = 'a instalacao passou de 10 minutos'; break }
                continue
            }
            # 2) primeira execucao
            if ($pids.Count) { $vivo = $agora }
            if ($pronto) { if (($agora - $pronto).TotalSeconds -ge 5) { break } else { continue } }
            if (($agora - $vivo).TotalSeconds -ge 20) { $parou = $true; break }   # nada do Discord rodando ha 20 s
            if (($agora - $instalado).TotalMinutes -ge 4) { $estourou = 'a primeira execucao passou de 4 minutos'; break }
            if (-not ((Test-Path $arp) -or (Test-Path $atalho))) { continue }
            $app = AppDiscord $dir
            if (-not $app) { continue }
            $movido = (Test-Path (Join-Path $dir 'installer.db')) -and -not (Test-Path (Join-Path $app.FullName 'installer.db'))
            $login = @(Get-Process Discord -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowTitle -eq 'Discord' }).Count -gt 0
            if ($movido -or $login) { $pronto = $agora }
        }
    } finally {
        & $doDiscord | Stop-Process -Force -ErrorAction SilentlyContinue
        # um aviso que o Discord tenha pedido logo antes de fechar tambem e recusado
        for ($i = 0; $i -lt 10; $i++) { Start-Sleep -Milliseconds 300; & $recusar }
        Stop-ScheduledTask -TaskName $tarefa -ErrorAction SilentlyContinue
        Unregister-ScheduledTask -TaskName $tarefa -Confirm:$false -ErrorAction SilentlyContinue
        if ($null -eq $telaSegura) { Remove-ItemProperty $uac -Name PromptOnSecureDesktop -ErrorAction SilentlyContinue }
        else { Set-ItemProperty $uac -Name PromptOnSecureDesktop -Value $telaSegura -Type DWord -ErrorAction SilentlyContinue }
        Remove-ItemProperty $runOnce -Name 'FiveMOS-UAC' -ErrorAction SilentlyContinue
    }
    $app = AppDiscord $dir
    $extra = "janelas minimizadas: $minimizadas, avisos de administrador recusados: $($conta.recusados)"
    $lista = if (Test-Path $arp) { 'aparece em Apps & features' } else { 'NAO aparece em Apps & features' }
    if (-not $app) { return "AVISO: o Discord NAO instalou ($(if ($estourou) { "$estourou; " })$como; $extra)" }
    if ($pronto) { return "pronto ($($app.Name), $lista, instalado $como; $extra)" }
    if (-not $instalado) { return "AVISO: a instalacao do Discord ($($app.Name), $lista) passou de 10 minutos e foi fechada ($como; $extra). Se ele nao abrir, instale de novo pelo discord.com." }
    $porque = if ($estourou) { $estourou } elseif ($parou) { 'ele fechou antes' } else { 'parou de esperar' }
    return "AVISO: o Discord ($($app.Name), $lista) nao terminou a primeira execucao ($porque; $como; $extra). Ela termina quando voce abrir o Discord."
}

Write-Output 'Google Chrome...'
Progresso 40 'Baixando o Google Chrome...'
$f = Baixar 'https://dl.google.com/dl/chrome/install/googlechromestandaloneenterprise64.msi' 'chrome.msi' 40 'Baixando o Google Chrome...'
if ($f) {
    Progresso 44 'Instalando o Google Chrome...'
    Start-Process msiexec.exe -ArgumentList "/i `"$f`" /qn /norestart" -Wait
    # O Chrome vira o navegador padrao ja aqui (antes so em 92%, no extras.cmd, que faz de novo). Ate la o Windows
    # ainda mandava os links para o Edge, que nao existe mais: um link aberto no meio da instalacao (na primeira
    # execucao do Discord) dava o aviso "Restrictions", com o barulho de erro.
    $fta = Join-Path $PSScriptRoot 'SetUserFTA.exe'
    if ((Test-Path "$env:ProgramFiles\Google\Chrome\Application\chrome.exe") -and (Test-Path $fta)) {
        foreach ($e in 'http', 'https', '.htm', '.html', '.pdf') { & $fta $e ChromeHTML | Out-Null }
        Write-Output '  Chrome: ja e o navegador padrao (links abertos durante a instalacao vao para ele)'
    }
}
else { Write-Output '  AVISO: nao consegui baixar o Google Chrome agora (ele tenta de novo depois: veja "Chrome:" mais abaixo neste log).' }

Write-Output 'Steam...'
Progresso 48 'Baixando a Steam...'
$f = Baixar 'https://cdn.cloudflare.steamstatic.com/client/installer/SteamSetup.exe' 'SteamSetup.exe' 48 'Baixando a Steam...'
if ($f) { Progresso 50 'Instalando a Steam...'; Start-Process $f -ArgumentList '/S' -Wait }
else { Write-Output '  AVISO: nao consegui baixar a Steam.' }

# o instalador da Steam pode abrir ela sozinho: fecha e tira do inicio com o Windows
Get-Process Steam, steamwebhelper -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
Remove-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run' -Name 'Steam' -ErrorAction SilentlyContinue

Write-Output 'Discord...'
Progresso 53 'Baixando o Discord...'
$f = Baixar 'https://discord.com/api/downloads/distributions/app/installers/latest?channel=stable&platform=win&arch=x64' 'DiscordSetup.exe' 53 'Baixando o Discord...'
if ($f) {
    Progresso 57 'Instalando o Discord (fica minimizado, nao precisa mexer)...'
    Write-Output "  Discord: $(InstalarDiscord $f)"
    Remove-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run' -Name 'Discord' -ErrorAction SilentlyContinue
} else { Write-Output '  AVISO: nao consegui baixar o Discord.' }

# Rockstar Games Launcher: "/s /f" e o modo silencioso oficial (notas da versao 1.0.105.2705 do launcher)
Write-Output 'Rockstar Games Launcher...'
Progresso 70 'Baixando o Rockstar Games Launcher...'
$f = Baixar 'https://gamedownloads.rockstargames.com/public/installer/Rockstar-Games-Launcher.exe' 'Rockstar-Games-Launcher.exe' 70 'Baixando o Rockstar Games Launcher...'
if ($f) {
    Progresso 76 'Instalando o Rockstar Games Launcher...'
    Write-Output "  instalador: $(Instalar $f '/s /f' 10)"
    # se o launcher abrir sozinho no final, fecha (ele pede login e ficaria aberto). Na VM ele nao abriu sozinho:
    # agora confere por 2 segundos (antes esperava sempre 5)
    for ($i = 0; $i -lt 4; $i++) {
        Start-Sleep -Milliseconds 500
        Get-Process Launcher, LauncherPatcher, SocialClubHelper -ErrorAction SilentlyContinue |
            Where-Object { $_.Path -like '*\Rockstar Games\*' } | Stop-Process -Force -ErrorAction SilentlyContinue
    }
    if (Test-Path "$env:ProgramFiles\Rockstar Games\Launcher\Launcher.exe") { Write-Output '  Rockstar Games Launcher: pronto' }
    else { Write-Output '  AVISO: o Rockstar Games Launcher NAO instalou (instale pelo site da Rockstar e me avise).' }
} else { Write-Output '  AVISO: nao consegui baixar o Rockstar Games Launcher.' }

# o que o download adiantado (baixar.ps1) fez, para este log
$bl = Join-Path $tmp 'baixar-log.txt'
if (Test-Path $bl) { Write-Output 'Downloads adiantados:'; Get-Content $bl | ForEach-Object { "  $_" } }
Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue
Progresso 84 'Programas instalados.'
Write-Output 'Apps: fim.'
