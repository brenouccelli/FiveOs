#Requires -RunAsAdministrator
# SALVAR A ISO DO PEN DRIVE - gera de novo a "Fivem OS v2.iso" a partir do pen drive de instalacao.
# O Rufus (e os programas parecidos) nao guarda a ISO no pen drive: ele espalha os arquivos dela (boot, efi, sources,
# setup.exe...). Este script copia esses arquivos para C:\ISO_pendrive e gera a ISO de novo com o oscdimg, do mesmo
# jeito que o Corrigir-ISO gera no final (boot pela BIOS e pelo UEFI). O pen drive nao e alterado.
# A ISO sai em Downloads. Se faltar o oscdimg (o "Deployment Tools" do Windows ADK), ele baixa e instala sozinho, como
# o Corrigir-ISO faz.
param([string]$Nome = 'Fivem OS v2.iso', [string]$Work = 'C:\ISO_pendrive')
$ErrorActionPreference = 'Stop'
# tamanho da "Fivem OS v2.iso" que o Corrigir-ISO gerou (o oscdimg mostrou no fim): com os mesmos arquivos, sai igual
$tamanhoV2 = 1629519872

Write-Host '[1/4] Procurando o pen drive com os arquivos da ISO...' -ForegroundColor Cyan
$pen = $null
foreach ($d in [IO.DriveInfo]::GetDrives()) {
    if (-not $d.IsReady) { continue }
    $r = $d.RootDirectory.FullName
    if ($r -eq "$env:SystemDrive\") { continue }
    $temImagem = (Test-Path -LiteralPath (Join-Path $r 'sources\install.esd')) -or (Test-Path -LiteralPath (Join-Path $r 'sources\install.wim'))
    if ($temImagem -and (Test-Path -LiteralPath (Join-Path $r 'setup.exe')) -and (Test-Path -LiteralPath (Join-Path $r 'efi\microsoft\boot\efisys.bin'))) {
        $pen = $r; $rotuloPen = $d.VolumeLabel; break
    }
}
if (-not $pen) {
    Write-Host 'Nao achei o pen drive com os arquivos da ISO (setup.exe, sources e efi). Coloque ele no PC e rode de novo.' -ForegroundColor Red
    exit 1
}
Write-Host "  Pen drive: $pen $rotuloPen"

Write-Host '[2/4] Conferindo o oscdimg (Deployment Tools do Windows ADK)...' -ForegroundColor Cyan
function AcharOscdimg {
    $raizes = @("${env:ProgramFiles(x86)}\Windows Kits", "$env:ProgramFiles\Windows Kits")
    foreach ($k in 'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows Kits\Installed Roots', 'HKLM:\SOFTWARE\Microsoft\Windows Kits\Installed Roots') {
        $r = (Get-ItemProperty $k -ErrorAction SilentlyContinue).KitsRoot10
        if ($r) { $raizes += (Split-Path $r.TrimEnd('\')) }
    }
    foreach ($r in $raizes | Select-Object -Unique) {
        $o = Get-ChildItem "$r\*\Assessment and Deployment Kit\Deployment Tools\amd64\Oscdimg\oscdimg.exe" -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($o) { return $o.FullName }
    }
}
# Instala SO a parte "Deployment Tools" do ADK (e o que tem o oscdimg) neste PC. Serve com o ADK ja instalado ou nao.
# Sem winget (o Windows otimizado nao tem, ele vem com a Store): baixa o instalador oficial direto da Microsoft.
# Links oficiais do adksetup.exe, do mais novo para o mais antigo (se um falhar, tenta o proximo).
$adkLinks = @(
    'https://go.microsoft.com/fwlink/?linkid=2289980',   # ADK 10.1.26100.2454
    'https://go.microsoft.com/fwlink/?linkid=2271337',   # ADK 10.1.26100.1
    'https://go.microsoft.com/fwlink/?linkid=2243390',   # ADK 10.1.25398.1
    'https://go.microsoft.com/fwlink/?linkid=2196127'    # ADK 10.1.22621.1
)
function BaixarAdk($url, $arq) {
    try {
        Remove-Item $arq -Force -ErrorAction SilentlyContinue
        # curl.exe vem no Windows 10; se ele falhar, tenta pelo PowerShell
        $curl = "$env:SystemRoot\System32\curl.exe"
        if (Test-Path $curl) { & $curl -L -s --fail --retry 2 --connect-timeout 30 -o $arq $url }
        if (-not (Test-Path $arq) -or (Get-Item $arq).Length -lt 100KB) {
            [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
            $ProgressPreference = 'SilentlyContinue'
            Invoke-WebRequest -Uri $url -OutFile $arq -UseBasicParsing
        }
        if (-not (Test-Path $arq) -or (Get-Item $arq).Length -lt 100KB) { return $false }
        # tem que ser um programa (comeca com MZ) com assinatura que confere
        $fs = [IO.File]::OpenRead($arq); $mz = ($fs.ReadByte() -eq 0x4D) -and ($fs.ReadByte() -eq 0x5A); $fs.Close()
        $ass = "$((Get-AuthenticodeSignature $arq).Status)"
        return ($mz -and $ass -ne 'NotSigned' -and $ass -ne 'HashMismatch')
    } catch { return $false }
}
function RodarAdkSetup($setup) {
    Write-Host '  Instalando o Deployment Tools (baixa uns 100 MB, pode levar alguns minutos)...'
    try { Start-Process $setup -ArgumentList '/quiet /norestart /ceip off /features OptionId.DeploymentTools' -Wait } catch { }
    return [bool](AcharOscdimg)
}
function InstalarDeploymentTools {
    # ADK ja instalado, mas sem o Deployment Tools: usa o instalador que ficou guardado no PC
    $guardado = Get-ChildItem "$env:ProgramData\Package Cache" -Recurse -Filter 'adksetup.exe' -ErrorAction SilentlyContinue | Select-Object -First 1 -ExpandProperty FullName
    if ($guardado -and (RodarAdkSetup $guardado)) { return }
    $baixar = "$env:TEMP\adk-setup"; New-Item -ItemType Directory -Force $baixar | Out-Null
    foreach ($url in $adkLinks) {
        Write-Host '  Baixando o instalador do ADK do site da Microsoft...'
        if (-not (BaixarAdk $url "$baixar\adksetup.exe")) { Write-Host '  Nao baixou por este link, tentando o proximo...' -ForegroundColor Yellow; continue }
        if (RodarAdkSetup "$baixar\adksetup.exe") { return }
    }
}
$oscdimg = AcharOscdimg
if (-not $oscdimg) {
    Write-Host 'Instalando a parte "Deployment Tools" do Windows ADK (precisa para gerar a ISO, so na primeira vez)...' -ForegroundColor Cyan
    InstalarDeploymentTools
    $oscdimg = AcharOscdimg
}
if (-not $oscdimg) {
    Write-Host 'Nao consegui instalar o Deployment Tools sozinho (precisa de internet). Faca assim e rode de novo:' -ForegroundColor Red
    Write-Host '  1) No Chrome, procure "Download and install the Windows ADK" (site learn.microsoft.com) e baixe o adksetup.exe' -ForegroundColor Red
    Write-Host '  2) Abra o adksetup.exe, avance e deixe marcado SO o "Deployment Tools" > Install' -ForegroundColor Red
    Write-Host '  Se o ADK ja estiver instalado: Configuracoes > Aplicativos > "Windows Assessment and Deployment Kit" > Modificar > marque "Deployment Tools" > Alterar' -ForegroundColor Red
    exit 1
}
Write-Host "Oscdimg: $oscdimg"

Write-Host "[3/4] Copiando os arquivos do pen drive para $Work (o pen drive nao e alterado)..." -ForegroundColor Cyan
if (Test-Path -LiteralPath $Work) { Remove-Item -LiteralPath $Work -Recurse -Force }
$src = Join-Path $Work 'iso'
New-Item -ItemType Directory -Force -Path $src | Out-Null
# fica de fora a pasta que o proprio Windows cria em todo pen drive (System Volume Information) e a lixeira
robocopy $pen $src /E /R:2 /W:2 /XD 'System Volume Information' '$RECYCLE.BIN' /NFL /NDL /NJH /NJS | Out-Null
if ($LASTEXITCODE -ge 8) { throw "Nao consegui copiar o pen drive (robocopy, codigo $LASTEXITCODE)" }
# O que o Rufus pode ter colocado no pen drive e nao era da ISO:
# - o autorun.inf e o autorun.ico dele (o autorun.inf diz "Created by Rufus");
# - sources\$OEM$\$$\Panther\unattend.xml: as opcoes da janela "Windows User Experience" do Rufus (conta local, sem
#   coleta de dados...). A Fivem OS nunca teve essa pasta: ela sai, para a ISO ficar igual a original.
$tirados = @()
$ai = Join-Path $src 'autorun.inf'
if ((Test-Path -LiteralPath $ai) -and ((Get-Content -LiteralPath $ai -Raw) -match 'Rufus')) {
    Remove-Item -LiteralPath $ai -Force; $tirados += 'autorun.inf'
    $ico = Join-Path $src 'autorun.ico'
    if (Test-Path -LiteralPath $ico) { Remove-Item -LiteralPath $ico -Force; $tirados += 'autorun.ico' }
}
$panther = Join-Path $src 'sources\$OEM$\$$\Panther'
if (Test-Path -LiteralPath $panther) { Remove-Item -LiteralPath $panther -Recurse -Force; $tirados += 'sources\$OEM$\$$\Panther' }
if ($tirados.Count) { Write-Host "  Sairam o que o Rufus tinha colocado no pen drive (nao era da ISO): $($tirados -join ', ')" -ForegroundColor DarkGray }
$nArq = @(Get-ChildItem -LiteralPath $src -Recurse -File -Force).Count
Write-Host "  Copiados: $nArq arquivos"

$downloads = Join-Path $env:USERPROFILE 'Downloads'
if (-not (Test-Path -LiteralPath $downloads)) { New-Item -ItemType Directory -Force -Path $downloads | Out-Null }
$saida = Join-Path $downloads $Nome
# nunca escreve por cima de uma ISO que ja esteja em Downloads
if (Test-Path -LiteralPath $saida) {
    $saida = Join-Path $downloads ([IO.Path]::GetFileNameWithoutExtension($Nome) + ' (do pen drive).iso')
    if (Test-Path -LiteralPath $saida) { Remove-Item -LiteralPath $saida -Force }
}
Write-Host "[4/4] Gerando $saida ..." -ForegroundColor Cyan
$boot = if (Test-Path -LiteralPath "$src\boot\etfsboot.com") { "2#p0,e,b$src\boot\etfsboot.com#pEF,e,b$src\efi\microsoft\boot\efisys.bin" } else { "1#pEF,e,b$src\efi\microsoft\boot\efisys.bin" }
& $oscdimg -m -o -u2 -udfver102 '-lFIVEM' "-bootdata:$boot" $src $saida
if ($LASTEXITCODE -ne 0 -or -not (Test-Path -LiteralPath $saida)) { throw "O oscdimg nao gerou a ISO (codigo $LASTEXITCODE)" }
$tam = (Get-Item -LiteralPath $saida).Length
Remove-Item -LiteralPath $Work -Recurse -Force -ErrorAction SilentlyContinue
if ($tam -eq $tamanhoV2) {
    Write-Host ('  {0:N0} bytes: exatamente o tamanho da Fivem OS v2.iso que o Corrigir-ISO gerou.' -f $tam) -ForegroundColor Green
} else {
    Write-Host ('  {0:N0} bytes (a Fivem OS v2.iso que o Corrigir-ISO gerou tinha {1:N0}). A ISO funciona, mas os arquivos do pen drive nao sao exatamente os da v2: ele pode ter sido gravado com outra ISO, ou o programa que gravou mexeu em algum arquivo.' -f $tam, $tamanhoV2) -ForegroundColor Yellow
}
Write-Host "`nPRONTO! ISO salva: $saida" -ForegroundColor Green
