@echo off
:: =====================================================================================
::  FIVEM OS - EXTRAS (roda 1 vez, no primeiro login depois da instalacao)
::  Junta: Renan Filg v10.5.6 + GGOS 0.9.4 + Memory.7z, sem os conflitos com a ISO.
::  Cada tweak removido ou mudado esta explicado em LEIA-ME.txt (na pasta do Corrigir-ISO).
::  Quem chama e o setup.ps1 (a janela da barra de 0 a 100%), escondido, depois dos ajustes da ISO.
::  O andamento vai para o arquivo PROG, que a barra mostra (34 a 96%).
:: =====================================================================================
title FiveM OS - finalizando a instalacao
color 3
set "X=%~dp0"
set "LOG=%SYSTEMROOT%\FiveMExtras-log.txt"
set "PROG=%SYSTEMROOT%\FiveMOS-progresso.txt"
echo FiveM OS extras - %date% %time% > "%LOG%"

echo ==========================================================================
echo.
echo    Finalizando a instalacao do FiveM OS (o andamento aparece na barra do setup).
echo.
echo ==========================================================================
echo.

:: ------------------------------------------------------------------ 1. Energia
:: O plano que fica ativo e o promax da ISO (a tarefa WindowsUltraLite-PlanoEnergia ativa ele em todo boot e login).
:: O plano RenanFilg saiu: ele era importado aqui, mas o promax voltava no boot seguinte e ele nunca ficava ativo.
echo - Energia...
>"%PROG%" echo 34 Energia...
powercfg -delete 8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c >nul 2>&1
powercfg -delete a1841308-3541-4fab-bc81-f71556f20b4a >nul 2>&1
powercfg -h off >nul 2>&1
reg add "HKLM\SYSTEM\CurrentControlSet\Control\Session Manager\Power" /v HiberbootEnabled /t REG_DWORD /d 0 /f >nul 2>&1
reg add "HKLM\SYSTEM\CurrentControlSet\Control\Power" /v HibernateEnabled /t REG_DWORD /d 0 /f >nul 2>&1
reg add "HKLM\SYSTEM\CurrentControlSet\Control\Power" /v HibernateEnabledDefault /t REG_DWORD /d 0 /f >nul 2>&1
:: GGOS: mostra opcoes de energia uteis que o Windows esconde
powercfg -attributes 2a737441-1930-4402-8d77-b2bebba308a3 d4e98f31-5ffe-4ce1-be31-1b38b384c009 -ATTRIB_HIDE >nul 2>&1
powercfg -attributes 54533251-82be-4824-96c1-47b60b740d00 3b04d4fd-1cc7-4f23-ab1c-d1337819c4bb -ATTRIB_HIDE >nul 2>&1
powercfg -attributes 54533251-82be-4824-96c1-47b60b740d00 5d76a2ca-e8c0-402f-a133-2158492d58ad -ATTRIB_HIDE >nul 2>&1

:: ------------------------------------------------------------------ 2. Programas
:: Visual C++ 2015-2022: o SetupComplete da ISO instala. O Ninite do setup.ps1 foi desligado: 7-Zip, Chrome
:: e Steam sao instalados aqui. Discord e Rockstar Games Launcher voltaram (pedido do usuario), pelo apps.ps1.
:: Spotify Lite e FiveM: setup.ps1. Aqui: 7-Zip, K-Lite (player MPC), Chrome, Steam, Discord e Rockstar. O K-Lite
:: voltou depois da v2 (pedido do usuario, igual ao Windows do Renan).
echo - Instalando 7-Zip...
>"%PROG%" echo 36 Instalando o 7-Zip...
:: o passo do Spotify Lite (setup.ps1) normalmente ja instalou este mesmo 7-Zip: ai nao instala de novo (mais rapido)
if exist "%ProgramFiles%\7-Zip\7z.exe" (
    echo 7-Zip: ja estava instalado>> "%LOG%"
) else (
    start /wait "" msiexec /i "%X%7z2301-x64.msi" /quiet /norestart
)
:: K-Lite Codec Pack (voce pediu de volta, igual ao Windows do Renan): o mesmo instalador do pacote dele (18.5.5
:: Standard), sem icone na area de trabalho. Instala os codecs e o Media Player Classic, que abre video e musica.
echo - Instalando K-Lite Codec Pack (Media Player Classic)...
>"%PROG%" echo 37 Instalando o K-Lite (Media Player Classic)...
start /wait "" "%X%K-Lite_Codec_Pack_1855_Standard.exe" /VERYSILENT /NORESTART /MERGETASKS=!desktopicon,!desktopicon\user
if exist "%ProgramFiles(x86)%\K-Lite Codec Pack\MPC-HC64\mpc-hc64.exe" (echo K-Lite: instalado>> "%LOG%") else (echo AVISO: o K-Lite nao instalou>> "%LOG%")
echo - Baixando e instalando Google Chrome, Steam, Discord e Rockstar Games Launcher...
:: o apps.ps1 escreve o andamento dele (38 a 84%)
powershell -NoProfile -ExecutionPolicy Bypass -File "%X%apps.ps1" >>"%LOG%" 2>&1

