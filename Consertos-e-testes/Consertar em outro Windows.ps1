# ===========================================================
#  Conserta: Menu Iniciar (sem delay + pesquisa) e Print (Win+Shift+S)
#  Rodar como ADMINISTRADOR no PowerShell:
#    Set-ExecutionPolicy -Scope Process Bypass -Force; & ".\Consertar em outro Windows.ps1"
# ===========================================================

if (-not ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    Write-Host "Abra o PowerShell como ADMINISTRADOR e rode de novo." -ForegroundColor Red
    exit 1
}

Write-Host "Criando ponto de restauracao (seguranca)..." -ForegroundColor Cyan
try { Enable-ComputerRestore -Drive "C:\" -ErrorAction SilentlyContinue; Checkpoint-Computer -Description "Antes do conserto Iniciar/Print" -RestorePointType MODIFY_SETTINGS -ErrorAction Stop } catch { Write-Host "  (nao deu pra criar ponto de restauracao, seguindo)" }

function Set-Reg($path, $name, $value, $type = "DWord") {
    if (-not (Test-Path $path)) { New-Item -Path $path -Force | Out-Null }
    Set-ItemProperty -Path $path -Name $name -Value $value -Type $type -Force
}
function Remove-Reg($path, $name) {
    if (Test-Path $path) { Remove-ItemProperty -Path $path -Name $name -ErrorAction SilentlyContinue }
}

# -----------------------------------------------------------
# 1) MENU INICIAR SEM DELAY
# -----------------------------------------------------------
Write-Host "`n[1/3] Tirando o delay do Menu Iniciar..." -ForegroundColor Cyan
Set-Reg "HKCU:\Control Panel\Desktop" "MenuShowDelay" "0" "String"
Set-Reg "HKCU:\Control Panel\Desktop\WindowMetrics" "MinAnimate" "0" "String"
Set-Reg "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced" "TaskbarAnimations" 0
Set-Reg "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\VisualEffects" "VisualFXSetting" 3
# Desliga "Efeitos de animacao" (Configuracoes > Acessibilidade > Efeitos visuais)
Add-Type -TypeDefinition @"
using System; using System.Runtime.InteropServices;
public class SPI { [DllImport("user32.dll")] public static extern bool SystemParametersInfo(uint a, uint b, IntPtr c, uint d); }
"@
[SPI]::SystemParametersInfo(0x1043, 0, [IntPtr]::Zero, 3) | Out-Null   # SPI_SETCLIENTAREAANIMATION = off
# Tira recomendacoes/anuncios que deixam o Iniciar lento
Set-Reg "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced" "Start_IrisRecommendations" 0
Set-Reg "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced" "Start_AccountNotifications" 0

# -----------------------------------------------------------
# 2) PESQUISA DO MENU INICIAR
# -----------------------------------------------------------
Write-Host "`n[2/3] Consertando a pesquisa..." -ForegroundColor Cyan

# Servico Windows Search (debloaters costumam desativar)
Set-Service -Name WSearch -StartupType Automatic -ErrorAction SilentlyContinue
Start-Service -Name WSearch -ErrorAction SilentlyContinue

# Remove politicas que bloqueiam a pesquisa
$pol = "HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Search"
foreach ($n in "DisableSearch","AllowSearchToUseLocation","PreventIndexingOutlook","PreventIndexOnBattery","AllowCloudSearch") { Remove-Reg $pol $n }
Remove-Reg "HKCU:\Software\Policies\Microsoft\Windows\Explorer" "DisableSearchBoxSuggestions"
Remove-Reg "HKLM:\SOFTWARE\Policies\Microsoft\Windows\Explorer" "DisableSearchBoxSuggestions"
Remove-Reg "HKCU:\Software\Policies\Microsoft\Windows\Explorer" "NoSearchBox"
Remove-Reg "HKCU:\Software\Microsoft\Windows\CurrentVersion\Policies\Explorer" "NoFind"
Remove-Reg "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\Explorer" "NoFind"
# Deixa a pesquisa so local (rapida) mas FUNCIONANDO
Set-Reg "HKCU:\Software\Microsoft\Windows\CurrentVersion\Search" "BingSearchEnabled" 0
Set-Reg "HKCU:\Software\Microsoft\Windows\CurrentVersion\Search" "CortanaConsent" 0
Set-Reg "HKCU:\Software\Microsoft\Windows\CurrentVersion\SearchSettings" "IsDynamicSearchBoxEnabled" 0
# Icone de pesquisa visivel na barra (1 = icone)
Set-Reg "HKCU:\Software\Microsoft\Windows\CurrentVersion\Search" "SearchboxTaskbarMode" 1

# Re-registra os pacotes do Iniciar e da Pesquisa
$pkgs = "MicrosoftWindows.Client.CBS","Microsoft.Windows.StartMenuExperienceHost","Microsoft.Windows.Search","Microsoft.Windows.ShellExperienceHost","MicrosoftWindows.Client.Core"
foreach ($p in $pkgs) {
    Get-AppxPackage -AllUsers -Name $p -ErrorAction SilentlyContinue | ForEach-Object {
        Write-Host "  Re-registrando $($_.Name)"
        Add-AppxPackage -DisableDevelopmentMode -Register "$($_.InstallLocation)\AppxManifest.xml" -ErrorAction SilentlyContinue
    }
}

# Reconstroi o indice de pesquisa
Write-Host "  Reconstruindo indice de pesquisa..."
Stop-Service WSearch -Force -ErrorAction SilentlyContinue
Set-Reg "HKLM:\SOFTWARE\Microsoft\Windows Search" "SetupCompletedSuccessfully" 0
Start-Service WSearch -ErrorAction SilentlyContinue

# -----------------------------------------------------------
# 3) PRINT (Win+Shift+S) COPIAR PRA AREA DE TRANSFERENCIA
# -----------------------------------------------------------
Write-Host "`n[3/3] Consertando o print / area de transferencia..." -ForegroundColor Cyan

# Servico da area de transferencia (cbdhsvc) - se estiver desativado, o print NAO copia
Set-Reg "HKLM:\SYSTEM\CurrentControlSet\Services\cbdhsvc" "Start" 3
Get-Service "cbdhsvc_*" -ErrorAction SilentlyContinue | Start-Service -ErrorAction SilentlyContinue

# Remove politicas que bloqueiam clipboard
foreach ($n in "AllowClipboardHistory","AllowCrossDeviceClipboard") { Remove-Reg "HKLM:\SOFTWARE\Policies\Microsoft\Windows\System" $n }
# Liga o historico (Win+V) - ajuda a achar o print
Set-Reg "HKCU:\Software\Microsoft\Clipboard" "EnableClipboardHistory" 1

# Libera atalhos desativados (Win+S, Win+Shift+S)
Remove-Reg "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced" "DisabledHotkeys"
Remove-Reg "HKCU:\Software\Microsoft\Windows\CurrentVersion\Policies\Explorer" "NoWinKeys"

# Tecla PrintScreen abre a ferramenta de captura
Set-Reg "HKCU:\Control Panel\Keyboard" "PrintScreenKeyForSnippingEnabled" 1

# Notificacoes da Ferramenta de Captura (pra clicar e editar/salvar o print)
Set-Reg "HKCU:\Software\Microsoft\Windows\CurrentVersion\PushNotifications" "ToastEnabled" 1
Remove-Reg "HKCU:\Software\Microsoft\Windows\CurrentVersion\Notifications\Settings\Microsoft.ScreenSketch_8wekyb3d8bbwe!App" "Enabled"

# Ferramenta de Captura instalada? Se nao, reinstala
$snip = Get-AppxPackage -Name Microsoft.ScreenSketch -ErrorAction SilentlyContinue
if (-not $snip) {
    Write-Host "  Ferramenta de Captura NAO esta instalada. Instalando via winget..." -ForegroundColor Yellow
    winget install --id 9MZ95KL8MR0L --source msstore --accept-package-agreements --accept-source-agreements
} else {
    Write-Host "  Re-registrando Ferramenta de Captura"
    Add-AppxPackage -DisableDevelopmentMode -Register "$($snip.InstallLocation)\AppxManifest.xml" -ErrorAction SilentlyContinue
}

# -----------------------------------------------------------
Write-Host "`nReiniciando Explorer..." -ForegroundColor Cyan
Stop-Process -Name StartMenuExperienceHost, SearchHost, ShellExperienceHost -Force -ErrorAction SilentlyContinue
Stop-Process -Name explorer -Force -ErrorAction SilentlyContinue
Start-Sleep 2
if (-not (Get-Process explorer -ErrorAction SilentlyContinue)) { Start-Process explorer }

Write-Host "`nPRONTO! REINICIE o PC pra aplicar tudo." -ForegroundColor Green
Write-Host "A pesquisa pode demorar uns minutos pra achar tudo enquanto o indice reconstroi."
