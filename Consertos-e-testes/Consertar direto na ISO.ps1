# ===========================================================
#  Modifica a fivem.iso: Iniciar sem delay, pesquisa funcionando,
#  print (Win+Shift+S) copiando pra area de transferencia.
#
#  Rodar no PowerShell como ADMINISTRADOR:
#    Set-ExecutionPolicy -Scope Process Bypass -Force
#    & ".\Consertar direto na ISO.ps1" -Iso "C:\Users\VOCE\Downloads\fivem.iso"
#
#  Precisa de ~15 GB livres no C: e do "Oscdimg" (Windows ADK,
#  so a parte "Deployment Tools") pra gerar a ISO nova no final.
# ===========================================================
param(
    [Parameter(Mandatory = $true)][string]$Iso,
    [string]$Work = "C:\ISO_work",
    [string]$Saida = ""
)
$ErrorActionPreference = "Stop"

if (-not ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    Write-Host "Abra o PowerShell como ADMINISTRADOR." -ForegroundColor Red; exit 1
}
$Iso = (Resolve-Path $Iso).Path
if (-not $Saida) { $Saida = Join-Path (Split-Path $Iso) "fivem-corrigida.iso" }

$src   = "$Work\iso"
$mount = "$Work\mount"

# --- localizar oscdimg cedo, pra nao trabalhar a toa ---
$oscdimg = Get-ChildItem "C:\Program Files (x86)\Windows Kits\*\Assessment and Deployment Kit\Deployment Tools\amd64\Oscdimg\oscdimg.exe" -ErrorAction SilentlyContinue | Select-Object -First 1 -ExpandProperty FullName
if (-not $oscdimg) {
    Write-Host "Oscdimg nao encontrado. Instale o Windows ADK marcando so 'Deployment Tools':" -ForegroundColor Yellow
    Write-Host "  winget install Microsoft.WindowsADK" -ForegroundColor Yellow
    Write-Host "Depois rode este script de novo." -ForegroundColor Yellow
    exit 1
}

# --- 1. copiar conteudo da ISO ---
Write-Host "`n[1/6] Extraindo a ISO..." -ForegroundColor Cyan
if (Test-Path $Work) { Write-Host "Pasta $Work ja existe. Apague ela antes de rodar." -ForegroundColor Red; exit 1 }
New-Item -ItemType Directory -Path $src, $mount | Out-Null
$img = Mount-DiskImage -ImagePath $Iso -PassThru
$letra = ($img | Get-Volume).DriveLetter
robocopy "$($letra):\" $src /E /NFL /NDL /NJH /NJS | Out-Null
Dismount-DiskImage -ImagePath $Iso | Out-Null
attrib -r "$src\*.*" /s /d | Out-Null

# --- 2. install.esd -> install.wim, se precisar ---
$wim = "$src\sources\install.wim"
$esd = "$src\sources\install.esd"
if (-not (Test-Path $wim) -and (Test-Path $esd)) {
    Write-Host "[2/6] Convertendo install.esd para install.wim (demora)..." -ForegroundColor Cyan
    $idx = (Get-WindowsImage -ImagePath $esd).ImageIndex
    foreach ($i in $idx) {
        dism /Export-Image /SourceImageFile:$esd /SourceIndex:$i /DestinationImageFile:$wim /Compress:max /CheckIntegrity | Out-Null
    }
    Remove-Item $esd -Force
} elseif (-not (Test-Path $wim)) {
    Write-Host "Nao achei install.wim nem install.esd em \sources. ISO estranha, parando." -ForegroundColor Red; exit 1
}

# --- arquivos que vao dentro da imagem ---
# Script que roda 1x no primeiro login de cada usuario
$primeiroLogin = @'
# Roda no primeiro login: re-registra o Menu Iniciar e a Pesquisa
$pkgs = "MicrosoftWindows.Client.CBS","Microsoft.Windows.StartMenuExperienceHost","Microsoft.Windows.Search"
foreach ($p in $pkgs) {
  Get-AppxPackage -Name $p -ErrorAction SilentlyContinue | ForEach-Object {
    Add-AppxPackage -DisableDevelopmentMode -Register "$($_.InstallLocation)\AppxManifest.xml" -ErrorAction SilentlyContinue
  }
}
Stop-Process -Name StartMenuExperienceHost, SearchHost -Force -ErrorAction SilentlyContinue
'@