:: ------------------------------------------------------------------ 3. Inicializacao e teclado
echo - Inicializacao e atalhos...
>"%PROG%" echo 85 Inicializacao e teclado...
reg delete "HKCU\Software\Microsoft\Windows\CurrentVersion\Run" /f >nul 2>&1
reg delete "HKLM\Software\Microsoft\Windows\CurrentVersion\Run" /f >nul 2>&1
reg add "HKCU\Keyboard Layout\Toggle" /v HotKey /t REG_SZ /d 3 /f >nul 2>&1

:: ------------------------------------------------------------------ 4. BCDEdit (Renan v10 + GGOS)
echo - BCDEdit...
>"%PROG%" echo 86 BCDEdit...
bcdedit /set disabledynamictick yes >nul 2>&1
bcdedit /set useplatformtick yes >nul 2>&1
bcdedit /set bootmenupolicy Legacy >nul 2>&1
bcdedit /set lastknowngood yes >nul 2>&1
bcdedit /timeout 7 >nul 2>&1
net accounts /maxpwage:unlimited >nul 2>&1

:: ------------------------------------------------------------------ 5. Registro
echo - Aplicando registro...
>"%PROG%" echo 87 Aplicando o registro...
regedit.exe /s "%X%regs\R-fivem.reg"
regedit.exe /s "%X%regs\memory.reg"
regedit.exe /s "%X%regs\ggos-visual.reg"
regedit.exe /s "%X%regs\ggos-autologger.reg"
regedit.exe /s "%X%regs\7-ZipDefault.reg"
regedit.exe /s "%X%regs\7-ZipConfigs.reg"
:: Media Player Classic: os tipos de arquivo e as configuracoes do Renan
regedit.exe /s "%X%regs\MPC-HCDefault.reg"
regedit.exe /s "%X%regs\MPC-HCConfigs.reg"
:: Steam mais leve (Renan)
for %%v in (SmoothScrollWebViews DWriteEnable StartupMode H264HWAccel DPIScaling GPUAccelWebViews) do reg add "HKCU\SOFTWARE\Valve\Steam" /v %%v /t REG_DWORD /d 0 /f >nul 2>&1
:: sem o "tocar/adicionar a playlist" do Media Player Classic no clique direito das pastas (Renan)
reg delete "HKCR\Directory\shell\mplayerc64.enqueue" /f >nul 2>&1
reg delete "HKCR\Directory\shell\mplayerc64.play" /f >nul 2>&1
reg add "HKLM\Software\Microsoft\Windows\CurrentVersion\Shell Extensions\Blocked" /v "{e2bf9676-5f8f-435c-97eb-11607a5bedf7}" /t REG_SZ /d "" /f >nul 2>&1
reg add "HKLM\Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Shell Extensions\Blocked" /v "{e2bf9676-5f8f-435c-97eb-11607a5bedf7}" /t REG_SZ /d "" /f >nul 2>&1
:: GTA 5 em prioridade alta (voce pediu): o Windows abre o GTA5.exe (Legacy) e o GTA5_Enhanced.exe ja com a
:: prioridade High, igual a escolher no Task Manager, so que toda vez e de qualquer pasta (Steam, Rockstar, Epic).
for %%g in (GTA5.exe GTA5_Enhanced.exe) do reg add "HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Image File Execution Options\%%g\PerfOptions" /v CpuPriorityClass /t REG_DWORD /d 3 /f >nul 2>&1
reg query "HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Image File Execution Options\GTA5.exe\PerfOptions" /v CpuPriorityClass >nul 2>&1 && (echo GTA 5: prioridade alta>> "%LOG%") || (echo AVISO: a prioridade alta do GTA 5 nao foi gravada>> "%LOG%")
:: FTH (Fault Tolerant Heap) desligado (voce pediu; a GGOS e a LEET fazem igual). Quando um programa fecha com erro
:: varias vezes, o Windows passa a rodar ele com uma protecao de memoria mais lenta, e isso fica valendo dali para
:: frente. Desligado, um FiveM ou GTA que crashou umas vezes nao fica mais pesado depois. E o jeito que a Microsoft
:: ensina (Enabled=0); vale depois do reinicio do fim da instalacao.
reg add "HKLM\SOFTWARE\Microsoft\FTH" /v Enabled /t REG_DWORD /d 0 /f >nul 2>&1
reg query "HKLM\SOFTWARE\Microsoft\FTH" /v Enabled 2>nul | findstr /e /c:"0x0" >nul && (echo FTH: desligado>> "%LOG%") || (echo AVISO: o FTH nao foi desligado>> "%LOG%")
:: Ajudantes dos launchers em prioridade baixa (voce pediu; lista da GGOS): a parte "site" de Steam, Rockstar, Epic,
:: EA/Origin, Ubisoft e Riot abre sempre em "Abaixo do normal", com o disco tambem em prioridade baixa. Com o jogo
:: aberto, eles ficam atras do jogo quando os dois querem o processador; os launchers continuam funcionando normal.
:: Discord, Spotify e Chrome NAO entram (voz, musica e video). Steam Overlay e QtWebEngine da GGOS tambem nao.
for %%h in (steamwebhelper.exe SocialClubHelper.exe EpicWebHelper.exe OriginWebHelperService.exe UplayWebCore.exe RiotClientUx.exe RiotClientUxRender.exe) do (
    reg add "HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Image File Execution Options\%%h\PerfOptions" /v CpuPriorityClass /t REG_DWORD /d 5 /f >nul 2>&1
    reg add "HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Image File Execution Options\%%h\PerfOptions" /v IoPriority /t REG_DWORD /d 1 /f >nul 2>&1
)
reg query "HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Image File Execution Options\SocialClubHelper.exe\PerfOptions" /v IoPriority >nul 2>&1 && (echo Launchers: prioridade baixa>> "%LOG%") || (echo AVISO: a prioridade baixa dos launchers nao foi gravada>> "%LOG%")
:: csrss.exe em prioridade alta (voce pediu; igual a GGOS): processador e disco em "Alta". O csrss e o processo do
:: Windows onde ficam a leitura do mouse e do teclado e as janelas de console. Ele ja roda em "Alta" no processador
:: (prioridade 13, conferido no seu PC) e a leitura do mouse tem uma prioridade fixa dela; o que muda e o disco, que sai
:: de "Normal". Sem ganho medido, mas tambem nao atrapalha nada. As protecoes de memoria do csrss, que a GGOS tambem
:: desliga, NAO entram. Vale depois do reinicio.
reg add "HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Image File Execution Options\csrss.exe\PerfOptions" /v CpuPriorityClass /t REG_DWORD /d 3 /f >nul 2>&1
reg add "HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Image File Execution Options\csrss.exe\PerfOptions" /v IoPriority /t REG_DWORD /d 3 /f >nul 2>&1
reg query "HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Image File Execution Options\csrss.exe\PerfOptions" /v IoPriority 2>nul | findstr /e /c:"0x3" >nul && (echo csrss: prioridade alta>> "%LOG%") || (echo AVISO: a prioridade alta do csrss nao foi gravada>> "%LOG%")
:: GGOS: telemetria e internet (icone de rede)
reg add "HKLM\Software\Microsoft\Windows\CurrentVersion\Policies\DataCollection" /v AllowTelemetry /t REG_DWORD /d 0 /f >nul 2>&1
reg add "HKLM\SYSTEM\CurrentControlSet\Services\NlaSvc\Parameters\Internet" /v EnableActiveProbing /t REG_DWORD /d 1 /f >nul 2>&1
reg delete "HKLM\SOFTWARE\Policies\Microsoft\Windows\NetworkConnectivityStatusIndicator" /v NoActiveProbe /f >nul 2>&1
reg delete "HKLM\SOFTWARE\Policies\Microsoft\Windows\NetworkConnectivityStatusIndicator" /v DisablePassivePolling /f >nul 2>&1
sc config BITS start= demand >nul 2>&1
sc config cdfs start= demand >nul 2>&1
sc config mssmbios start= demand >nul 2>&1
sc config vdrvroot start= demand >nul 2>&1
lodctr /r >nul 2>&1

