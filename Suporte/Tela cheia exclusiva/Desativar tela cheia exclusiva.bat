@echo off
:: FiveM e GTA V com as otimizacoes de tela inteira do Windows: Alt+Tab mais rapido
title Fivem OS - Desativar tela cheia exclusiva
set "BAT=%~f0"
fltmc >nul 2>&1 || (
    powershell -NoProfile -Command "$q=[char]34; Start-Process cmd.exe ('/c '+$q+$q+$env:BAT+$q+$q) -Verb RunAs" || (echo  Precisa clicar em Yes quando o Windows pedir permissao.& pause)
    exit /b
)
set "erro="
echo.
echo  Desativando a tela cheia exclusiva no FiveM e no GTA V...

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
    Trocar $liga $naoLiga
    foreach ($n in $chave.GetValueNames()) {
        $v = [string]$chave.GetValue($n)
        if ($n -notmatch '\\(FiveM|FiveM[^\\]*GTAProcess|GTA5)\.exe$' -or $v -notmatch $fso) { continue }
        # tira so essa opcao; se a pessoa marcou outras na aba Compatibility, elas ficam
        $v = ($v -replace "\s*$fso", '').Trim()
        if ($v -in '', '~') { $chave.DeleteValue($n) } else { $chave.SetValue($n, $v) }
        " Desativada: $($n.Substring($n.LastIndexOf('\') + 1))"
    }
    ''
    ' Pronto. Feche e abra o jogo para valer.'
} catch { " Nao deu: $($_.Exception.Message)" }
