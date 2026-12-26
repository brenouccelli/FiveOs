@echo off
fltmc >nul 2>&1 || (powershell -NoProfile -Command "Start-Process '%~f0' -Verb RunAs" & exit /b)
echo Desligando o indexador de pesquisa (Windows Search)...
sc stop WSearch >nul 2>&1
sc config WSearch start= disabled >nul 2>&1
echo.
echo Pronto. Agora REINICIE o PC e teste:
echo   1) Abra o Iniciar e digite "chrome", "discord", "steam": tem que achar os apps.
echo   2) Digite "som" ou "mouse": tem que achar as configuracoes.
echo Se a pesquisa parar de funcionar, rode o Religar indexador.bat.
pause