:: ------------------------------------------------------------------ 6. Dispositivos e memoria
echo - Dispositivos...
>"%PROG%" echo 89 Dispositivos e memoria...
:: Renan v10 + GGOS. Ficam LIGADOS de proposito: Intel Management Engine, Virtual Drive Enumerator (abrir ISO),
:: NDIS Virtual Network (VPN), Composite Bus e UMBus (controles e alguns USB). Ver LEIA-ME.txt.
:: O relogio do sistema ("System CMOS/real time clock") entrou agora (voce pediu; a LEET faz igual): o Windows le e
:: acerta a hora direto no relogio da placa-mae, sem passar por esse dispositivo, entao a hora continua certa.
for %%d in ("High precision event timer" "System Timer" "Programmable Interrupt Controller" "System CMOS/real time clock" "PCI Encryption/Decryption Controller" "AMD PSP" "AMD SMBus" "Intel SMBus" "SM Bus Controller" "PCI standard RAM Controller" "PCI Memory Controller" "PCI Simple Communications Controller" "PCI Data Acquisition and Signal Processing Controller" "Communications Port (COM1)" "Fax" "Base System Device" "Legacy device" "Microsoft GS Wavetable Synth" "Microsoft Kernel Debug Network Adapter" "Numeric data processor" "System Speaker") do (
    "%X%DevManView.exe" /disable %%d >nul 2>&1
)
:: Mais servicos desligados (voce pediu o minimo de RAM). DPS, WdiServiceHost, WdiSystemHost, TrkWks e wuauserv ja
:: estavam na lista do Corrigir-ISO, mas nao ficavam desligados: a chave dos 4 primeiros no registro nao deixa o
:: Administrador gravar, e o Windows religa o wuauserv durante a instalacao (no seu PC: DPS e TrkWks rodando). Pelo
:: gerenciador de servicos (sc) funciona. StorSvc fica em manual: o Windows liga ele so quando precisa (igual a GGOS).
for %%s in (DPS WdiServiceHost WdiSystemHost TrkWks wuauserv) do (
    sc config %%s start= disabled >nul 2>&1 && (echo Servico %%s: desativado>> "%LOG%") || (echo AVISO: o servico %%s nao foi desativado>> "%LOG%")
)
sc config StorSvc start= demand >nul 2>&1 && (echo Servico StorSvc: manual>> "%LOG%") || (echo AVISO: o servico StorSvc nao ficou em manual>> "%LOG%")
:: Page Combining e compressao de memoria desligados (some o processo "Memory Compression"; com 32 GB nao faz falta).
:: Num PowerShell so (antes eram 2: cada um leva uns 3 segundos para abrir na VM)
powershell -NoProfile -Command "Disable-MMAgent -PageCombining; Disable-MMAgent -MemoryCompression" >nul 2>&1
:: Cache de escrita do disco ligado. CacheIsPowerProtected fica de fora: ele corta a gravacao do cache no disco
:: e uma queda de energia pode corromper o Windows (nao muda FPS nem input).
for /f "tokens=*" %%i in ('reg query "HKLM\SYSTEM\CurrentControlSet\Enum\SCSI" 2^>nul ^| findstr "HKEY"') do (
    for /f "tokens=*" %%a in ('reg query "%%i" 2^>nul ^| findstr "HKEY"') do (
        reg add "%%a\Device Parameters\Disk" /v UserWriteCacheSetting /t REG_DWORD /d 1 /f >nul 2>&1
    )
)
:: PC ou notebook (Renan v10). Power Throttling fica DESLIGADO nos dois (item 11 do LEIA-ME); o Renan religava no notebook.
set "TIPO=PC"
for /f "delims=:{}" %%a in ('powershell -NoProfile -Command "(Get-CimInstance Win32_SystemEnclosure).ChassisTypes"') do (
    for %%n in (8 9 10 11 12 13 14 18 21 30 31 32) do if "%%a"=="%%n" set "TIPO=NOTEBOOK"
)
echo Tipo: %TIPO% >> "%LOG%"
if "%TIPO%"=="NOTEBOOK" (
    reg add "HKLM\SYSTEM\CurrentControlSet\Services\serenum" /v Start /t REG_DWORD /d 3 /f >nul 2>&1
    reg add "HKLM\SYSTEM\CurrentControlSet\Services\sermouse" /v Start /t REG_DWORD /d 3 /f >nul 2>&1
    reg add "HKLM\SYSTEM\CurrentControlSet\Services\serial" /v Start /t REG_DWORD /d 3 /f >nul 2>&1
) else (
    reg add "HKLM\SYSTEM\CurrentControlSet\Services\DisplayEnhancementService" /v Start /t REG_DWORD /d 4 /f >nul 2>&1
    reg add "HKLM\SYSTEM\CurrentControlSet\Services\bam" /v Start /t REG_DWORD /d 4 /f >nul 2>&1
    reg add "HKLM\SYSTEM\CurrentControlSet\Control\Power\PowerThrottling" /v PowerThrottlingOff /t REG_DWORD /d 1 /f >nul 2>&1
)

