@echo off
:: Avisos no canto da tela e Central de Acoes no padrao do Windows
title Fivem OS - Ativar notificacoes
set "BAT=%~f0"
fltmc >nul 2>&1 || (
    powershell -NoProfile -Command "$q=[char]34; Start-Process cmd.exe ('/c '+$q+$q+$env:BAT+$q+$q) -Verb RunAs" || (echo  Precisa clicar em Yes quando o Windows pedir permissao.& pause)
    exit /b
)
set "erro="
echo.
echo  Ativando as notificacoes e a Central de Acoes...
for %%r in (HKLM HKCU) do (
    call :apagar "%%r\Software\Policies\Microsoft\Windows\Explorer" DisableNotificationCenter
    call :apagar "%%r\Software\Policies\Microsoft\Windows\CurrentVersion\PushNotifications" NoToastApplicationNotification
    call :apagar "%%r\Software\Policies\Microsoft\Windows\CurrentVersion\PushNotifications" NoToastApplicationNotificationOnLockScreen
)
for %%v in (NOC_GLOBAL_SETTING_TOASTS_ENABLED NOC_GLOBAL_SETTING_ALLOW_TOASTS_ABOVE_LOCK NOC_GLOBAL_SETTING_ALLOW_CRITICAL_TOASTS_ABOVE_LOCK NOC_GLOBAL_SETTING_ALLOW_NOTIFICATION_SOUND) do call :apagar "HKCU\Software\Microsoft\Windows\CurrentVersion\Notifications\Settings" %%v
call :gravar "HKCU\Software\Microsoft\Windows\CurrentVersion\PushNotifications" ToastEnabled 1
call :apagar "HKCU\Software\Microsoft\Windows\CurrentVersion\PushNotifications" LockScreenToastEnabled
call :servico WpnService auto
sc start WpnService >nul 2>&1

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

:: grava o numero %3 no valor %2 da chave %1
:gravar
reg add %1 /v %2 /t REG_DWORD /d %3 /f >nul 2>&1 && exit /b
echo  Nao deu: %2
set "erro=1"
exit /b

:: apaga o valor %2 da chave %1: sem ele o Windows usa o padrao
:apagar
reg query %1 /v %2 >nul 2>&1 || exit /b
reg delete %1 /v %2 /f >nul 2>&1 && exit /b
echo  Nao deu: %2
set "erro=1"
exit /b
