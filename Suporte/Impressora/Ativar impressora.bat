@echo off
:: Servicos de impressao no padrao do Windows
title Fivem OS - Ativar impressora
set "BAT=%~f0"
fltmc >nul 2>&1 || (
    powershell -NoProfile -Command "$q=[char]34; Start-Process cmd.exe ('/c '+$q+$q+$env:BAT+$q+$q) -Verb RunAs" || (echo  Precisa clicar em Yes quando o Windows pedir permissao.& pause)
    exit /b
)
set "erro="
echo.
echo  Ativando a impressora...
call :servico Spooler auto
call :servico PrintNotify demand
call :modelo PrintWorkflowUserSvc 3
sc start Spooler >nul 2>&1
echo.
echo  Agora instale o driver completo do site da marca da impressora.
echo  A Fivem OS vem sem os drivers de impressora do Windows, entao alguns modelos podem nao instalar.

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