:: ------------------------------------------------------------------ 7. Rede (Renan v10)
echo - Rede...
>"%PROG%" echo 91 Rede...
for /f "delims=" %%u in ('reg query "HKLM\SYSTEM\CurrentControlSet\Services\NetBT\Parameters\Interfaces" /s /f "NetbiosOptions" 2^>nul ^| findstr "HKEY"') do (
    reg add "%%u" /v NetbiosOptions /t REG_DWORD /d 2 /f >nul 2>&1
)
reg add "HKLM\SYSTEM\CurrentControlSet\Services\NetBT\Parameters" /v EnableLMHOSTS /t REG_DWORD /d 0 /f >nul 2>&1
powershell -NoProfile -Command "Disable-NetAdapterBinding -Name '*' -ComponentID ms_tcpip6, ms_lldp" >nul 2>&1

:: Google Updater desligado (voce pediu; igual a desmarcar no Autoruns): os servicos dele em "Disabled" e as tarefas
:: desabilitadas. O Chrome para de se atualizar sozinho. A tarefa "FiveM OS Limpeza" confere de novo em todo boot,
:: porque instalar ou atualizar o Chrome liga tudo de novo (com outro nome a cada versao).
for /f "tokens=2" %%s in ('sc query state^= all ^| findstr /i /c:"SERVICE_NAME: GoogleUpdater" /c:"SERVICE_NAME: gupdate"') do (
    sc stop "%%s" >nul 2>&1
    sc config "%%s" start= disabled >nul 2>&1
    echo Google Updater: servico %%s desativado>> "%LOG%"
)
for /f "tokens=1 delims=," %%t in ('schtasks /query /fo csv /nh 2^>nul ^| findstr /i /c:"GoogleUpdate"') do (
    schtasks /change /tn %%t /disable >nul 2>&1
    echo Google Updater: tarefa %%~t desabilitada>> "%LOG%"
)

:: Google Platform Experience Helper desmarcado (voce pediu; igual a desmarcar no Autoruns): o ajudante do Chrome que
:: manda notificacoes do Windows para voce usar mais o Chrome. O Chrome funciona normal sem ele. Fica guardado em
:: "AutorunsDisabled", igual o Autoruns faz (marcar de novo no Autoruns volta ao normal). A tarefa "FiveM OS Limpeza"
:: confere de novo em todo boot, porque atualizar o Chrome pode colocar ele de volta.
for %%r in ("HKLM\SOFTWARE\Microsoft\Active Setup\Installed Components" "HKLM\SOFTWARE\WOW6432Node\Microsoft\Active Setup\Installed Components") do (
    for %%f in ("Platform Experience Helper" "PlatformExperienceHelper") do (
        for /f "delims=" %%k in ('reg query %%r /s /f %%f 2^>nul ^| findstr /b /i /c:"HKEY_" ^| findstr /v /i /c:"AutorunsDisabled"') do (
            reg copy "%%k" "%%~r\AutorunsDisabled\%%~nxk" /s /f >nul 2>&1 && reg delete "%%k" /f >nul 2>&1 && echo Google Platform Experience Helper: desmarcado ^(%%~nxk^)>> "%LOG%"
        )
    )
)