# --- 3..5. aplicar em cada edicao do Windows dentro da ISO ---
$edicoes = Get-WindowsImage -ImagePath $wim
foreach ($e in $edicoes) {
    Write-Host "`n[3/6] Montando edicao $($e.ImageIndex): $($e.ImageName)" -ForegroundColor Cyan
    dism /Mount-Image /ImageFile:$wim /Index:$($e.ImageIndex) /MountDir:$mount | Out-Null
    if ($LASTEXITCODE -ne 0) { throw "Falha ao montar edicao $($e.ImageIndex)" }

    try {
        # Diagnostico: a ISO removeu componentes de verdade?
        $faltando = @()
        if (-not (Test-Path "$mount\Windows\System32\SearchIndexer.exe")) { $faltando += "Windows Search (SearchIndexer.exe)" }
        if (-not (Get-ChildItem "$mount\Windows\SystemApps" -Filter "*StartMenuExperienceHost*" -ErrorAction SilentlyContinue) -and
            -not (Get-ChildItem "$mount\Windows\SystemApps" -Filter "MicrosoftWindows.Client.CBS*" -ErrorAction SilentlyContinue)) { $faltando += "Menu Iniciar (SystemApps)" }
        if (-not (Get-ChildItem "$mount\Program Files\WindowsApps" -Filter "Microsoft.ScreenSketch*" -ErrorAction SilentlyContinue)) { $faltando += "Ferramenta de Captura (vai ser instalada no 1o login via winget)" }
        if ($faltando) { Write-Host "  Componentes REMOVIDOS por essa ISO:`n   - $($faltando -join "`n   - ")" -ForegroundColor Yellow }

        Write-Host "[4/6] Aplicando correcoes no registro da imagem..." -ForegroundColor Cyan
        reg load HKLM\OFF_SYS "$mount\Windows\System32\config\SYSTEM"   | Out-Null
        reg load HKLM\OFF_SW  "$mount\Windows\System32\config\SOFTWARE" | Out-Null
        reg load HKLM\OFF_DEF "$mount\Users\Default\NTUSER.DAT"         | Out-Null

        $snip = "Microsoft.ScreenSketch_8wekyb3d8bbwe"
        $cmds = @(
            # ===== MENU INICIAR SEM DELAY =====
            'add "HKLM\OFF_DEF\Control Panel\Desktop" /v MenuShowDelay /t REG_SZ /d 0 /f',
            'add "HKLM\OFF_DEF\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced" /v TaskbarAnimations /t REG_DWORD /d 0 /f',

            # ===== PESQUISA NO MENU INICIAR =====
            'add "HKLM\OFF_SYS\ControlSet001\Services\WSearch" /v Start /t REG_DWORD /d 2 /f',
            'add "HKLM\OFF_SYS\ControlSet001\Services\WSearch" /v DelayedAutostart /t REG_DWORD /d 1 /f',
            'delete "HKLM\OFF_SW\Policies\Microsoft\Windows\Windows Search" /v DisableSearch /f',
            'delete "HKLM\OFF_SW\Policies\Microsoft\Windows\Explorer" /v DisableSearchBoxSuggestions /f',
            'delete "HKLM\OFF_SW\Microsoft\Windows\CurrentVersion\Policies\Explorer" /v NoFind /f',
            'delete "HKLM\OFF_DEF\Software\Policies\Microsoft\Windows\Explorer" /v DisableSearchBoxSuggestions /f',
            'delete "HKLM\OFF_DEF\Software\Microsoft\Windows\CurrentVersion\Policies\Explorer" /v NoFind /f',
            'add "HKLM\OFF_DEF\Software\Microsoft\Windows\CurrentVersion\RunOnce" /v ConsertoIniciar /t REG_SZ /d "powershell.exe -NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File C:\Windows\Setup\Scripts\primeiro-login.ps1" /f',

            # ===== PRINT (Win+Shift+S) COPIAR =====
            # Servico da area de transferencia
            'add "HKLM\OFF_SYS\ControlSet001\Services\cbdhsvc" /v Start /t REG_DWORD /d 3 /f',
            'add "HKLM\OFF_SYS\ControlSet001\Services\cbdhsvc" /v UserServiceFlags /t REG_DWORD /d 3 /f',
            # So a Ferramenta de Captura pode rodar em segundo plano (o resto continua bloqueado)
            "add `"HKLM\OFF_SW\Policies\Microsoft\Windows\AppPrivacy`" /v LetAppsRunInBackground_ForceAllowTheseApps /t REG_MULTI_SZ /d $snip /f",
            "delete `"HKLM\OFF_SW\Policies\Microsoft\Windows\AppPrivacy`" /v LetAppsRunInBackground_ForceDenyTheseApps /f",
            "add `"HKLM\OFF_DEF\Software\Microsoft\Windows\CurrentVersion\BackgroundAccessApplications\$snip`" /v Disabled /t REG_DWORD /d 0 /f",
            "add `"HKLM\OFF_DEF\Software\Microsoft\Windows\CurrentVersion\BackgroundAccessApplications\$snip`" /v DisabledByUser /t REG_DWORD /d 0 /f"
        )
        # (delete de valor que nao existe so falha em silencio, e normal)
        foreach ($c in $cmds) { Start-Process reg.exe -ArgumentList $c -Wait -WindowStyle Hidden }
        $ok = (Get-ItemProperty "HKLM:\OFF_DEF\Control Panel\Desktop" -Name MenuShowDelay -ErrorAction SilentlyContinue).MenuShowDelay
        if ($ok -ne "0") { throw "As alteracoes no registro da imagem nao foram aplicadas" }

        $scripts = "$mount\Windows\Setup\Scripts"
        New-Item -ItemType Directory -Force -Path $scripts | Out-Null
        Set-Content -Path "$scripts\primeiro-login.ps1" -Value $primeiroLogin -Encoding UTF8
    }
    finally {
        [gc]::Collect(); Start-Sleep 2
        foreach ($h in "OFF_SYS","OFF_SW","OFF_DEF") { cmd /c "reg unload HKLM\$h >nul 2>&1" }
    }

    Write-Host "[5/6] Salvando edicao $($e.ImageIndex)..." -ForegroundColor Cyan
    dism /Unmount-Image /MountDir:$mount /Commit | Out-Null
    if ($LASTEXITCODE -ne 0) { dism /Unmount-Image /MountDir:$mount /Discard | Out-Null; throw "Falha ao salvar edicao $($e.ImageIndex)" }
}

# --- 6. gerar a ISO nova ---
Write-Host "`n[6/6] Gerando $Saida ..." -ForegroundColor Cyan
$boot = "2#p0,e,b$src\boot\etfsboot.com#pEF,e,b$src\efi\microsoft\boot\efisys.bin"
& $oscdimg -m -o -u2 -udfver102 -l"FIVEM_FIX" "-bootdata:$boot" $src $Saida
if ($LASTEXITCODE -ne 0) { throw "oscdimg falhou" }

Write-Host "`nPRONTO! ISO nova: $Saida" -ForegroundColor Green
Write-Host "Pode apagar a pasta $Work depois de testar."
