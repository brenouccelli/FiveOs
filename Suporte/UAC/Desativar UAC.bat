@echo off
:: Sem a pergunta de administrador: o mesmo que Never notify nas configuracoes do Windows
title Fivem OS - Desativar UAC
set "BAT=%~f0"
fltmc >nul 2>&1 || (
    powershell -NoProfile -Command "$q=[char]34; Start-Process cmd.exe ('/c '+$q+$q+$env:BAT+$q+$q) -Verb RunAs" || (echo  Precisa clicar em Yes quando o Windows pedir permissao.& pause)
    exit /b
)
set "erro="
echo.
echo  Desativando o UAC, a pergunta de permissao de administrador...
echo  Atencao: qualquer programa vai poder virar administrador sem avisar.
call :gravar "HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System" EnableLUA 1
call :gravar "HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System" ConsentPromptBehaviorAdmin 0
call :gravar "HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System" PromptOnSecureDesktop 0

echo.
if defined erro (echo  Uma parte nao deu certo. Reinicie o PC e rode este arquivo de novo.) else echo  Pronto. Ja esta valendo.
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