:: QoS "Limit reservable bandwidth" habilitado em 0 (voce pediu, igual a foto do gpedit): grava no registro e na
:: Politica de Grupo local, para o gpedit mostrar "Enabled" com 0.
powershell -NoProfile -ExecutionPolicy Bypass -File "%X%qos.ps1" >>"%LOG%" 2>&1

:: ------------------------------------------------------------------ 8. Programas padrao e barra de tarefas
echo - Programas padrao...
>"%PROG%" echo 92 Programas padrao e barra de tarefas...
for %%e in (http https .htm .html .pdf) do "%X%SetUserFTA.exe" %%e ChromeHTML >nul 2>&1
:: Video e musica: Media Player Classic do K-Lite (voce pediu de volta; mesma lista do Renan). So os tipos que o
:: Media Player Classic registrou (esta ISO nao tem o Windows Media Player).
for %%e in (mp4 mp3 mkv wmv wav avi wma m4a mov webm opus) do reg query "HKCR\mplayerc64.%%e" >nul 2>&1 && "%X%SetUserFTA.exe" .%%e mplayerc64.%%e >nul 2>&1
for %%e in (7z gz iso rar tar taz tgz wim esd zip) do "%X%SetUserFTA.exe" .%%e 7-Zip.%%e >nul 2>&1
for %%e in (jpg jpeg png bmp gif tif tiff ico) do "%X%SetUserFTA.exe" .%%e PhotoViewer.FileAssoc.Tiff >nul 2>&1
:: Barra de tarefas: so o Explorador, o Chrome nao vem fixado (FixarTaskbar do Renan, sem o RenanFilgCleaner que nao vem no pacote)
if not exist "%PROGRAMDATA%\provisioning" mkdir "%PROGRAMDATA%\provisioning"
> "%PROGRAMDATA%\provisioning\taskbar_layout.xml" (
echo ^<?xml version="1.0" encoding="utf-8"?^>
echo ^<LayoutModificationTemplate xmlns="http://schemas.microsoft.com/Start/2014/LayoutModification" xmlns:defaultlayout="http://schemas.microsoft.com/Start/2014/FullDefaultLayout" xmlns:start="http://schemas.microsoft.com/Start/2014/StartLayout" xmlns:taskbar="http://schemas.microsoft.com/Start/2014/TaskbarLayout" Version="1"^>
echo   ^<CustomTaskbarLayoutCollection PinListPlacement="Replace"^>
echo     ^<defaultlayout:TaskbarLayout^>
echo       ^<taskbar:TaskbarPinList^>
echo         ^<taskbar:DesktopApp DesktopApplicationID="Microsoft.Windows.Explorer" /^>
echo       ^</taskbar:TaskbarPinList^>
echo     ^</defaultlayout:TaskbarLayout^>
echo   ^</CustomTaskbarLayoutCollection^>
echo ^</LayoutModificationTemplate^>
)
reg add "HKLM\SOFTWARE\Policies\Microsoft\Windows\Explorer" /v StartLayoutFile /t REG_EXPAND_SZ /d "%PROGRAMDATA%\provisioning\taskbar_layout.xml" /f >nul 2>&1
reg add "HKLM\SOFTWARE\Policies\Microsoft\Windows\Explorer" /v LockedStartLayout /t REG_DWORD /d 1 /f >nul 2>&1
:: No proximo login destrava (igual ao FixMenuIniciar do Renan, mas sem pedir permissao)
reg add "HKLM\Software\Microsoft\Windows\CurrentVersion\RunOnce" /v FiveMDestravarIniciar /t REG_SZ /d "reg add \"HKLM\SOFTWARE\Policies\Microsoft\Windows\Explorer\" /v LockedStartLayout /t REG_DWORD /d 0 /f" /f >nul 2>&1

