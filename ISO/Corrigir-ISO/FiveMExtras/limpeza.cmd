@echo off
:: FiveM OS - limpeza de lixo, roda sozinha toda vez que o PC liga ou reinicia (antes do login, como SYSTEM).
:: Nao e para FPS: e para o disco nao encher de temporarios e relatorios de erro com o tempo.
:: NAO apaga: logins, cookies, senhas e historico dos navegadores, cache de shader da NVIDIA (apagar da
:: engasgo), cache do FiveM, Steam e Discord.
:: "limpeza.cmd google" (o chrome.ps1 chama, depois de instalar o Chrome): so a parte do Google, sem apagar nada.
if /i "%~1"=="google" goto google
:: Temporarios do Windows
del /f /s /q "%SYSTEMROOT%\Temp\*" >nul 2>&1
for /d %%d in ("%SYSTEMROOT%\Temp\*") do rd /s /q "%%d" >nul 2>&1
:: Temporarios de cada usuario
for /d %%u in ("%SYSTEMDRIVE%\Users\*") do (
    if exist "%%u\AppData\Local\Temp" (
        del /f /s /q "%%u\AppData\Local\Temp\*" >nul 2>&1
        for /d %%d in ("%%u\AppData\Local\Temp\*") do rd /s /q "%%d" >nul 2>&1
    )
    if exist "%%u\AppData\Local\CrashDumps" del /f /s /q "%%u\AppData\Local\CrashDumps\*" >nul 2>&1
)
:: Relatorios de erro e despejos de memoria de travamentos
del /f /s /q "%PROGRAMDATA%\Microsoft\Windows\WER\ReportArchive\*" >nul 2>&1
del /f /s /q "%PROGRAMDATA%\Microsoft\Windows\WER\ReportQueue\*" >nul 2>&1
del /f /s /q "%SYSTEMROOT%\Minidump\*" >nul 2>&1
del /f /q "%SYSTEMROOT%\MEMORY.DMP" >nul 2>&1
del /f /s /q "%SYSTEMROOT%\LiveKernelReports\*.dmp" >nul 2>&1

:google
:: ------------------------------------------------------------------ Google Updater desligado (voce pediu)
:: Igual a desmarcar no Autoruns: servicos do Google Updater em "Disabled" e as tarefas dele desabilitadas. O Chrome
:: para de se atualizar sozinho. Conferido em todo boot porque instalar ou atualizar o Chrome liga tudo de novo.
for /f "tokens=2" %%s in ('sc query state^= all ^| findstr /i /c:"SERVICE_NAME: GoogleUpdater" /c:"SERVICE_NAME: gupdate"') do (
    sc stop "%%s" >nul 2>&1
    sc config "%%s" start= disabled >nul 2>&1
)
for /f "tokens=1 delims=," %%t in ('schtasks /query /fo csv /nh 2^>nul ^| findstr /i /c:"GoogleUpdate"') do schtasks /change /tn %%t /disable >nul 2>&1

:: ------------------------------------------------------------------ Google Platform Experience Helper (voce pediu)
:: Desmarcado igual o Autoruns faz (fica guardado em "AutorunsDisabled"). Conferido em todo boot porque atualizar o
:: Chrome pode colocar ele de volta.
for %%r in ("HKLM\SOFTWARE\Microsoft\Active Setup\Installed Components" "HKLM\SOFTWARE\WOW6432Node\Microsoft\Active Setup\Installed Components") do (
    for %%f in ("Platform Experience Helper" "PlatformExperienceHelper") do (
        for /f "delims=" %%k in ('reg query %%r /s /f %%f 2^>nul ^| findstr /b /i /c:"HKEY_" ^| findstr /v /i /c:"AutorunsDisabled"') do (
            reg copy "%%k" "%%~r\AutorunsDisabled\%%~nxk" /s /f >nul 2>&1 && reg delete "%%k" /f >nul 2>&1
        )
    )
)
exit /b 0
