@echo off
:: FiveM e GTA V em tela cheia exclusiva (sem as otimizacoes de tela inteira do Windows), como a Fivem OS vem
title Fivem OS - Ativar tela cheia exclusiva
set "BAT=%~f0"
fltmc >nul 2>&1 || (
    powershell -NoProfile -Command "$q=[char]34; Start-Process cmd.exe ('/c '+$q+$q+$env:BAT+$q+$q) -Verb RunAs" || (echo  Precisa clicar em Yes quando o Windows pedir permissao.& pause)
    exit /b
)
set "erro="
echo.
echo  Ativando a tela cheia exclusiva no FiveM e no GTA V...

powershell -NoProfile -ExecutionPolicy Bypass -Command "$t=[IO.File]::ReadAllText($env:BAT); Invoke-Expression $t.Substring($t.LastIndexOf('#INICIO'+'-PS'))"
echo.
echo  Aperte qualquer tecla para fechar.
pause >nul
exit /b

#INICIO-PS
$ErrorActionPreference = 'Stop'
$fso = 'DISABLEDXMAXIMIZEDWINDOWEDMODE'
$chave = [Microsoft.Win32.Registry]::CurrentUser.CreateSubKey('Software\Microsoft\Windows NT\CurrentVersion\AppCompatFlags\Layers')
# A Fivem OS roda este script a cada login, e e ele que liga a tela cheia exclusiva nos jogos que ainda nao tem
$login = "$env:windir\WindowsUltraLite\ajustes-fps.ps1"
$liga = 'if (-not (Get-Item $camadas).GetValue($j.FullName)) {'
$naoLiga = 'if ($false -and -not (Get-Item $camadas).GetValue($j.FullName)) {'
function Trocar([string]$de, [string]$para) {
    if (-not (Test-Path $login)) { return }
    $t = [IO.File]::ReadAllText($login)
    if (-not $t.Contains($de)) { return }
    $bom = [IO.File]::ReadAllBytes($login)[0] -eq 0xEF
    [IO.File]::WriteAllText($login, $t.Replace($de, $para), (New-Object Text.UTF8Encoding $bom))
}
try {
    Trocar $naoLiga $liga
    $pf86 = ${env:ProgramFiles(x86)}
    $jogos = @(
        "$env:LOCALAPPDATA\FiveM\FiveM.exe",
        "$env:LOCALAPPDATA\FiveM\FiveM.app\data\cache\subprocess\FiveM*GTAProcess.exe",
        "$pf86\Steam\steamapps\common\Grand Theft Auto V\GTA5.exe",
        "$env:ProgramFiles\Rockstar Games\Grand Theft Auto V\GTA5.exe",
        "$env:ProgramFiles\Epic Games\GTAV\GTA5.exe"
    )
    $achou = @(Get-Item $jogos -ErrorAction SilentlyContinue)
    foreach ($j in $achou) {
        $v = [string]$chave.GetValue($j.FullName)
        if (-not $v) { $v = '~' }
        if ($v -notmatch $fso) { $chave.SetValue($j.FullName, "$v $fso") }
        " Ativada: $($j.Name)"
    }
    ''
    if ($achou) { ' Pronto. Feche e abra o jogo para valer.' }
    else { ' Nao achei o FiveM nem o GTA V nas pastas padrao. Instale o jogo e rode este arquivo de novo.' }
} catch { " Nao deu: $($_.Exception.Message)" }
