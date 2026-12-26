@echo off
:: Servicos de diagnostico do Windows (Troubleshoot) no padrao, e a pagina dele em Settings
title Fivem OS - Ativar solucao de problemas
set "BAT=%~f0"
fltmc >nul 2>&1 || (
    powershell -NoProfile -Command "$q=[char]34; Start-Process cmd.exe ('/c '+$q+$q+$env:BAT+$q+$q) -Verb RunAs" || (echo  Precisa clicar em Yes quando o Windows pedir permissao.& pause)
    exit /b
)
set "erro="
echo.
echo  Ativando a solucao de problemas do Windows...
call :servico DPS auto
call :servico WdiServiceHost demand
call :servico WdiSystemHost demand
sc start DPS >nul 2>&1
:: a Fivem OS esconde a pagina Troubleshoot em Settings: tira ela da lista das escondidas
set "paginas="
for /f "tokens=2,*" %%a in ('reg query "HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\Explorer" /v SettingsPageVisibility 2^>nul ^| findstr /i "REG_SZ"') do set "paginas=%%b"
if defined paginas reg add "HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\Explorer" /v SettingsPageVisibility /t REG_SZ /d "%paginas:;troubleshoot=%" /f >nul 2>&1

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
