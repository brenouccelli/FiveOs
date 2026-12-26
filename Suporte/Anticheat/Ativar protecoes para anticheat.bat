@echo off
:: CFG, SEHOP, ASLR e DEP no padrao do Windows, para os anticheats que pedem (Valorant, FACEIT)
title Fivem OS - Ativar protecoes para anticheat
set "BAT=%~f0"
fltmc >nul 2>&1 || (
    powershell -NoProfile -Command "$q=[char]34; Start-Process cmd.exe ('/c '+$q+$q+$env:BAT+$q+$q) -Verb RunAs" || (echo  Precisa clicar em Yes quando o Windows pedir permissao.& pause)
    exit /b
)
set "erro="
echo.
echo  Ativando as protecoes que alguns anticheats pedem: CFG, SEHOP, ASLR e DEP...
call :apagar "HKLM\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management" EnableCfg
call :apagar "HKLM\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management" MoveImages
call :apagar "HKLM\SYSTEM\CurrentControlSet\Control\Session Manager\kernel" KernelSEHOPEnabled
:: DEP (NX): so mexe se alguem tiver desligado
bcdedit /enum {current} 2>nul | findstr /i "AlwaysOff" >nul && (bcdedit /set {current} nx OptIn >nul 2>&1 || (echo  Nao deu: DEP& set "erro=1"))

echo.
if defined erro (echo  Uma parte nao deu certo. Reinicie o PC e rode este arquivo de novo.) else echo  Pronto. Reinicie o PC para valer.
echo.
echo  Aperte qualquer tecla para fechar.
pause >nul
exit /b

:: apaga o valor %2 da chave %1: sem ele o Windows usa o padrao
:apagar
reg query %1 /v %2 >nul 2>&1 || exit /b
reg delete %1 /v %2 /f >nul 2>&1 && exit /b
echo  Nao deu: %2
set "erro=1"
exit /b
