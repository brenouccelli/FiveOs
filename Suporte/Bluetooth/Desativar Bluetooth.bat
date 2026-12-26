@echo off
:: Drivers e servicos do Bluetooth desligados
title Fivem OS - Desativar Bluetooth
set "BAT=%~f0"
fltmc >nul 2>&1 || (
    powershell -NoProfile -Command "$q=[char]34; Start-Process cmd.exe ('/c '+$q+$q+$env:BAT+$q+$q) -Verb RunAs" || (echo  Precisa clicar em Yes quando o Windows pedir permissao.& pause)
    exit /b
)
set "erro="
echo.
echo  Desativar o Bluetooth?
echo  Fone, controle, teclado e mouse Bluetooth param de funcionar.
echo  Aperte qualquer tecla para continuar, ou feche esta janela para desistir.
pause >nul
echo.
echo  Desativando o Bluetooth...
for %%s in (BTHUSB BTHPORT BthMini BthEnum BthLEEnum BthPan BTHMODEM BthA2dp BthHFEnum HidBth RFCOMM Microsoft_Bluetooth_AvrcpTransport bthserv BTAGService BthAvctpSvc) do call :servico %%s disabled
call :modelo BluetoothUserService 4

echo.
if defined erro (echo  Uma parte nao deu certo. Reinicie o PC e rode este arquivo de novo.) else echo  Pronto. Reinicie o PC para valer.
echo.
echo  Aperte qualquer tecla para fechar.
pause >nul
exit /b

:: servico ou driver (%1) no tipo de inicio %2; o que nao existe neste PC fica de fora
:servico
sc query %1 >nul 2>&1
if errorlevel 1060 if not errorlevel 1061 exit /b
sc config %1 start= %2 >nul 2>&1 && exit /b
echo  Nao deu: %1
set "erro=1"
exit /b

:: servico por usuario (%1): o sc nao muda esses, entao vai pelo registro
:modelo
reg query "HKLM\SYSTEM\CurrentControlSet\Services\%1" >nul 2>&1 || exit /b
reg add "HKLM\SYSTEM\CurrentControlSet\Services\%1" /v Start /t REG_DWORD /d %2 /f >nul 2>&1 && exit /b
echo  Nao deu: %1
set "erro=1"
exit /b
