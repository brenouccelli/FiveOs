@echo off
:: CFG, SEHOP e ASLR desligados, como a Fivem OS vem. O DEP fica ligado: a FACEIT e o Valorant nao abrem sem ele
title Fivem OS - Desativar protecoes para anticheat
set "BAT=%~f0"
fltmc >nul 2>&1 || (
    powershell -NoProfile -Command "$q=[char]34; Start-Process cmd.exe ('/c '+$q+$q+$env:BAT+$q+$q) -Verb RunAs" || (echo  Precisa clicar em Yes quando o Windows pedir permissao.& pause)
    exit /b
)
set "erro="
echo.
echo  Desativando CFG, SEHOP e ASLR, como a Fivem OS vem...
echo  O DEP continua ligado.
call :gravar "HKLM\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management" EnableCfg 0
call :gravar "HKLM\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management" MoveImages 0
call :gravar "HKLM\SYSTEM\CurrentControlSet\Control\Session Manager\kernel" KernelSEHOPEnabled 0

echo.
if defined erro (echo  Uma parte nao deu certo. Reinicie o PC e rode este arquivo de novo.) else echo  Pronto. Reinicie o PC para valer.
echo.
echo  Aperte qualquer tecla para fechar.
pause >nul
exit /b

:: grava o numero %3 no valor %2 da chave %1
:gravar
reg add %1 /v %2 /t REG_DWORD /d %3 /f >nul 2>&1 && exit /b
echo  Nao deu: %2
set "erro=1"
exit /b