:: Esconde os runtimes da lista de programas (Renan)
for %%k in ("WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\{710f4c1c-cc18-4c49-8cbf-51240c89a1a2}" "Microsoft\Windows\CurrentVersion\Uninstall\{ad8a2fa1-06e7-4b0d-927d-6e54b3d31028}" "WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\{9BE518E6-ECC6-35A9-88E4-87755C07200F}" "Microsoft\Windows\CurrentVersion\Uninstall\{5FCE6D76-F5DC-37AB-B2B8-22AB8CEDB1D4}" "WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\{F0C3E5D1-1ADE-321E-8167-68EF0DE699A5}" "Microsoft\Windows\CurrentVersion\Uninstall\{1D8E6291-B0D5-35EC-8441-6616F567A0F7}" "WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\{33d1fd90-4274-48a1-9bc1-97e33d9c2d6f}" "WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\{ca67548a-5ebe-413a-b50c-4b9ceb6d66c6}" "Microsoft\Windows\CurrentVersion\Uninstall\{37B8F9C7-03FB-3253-8781-2517C99D7C00}" "Microsoft\Windows\CurrentVersion\Uninstall\{CF2BEA3C-26EA-32F8-AA9B-331F7E34BA97}" "WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\{9dff3540-fc85-4ed5-ac84-9e3c7fd8bece}" "WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\{042d26ef-3dbe-4c25-95d3-4c1b11b235a7}" "WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\{47109d57-d746-4f8b-9618-ed6a17cc922b}" "WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\{5af95fd8-a22e-458f-acee-c61bd787178e}") do (
    reg add "HKLM\SOFTWARE\%%~k" /v SystemComponent /t REG_DWORD /d 1 /f >nul 2>&1
)
:: Atalhos soltos no Menu Iniciar (Renan)
set "SM=%PROGRAMDATA%\Microsoft\Windows\Start Menu\Programs"
move "%SM%\K-Lite Codec Pack\Media Player Classic.lnk" "%SM%\" >nul 2>&1
rmdir /s /q "%SM%\K-Lite Codec Pack" >nul 2>&1
move "%SM%\7-Zip\7-Zip File Manager.lnk" "%SM%\" >nul 2>&1
rmdir /s /q "%SM%\7-Zip" >nul 2>&1

:: ------------------------------------------------------------------ 8b. Limpeza automatica
echo - Limpeza automatica de lixo...
>"%PROG%" echo 93 Limpeza automatica de lixo...
if not exist "%SYSTEMROOT%\FiveMApps" mkdir "%SYSTEMROOT%\FiveMApps"
:: Limpeza automatica de lixo toda vez que o PC liga ou reinicia: temporarios e relatorios de erro. Tambem desliga
:: de novo o Google Updater e o Google Platform Experience Helper (voce pediu), que o Chrome religa ao se atualizar.
copy /y "%X%limpeza.cmd" "%SYSTEMROOT%\FiveMApps\limpeza.cmd" >nul 2>&1
schtasks /create /tn "FiveM OS Limpeza" /sc onstart /ru SYSTEM /rl highest /tr "cmd.exe /c %SYSTEMROOT%\FiveMApps\limpeza.cmd" /f >nul 2>&1
:: o schtasks cria a tarefa so para a tomada: no notebook na bateria ela nao rodava. Agora roda nos dois (tarefas.ps1, abaixo).
:: MSI mode na placa de video (voce pediu menos atraso): so onde a placa suporta e ainda estava desligado. Roda em
:: todo boot como SYSTEM, porque instalar ou atualizar o driver de video pode voltar o valor. Vale no boot seguinte.
>"%PROG%" echo 93 MSI mode na placa de video...
copy /y "%X%msi.ps1" "%SYSTEMROOT%\FiveMApps\msi.ps1" >nul 2>&1
schtasks /create /tn "FiveM OS MSI" /sc onstart /ru SYSTEM /rl highest /tr "powershell.exe -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File %SYSTEMROOT%\FiveMApps\msi.ps1" /f >nul 2>&1
schtasks /run /tn "FiveM OS MSI" >nul 2>&1
schtasks /query /tn "FiveM OS MSI" >nul 2>&1 && (echo MSI mode: tarefa "FiveM OS MSI" criada>> "%LOG%") || (echo AVISO: a tarefa "FiveM OS MSI" nao foi criada>> "%LOG%")
:: As 3 tarefas abaixo sao criadas pelo tarefas.ps1, num PowerShell so (voce pediu a instalacao mais rapida: antes eram
:: 6 PowerShell, um depois do outro, e cada um leva uns 3 segundos so para abrir na VM). Ele tambem poe a "FiveM OS
:: Limpeza" para rodar na bateria (o schtasks cria a tarefa so para a tomada). Todas como SYSTEM e escondidas.
:: - Steam, Discord, Spotify e Rockstar Games Launcher NAO abrem sozinhos com o Windows (voce pediu). Conferido a cada
::   login (tarefa "FiveM OS Inicializacao"). Eles continuam abrindo normal quando voce clica. Ja fica marcado agora.
:: - Rede (voce pediu; igual a LEET): Nagle desligado em todas as interfaces e a economia de energia da placa de rede de
::   cabo desligada (EEE, Green Ethernet e as outras do driver, e "Permitir que o computador desligue este dispositivo").
::   Roda em todo boot (tarefa "FiveM OS Rede"), porque placa nova ou driver novo (o da Realtek, por exemplo) voltam os
::   valores ao padrao. Ja roda agora e o resultado vai para este log; o que muda na placa vale no boot seguinte.
:: - USB sem economia de energia (voce pediu; igual a LEET): os valores de economia de energia de cada aparelho USB
::   (teclado, mouse, hubs, headset...) e dos controladores USB no registro em 0, so onde o driver criou eles, e o "Allow
::   the computer to turn off this device" dos controladores USB desmarcado. Esse "Allow" nos aparelhos USB e a
::   suspensao seletiva no plano de energia a ISO ja faz (ajustes-fps.ps1 e entrada.ps1). O acordar o PC pelo teclado e
::   pelo mouse fica como esta. Roda em todo boot (tarefa "FiveM OS USB"; aparelho novo, ou o mesmo em outra porta, vem
::   com a economia ligada). Ja roda agora; vale no boot seguinte (o fim da instalacao ja reinicia).
>"%PROG%" echo 93 Steam, Discord, Spotify e Rockstar sem abrir sozinhos, rede e USB...
copy /y "%X%inicializacao.ps1" "%SYSTEMROOT%\FiveMApps\inicializacao.ps1" >nul 2>&1
copy /y "%X%rede.ps1" "%SYSTEMROOT%\FiveMApps\rede.ps1" >nul 2>&1
copy /y "%X%usb.ps1" "%SYSTEMROOT%\FiveMApps\usb.ps1" >nul 2>&1
powershell -NoProfile -ExecutionPolicy Bypass -File "%X%tarefas.ps1" >>"%LOG%" 2>&1
:: o USB roda como SYSTEM pela tarefa: espera ate 60 s para por o resultado neste log
for /l %%i in (1,1,60) do if not exist "%SYSTEMROOT%\FiveMApps\usb-resumo.txt" ping -n 2 127.0.0.1 >nul
ping -n 2 127.0.0.1 >nul
if exist "%SYSTEMROOT%\FiveMApps\usb-resumo.txt" (type "%SYSTEMROOT%\FiveMApps\usb-resumo.txt">> "%LOG%") else (echo AVISO: o USB sem economia de energia nao terminou a tempo, o proximo boot faz de novo>> "%LOG%")

