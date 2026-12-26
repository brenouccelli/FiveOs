@echo off
:: Servicos de VPN e de PPPoE do proprio Windows desligados. Programas de VPN com driver proprio nao mudam
title Fivem OS - Desativar VPN e PPPoE
set "BAT=%~f0"
fltmc >nul 2>&1 || (
    powershell -NoProfile -Command "$q=[char]34; Start-Process cmd.exe ('/c '+$q+$q+$env:BAT+$q+$q) -Verb RunAs" || (echo  Precisa clicar em Yes quando o Windows pedir permissao.& pause)
    exit /b
)
set "erro="
echo.
echo  Desativar a VPN e o PPPoE do Windows?
echo  Se este PC conecta na internet com usuario e senha, sem roteador, ele fica sem internet.
echo  Aperte qualquer tecla para continuar, ou feche esta janela para desistir.
pause >nul
echo.
echo  Desativando a VPN e o PPPoE do Windows...
call :servico RasMan disabled
call :servico SstpSvc disabled
sc stop RasMan >nul 2>&1
sc stop SstpSvc >nul 2>&1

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