:: ------------------------------------------------------------------ 8c. Barra de tarefas, papel de parede e segundo plano
echo - Barra de tarefas, papel de parede e apps em segundo plano...
>"%PROG%" echo 94 Barra de tarefas, papel de parede e segundo plano...
:: Botao "Reunir agora" (Meet Now) escondido
reg add "HKCU\Software\Microsoft\Windows\CurrentVersion\Policies\Explorer" /v HideSCAMeetNow /t REG_DWORD /d 1 /f >nul 2>&1
reg add "HKLM\Software\Microsoft\Windows\CurrentVersion\Policies\Explorer" /v HideSCAMeetNow /t REG_DWORD /d 1 /f >nul 2>&1
:: Papel de parede: cor solida preta
reg add "HKCU\Control Panel\Desktop" /v WallPaper /t REG_SZ /d "" /f >nul 2>&1
reg add "HKCU\Control Panel\Colors" /v Background /t REG_SZ /d "0 0 0" /f >nul 2>&1
reg add "HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Wallpapers" /v BackgroundType /t REG_DWORD /d 1 /f >nul 2>&1
del /f /q "%APPDATA%\Microsoft\Windows\Themes\TranscodedWallpaper" >nul 2>&1
:: Apps em segundo plano: a chave geral vem desligada, na secao 9. Aqui eles tambem ficam desligados um por um,
:: menos o "Windows Feature Experience Pack" do Win+Shift+S, para o caso de alguem ligar a chave geral de novo.
:: So os apps que existem nesta ISO (o Corrigir-ISO tira os apps da Store: Fotos, Xbox, Camera, Calculadora...).
for %%a in (windows.immersivecontrolpanel_cw5n1h2txyewy Microsoft.Windows.SecHealthUI_cw5n1h2txyewy Microsoft.MicrosoftEdge_8wekyb3d8bbwe Microsoft.Windows.ContentDeliveryManager_cw5n1h2txyewy) do (
    reg add "HKCU\Software\Microsoft\Windows\CurrentVersion\BackgroundAccessApplications\%%a" /v Disabled /t REG_DWORD /d 1 /f >nul 2>&1
    reg add "HKCU\Software\Microsoft\Windows\CurrentVersion\BackgroundAccessApplications\%%a" /v DisabledByUser /t REG_DWORD /d 1 /f >nul 2>&1
)

:: ------------------------------------------------------------------ 9. Garante as correcoes da ISO (por ultimo, para nada acima desfazer)
echo - Conferindo Menu Iniciar, pesquisa, segundo plano, print, cores, modo de energia e indexador...
>"%PROG%" echo 95 Conferindo Menu Iniciar, pesquisa, print, cores, energia e indexador...
:: Pesquisa do Iniciar
reg delete "HKLM\SOFTWARE\Policies\Microsoft\Windows\AppPrivacy" /v LetAppsRunInBackground /f >nul 2>&1
:: Apps em segundo plano: chave geral desligada, voce pediu. A pesquisa do Iniciar tem a chave dela, que fica ligada.
reg add "HKCU\Software\Microsoft\Windows\CurrentVersion\BackgroundAccessApplications" /v GlobalUserDisabled /t REG_DWORD /d 1 /f >nul 2>&1
reg add "HKCU\Software\Microsoft\Windows\CurrentVersion\Search" /v BackgroundAppGlobalToggle /t REG_DWORD /d 1 /f >nul 2>&1
reg add "HKCU\Software\Microsoft\Windows\CurrentVersion\Search" /v BingSearchEnabled /t REG_DWORD /d 0 /f >nul 2>&1
reg add "HKCU\Software\Microsoft\Windows\CurrentVersion\Search" /v SearchboxTaskbarMode /t REG_DWORD /d 0 /f >nul 2>&1
reg add "HKCU\Control Panel\Desktop" /v MenuShowDelay /t REG_SZ /d 0 /f >nul 2>&1
set "BUSCA=%SYSTEMROOT%\SystemApps\Microsoft.Windows.Search_cw5n1h2txyewy"
if exist "%BUSCA%\SearchApp.exe.off" if not exist "%BUSCA%\SearchApp.exe" ren "%BUSCA%\SearchApp.exe.off" SearchApp.exe
:: Print (Win+Shift+S): servico da area de transferencia. As notificacoes ficam desligadas, o print continua copiando.
reg add "HKLM\SYSTEM\CurrentControlSet\Services\cbdhsvc" /v Start /t REG_DWORD /d 3 /f >nul 2>&1
:: Modo de energia "Best performance" (Settings, System, Power and sleep). A ISO ja vem assim; aqui garante pelo
:: mesmo caminho das Configuracoes (a chave do registro e protegida: gravar direto nao muda nada com o Windows ligado).
:: Vale com o plano promax, que a tarefa WindowsUltraLite-PlanoEnergia ativa em todo boot e login.
powercfg /setactive 68929614-24ca-47d8-add0-58c3a8f1066b >nul 2>&1
powershell -NoProfile -Command "Add-Type -Namespace FiveM -Name Energia -MemberDefinition '[DllImport(\"powrprof.dll\")] public static extern uint PowerSetActiveOverlayScheme(Guid g);'; 'Modo de energia Best performance (0 = ok): ' + [FiveM.Energia]::PowerSetActiveOverlayScheme([Guid]'ded574b5-45a0-4f42-8737-46345c09c238')" >>"%LOG%" 2>&1
:: Indexador da pesquisa LIGADO (voce pediu de volta: sem ele a pesquisa nao achava os apps instalados depois).
:: Padrao do Windows: automatico (atraso). A ISO ja vem assim; aqui garante e ja liga ele, para indexar os apps.
sc config WSearch start= delayed-auto >nul 2>&1
sc start WSearch >nul 2>&1
:: Sem o aviso "Security and Maintenance - Turn on Windows Security Center service" (o Defender foi tirado)
reg add "HKCU\Software\Microsoft\Windows\CurrentVersion\Notifications\Settings\Windows.SystemToast.SecurityAndMaintenance" /v Enabled /t REG_DWORD /d 0 /f >nul 2>&1
:: Cores: azul padrao, "Automatically pick", "Start, taskbar..." e "Title bars..." desmarcados
reg add "HKCU\Control Panel\Desktop" /v AutoColorization /t REG_DWORD /d 0 /f >nul 2>&1
reg add "HKCU\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize" /v ColorPrevalence /t REG_DWORD /d 0 /f >nul 2>&1
reg add "HKCU\Software\Microsoft\Windows\DWM" /v ColorPrevalence /t REG_DWORD /d 0 /f >nul 2>&1
reg add "HKCU\Software\Microsoft\Windows\DWM" /v AccentColor /t REG_DWORD /d 0xffd77800 /f >nul 2>&1
reg add "HKCU\Software\Microsoft\Windows\DWM" /v ColorizationColor /t REG_DWORD /d 0xc40078d7 /f >nul 2>&1
reg add "HKCU\Software\Microsoft\Windows\DWM" /v ColorizationAfterglow /t REG_DWORD /d 0xc40078d7 /f >nul 2>&1
reg add "HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Accent" /v AccentColorMenu /t REG_DWORD /d 0xffd77800 /f >nul 2>&1
reg add "HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Accent" /v StartColorMenu /t REG_DWORD /d 0xff9e5a00 /f >nul 2>&1
reg add "HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Accent" /v AccentPalette /t REG_BINARY /d a6d8ff0076b9ed00429ce3000078d700005a9e000042750000264200f7630c00 /f >nul 2>&1

:: ------------------------------------------------------------------ 10. Limpeza e reinicio
echo - Limpando...
>"%PROG%" echo 96 Limpando...
takeown /F "%SYSTEMDRIVE%\Windows.old" /A /R /D Y >nul 2>&1
icacls "%SYSTEMDRIVE%\Windows.old" /grant Administrators:F /T >nul 2>&1
rd /s /q "%SYSTEMDRIVE%\Windows.old" >nul 2>&1
echo - Esperando instaladores terminarem...
>"%PROG%" echo 96 Esperando os instaladores terminarem...
powershell -NoProfile -Command "$fim=(Get-Date).AddMinutes(10); while ((Get-Process msiexec,TiWorker,K-Lite*,Spotify-Lite -ErrorAction SilentlyContinue | Where-Object { $_.ProcessName -ne 'msiexec' -or $_.SessionId -ne 0 }) -and (Get-Date) -lt $fim) { Start-Sleep 5 }" >nul 2>&1
echo Fim: %date% %time% >> "%LOG%"
echo.
echo ==========================================================================
echo    Pronto! O setup.ps1 termina o resto e reinicia o PC.
echo ==========================================================================
:: Sem reinicio aqui: o setup.ps1 (que chamou este) reinicia no final dele
echo ok> "%SYSTEMROOT%\FiveMExtras-ok.txt"
:: Apaga os instaladores (a pasta inteira) depois de sair
start "" /b cmd /c "ping -n 4 127.0.0.1 >nul & rd /s /q "%X:~0,-1%""
exit
