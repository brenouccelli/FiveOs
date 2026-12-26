#Requires -RunAsAdministrator
# CORRIGIR FIVEM.ISO - coloca na ISO o mesmo que o "Consertar pesquisa e print" faz, mais as cores e os extras:
#   1) Menu Iniciar com delay e sem pesquisa
#   2) Print (Win+Shift+S) que nao vai para a area de transferencia
#   3) Cores: cor de destaque azul padrao do Windows, "Automatically pick" desmarcado,
#      "Start, taskbar, and action center" e "Title bars and window borders" desmarcados
#   4) FiveMExtras: Renan Filg v10.5.6 + GGOS 0.9.4 + Memory.7z combinados (ver LEIA-ME.txt),
#      rodando no primeiro login depois da instalacao, dentro do setup.ps1
#   5) setup.ps1 (o script do primeiro login): entra o deste zip. Uma janela so, com uma barra de 0 a 100%, a tela
#      final "Aproveite Seu ABUTRE By Claude Brenkz Ousado & QTA" e o reinicio
#   6) CFG desligado de novo (EnableCfg=0, como no Memory.7z): o teste com ele ligado nao resolveu o Task Manager
#   7) Fontes chinesas, japonesas e coreanas da tela de boot fora (uns 13 MB): o boot desta ISO e em ingles
#   8) Cortes no estilo da GGOS (uns 640 MB a menos dentro do Windows, antes da compressao): teclados asiaticos, pesos
#      extras das fontes asiaticas, Migration, restos do Defender, codec RAW, Realidade Mista, Mapas, telemetria e os
#      drivers de impressora e modem (que antes nao saiam). So arquivos soltos: nenhum pacote ou recurso do Windows
#   9) Pasta sources da ISO so com o que a instalacao pelo boot usa (uns 220 MB a menos)
#  10) FiveM e GTA V com o FSO (otimizacoes de tela inteira) desligado, a tela cheia exclusiva de sempre (voce pediu de
#      volta, depois da v2). Partindo da ISO de 1,71 GB, as linhas do FSO voltam ao ajustes-fps.ps1
#  11) Mais cortes no estilo da GGOS (uns 135 MB a menos na ISO): o instalador do OneDrive, papeis de parede e fotos da
#      tela de bloqueio, o corretor ortografico em ingles, fontes asiaticas do boot, 8 apps do sistema sem uso, sons de
#      alarme e toque, a MS Gothic e os .NET NativeImages (ficam os que o PowerShell usa)
#  12) Instalador (boot.wim) mais leve (uns 85 MB): copias antigas do WinSxS, servicing de 32 bits, voz do Narrador,
#      drivers de rede e de servidor e fontes asiaticas do boot. Nada muda no Windows instalado
#  13) Escrita a mao fora (voce pediu, depois da ISO de 1,71 GB; uns 7 MB): so o reconhecedor da escrita e a
#      personalizacao dela, como na GGOS. O teclado virtual e a tinta do Windows ficam
# Os outros scripts da ISO NAO sao trocados: so as linhas que quebram 1, 2 e 3 viram comentario.
#
# Use o Corrigir-ISO.bat (dois cliques). Precisa de ~20 GB livres no C:. Usa a sua "Fivem OS v1.iso" (a Fivem OS de versao
# mais baixa, contando as v1.1, v1.2...) e gera a proxima versao inteira livre ao lado dela (a Fivem OS v2.iso; com a v2 ja
# la, a v3), sem apagar nenhuma. Sem nenhuma Fivem OS, usa como antes a fivem-final-nova-N.iso de menor numero, a partir
# da -3, e gera a fivem-final-nova seguinte.
# A imagem do Windows e recomprimida no final: a ISO nova fica do tamanho da original.
# Se faltar o Oscdimg (Windows ADK), ele baixa e instala sozinho do site da Microsoft (sem winget). O ADK fica so
# neste PC para gerar a ISO: nada dele vai para a ISO.
param([string]$Iso = "", [string]$Work = "C:\ISO_corrigir", [string]$Saida = "")
$ErrorActionPreference = 'Stop'

if (-not $Iso) {
    # Base: a Fivem OS de versao mais baixa (agora a ISO de 1,71 GB, que voce renomeou para "Fivem OS v1.iso": sai a
    # v2). Conta tambem as vN.M (v1.1, v1.2...). Sem nenhuma Fivem OS, a fivem-final-nova-N.iso de menor numero, a
    # partir da -3, como antes.
    # Todas sairam deste script, que nao refaz o que ja esta nelas: partir de qualquer uma da o mesmo resultado.
    # Procura nesta pasta, em Downloads e nas pastas dentro de Downloads (com a mesma versao, vale a desta pasta).
    $Iso = $null
    $achadas = @(@(Get-ChildItem -LiteralPath $PSScriptRoot, "$env:USERPROFILE\Downloads" -Filter 'fivem*.iso' -File -ErrorAction SilentlyContinue) +
                 @(Get-ChildItem -LiteralPath "$env:USERPROFILE\Downloads" -Recurse -Depth 3 -Filter 'fivem*.iso' -File -ErrorAction SilentlyContinue))
    $menor = $null
    foreach ($f in $achadas) {
        if ($f.Name -match '^fivem\s*os\s*v(\d+)(?:\.(\d+))?\.iso$') {
            $v = [version]::new([int]$Matches[1], [int]('0' + $Matches[2]))
            if ($null -eq $menor -or $v -lt $menor) { $menor = $v; $Iso = $f.FullName }
        }
    }
    if (-not $Iso) {
        $menorN = [int]::MaxValue
        foreach ($f in $achadas) {
            if ($f.Name -match '^fivem-final-nova-(\d+)\.iso$' -and [int]$Matches[1] -ge 3 -and [int]$Matches[1] -lt $menorN) { $menorN = [int]$Matches[1]; $Iso = $f.FullName }
        }
    }
    if (-not $Iso) { Write-Host 'Nao achei a "Fivem OS v1.iso" (nem outra Fivem OS, nem uma fivem-final-nova-N.iso). Coloque a sua na mesma pasta deste script (ou em Downloads) e rode de novo.' -ForegroundColor Red; exit 1 }
}
$Iso = (Resolve-Path $Iso).Path
# a ISO de entrada nunca e apagada: gera a proxima versao inteira livre na pasta dela, com o mesmo nome (voce pediu:
# a v2 sai com todos os updates). Fivem OS v1.iso (ou v1.1) -> Fivem OS v2.iso; com a v2 ja la, a v3.
# Uma fivem-final-nova-12.iso -> fivem-final-nova-13.iso
if (-not $Saida) {
    $pastaIso = Split-Path $Iso
    if ((Split-Path $Iso -Leaf) -match '^(fivem\s*os\s*v)(\d+)(?:\.(\d+))?\.iso$') {
        $prefixo = $Matches[1]; $maior = [int]$Matches[2]
        foreach ($f in @(Get-ChildItem -LiteralPath $pastaIso -Filter 'fivem*.iso' -File -ErrorAction SilentlyContinue)) {
            if ($f.Name -match '^fivem\s*os\s*v(\d+)(?:\.(\d+))?\.iso$' -and [int]$Matches[1] -gt $maior) { $maior = [int]$Matches[1] }
        }
        $Saida = Join-Path $pastaIso "$prefixo$($maior + 1).iso"
    } else {
        $maior = 3
        foreach ($f in @(Get-ChildItem "$pastaIso\fivem-final-nova*.iso" -File -ErrorAction SilentlyContinue)) {
            if ($f.Name -match '^fivem-final-nova-(\d+)\.iso$' -and [int]$Matches[1] -gt $maior) { $maior = [int]$Matches[1] }
        }
        $Saida = Join-Path $pastaIso "fivem-final-nova-$($maior + 1).iso"
    }
}
# nunca escreve por cima da ISO de entrada: fivem-final-nova.iso -> fivem-final-nova-2.iso
if ($Saida -eq $Iso) { $Saida = Join-Path (Split-Path $Iso) ([IO.Path]::GetFileNameWithoutExtension($Iso) + '-2.iso') }
Write-Host "Vai gerar: $Saida" 
if (-not (Test-Path "$PSScriptRoot\rockstar-fivem.ps1")) { Write-Host 'Falta o rockstar-fivem.ps1 junto deste script.' -ForegroundColor Red; exit 1 }
if (-not (Test-Path "$PSScriptRoot\setup.ps1")) { Write-Host 'Falta o setup.ps1 junto deste script.' -ForegroundColor Red; exit 1 }
if (-not (Test-Path "$PSScriptRoot\FiveMExtras\extras.cmd")) { Write-Host 'Falta a pasta FiveMExtras junto deste script.' -ForegroundColor Red; exit 1 }
Write-Host "ISO: $Iso"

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
if (Test-Path $Work) {
    # sobra de uma execucao anterior: desmonta o que ficou montado e apaga sozinho
    Write-Host "Limpando $Work (sobra da execucao anterior)..." -ForegroundColor Yellow
    foreach ($h in 'ISO_SYS', 'ISO_SW', 'ISO_DEF') { cmd /c "reg unload HKLM\$h >nul 2>&1" }
    $montadas = try { @(Get-WindowsImage -Mounted | Where-Object { $_.Path -like "$Work*" }) } catch { @() }
    foreach ($m in $montadas) { dism /Unmount-Image /MountDir:"$($m.Path)" /Discard | Out-Null }
    if (Test-Path "$Work\mount\Windows") { dism /Unmount-Image /MountDir:"$Work\mount" /Discard | Out-Null }
    dism /Cleanup-Wim | Out-Null
    # desmonta qualquer ISO do FiveM que tenha ficado montada (de uma execucao interrompida)
    foreach ($i in @(Get-ChildItem "$PSScriptRoot\*.iso", "$env:USERPROFILE\Downloads\*fivem*.iso" -ErrorAction SilentlyContinue)) {
        try { Dismount-DiskImage -ImagePath $i.FullName | Out-Null } catch { }
    }
    try { Dismount-DiskImage -ImagePath $Iso | Out-Null } catch { }
    Remove-Item $Work -Recurse -Force -ErrorAction SilentlyContinue
    if (Test-Path $Work) {
        Write-Host "Nao deu para apagar $Work (arquivo em uso). Reinicie o PC e rode de novo." -ForegroundColor Red; exit 1
    }
}

$src = "$Work\iso"; $mount = "$Work\mount"
New-Item -ItemType Directory -Path $src, $mount | Out-Null
$total = 0

# ---------- Linhas que quebram cada coisa (viram comentario; o resto do arquivo fica igual) ----------
$naoComentario = '(?![ \t]*(?:#|rem\b|::))'
$quebra = '(?im)^(?![ \t]*(?:#|rem\b|::))([^\r\n]*(?:LetAppsRunInBackground[''"]?\s+(?:(?:REG_DWORD|/t|/d|-Value|-Type|-PropertyType|DWord)\s+)*2\b|BackgroundAppGlobalToggle[''"]?\s+(?:(?:REG_DWORD|/t|/d|-Value|-Type|-PropertyType|DWord)\s+)*0\b|(?=[^\r\n]*(?:SearchApp|busca))Rename-Item\s+(?:-Path\s+)?([''"]?)(?:(?!\.off)[^\s''"])+\2\s+(?:-NewName\s+)?[''"]?[^\s''"]*\.off[''"]?(?:\s|\)|\}|$))[^\r\n]*)(?=\r?$)'
$regras = @(
    @{ Nome = 'pesquisa'; Regex = $quebra },
    @{ Nome = 'print';    Regex = "(?im)^$naoComentario([^\r\n]*\bcbdhsvc\b[^\r\n]*)(?=\r?$)" },
    @{ Nome = 'cores';    Regex = "(?im)^$naoComentario([^\r\n]*\b(?:ColorPrevalence|AccentColor|AccentColorMenu|StartColorMenu|AccentPalette|ColorizationColor|ColorizationAfterglow|AutoColorization)\b[^\r\n]*)(?=\r?$)" }
)
function Neutralizar($raiz) {
    $n = 0
    Get-ChildItem $raiz -Recurse -File -Include '*.ps1', '*.cmd', '*.bat' -ErrorAction SilentlyContinue | ForEach-Object {
        $arq = $_.FullName
        $pref = if ($_.Extension -eq '.ps1') { '#' } else { 'rem' }
        $b = [IO.File]::ReadAllBytes($arq)
        $bom = $b.Length -ge 3 -and $b[0] -eq 0xEF -and $b[1] -eq 0xBB -and $b[2] -eq 0xBF
        $t = [IO.File]::ReadAllText($arq); $novo = $t
        foreach ($r in $regras) {
            $novo = [regex]::Replace($novo, $r.Regex, "$pref (desligado pela correcao: quebrava $($r.Nome)) `$1")
        }
        if ($novo -ne $t -and $_.Extension -eq '.ps1') {
            # Se comentar a linha quebrar o script (comando em varias linhas), nao mexe e avisa
            $erros = $null; [System.Management.Automation.Language.Parser]::ParseInput($novo, [ref]$null, [ref]$erros) | Out-Null
            if ($erros.Count) { Write-Host "  ATENCAO: nao deu para comentar as linhas de $($arq.Substring($raiz.Length)) sem quebrar o script. Me mande esse arquivo." -ForegroundColor Yellow; $novo = $t }
        }
        if ($novo -ne $t) {
            [IO.File]::WriteAllText($arq, $novo, (New-Object Text.UTF8Encoding($bom)))
            Write-Host "  Linhas comentadas em: $($arq.Substring($raiz.Length))" -ForegroundColor Green
            $n++
        }
    }
    # Arquivos que nao da para comentar linha a linha: so avisa
    Get-ChildItem $raiz -Recurse -File -Include '*.xml', '*.reg', '*.theme' -ErrorAction SilentlyContinue | ForEach-Object {
        $t = Get-Content $_.FullName -Raw -ErrorAction SilentlyContinue
        if ($t -match 'SearchApp|LetAppsRunInBackground|cbdhsvc|ColorPrevalence|AccentColor|AccentPalette|ColorizationColor') {
            Write-Host "  ATENCAO: $($_.FullName.Substring($raiz.Length)) tambem mexe na pesquisa, no print ou nas cores. Me mande esse arquivo." -ForegroundColor Yellow
        }
    }
    return $n
}
# A -4 foi gerada com o CDP ligado: as linhas do CDP no ram.ps1 dela ficaram comentadas ("quebrava privacidade").
# Aqui elas voltam como eram na -3, e o ram.ps1 desliga o CDP de novo no primeiro login. Na -3 nao ha nada para voltar.
function DesfazerPrivacidade($raiz) {
    Get-ChildItem $raiz -Recurse -File -Include '*.ps1', '*.cmd', '*.bat' -ErrorAction SilentlyContinue | ForEach-Object {
        $arq = $_.FullName
        $b = [IO.File]::ReadAllBytes($arq)
        $bom = $b.Length -ge 3 -and $b[0] -eq 0xEF -and $b[1] -eq 0xBB -and $b[2] -eq 0xBF
        $t = [IO.File]::ReadAllText($arq)
        $novo = [regex]::Replace($t, '(?im)^(?:#|rem) \(desligado pela correcao: quebrava privacidade\) ', '')
        if ($novo -eq $t) { return }
        if ($_.Extension -eq '.ps1') {
            $erros = $null; [System.Management.Automation.Language.Parser]::ParseInput($novo, [ref]$null, [ref]$erros) | Out-Null
            if ($erros.Count) { Write-Host "  ATENCAO: nao deu para voltar as linhas do CDP em $($arq.Substring($raiz.Length)). Me mande esse arquivo." -ForegroundColor Yellow; return }
        }
        [IO.File]::WriteAllText($arq, $novo, (New-Object Text.UTF8Encoding($bom)))
        Write-Host "  CDP desligado de novo no primeiro login, igual a -3 (linhas de volta em: $($arq.Substring($raiz.Length)))" -ForegroundColor Green
    }
}

# ---------- 1) Extrair a ISO ----------
Write-Host "`n[1/4] Extraindo a ISO..." -ForegroundColor Cyan
$rotulo = 'FIVEM'
try {
    $img = Mount-DiskImage -ImagePath $Iso -PassThru
    $vol = $img | Get-Volume
    if ($vol.FileSystemLabel) { $rotulo = $vol.FileSystemLabel }
    robocopy "$($vol.DriveLetter):\" $src /E /NFL /NDL /NJH /NJS | Out-Null
} catch { Write-Host "  O Windows nao montou a ISO ($($_.Exception.Message)). Tentando pelo 7-Zip..." -ForegroundColor Yellow }
try { Dismount-DiskImage -ImagePath $Iso | Out-Null } catch { }
# Windows otimizado sem a montagem de ISO: extrai pelo 7-Zip (o FiveMExtras instala ele)
if (-not (Test-Path "$src\sources\install.*")) {
    $seteZip = @("$env:ProgramFiles\7-Zip\7z.exe", "${env:ProgramFiles(x86)}\7-Zip\7z.exe") | Where-Object { Test-Path $_ } | Select-Object -First 1
    if ($seteZip) {
        & $seteZip x $Iso "-o$src" -y '-x![BOOT]' | Out-Null
        if (-not (Test-Path "$src\sources\install.*")) { & $seteZip x -tudf $Iso "-o$src" -y | Out-Null }
    }
}
if (-not (Test-Path "$src\sources\install.*")) {
    Write-Host 'Nao consegui abrir a ISO (nem pelo Windows, nem pelo 7-Zip). De dois cliques nela para ver se o Windows abre e rode de novo.' -ForegroundColor Red
    exit 1
}
attrib -r "$src\*.*" /s /d | Out-Null

# ---------- 2) Scripts soltos na ISO (ex.: sources\$OEM$) ----------
Write-Host "[2/4] Scripts nos arquivos da ISO..." -ForegroundColor Cyan
DesfazerPrivacidade $src
$total += Neutralizar $src

# setup.ps1 (o script do primeiro login): entra o setup.ps1 deste zip, que faz tudo numa janela so, com uma barra
# de 0 a 100%: os ajustes da ISO (os mesmos de antes), o FiveMExtras (antes era a segunda janela, pelo RunOnce),
# o Remote Desktop Connection fora e a tela final "Aproveite Seu ABUTRE...". O setup.ps1 fica solto na ISO
# (pasta sources\$OEM$, que o instalador copia para C:\Windows) e as vezes dentro da imagem: troca nos dois.
# Junto vai o FiveM (rockstar-fivem.ps1). Saem o Ninite, a pasta Memory e o instalador do Spotify Lite (89 MB):
# o setup.ps1 novo baixa o Spotify Lite do GitHub dos criadores (TeamAntiLag) e confere se e o mesmo arquivo.
# Devolve $true se o Spotify Lite estava na ISO (para a mensagem dos 89 MB).
function TrocarSetup($sp) {
    $d = Split-Path $sp
    Copy-Item "$PSScriptRoot\rockstar-fivem.ps1" (Join-Path $d 'rockstar-fivem.ps1') -Force
    foreach ($n in @(Get-ChildItem $d -Recurse -Filter 'Ninite.exe' -File -ErrorAction SilentlyContinue)) { Remove-Item $n.FullName -Force }
    $memDir = Join-Path (Split-Path $d) 'Memory'
    if (Test-Path $memDir) { Remove-Item $memDir -Recurse -Force }
    $spot = Join-Path $d 'Apps\Spotify-Lite.exe'
    $tinha = Test-Path -LiteralPath $spot
    if ($tinha) { Remove-Item -LiteralPath $spot -Force }
    Copy-Item "$PSScriptRoot\setup.ps1" $sp -Force
    if ((Get-FileHash -LiteralPath $sp).Hash -ne (Get-FileHash -LiteralPath "$PSScriptRoot\setup.ps1").Hash) { throw "Nao consegui trocar o $sp" }
    return $tinha
}
# O FiveMExtras agora roda de dentro do setup.ps1 novo. O RunOnce antigo dele (no SetupComplete.cmd e no registro
# da imagem) abria a segunda janela, ao mesmo tempo: sai das ISOs -4 em diante, que vinham com ele.
function TirarRunOnceExtras($sc) {
    if (-not (Test-Path -LiteralPath $sc)) { return }
    $a = [IO.File]::ReadAllText($sc)
    $b = [regex]::Replace($a, '(?im)^[^\r\n]*FiveMExtras[^\r\n]*(\r?\n|\z)', '')
    if ($b -eq $a) { return }
    $cod = if ($b -match '[^\x00-\x7F]') { New-Object Text.UTF8Encoding $false } else { New-Object Text.ASCIIEncoding }
    [IO.File]::WriteAllText($sc, $b, $cod)
}
# ajustes-fps.ps1: nao copia, nao mexe e nao importa mais o "Base Profile.nip" (voce ja tem o seu).
# Era o Save desse arquivo que dava "acesso negado". MPO e P0 State continuam (uma vez por versao do driver).
# E o FSO (otimizacoes de tela inteira) do FiveM e do GTA V fica desligado, como sempre foi (voce pediu de volta; veja
# mais abaixo).
function ArrumarAjustesFps($af) {
    if (-not (Test-Path $af)) { return }
    $a = [IO.File]::ReadAllText($af)
    $nl = if ($a -match "`r`n") { "`r`n" } else { "`n" }
    $b = $a
    # Edicao e Save do .nip (o erro)
    $b = ([regex]'(?ms)^[ \t]*# Modo de baixa latencia da NVIDIA[^\r\n]*\r?\n.*?^[^\r\n]*\$x\.Save\(\$n\)[^\r\n]*\r?\n[ \t]*\}[ \t]*\r?\n').Replace($b, '', 1)
    $b = ([regex]'(?m)^[ \t]*# \(FiveM OS: o Base Profile\.nip fica como veio, sem mexer\)[ \t]*\r?\n').Replace($b, '', 1)
    # Copia do Profile Inspector e do .nip para C:\Windows\WindowsUltraLite (so servia para importar)
    $b = ([regex]'(?m)^[ \t]*foreach[ \t]*\(\$f in[^\r\n]*nvidiaProfileInspector\.exe[^\r\n]*\)[ \t]*\{[ \t]*\r?\n[^\r\n]*\r?\n[ \t]*\}[ \t]*\r?\n').Replace($b, '', 1)
    $b = ([regex]'(?m)^(?:[ \t]*#[^\r\n]*\.NET 4\.8[^\r\n]*\r?\n)?[ \t]*Set-Content[^\r\n]*nvidiaProfileInspector\.exe\.config[^\r\n]*\r?\n').Replace($b, '', 1)
    # Importacao do .nip no driver. A marca da versao do driver fica, para MPO e P0 State nao repetirem todo login
    $b = ([regex]'(?ms)^[ \t]*# Perfil do NVIDIA Profile Inspector[^\r\n]*\r?\n.*?^[ \t]*if \(\$perfilOk\) \{[ \t]*([^\r\n]*?)[ \t]*\}[ \t]*(\r?\n|\z)').Replace($b, "# (FiveM OS: sem importar o Base Profile.nip)$nl" + '$1$2', 1)
    $semNip = $b
    # FSO desligado de novo no FiveM e no GTA V (voce pediu, depois da v2: voce testa jogando no seu PC). A cada login
    # o script grava "Disable fullscreen optimizations" no FiveM.exe, no GTAProcess do FiveM e no GTA5.exe (tela cheia
    # exclusiva), como era ate a v1.1. A ISO gerada com o Corrigir-ISO anterior (a de 1,71 GB) veio sem essas linhas, so
    # com a linha de comentario abaixo no lugar: elas voltam iguais as originais. A preferencia de GPU continua igual.
    $marcaFso = '# (FiveM OS: FiveM e GTA V com as otimizacoes de tela inteira do Windows, como no original: Alt+Tab rapido)'
    if ($b.Contains($marcaFso)) {
        $fso = '# Tela cheia exclusiva de verdade: sem as "otimizacoes de tela inteira" (so nos executaveis do jogo)' + $nl +
            '$camadas = ''HKCU:\Software\Microsoft\Windows NT\CurrentVersion\AppCompatFlags\Layers''' + $nl +
            'if (-not (Test-Path $camadas)) { New-Item $camadas -Force | Out-Null }' + $nl +
            'foreach ($j in Get-Item $jogos -ErrorAction SilentlyContinue) {' + $nl +
            '    if (-not (Get-Item $camadas).GetValue($j.FullName)) {' + $nl +
            '        New-ItemProperty $camadas -Name $j.FullName -Value ''~ DISABLEDXMAXIMIZEDWINDOWEDMODE'' -PropertyType String -Force | Out-Null' + $nl +
            '        Log "Tela cheia exclusiva: $($j.FullName)"' + $nl +
            '    }' + $nl
        # no texto de troca do regex o $ e especial: $$ vira um $ so
        $b = ([regex]('(?m)^[ \t]*' + [regex]::Escape($marcaFso) + '[ \t]*\r?\n[ \t]*foreach[ \t]*\(\$j in Get-Item \$jogos -ErrorAction SilentlyContinue\)[ \t]*\{[ \t]*\r?\n')).Replace($b, $fso.Replace('$', '$$'), 1)
        if ($b.Contains($marcaFso)) {
            $b = $semNip
            Write-Host "  ATENCAO: nao reconheci a parte do FSO no $af. O FiveM e o GTA V ficam com o FSO ligado. Me mande esse arquivo." -ForegroundColor Yellow
        }
    }
    if ($b -eq $a) { return }
    $erros = $null; [System.Management.Automation.Language.Parser]::ParseInput($b, [ref]$null, [ref]$erros) | Out-Null
    if ($erros.Count) { Write-Host "  ATENCAO: nao deu para arrumar o $af sem quebrar o script. Me mande esse arquivo." -ForegroundColor Yellow; return }
    $cod = if ($b -match '[^\x00-\x7F]') { New-Object Text.UTF8Encoding $true } else { New-Object Text.ASCIIEncoding }
    [IO.File]::WriteAllText($af, $b, $cod)
    if ($semNip -ne $a) { Write-Host "  ajustes-fps.ps1: sem copiar, mexer ou importar o Base Profile.nip ($af)" -ForegroundColor Green }
    if ($b -ne $semNip) { Write-Host "  ajustes-fps.ps1: FiveM e GTA V com o FSO desligado de novo (tela cheia exclusiva, como ate a v1.1) ($af)" -ForegroundColor Green }
}
# tweaks.ps1: alguns "Autologger" (NetCore, RadioMgr...) sao protegidos pelo Windows e o Set-ItemProperty
# enchia a tela de erro vermelho. Agora ele pula esses em silencio (os outros continuam desligados).
function ArrumarTweaks($tw) {
    if (-not (Test-Path $tw)) { return }
    $a = [IO.File]::ReadAllText($tw)
    $b = ([regex]'(Set-ItemProperty \$k (?:Start|WULStart) (?:\$o|0) -Type DWord)(?! -ErrorAction)').Replace($a, '$1 -ErrorAction SilentlyContinue')
    $b = ([regex]'(Remove-ItemProperty \$k -Name WULStart)(?! -ErrorAction)').Replace($b, '$1 -ErrorAction SilentlyContinue')
    $autolog = $b -ne $a
    # CFG desligado de novo (voce pediu: com ele ligado, no teste da -9 e da -10, o Task Manager continuou fechando com
    # erro). Se a ISO usada saiu da -9 ou da -10, a linha do EnableCfg volta a gravar 0, igual ao tweaks.ps1 original.
    $c = ([regex]'@\(\s*\$mm\s*,\s*''EnableCfg''\s*,\s*\$null\s*,\s*\$null\s*\)[ \t]*,[ \t]*(?:#[^\r\n]*)?').Replace($b, '@($$mm, ''EnableCfg'', 0, $$null),')
    $cfg = $c -ne $b
    if ($c -notmatch '''EnableCfg''\s*,\s*0\s*,') { Write-Host "  ATENCAO: nao achei a linha do CFG no $tw. O memory.reg do FiveMExtras desliga o CFG do mesmo jeito." -ForegroundColor Yellow }
    if ($c -eq $a) { return }
    $erros = $null; [System.Management.Automation.Language.Parser]::ParseInput($c, [ref]$null, [ref]$erros) | Out-Null
    if ($erros.Count) { Write-Host "  ATENCAO: nao deu para arrumar o $tw sem quebrar o script. Me mande esse arquivo." -ForegroundColor Yellow; return }
    $cod = if ($c -match '[^\x00-\x7F]') { New-Object Text.UTF8Encoding $true } else { New-Object Text.ASCIIEncoding }
    [IO.File]::WriteAllText($tw, $c, $cod)
    if ($autolog) { Write-Host "  tweaks.ps1: sem erro vermelho nos Autologger protegidos" -ForegroundColor Green }
    if ($cfg) { Write-Host "  tweaks.ps1: CFG desligado de novo (EnableCfg=0, como antes do teste)" -ForegroundColor Green }
}
# Essenciais: fica so o Visual C++ 2015-2022 (o FiveM precisa). DirectX (98 MB) e Visual C++ 2005-2013 (59 MB) saem:
# a Steam instala os que o GTA V usa na primeira vez que ele abre. Deixa a ISO menor.
function EmagrecerEssenciais($ess) {
    if (-not (Test-Path $ess)) { return }
    $sair = @(Get-ChildItem "$ess\Visual C++" -File -Filter 'vcredist20*.exe' -ErrorAction SilentlyContinue | Where-Object { $_.Name -notmatch '^vcredist2015_' })
    if (Test-Path "$ess\DirectX") { $sair += Get-Item "$ess\DirectX" }
    foreach ($s in $sair) { Remove-Item $s.FullName -Recurse -Force }
    if ($sair.Count) { Write-Host "  Essenciais: so o Visual C++ 2015-2022, sem DirectX e Visual C++ antigos ($ess)" -ForegroundColor Green }
}
# SetupComplete.cmd: instala so o Visual C++ que existe. Um "start" de arquivo que nao existe abre uma
# janela de erro invisivel e trava a instalacao do Windows.
function ArrumarSetupComplete($sc) {
    if (-not (Test-Path $sc)) { return }
    $a = [IO.File]::ReadAllText($sc)
    $b = ([regex]'(?im)^([ \t]*)(start[ \t]+/wait[ \t]+""[ \t]+"?(vcredist[^\s"]+\.exe)"?)').Replace($a, '${1}if exist "${3}" ${2}')
    if ($b -eq $a) { return }
    $cod = if ($b -match '[^\x00-\x7F]') { New-Object Text.UTF8Encoding $false } else { New-Object Text.ASCIIEncoding }
    [IO.File]::WriteAllText($sc, $b, $cod)
}
# Efeitos visuais (Opcoes de desempenho) iguais a sua foto: Personalizado, tudo desligado menos "Show window contents
# while dragging" e "Smooth edges of screen fonts". O visual.ps1 da ISO deixava os dois desligados tambem.
function ArrumarVisual($vf) {
    if (-not (Test-Path $vf)) { return }
    $a = [IO.File]::ReadAllText($vf)
    $b = $a
    foreach ($t in @(@('TUDO desligado \(melhor desempenho\)', 'tudo desligado menos o conteudo ao arrastar e as fontes suavizadas'),
                     @('VisualFXSetting REG_DWORD 2\b', 'VisualFXSetting REG_DWORD 3'),
                     @('# Ajustar para obter um melhor desempenho', '# Personalizado (igual a foto)'),
                     @('DragFullWindows REG_SZ 0\b', 'DragFullWindows REG_SZ 1'),
                     @('FontSmoothing REG_SZ 0\b', 'FontSmoothing REG_SZ 2'),
                     @('SetUi\(0x25, 0, 3\)', 'SetUi(0x25, 1, 3)'),
                     @('SetUi\(0x4B, 0, 3\)', 'SetUi(0x4B, 1, 3)'),
                     @('Get\(0x26\) -ne 0\)', 'Get(0x26) -ne 1)'),
                     @('Get\(0x4A\) -ne 0\)', 'Get(0x4A) -ne 1)'))) {
        $b = [regex]::Replace($b, $t[0], $t[1])
    }
    if ($b -eq $a) { return }
    $erros = $null; [System.Management.Automation.Language.Parser]::ParseInput($b, [ref]$null, [ref]$erros) | Out-Null
    if ($erros.Count) { Write-Host "  ATENCAO: nao deu para arrumar o $vf sem quebrar o script. Me mande esse arquivo." -ForegroundColor Yellow; return }
    $cod = if ($b -match '[^\x00-\x7F]') { New-Object Text.UTF8Encoding $true } else { New-Object Text.ASCIIEncoding }
    [IO.File]::WriteAllText($vf, $b, $cod)
    Write-Host "  visual.ps1: efeitos visuais iguais a foto (conteudo ao arrastar e fontes suavizadas ligados)" -ForegroundColor Green
}
$fivemOk = $false
foreach ($f in @(Get-ChildItem $src -Recurse -Filter 'setup.ps1' -File -ErrorAction SilentlyContinue | Where-Object { $_.Directory.Name -eq 'Scripts' -and $_.Directory.Parent.Name -eq 'Setup' })) {
    $spotNaIso = TrocarSetup $f.FullName
    $fivemOk = $true
    Write-Host "  setup.ps1 da ISO: o novo (tudo numa janela so, barra de 0 a 100%, tela final) ($($f.FullName.Substring($src.Length)))" -ForegroundColor Green
    if ($spotNaIso) { Write-Host '  Spotify Lite: saiu da ISO (89 MB a menos); o setup.ps1 baixa ele no primeiro login (GitHub TeamAntiLag)' -ForegroundColor Green }
    else { Write-Host '  Spotify Lite: ja estava fora desta ISO; o setup.ps1 baixa ele no primeiro login (GitHub TeamAntiLag)' -ForegroundColor Green }
}
if ($fivemOk) { foreach ($f in @(Get-ChildItem $src -Recurse -Filter 'SetupComplete.cmd' -File -ErrorAction SilentlyContinue)) { TirarRunOnceExtras $f.FullName } }
foreach ($f in @(Get-ChildItem $src -Recurse -Filter 'ajustes-fps.ps1' -File -ErrorAction SilentlyContinue)) { ArrumarAjustesFps $f.FullName }
foreach ($f in @(Get-ChildItem $src -Recurse -Filter 'tweaks.ps1' -File -ErrorAction SilentlyContinue)) { ArrumarTweaks $f.FullName }
foreach ($f in @(Get-ChildItem $src -Recurse -Filter 'SetupComplete.cmd' -File -ErrorAction SilentlyContinue)) { ArrumarSetupComplete $f.FullName }
foreach ($d in @(Get-ChildItem $src -Recurse -Directory -Filter 'Essenciais' -ErrorAction SilentlyContinue)) { EmagrecerEssenciais $d.FullName }
foreach ($f in @(Get-ChildItem $src -Recurse -Filter 'visual.ps1' -File -ErrorAction SilentlyContinue)) { ArrumarVisual $f.FullName }

# ---------- 3) Dentro da imagem do Windows ----------
$wim = "$src\sources\install.wim"; $esd = "$src\sources\install.esd"
$eraEsd = -not (Test-Path $wim) -and (Test-Path $esd)   # no final volta para .esd, para a ISO nao ficar maior
if ($eraEsd) {
    Write-Host "  install.esd encontrado: convertendo para .wim (demora)..." -ForegroundColor Cyan
    foreach ($i in (Get-WindowsImage -ImagePath $esd).ImageIndex) {
        dism /Export-Image /SourceImageFile:$esd /SourceIndex:$i /DestinationImageFile:$wim /Compress:max /CheckIntegrity | Out-Null
        if ($LASTEXITCODE -ne 0) { throw "Falha ao converter install.esd (indice $i)" }
    }
    Remove-Item $esd -Force
}
function RegX($argumentos) { Start-Process reg.exe -ArgumentList $argumentos -Wait -WindowStyle Hidden }
# O mesmo reg.exe, mas pela conta SYSTEM: algumas chaves da imagem (ex.: Power\User\PowerSchemes, a do modo de
# energia) sao protegidas e recusam o Administrador. Usa uma tarefa agendada temporaria, apagada logo depois.
function RegComoSistema([string[]]$comandos) {
    $tarefa = 'CorrigirISO-RegistroSistema'
    $arq = Join-Path $Work 'registro-sistema.cmd'
    try {
        [IO.File]::WriteAllLines($arq, [string[]](@('@echo off') + @($comandos | ForEach-Object { "reg.exe $_ >nul 2>&1" })), (New-Object Text.ASCIIEncoding))
        $acao  = New-ScheduledTaskAction -Execute "$env:SystemRoot\System32\cmd.exe" -Argument "/c `"$arq`""
        $conta = New-ScheduledTaskPrincipal -UserId 'SYSTEM' -LogonType ServiceAccount -RunLevel Highest
        $cfg   = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries
        Register-ScheduledTask -TaskName $tarefa -Action $acao -Principal $conta -Settings $cfg -Force | Out-Null
        Start-ScheduledTask -TaskName $tarefa
        # espera ela terminar (ate 30 segundos). 267009 = ainda rodando, 267011 = ainda nao comecou
        for ($i = 0; $i -lt 60; $i++) {
            Start-Sleep -Milliseconds 500
            if ((Get-ScheduledTaskInfo -TaskName $tarefa).LastTaskResult -notin 267009, 267011) { break }
        }
    } catch {
        Write-Host "  A tarefa como SYSTEM nao rodou: $($_.Exception.Message)" -ForegroundColor DarkYellow
    } finally {
        Unregister-ScheduledTask -TaskName $tarefa -Confirm:$false -ErrorAction SilentlyContinue
        Remove-Item $arq -Force -ErrorAction SilentlyContinue
    }
}
$avisos = @()

foreach ($e in Get-WindowsImage -ImagePath $wim) {
    Write-Host "[3/4] Edicao $($e.ImageIndex): $($e.ImageName)" -ForegroundColor Cyan
    dism /Mount-Image /ImageFile:$wim /Index:$($e.ImageIndex) /MountDir:$mount | Out-Null
    if ($LASTEXITCODE -ne 0) { throw "Falha ao montar a edicao $($e.ImageIndex)" }
    foreach ($d in "$mount\Windows\Setup\Scripts", "$mount\Windows\WindowsUltraLite") {
        if (Test-Path $d) { DesfazerPrivacidade $d; $total += Neutralizar $d }
    }

    # FiveMExtras: copia para C:\Windows\FiveMExtras; o setup.ps1 roda ele no primeiro login (como administrador)
    # a fivem-final.iso ja tem a pasta: troca pela versao nova
    if (Test-Path "$mount\Windows\FiveMExtras") { Remove-Item "$mount\Windows\FiveMExtras" -Recurse -Force }
    Copy-Item "$PSScriptRoot\FiveMExtras" "$mount\Windows\FiveMExtras" -Recurse -Force
    # o setup.ps1 novo tambem dentro da imagem, se ela tiver um
    $sp = "$mount\Windows\Setup\Scripts\setup.ps1"
    if (Test-Path $sp) {
        TrocarSetup $sp | Out-Null
        $fivemOk = $true
        Write-Host '  setup.ps1 da imagem: o novo (tudo numa janela so, barra de 0 a 100%, tela final)' -ForegroundColor Green
    }
    $sc = "$mount\Windows\Setup\Scripts\SetupComplete.cmd"
    if ($fivemOk) {
        # o setup.ps1 novo chama o FiveMExtras: sem o RunOnce antigo (a segunda janela)
        TirarRunOnceExtras $sc
        Write-Host '  FiveMExtras copiado (o setup.ps1 roda ele no primeiro login, na mesma janela da barra)' -ForegroundColor Green
    } else {
        # sem setup.ps1 na ISO: o FiveMExtras roda sozinho pelo RunOnce, como antes
        New-Item -ItemType Directory -Force -Path (Split-Path $sc) | Out-Null
        $linha = 'reg add "HKLM\Software\Microsoft\Windows\CurrentVersion\RunOnce" /v FiveMExtras /t REG_SZ /d "cmd.exe /c C:\Windows\FiveMExtras\extras.cmd" /f'
        $atual = if (Test-Path $sc) { [IO.File]::ReadAllText($sc) } else { "@echo off`r`n" }
        if ($atual -notmatch 'FiveMExtras') {
            # vai ANTES de um "exit" no fim do arquivo, se houver
            $novo = if ($atual -match '(?im)^\s*exit\b') { ([regex]'(?im)^(\s*exit\b)').Replace($atual, "$linha`r`n`$1", 1) } else { $atual.TrimEnd() + "`r`n$linha`r`n" }
            [IO.File]::WriteAllText($sc, $novo, (New-Object Text.ASCIIEncoding))
        }
        Write-Host '  FiveMExtras copiado (roda sozinho no primeiro login, pelo RunOnce)' -ForegroundColor Green
    }
    # ajustes-fps.ps1 de dentro da imagem (se houver)
    foreach ($d in "$mount\Windows\Setup\Scripts", "$mount\Windows\WindowsUltraLite") { ArrumarAjustesFps "$d\ajustes-fps.ps1" }
    foreach ($d in "$mount\Windows\Setup\Scripts", "$mount\Windows\WindowsUltraLite") { ArrumarTweaks "$d\tweaks.ps1" }
    foreach ($d in "$mount\Windows\Setup\Scripts", "$mount\Windows\WindowsUltraLite") { ArrumarVisual "$d\visual.ps1" }
    ArrumarSetupComplete "$mount\Windows\Setup\Scripts\SetupComplete.cmd"
    EmagrecerEssenciais "$mount\Windows\Setup\Essenciais"

    # Pesquisa: SearchApp.exe desligado (renomeado para .off) volta
    $busca = "$mount\Windows\SystemApps\Microsoft.Windows.Search_cw5n1h2txyewy"
    if ((Test-Path "$busca\SearchApp.exe.off") -and -not (Test-Path "$busca\SearchApp.exe")) {
        Rename-Item "$busca\SearchApp.exe.off" 'SearchApp.exe'
        Write-Host '  SearchApp.exe religado' -ForegroundColor Green
    }

    # Apps da Microsoft Store: sai tudo. Fica o Recorte e Esboco (print) e as bibliotecas que ele usa.
    $manter = 'VCLibs|UI\.Xaml|NET\.Native|ScreenSketch'
    $apps = try { @(Get-AppxProvisionedPackage -Path $mount) } catch { @() }
    foreach ($ap in $apps) {
        if ($ap.DisplayName -notmatch $manter) {
            # um app que o Windows nao deixa remover nao para o script: so avisa e segue
            try {
                Remove-AppxProvisionedPackage -Path $mount -PackageName $ap.PackageName -ErrorAction Stop | Out-Null
                Write-Host "  App removido: $($ap.DisplayName)" -ForegroundColor DarkGray
            } catch {
                Write-Host "  App mantido (o Windows nao deixa remover): $($ap.DisplayName)" -ForegroundColor DarkYellow
            }
        }
    }

    reg load HKLM\ISO_SYS "$mount\Windows\System32\config\SYSTEM"   | Out-Null
    reg load HKLM\ISO_SW  "$mount\Windows\System32\config\SOFTWARE" | Out-Null
    reg load HKLM\ISO_DEF "$mount\Users\Default\NTUSER.DAT"         | Out-Null
    try {
        $D = 'HKLM\ISO_DEF'; $cv = "$D\Software\Microsoft\Windows\CurrentVersion"
        # 1) Menu Iniciar e pesquisa (igual ao patch)
        RegX 'delete "HKLM\ISO_SW\Policies\Microsoft\Windows\AppPrivacy" /v LetAppsRunInBackground /f'
        # Apps em segundo plano: chave geral DESLIGADA (voce pediu). A pesquisa do Iniciar tem a chave dela
        # (BackgroundAppGlobalToggle), que fica ligada para a pesquisa continuar funcionando.
        RegX "add `"$cv\BackgroundAccessApplications`" /v GlobalUserDisabled /t REG_DWORD /d 1 /f"
        RegX "add `"$cv\Search`" /v BackgroundAppGlobalToggle /t REG_DWORD /d 1 /f"
        RegX "add `"$cv\Search`" /v BingSearchEnabled /t REG_DWORD /d 0 /f"
        RegX "add `"$D\Software\Policies\Microsoft\Windows\Explorer`" /v DisableSearchBoxSuggestions /t REG_DWORD /d 1 /f"
        # 2) Print (igual ao patch): servico da area de transferencia no padrao (3 = manual)
        RegX 'add "HKLM\ISO_SYS\ControlSet001\Services\cbdhsvc" /v Start /t REG_DWORD /d 3 /f'
        # 3) Cores padrao do Windows (azul 0078D7) e as 2 caixinhas desmarcadas
        RegX "add `"$D\Control Panel\Desktop`" /v AutoColorization /t REG_DWORD /d 0 /f"
        RegX "add `"$cv\Themes\Personalize`" /v ColorPrevalence /t REG_DWORD /d 0 /f"
        RegX "add `"$D\Software\Microsoft\Windows\DWM`" /v ColorPrevalence /t REG_DWORD /d 0 /f"
        RegX "add `"$D\Software\Microsoft\Windows\DWM`" /v AccentColor /t REG_DWORD /d 0xffd77800 /f"
        RegX "add `"$D\Software\Microsoft\Windows\DWM`" /v ColorizationColor /t REG_DWORD /d 0xc40078d7 /f"
        RegX "add `"$D\Software\Microsoft\Windows\DWM`" /v ColorizationAfterglow /t REG_DWORD /d 0xc40078d7 /f"
        RegX "delete `"$D\Software\Microsoft\Windows\DWM`" /v AccentColorInactive /f"
        RegX "add `"$cv\Explorer\Accent`" /v AccentColorMenu /t REG_DWORD /d 0xffd77800 /f"
        RegX "add `"$cv\Explorer\Accent`" /v StartColorMenu /t REG_DWORD /d 0xff9e5a00 /f"
        RegX "add `"$cv\Explorer\Accent`" /v AccentPalette /t REG_BINARY /d a6d8ff0076b9ed00429ce3000078d700005a9e000042750000264200f7630c00 /f"

        # 4) Corte pesado: sem Windows Update, sem Store, sem Defender, sem impressora
        $desligar = @(
            # Windows Update e Store
            'wuauserv', 'UsoSvc', 'WaaSMedicSvc', 'DoSvc', 'InstallService',
            # Defender, Seguranca do Windows
            'WinDefend', 'WdNisSvc', 'WdNisDrv', 'WdFilter', 'WdBoot', 'Sense', 'SecurityHealthService', 'wscsvc', 'MsSecFlt',
            # impressora e fax
            'Spooler', 'PrintNotify', 'Fax',
            # diagnostico, relatorios de erro, telemetria
            'DiagTrack', 'dmwappushservice', 'diagnosticshub.standardcollector.service', 'DPS', 'WdiServiceHost', 'WdiSystemHost',
            'WerSvc', 'wercplsupport', 'TroubleshootingSvc',
            # coisas que um PC de FiveM nao usa
            'MapsBroker', 'lfsvc', 'RetailDemo', 'WalletService', 'wisvc', 'SEMgrSvc', 'PhoneSvc', 'icssvc', 'SharedAccess',
            'TrkWks', 'WpcMonSvc', 'SensorService', 'SensrSvc', 'SensorDataService', 'RemoteRegistry', 'RemoteAccess',
            'SCardSvr', 'ScDeviceEnum', 'SCPolicySvc', 'WbioSrvc', 'stisvc', 'FrameServer', 'workfolderssvc', 'AJRouter', 'ALG',
            'NetTcpPortSharing', 'XblAuthManager', 'XblGameSave', 'XboxNetApiSvc', 'CscService', 'WMPNetworkSvc',
            'MixedRealityOpenXRSvc', 'spectrum', 'perceptionsimulation', 'SessionEnv', 'TermService', 'UmRdpService', 'SysMain',
            'edgeupdate', 'edgeupdatem', 'MicrosoftEdgeElevationService'
        )
        foreach ($sv in $desligar) {
            if (Test-Path "HKLM:\ISO_SYS\ControlSet001\Services\$sv") { RegX "add `"HKLM\ISO_SYS\ControlSet001\Services\$sv`" /v Start /t REG_DWORD /d 4 /f" }
        }
        # Indexador da pesquisa LIGADO de novo (voce pediu: sem ele a pesquisa nao achava Discord, Steam, FiveM,
        # Chrome, 7-Zip...). Volta ao padrao do Windows: automatico (atraso). As ISOs -4 em diante vinham com ele desligado.
        if (Test-Path 'HKLM:\ISO_SYS\ControlSet001\Services\WSearch') {
            RegX 'add "HKLM\ISO_SYS\ControlSet001\Services\WSearch" /v Start /t REG_DWORD /d 2 /f'
            RegX 'add "HKLM\ISO_SYS\ControlSet001\Services\WSearch" /v DelayedAutostart /t REG_DWORD /d 1 /f'
        }
        $P = 'HKLM\ISO_SW\Policies\Microsoft'
        RegX "add `"$P\Windows\WindowsUpdate\AU`" /v NoAutoUpdate /t REG_DWORD /d 1 /f"
        RegX "add `"$P\Windows\WindowsUpdate`" /v DoNotConnectToWindowsUpdateInternetLocations /t REG_DWORD /d 1 /f"
        RegX "add `"$P\Windows\WindowsUpdate`" /v ExcludeWUDriversInQualityUpdate /t REG_DWORD /d 1 /f"
        RegX "add `"$P\WindowsStore`" /v RemoveWindowsStore /t REG_DWORD /d 1 /f"
        RegX "add `"$P\WindowsStore`" /v AutoDownload /t REG_DWORD /d 2 /f"
        RegX "add `"$P\Windows Defender`" /v DisableAntiSpyware /t REG_DWORD /d 1 /f"
        foreach ($v in 'DisableRealtimeMonitoring', 'DisableBehaviorMonitoring', 'DisableOnAccessProtection', 'DisableScanOnRealtimeEnable') {
            RegX "add `"$P\Windows Defender\Real-Time Protection`" /v $v /t REG_DWORD /d 1 /f"
        }
        RegX "add `"$P\Windows Defender\Spynet`" /v SpynetReporting /t REG_DWORD /d 0 /f"
        RegX "add `"$P\Windows Defender\Spynet`" /v SubmitSamplesConsent /t REG_DWORD /d 2 /f"
        RegX "add `"$P\Windows Defender Security Center\Notifications`" /v DisableNotifications /t REG_DWORD /d 1 /f"
        RegX "add `"$P\Windows\System`" /v EnableSmartScreen /t REG_DWORD /d 0 /f"
        RegX 'add "HKLM\ISO_SW\Microsoft\Windows\CurrentVersion\Explorer" /v SmartScreenEnabled /t REG_SZ /d Off /f'
        RegX 'delete "HKLM\ISO_SW\Microsoft\Windows\CurrentVersion\Run" /v SecurityHealth /f'
        RegX "add `"$P\Edge`" /v StartupBoostEnabled /t REG_DWORD /d 0 /f"
        RegX "add `"$P\Edge`" /v BackgroundModeEnabled /t REG_DWORD /d 0 /f"
        # Edge e Edge Update fora por completo (voce pediu). Pastas e atalhos saem no passo 8 (emagrecer); aqui sai o
        # resto: "Microsoft Edge" e "Microsoft Edge Update" em Configuracoes > Apps, os 3 servicos, as tarefas de
        # atualizacao e o registro dele como navegador (programas padrao, Win+R msedge, Active Setup).
        # Fica so o WebView2: nao e o navegador, e alguns programas usam ele para mostrar telas.
        # Devolve os comandos do reg.exe que ainda faltam (lista vazia = tudo fora).
        function RestosEdge {
            $sw = 'HKLM\ISO_SW'; $tc = 'Microsoft\Windows NT\CurrentVersion\Schedule\TaskCache'
            foreach ($u in 'Microsoft\Windows\CurrentVersion\Uninstall', 'WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall') {
                foreach ($k in @(Get-ChildItem "HKLM:\ISO_SW\$u" -ErrorAction SilentlyContinue)) {
                    if ((Get-ItemProperty $k.PSPath -ErrorAction SilentlyContinue).DisplayName -in 'Microsoft Edge', 'Microsoft Edge Update') { "delete `"$sw\$u\$($k.PSChildName)`" /f" }
                }
            }
            foreach ($sv in 'edgeupdate', 'edgeupdatem', 'MicrosoftEdgeElevationService') {
                if (Test-Path "HKLM:\ISO_SYS\ControlSet001\Services\$sv") { "delete `"HKLM\ISO_SYS\ControlSet001\Services\$sv`" /f" }
            }
            foreach ($t in @(Get-ChildItem "HKLM:\ISO_SW\$tc\Tree" -ErrorAction SilentlyContinue | Where-Object { $_.PSChildName -like 'MicrosoftEdgeUpdate*' })) {
                $id = (Get-ItemProperty $t.PSPath -ErrorAction SilentlyContinue).Id
                if ($id) { foreach ($s in 'Tasks', 'Plain', 'Boot', 'Logon', 'Maintenance') { if (Test-Path "HKLM:\ISO_SW\$tc\$s\$id") { "delete `"$sw\$tc\$s\$id`" /f" } } }
                "delete `"$sw\$tc\Tree\$($t.PSChildName)`" /f"
            }
            # o Edge e o proprio Edge Update na lista do atualizador (o WebView2 tem o dele, que fica)
            foreach ($id in '{56EB18F8-B008-4CBD-B6D2-8C97FE7E9062}', '{F3C4FE00-EFD5-403B-9569-398A20F1BA4A}') {
                foreach ($s in 'Clients', 'ClientState', 'ClientStateMedium') {
                    if (Test-Path "HKLM:\ISO_SW\WOW6432Node\Microsoft\EdgeUpdate\$s\$id") { "delete `"$sw\WOW6432Node\Microsoft\EdgeUpdate\$s\$id`" /f" }
                }
            }
            foreach ($k in 'Clients\StartMenuInternet\Microsoft Edge', 'WOW6432Node\Clients\StartMenuInternet\Microsoft Edge',
                           'Microsoft\Windows\CurrentVersion\App Paths\msedge.exe', 'Classes\MSEdgeHTM', 'Classes\MSEdgePDF', 'Classes\MSEdgeMHT') {
                if (Test-Path "HKLM:\ISO_SW\$k") { "delete `"$sw\$k`" /f" }
            }
            if ($null -ne (Get-ItemProperty 'HKLM:\ISO_SW\RegisteredApplications' -ErrorAction SilentlyContinue).'Microsoft Edge') { "delete `"$sw\RegisteredApplications`" /v `"Microsoft Edge`" /f" }
            $as = 'Microsoft\Active Setup\Installed Components'
            foreach ($k in @(Get-ChildItem "HKLM:\ISO_SW\$as" -ErrorAction SilentlyContinue)) {
                if ("$((Get-ItemProperty $k.PSPath -ErrorAction SilentlyContinue).StubPath)" -match 'msedge\.exe|\\Microsoft\\Edge\\') { "delete `"$sw\$as\$($k.PSChildName)`" /f" }
            }
        }
        $edgeAchados = @(RestosEdge)
        foreach ($c in $edgeAchados) { RegX $c }
        # Sem o app Fotos: o Visualizador de Fotos classico do Windows abre as imagens
        foreach ($x in '.jpg', '.jpeg', '.png', '.bmp', '.gif', '.tif', '.tiff', '.ico') {
            RegX "add `"HKLM\ISO_SW\Microsoft\Windows Photo Viewer\Capabilities\FileAssociations`" /v $x /t REG_SZ /d PhotoViewer.FileAssoc.Tiff /f"
        }

        # 5) Power Throttling desligado (disable-powerthrottling.reg): o Windows nao "freia" programas em segundo plano
        RegX 'add "HKLM\ISO_SYS\ControlSet001\Control\Power\PowerThrottling" /v PowerThrottlingOff /t REG_DWORD /d 1 /f'

        # 6) Modo de energia "Melhor desempenho" (Configuracoes > Sistema > Energia e suspensao), na tomada e na
        #    bateria. Vale com plano do tipo Equilibrado, como o promax, que o plano-energia.ps1 deixa ativo em todo boot.
        #    A chave dele e protegida: se o Administrador nao conseguir gravar, a conferencia abaixo grava como SYSTEM.
        $pe = 'ControlSet001\Control\Power\User\PowerSchemes'; $melhor = 'ded574b5-45a0-4f42-8737-46345c09c238'
        foreach ($v in 'ActiveOverlayAcPowerScheme', 'ActiveOverlayDcPowerScheme') { RegX "add `"HKLM\ISO_SYS\$pe`" /v $v /t REG_SZ /d $melhor /f" }
        # 7) Sem o aviso "Turn on Windows Security Center service" (Seguranca e Manutencao): a Central de
        #    Seguranca fica desligada de proposito (sem Defender)
        $aviso = 'Software\Microsoft\Windows\CurrentVersion\Notifications\Settings\Windows.SystemToast.SecurityAndMaintenance'
        RegX "add `"$D\$aviso`" /v Enabled /t REG_DWORD /d 0 /f"

        # FiveMExtras: com o setup.ps1 novo ele roda de dentro dele, entao o RunOnce antigo (a segunda janela) sai do
        # registro da imagem. Sem setup.ps1 na ISO, o RunOnce fica, como antes (se o SetupComplete nao rodar, este garante).
        if ($fivemOk) { RegX 'delete "HKLM\ISO_SW\Microsoft\Windows\CurrentVersion\RunOnce" /v FiveMExtras /f' }
        else { RegX 'add "HKLM\ISO_SW\Microsoft\Windows\CurrentVersion\RunOnce" /v FiveMExtras /t REG_SZ /d "cmd.exe /c C:\Windows\FiveMExtras\extras.cmd" /f' }

        # Conferencia do principal: se faltar, para aqui
        $ok = (Get-ItemProperty 'HKLM:\ISO_SYS\ControlSet001\Services\cbdhsvc').Start -eq 3 -and
              (Get-ItemProperty 'HKLM:\ISO_DEF\Software\Microsoft\Windows\DWM').ColorPrevalence -eq 0 -and
              (Get-ItemProperty 'HKLM:\ISO_DEF\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize').ColorPrevalence -eq 0 -and
              (Get-ItemProperty 'HKLM:\ISO_DEF\Software\Microsoft\Windows\CurrentVersion\Search').BackgroundAppGlobalToggle -eq 1 -and
              ($fivemOk -ne [bool](Get-ItemProperty 'HKLM:\ISO_SW\Microsoft\Windows\CurrentVersion\RunOnce' -ErrorAction SilentlyContinue).FiveMExtras) -and
              (Get-ItemProperty 'HKLM:\ISO_SYS\ControlSet001\Services\wuauserv').Start -eq 4 -and
              (Get-ItemProperty 'HKLM:\ISO_SYS\ControlSet001\Control\Power\PowerThrottling').PowerThrottlingOff -eq 1
        if (-not $ok) { throw 'As alteracoes no registro da imagem nao foram aplicadas' }
        # Melhor desempenho, aviso e indexador: confere um por um. O que faltar e gravado de novo como SYSTEM.
        # Se ainda faltar, so avisa e a ISO sai do mesmo jeito (o FiveMExtras aplica de novo no primeiro login).
        $novos = @(
            @{ Nome = 'Melhor desempenho'
               Ok   = { $p = Get-ItemProperty "HKLM:\ISO_SYS\$pe" -ErrorAction SilentlyContinue
                        $p.ActiveOverlayAcPowerScheme -eq $melhor -and $p.ActiveOverlayDcPowerScheme -eq $melhor }
               Reg  = @(foreach ($v in 'ActiveOverlayAcPowerScheme', 'ActiveOverlayDcPowerScheme') { "add `"HKLM\ISO_SYS\$pe`" /v $v /t REG_SZ /d $melhor /f" }) },
            @{ Nome = 'sem aviso da Central de Seguranca'
               Ok   = { (Get-ItemProperty "HKLM:\ISO_DEF\$aviso" -ErrorAction SilentlyContinue).Enabled -eq 0 }
               Reg  = @("add `"$D\$aviso`" /v Enabled /t REG_DWORD /d 0 /f") },
            @{ Nome = 'indexador ligado'
               Ok   = { -not (Test-Path 'HKLM:\ISO_SYS\ControlSet001\Services\WSearch') -or
                        (Get-ItemProperty 'HKLM:\ISO_SYS\ControlSet001\Services\WSearch' -ErrorAction SilentlyContinue).Start -eq 2 }
               Reg  = @('add "HKLM\ISO_SYS\ControlSet001\Services\WSearch" /v Start /t REG_DWORD /d 2 /f',
                        'add "HKLM\ISO_SYS\ControlSet001\Services\WSearch" /v DelayedAutostart /t REG_DWORD /d 1 /f') },
            @{ Nome = 'apps em segundo plano desligados'
               Ok   = { (Get-ItemProperty 'HKLM:\ISO_DEF\Software\Microsoft\Windows\CurrentVersion\BackgroundAccessApplications' -ErrorAction SilentlyContinue).GlobalUserDisabled -eq 1 }
               Reg  = @("add `"$cv\BackgroundAccessApplications`" /v GlobalUserDisabled /t REG_DWORD /d 1 /f") },
            @{ Nome  = "Edge e Edge Update fora (registro: $($edgeAchados.Count) itens)"
               Ok    = { -not @(RestosEdge).Count }
               Reg   = @(RestosEdge)
               Aviso = 'parte do registro dele ficou na ISO (os arquivos saem do mesmo jeito, entao ele nao abre nem atualiza)' }
        )
        $faltam = @($novos | Where-Object { -not (& $_.Ok) })
        if ($faltam.Count) {
            Write-Host "  Chave protegida, gravando como SYSTEM: $(@($faltam | ForEach-Object { $_.Nome }) -join ', ')" -ForegroundColor DarkGray
            RegComoSistema @($faltam | ForEach-Object { $_.Reg })
            $faltam = @($faltam | Where-Object { -not (& $_.Ok) })
        }
        $feitos = @($novos | Where-Object { $faltam -notcontains $_ } | ForEach-Object { $_.Nome })
        Write-Host "  Registro: Iniciar/pesquisa, print, cores, corte pesado (Update/Store/Defender)$(if ($feitos.Count) { ', ' + ($feitos -join ', ') })" -ForegroundColor Green
        foreach ($f in $faltam) {
            $avisos += if ($f.Aviso) { "$($f.Nome): $($f.Aviso)" } else { "$($f.Nome): nao ficou gravado na ISO. O FiveMExtras aplica de novo no primeiro login." }
            Write-Host "  AVISO: $($avisos[-1])" -ForegroundColor Yellow
        }
        $total++
    } finally {
        [gc]::Collect(); Start-Sleep 2
        foreach ($h in 'ISO_SYS', 'ISO_SW', 'ISO_DEF') { reg unload "HKLM\$h" | Out-Null }
    }

    # 8) Emagrecer a imagem (voce escolheu): sem Recuperacao (WinRE), sem Edge, sem copias antigas do WinSxS.
    #    Rede, Bluetooth, USB, video e som ficam. Tambem sem o MRT (voce pediu). Os drivers de impressora e modem saem
    #    no 8b, depois da limpeza do WinSxS.
    #    Os recursos opcionais NAO saem mais: remover eles deixava a imagem com remocoes pendentes e a instalacao
    #    parava antes do primeiro reinicio ("Setup cannot continue due to a corrupted installation file").
    Write-Host '  Emagrecendo a imagem (MRT, WinRE, Edge e Edge Update, WinSxS)...' -ForegroundColor Cyan
    # Os arquivos do Windows sao do TrustedInstaller: o icacls sozinho nao troca esse dono, e o arquivo nao saia (por isso
    # os drivers de impressora e modem nunca tinham saido). O takeown troca. O "sim" do takeown muda com o idioma do
    # Windows (Y, S, J, O...): a letra vem do proprio Windows, pelo choice.
    $sim = 'Y'
    if ("$(cmd /c 'choice <nul 2>nul')" -match '\[(\w),') { $sim = $Matches[1] }
    function Apagar($p) {
        if (-not (Test-Path -LiteralPath $p)) { return }
        if (Test-Path -LiteralPath $p -PathType Container) {
            cmd /c "takeown /f `"$p`" /a /r /d $sim >nul 2>&1 & icacls `"$p`" /grant *S-1-5-32-544:F /t /c /q >nul 2>&1"
        } else {
            cmd /c "takeown /f `"$p`" /a >nul 2>&1 & icacls `"$p`" /grant *S-1-5-32-544:F /c /q >nul 2>&1"
        }
        Remove-Item -LiteralPath $p -Recurse -Force -ErrorAction SilentlyContinue
    }
    Apagar "$mount\Windows\System32\MRT.exe"   # removedor de virus do Windows Update (o Update ja esta desligado), so se existir
    Apagar "$mount\Windows\System32\Recovery\Winre.wim"
    # Edge e Edge Update: as pastas (nas duas Program Files), os atalhos (Iniciar, area de trabalho, barra de tarefas,
    # tambem os do perfil padrao que vira o seu usuario) e os arquivos das tarefas de atualizacao. O WebView2 fica.
    foreach ($pf in 'Program Files (x86)', 'Program Files') { foreach ($ed in 'Edge', 'EdgeCore', 'EdgeUpdate') { Apagar "$mount\$pf\Microsoft\$ed" } }
    # (os atalhos-ponte do perfil, como "Default User" e "All Users", apontam para o SEU C:, por isso ficam de fora)
    $perfis = @(Get-ChildItem "$mount\Users" -Directory -Force -ErrorAction SilentlyContinue | Where-Object { -not ($_.Attributes -band [IO.FileAttributes]::ReparsePoint) })
    Apagar "$mount\ProgramData\Microsoft\Windows\Start Menu\Programs\Microsoft Edge.lnk"
    foreach ($u in $perfis) {
        foreach ($sub in 'Desktop', 'AppData\Roaming\Microsoft\Windows\Start Menu\Programs', 'AppData\Roaming\Microsoft\Internet Explorer\Quick Launch',
                         'AppData\Roaming\Microsoft\Internet Explorer\Quick Launch\User Pinned\TaskBar') { Apagar "$($u.FullName)\$sub\Microsoft Edge.lnk" }
    }
    foreach ($t in @(Get-ChildItem "$mount\Windows\System32\Tasks" -Force -File -Filter 'MicrosoftEdgeUpdate*' -ErrorAction SilentlyContinue)) { Apagar $t.FullName }
    dism /Image:$mount /Cleanup-Image /StartComponentCleanup /ResetBase | Out-Null
    if ($LASTEXITCODE -ne 0) { Write-Host '  AVISO: a limpeza do WinSxS nao rodou (o resto continua)' -ForegroundColor Yellow }

    # 8b) Cortes no estilo da GGOS (voce pediu). So arquivos soltos, depois da limpeza do WinSxS: nenhum pacote ou recurso
    #     do Windows sai, entao nada fica pendente para a instalacao (o "corrupted installation file" vinha disso).
    #     Conferido antes: a instalacao nao usa nenhum deles (log da instalacao do seu PC); fora os do proprio Mapas, nenhum
    #     programa que fica precisa deles para abrir; o FiveM, o GTA, o Steam, o Discord e o Chrome abertos nao usam
    #     nenhum; e a GGOS vem sem todos eles. Ficam de fora de proposito: o WMI (o FiveM usa para identificar o PC), a voz
    #     (o Discord /tts e o Chrome usam), os .NET NativeImages que o PowerShell usa (ele abre bem mais rapido com eles;
    #     os outros saem) e o AllJoyn (o "Adicionar dispositivo" do Bluetooth carrega ele).
    Write-Host '  Cortes estilo GGOS (teclados e fontes asiaticas extras, Migration, Defender, codec RAW, Realidade Mista, Mapas, telemetria, impressora/modem, OneDrive, papeis de parede, corretor, apps sem uso, sons, escrita a mao, NativeImages)...' -ForegroundColor Cyan
    function Tamanho($p) {
        if (-not (Test-Path -LiteralPath $p)) { return [int64]0 }
        if (Test-Path -LiteralPath $p -PathType Leaf) { return [int64](Get-Item -LiteralPath $p -Force).Length }
        [int64](@(Get-ChildItem -LiteralPath $p -Recurse -Force -File -ErrorAction SilentlyContinue) | Measure-Object Length -Sum).Sum
    }
    # Caminho dentro da imagem (sem o $mount\ do comeco), para a lista de cortes
    function Relativo($itens) { @($itens | ForEach-Object { $_.FullName.Substring($mount.Length + 1) }) }
    # .NET NativeImages (o "cache" ja compilado dos programas .NET): ficam as 22 que o PowerShell carrega rodando os comandos
    # dos scripts da ISO (medido no seu PC), entao ele e as tarefas da FiveM OS abrem rapido igual. Saem as de 32 bits e as
    # de 64 que nenhuma dessas usa (as de janela WPF, por exemplo): um programa .NET que usava alguma delas abre um pouco
    # mais devagar (o Windows compila na hora, a cada vez que ele abre). Com o FiveM, o GTA, a Steam, o Discord, o Chrome e
    # o Spotify abertos no seu PC, so o PowerShell usava o .NET.
    $niPowerShell = 'mscorlib', 'System', 'System.Core', 'System.Management.Automation', 'Microsoft.PowerShell.ConsoleHost',
        'Microsoft.PowerShell.Commands.Utility', 'Microsoft.PowerShell.Commands.Management', 'Microsoft.PowerShell.Security',
        'Microsoft.Management.Infrastructure', 'Microsoft.Management.Infrastructure.Native', 'Microsoft.Management.Infrastructure.CimCmdlets',
        'System.Management', 'System.DirectoryServices', 'System.Xml', 'System.Numerics', 'System.Data', 'System.Configuration',
        'System.Configuration.Install', 'System.Transactions', 'System.ServiceProcess', 'System.Drawing', 'System.Windows.Forms'
    $niSai = @(foreach ($r in 'Windows\assembly\NativeImages_v4.0.30319_32', 'Windows\assembly\NativeImages_v4.0.30319_64') {
        foreach ($d in @(Get-ChildItem -LiteralPath "$mount\$r" -Directory -Force -ErrorAction SilentlyContinue)) {
            if ($r -like '*_64') {
                $doPs = @(Get-ChildItem -LiteralPath $d.FullName -Recurse -Force -File -Filter '*.ni.dll' -ErrorAction SilentlyContinue |
                    Where-Object { $niPowerShell -contains ($_.Name -replace '\.ni\.dll$', '') })
                if ($doPs.Count) { continue }
            }
            "$r\$($d.Name)"
        }
    })
    # Escrita a mao (voce pediu, depois da ISO de 1,71 GB): nas pastas ink de 64 e de 32 bits saem so o reconhecedor da
    # escrita (com os modelos de idioma), o reconhecedor de gestos da caneta e a personalizacao da escrita (ShapeCollector,
    # InputPersonalization e os ips*.xml), mais os .mui deles. Ficam o teclado virtual (TabTip, tiptsf, tabskb, as
    # pastas fsdefinitions...) e a tinta do Windows (InkObj, InkDiv, rtscom, tpcps, Microsoft.Ink). A GGOS vem sem eles,
    # e no seu PC nenhum programa aberto carregava nada da pasta ink.
    $ink = "$mount\Program Files\Common Files\microsoft shared\ink", "$mount\Program Files (x86)\Common Files\Microsoft Shared\ink"
    $escrita = '^(mshw\w*\.dll|hwr\w*\.dat|pen(chs|cht|jpn|kor|usa)\.dll|ips\w+\.xml|Alphabet\.xml|Content\.xml|ShapeCollector\.exe|InputPersonalization\.exe|TabIpsps\.dll|IpsMigrationPlugin\.dll|ThirdPartyNotices\.MSHWLatin\.txt)'
    $cortes = [ordered]@{
        # so os teclados (IME) do japones, coreano e chines: o ABNT2 e o ingles ficam, e letra asiatica continua aparecendo
        'teclados asiaticos' = @('Windows\IME\IMEJP', 'Windows\IME\IMEKR', 'Windows\IME\IMETC', 'Windows\InputMethod\CHS', 'Windows\InputMethod\CHT',
            'Windows\System32\IME\IMEJP', 'Windows\System32\IME\IMEKR', 'Windows\System32\IME\IMETC', 'Windows\System32\IME\SHARED',
            'Windows\SysWOW64\IME\IMEJP', 'Windows\SysWOW64\IME\IMEKR', 'Windows\SysWOW64\IME\IMETC', 'Windows\SysWOW64\IME\SHARED',
            'Program Files\Windows NT\TableTextService', 'Program Files (x86)\Windows NT\TableTextService')
        # so os pesos extras (negrito, fina, ExtB): fica a normal de cada uma (YaHei, JhengHei, Malgun, SimSun e a Yu Gothic
        # UI do YuGothM, que o Windows usa para letra japonesa), entao nick com letra asiatica continua aparecendo.
        # O StaticCache.dat e o cache dessas fontes: o Windows monta outro sozinho.
        'fontes asiaticas extras' = @('Windows\Fonts\msyhbd.ttc', 'Windows\Fonts\msyhl.ttc', 'Windows\Fonts\msjhbd.ttc', 'Windows\Fonts\msjhl.ttc',
            'Windows\Fonts\malgunbd.ttf', 'Windows\Fonts\malgunsl.ttf', 'Windows\Fonts\YuGothB.ttc', 'Windows\Fonts\YuGothL.ttc', 'Windows\Fonts\YuGothR.ttc',
            'Windows\Fonts\mingliub.ttc', 'Windows\Fonts\simsunb.ttf', 'Windows\Fonts\StaticCache.dat')
        # o "Migration": so serve para atualizar um Windows antigo por cima
        'Migration' = @('Windows\System32\migwiz', 'Windows\SysWOW64\migwiz')
        # o Defender ja estava desligado (servicos e politicas): estes sao os arquivos dele que sobravam
        'restos do Defender' = @('Program Files\Windows Defender', 'Program Files (x86)\Windows Defender', 'Program Files\Windows Defender Advanced Threat Protection')
        # foto RAW de camera profissional (.CR2, .NEF, .ARW, .DNG); JPG, PNG, GIF, BMP e TIFF continuam abrindo
        'codec RAW de camera' = @('Windows\System32\windowscodecsraw.dll', 'Windows\SysWOW64\windowscodecsraw.dll')
        # oculos de Realidade Mista (Windows Mixed Reality)
        'Realidade Mista' = @('Windows\System32\hydrogen.dll', 'Windows\System32\hologramworld.dll', 'Windows\System32\windows.mirage.dll',
            'Windows\System32\dholographicdisplay.dll', 'Windows\System32\hologramcompositor.dll', 'Windows\SysWOW64\windows.mirage.dll')
        # o app Mapas ja nao existe nesta ISO, e o MapsBroker ja estava desligado
        'Mapas' = @('Windows\System32\bingmaps.dll', 'Windows\System32\maprouter.dll', 'Windows\System32\mapgeocoder.dll', 'Windows\System32\Windows.UI.Xaml.Maps.dll',
            'Windows\SysWOW64\bingmaps.dll', 'Windows\SysWOW64\maprouter.dll', 'Windows\SysWOW64\mapgeocoder.dll', 'Windows\SysWOW64\Windows.UI.Xaml.Maps.dll')
        # telemetria (o servico DiagTrack ja estava desligado)
        'telemetria' = @('Windows\System32\diagtrack.dll', 'Windows\System32\tellib.dll', 'Windows\System32\aitstatic.exe')
        # impressora e modem: voce escolheu "sem impressora" (o Spooler ja estava desligado)
        'drivers de impressora e modem' = @(Get-ChildItem "$mount\Windows\System32\DriverStore\FileRepository" -Directory -ErrorAction SilentlyContinue |
            Where-Object { $_.Name -match '^(prn|ntprint|mdm)' } | ForEach-Object { $_.FullName.Substring($mount.Length + 1) })
        # Daqui para baixo: a segunda leva de cortes da GGOS (voce pediu, depois da v2). A GGOS vem sem todos eles.
        # o instalador do OneDrive: o OneDrive ja e bloqueado (politica DisableFileSyncNGSC do R.reg) e nem chegava a instalar
        'instalador do OneDrive' = @('Windows\SysWOW64\OneDriveSetup.exe', 'Windows\System32\OneDriveSetup.exe')
        # papeis de parede e fotos da tela de bloqueio: o fundo ja e preto (padrao.ps1); a tela de bloqueio fica com cor lisa
        'papeis de parede e fotos da tela de bloqueio' = @('Windows\Web')
        # corretor ortografico do Windows: so tinha o do ingles (portugues ele nem tinha nesta ISO)
        'corretor ortografico em ingles' = @('Windows\Globalization\ELS\SpellDictionaries')
        # fontes chinesas, japonesas e coreanas da tela de boot do Windows instalado (o boot e em ingles)
        'fontes asiaticas do boot' = Relativo @(Get-ChildItem "$mount\Windows\Boot\Fonts" -File -Force -ErrorAction SilentlyContinue |
            Where-Object { $_.Name -match '^(chs|cht|jpn|kor|malgunn?|meiryon?|msjhn?|msyhn?)_boot\.ttf$' })
        # apps do sistema sem uso: Seguranca do Windows (o Defender ja nao existe), ferramentas de dev do Edge (o Edge ja saiu),
        # Controle ocular, Fazer um Teste, Chamadas do celular, boas-vindas do Narrador (o Narrador fica), Pessoas e o
        # bloqueio de quiosque (Acesso atribuido)
        '8 apps do sistema sem uso' = Relativo @(Get-ChildItem "$mount\Windows\SystemApps" -Directory -Force -ErrorAction SilentlyContinue |
            Where-Object { $_.Name -match '^Microsoft\.(Windows\.(SecHealthUI|SecureAssessmentBrowser|CallingShellApp|NarratorQuickStart|PeopleExperienceHost|AssignedAccessLockApp)|MicrosoftEdgeDevToolsClient|ECApp)_' })
        # sons de alarme e toque: eram do app Alarmes, que ja nao existe
        'sons de alarme e toque' = Relativo @(Get-ChildItem "$mount\Windows\Media" -File -Force -ErrorAction SilentlyContinue | Where-Object { $_.Name -match '^(Alarm|Ring)' })
        # MS Gothic (japones antigo): a Yu Gothic UI continua mostrando letra japonesa
        'MS Gothic' = @('Windows\Fonts\msgothic.ttc')
        # escrita a mao: os arquivos de cima ficam so no topo de cada pasta ink (nas subpastas, so os .mui deles)
        'reconhecimento da escrita a mao' = Relativo @(@(Get-ChildItem -LiteralPath $ink -File -Force -ErrorAction SilentlyContinue |
                Where-Object { $_.Name -match ($escrita + '$') }) +
            @(Get-ChildItem -LiteralPath $ink -Recurse -File -Force -Filter '*.mui' -ErrorAction SilentlyContinue |
                Where-Object { $_.Name -match ($escrita + '\.mui$') }))
        '.NET NativeImages (menos as do PowerShell)' = $niSai
    }
    $menos = [int64]0; $sobrou = @()
    foreach ($k in $cortes.Keys) {
        $antes = [int64]0; $depois = [int64]0
        foreach ($c in $cortes[$k]) { $p = "$mount\$c"; $antes += Tamanho $p; Apagar $p; $depois += Tamanho $p }
        $menos += $antes - $depois
        if ($depois -gt 0) { $sobrou += '{0} ({1:N1} MB)' -f $k, ($depois / 1MB) }
    }
    Write-Host ('  Cortes estilo GGOS: {0:N0} MB a menos dentro do Windows (antes da compressao)' -f ($menos / 1MB)) -ForegroundColor Green
    if ($sobrou.Count) {
        $avisos += "o Windows nao deixou apagar tudo de: $($sobrou -join ', '). O resto saiu e a ISO funciona igual."
        Write-Host "  AVISO: $($avisos[-1])" -ForegroundColor Yellow
    }

    dism /Unmount-Image /MountDir:$mount /Commit | Out-Null
    if ($LASTEXITCODE -ne 0) { dism /Unmount-Image /MountDir:$mount /Discard | Out-Null; throw "Falha ao salvar a edicao $($e.ImageIndex)" }
}

# ---------- Recomprimir: a ISO nova nao fica maior que a original ----------
# .esd: volta para .esd (compressao maxima, "recovery"). .wim: reexporta e tira o espaco que sobrou das edicoes.
if (-not $fivemOk) { Write-Host '  AVISO: nao achei o setup.ps1 da ISO: sem a barra de 0 a 100% e sem o FiveM; o FiveMExtras roda sozinho pelo RunOnce, como antes' -ForegroundColor Yellow }
Write-Host "`n[3b] Recomprimindo a imagem do Windows (a parte mais demorada: pode passar de 1 hora, NAO feche)..." -ForegroundColor Cyan
# sempre .esd com compressao "recovery" (a maior que o instalador do Windows aceita)
$destino = $esd
$compressao = 'recovery'
foreach ($i in (Get-WindowsImage -ImagePath $wim).ImageIndex) {
    dism /Export-Image /SourceImageFile:$wim /SourceIndex:$i /DestinationImageFile:$destino /Compress:$compressao /CheckIntegrity | Out-Null
    if ($LASTEXITCODE -ne 0) { throw "Falha ao recomprimir a edicao $i" }
}
Remove-Item $wim -Force

# boot.wim: fica so a parte do instalador (indice 2 "Setup"); o WinPE do indice 1 nao e usado
$bw = "$src\sources\boot.wim"
$bi = @(Get-WindowsImage -ImagePath $bw)
if ($bi.Count -ge 2 -and $bi[1].ImageName -match 'Setup') {
    dism /Export-Image /SourceImageFile:$bw /SourceIndex:2 /DestinationImageFile:"$src\sources\boot-novo.wim" /Compress:max /Bootable | Out-Null
    if ($LASTEXITCODE -eq 0) { Remove-Item $bw -Force; Rename-Item "$src\sources\boot-novo.wim" 'boot.wim' }
    else { Remove-Item "$src\sources\boot-novo.wim" -Force -ErrorAction SilentlyContinue; Write-Host '  AVISO: boot.wim mantido como estava' -ForegroundColor Yellow }
}

# Instalador (boot.wim) mais leve, no estilo da GGOS (voce pediu). Sai so o que a tela de instalacao nao usa; nada muda no
# Windows instalado (ele vem do install.esd). Sao arquivos soltos, como no 8b:
#   - WinSxS: as copias antigas (as diferencas das atualizacoes), os pacotes e o servicing de 32 bits. Ficam o servicing de
#     64 bits, os controles comuns, o GDI+ e os manifestos (a GGOS deixa ainda menos)
#   - a voz do Narrador da tela de instalacao
#   - drivers de placa de rede (a instalacao pelo boot nao usa internet) e de armazenamento de servidor (Fibre Channel,
#     iSCSI, InfiniBand, fita). Os de SSD, HD, NVMe, RAID de PC, USB, teclado, mouse e de disco das maquinas virtuais ficam
#   - fontes chinesas, japonesas e coreanas do boot
Write-Host '  Instalador (boot.wim): tirando o que a tela de instalacao nao usa...' -ForegroundColor Cyan
$bi = @(Get-WindowsImage -ImagePath $bw)
$bix = @($bi | Where-Object { $_.ImageName -match 'Setup' } | ForEach-Object { $_.ImageIndex })
$bix = if ($bix.Count) { $bix[-1] } else { $bi[-1].ImageIndex }
$bwAntes = (Get-Item -LiteralPath $bw).Length
$bmount = "$Work\bootmount"
New-Item -ItemType Directory -Force -Path $bmount | Out-Null
dism /Mount-Image /ImageFile:$bw /Index:$bix /MountDir:$bmount | Out-Null
if ($LASTEXITCODE -ne 0) {
    dism /Unmount-Image /MountDir:$bmount /Discard | Out-Null
    $avisos += 'o instalador (boot.wim) nao montou e ficou como estava (a ISO funciona igual, so fica uns 85 MB maior)'
    Write-Host "  AVISO: $($avisos[-1])" -ForegroundColor Yellow
} else {
    $sxs = "$bmount\Windows\WinSxS"
    $sxsFica = '^amd64_microsoft\.windows\.(common-controls|c\.\.-controls\.resources|gdiplus|isolationautomation|i\.\.utomation\.proxystub|systemcompatible)_|^amd64_microsoft-windows-(servicingstack|s\.\.(ck|-installers|ingstack|stack|cingstack|gstack|ngstack|llers|formers|ransformers|k-transformers)[-.])'
    $sxsSai = @(Get-ChildItem -LiteralPath $sxs -Directory -Force -ErrorAction SilentlyContinue | Where-Object { $_.Name -match '^(amd64|x86|wow64|msil)_' -and $_.Name -notmatch $sxsFica })
    $redes = '^(net(evbda|qevbda|bnad8|mlx5|mlx4eth63|1ix64|nvma|nvm64|40i68|xix64|l1c63x64|k57a|bvbda|bxnda|elx|myk64|e1e3e|e1g6032e|1ic64|qenda|t4x64|bc63a|bc64|ax88179_178a|ax88772|e1i63x64|ix64|ixn|ixb|i40ea|i40eb|ianw|iwm|ixs|e1q|e1r|e1c|e1d|e2f|rtwlane|rtwlane01|rtwlanu|rwifi|athw8x|athwnx|wtw|wew|wlv64)|rt640x64|rtux64w10|msux64w10|b57nd60a|bnxtnd|mwlu97w8x64|ipoib6x|mlx4_bus|cht4vx64|cht4sx64|wnetvsc|bfad|bfadfcoe|ql2300|ql40xx2i|qlfcoei|qeois|qefcoe|bxois|bxfcoe|elxstor|elxfcoe|mchgr|1394)\.inf_amd64_[0-9a-f]{16}$'
    $pacotes = @(Get-ChildItem -LiteralPath "$bmount\Windows\System32\DriverStore\FileRepository" -Directory -Force -ErrorAction SilentlyContinue | Where-Object { $_.Name -match $redes })
    # os .sys desses pacotes tambem ficam em System32\drivers (nenhum outro pacote do instalador usa esses nomes)
    $sysRede = @($pacotes | ForEach-Object { Get-ChildItem -LiteralPath $_.FullName -Recurse -Force -File -Filter '*.sys' -ErrorAction SilentlyContinue } | ForEach-Object { $_.Name } | Sort-Object -Unique)
    $bItens = @(@($pacotes | ForEach-Object { $_.FullName }) +
        @($sysRede | ForEach-Object { "$bmount\Windows\System32\drivers\$_" }) +
        @('Windows\Speech', 'Windows\Speech_OneCore', 'Windows\System32\Speech', 'Windows\System32\Speech_OneCore', 'Windows\SysWOW64\Speech' | ForEach-Object { "$bmount\$_" }) +
        @(Get-ChildItem -LiteralPath "$bmount\Windows\Boot\Fonts" -File -Force -ErrorAction SilentlyContinue |
            Where-Object { $_.Name -match '^(chs|cht|jpn|kor|malgunn?|meiryon?|msjhn?|msyhn?)_boot\.ttf$' } | ForEach-Object { $_.FullName }) |
        Where-Object { Test-Path -LiteralPath $_ })
    if (-not ($sxsSai.Count + $bItens.Count)) {
        dism /Unmount-Image /MountDir:$bmount /Discard | Out-Null
        Write-Host '  Instalador (boot.wim): ja estava sem esses arquivos' -ForegroundColor DarkGray
    } else {
        if ($sxsSai.Count) {
            # sao milhares de pastas: o dono do WinSxS do instalador e trocado uma vez so, e nao uma vez por pasta
            cmd /c "takeown /f `"$sxs`" /a /r /d $sim >nul 2>&1 & icacls `"$sxs`" /grant *S-1-5-32-544:F /t /c /q >nul 2>&1"
            foreach ($d in $sxsSai) { Remove-Item -LiteralPath $d.FullName -Recurse -Force -ErrorAction SilentlyContinue }
        }
        foreach ($p in $bItens) { Apagar $p }
        $bSobrou = @($sxsSai | Where-Object { Test-Path -LiteralPath $_.FullName }).Count + @($bItens | Where-Object { Test-Path -LiteralPath $_ }).Count
        dism /Unmount-Image /MountDir:$bmount /Commit | Out-Null
        if ($LASTEXITCODE -ne 0) {
            dism /Unmount-Image /MountDir:$bmount /Discard | Out-Null
            $avisos += 'nao deu para salvar o instalador (boot.wim) mais leve: ficou como estava (a ISO funciona igual, so fica uns 85 MB maior)'
            Write-Host "  AVISO: $($avisos[-1])" -ForegroundColor Yellow
        } else {
            # salvar so acrescenta no arquivo: exportar de novo e o que tira o espaco do que foi apagado
            dism /Export-Image /SourceImageFile:$bw /SourceIndex:$bix /DestinationImageFile:"$src\sources\boot-novo.wim" /Compress:max /Bootable | Out-Null
            if ($LASTEXITCODE -eq 0) {
                Remove-Item -LiteralPath $bw -Force; Rename-Item "$src\sources\boot-novo.wim" 'boot.wim'
                Write-Host ('  Instalador (boot.wim): {0:N0} MB a menos' -f (($bwAntes - (Get-Item -LiteralPath $bw).Length) / 1MB)) -ForegroundColor Green
            } else {
                Remove-Item "$src\sources\boot-novo.wim" -Force -ErrorAction SilentlyContinue
                $avisos += 'o instalador (boot.wim) ficou com os cortes, mas nao encolheu (a ISO funciona igual, so fica uns 85 MB maior)'
                Write-Host "  AVISO: $($avisos[-1])" -ForegroundColor Yellow
            }
            if ($bSobrou) { Write-Host "  (o Windows nao deixou apagar $bSobrou item(ns) do instalador; o resto saiu)" -ForegroundColor DarkGray }
        }
    }
}
# so apaga a pasta vazia: se o boot.wim ainda estivesse montado nela, apagar mexeria nele
if (-not (Test-Path -LiteralPath "$bmount\Windows")) { Remove-Item -LiteralPath $bmount -Recurse -Force -ErrorAction SilentlyContinue }

# Fontes chinesas, japonesas e coreanas da tela de boot: o boot desta ISO e em ingles e nao usa nenhuma delas. Ficam as
# que o boot em ingles usa (wgl4, segmono, segoe_sl e segoen_sl). O Windows instalado nao usa estas pastas. Sao uns 13 MB:
# as duas pastas tem os mesmos arquivos e o oscdimg (-o) ja guardava cada arquivo repetido uma vez so na ISO.
$fontesMenos = @{}
foreach ($fd in "$src\boot\fonts", "$src\efi\microsoft\boot\fonts") {
    foreach ($f in @(Get-ChildItem -LiteralPath $fd -File -ErrorAction SilentlyContinue | Where-Object { $_.Name -match '^(chs|cht|jpn|kor|malgunn?|meiryon?|msjhn?|msyhn?)_boot\.ttf$' })) {
        try { Remove-Item -LiteralPath $f.FullName -Force; $fontesMenos["$($f.Name)|$($f.Length)"] = $f.Length } catch { }
    }
}
if ($fontesMenos.Count) { Write-Host ('  Fontes chinesas, japonesas e coreanas do boot: {0:N0} MB a menos' -f (($fontesMenos.Values | Measure-Object -Sum).Sum / 1MB)) }

# Pasta sources da ISO (voce pediu os cortes da GGOS): a instalacao pelo boot usa o setup de dentro do boot.wim, o
# install.esd e o $OEM$ (conferido no log da instalacao do seu PC). O resto (uns 220 MB) e para abrir o setup.exe de
# dentro de um Windows ja instalado (atualizar por cima), mais o pacote do .NET 3.5 para ligar ele depois. A GGOS tambem
# deixa so isso. Ficam tambem os pequenos: setup.exe, lang.ini, ei.cfg e pid.txt.
$fica = 'boot.wim', 'install.esd', 'install.wim', '$OEM$', 'setup.exe', 'lang.ini', 'ei.cfg', 'pid.txt'
$srcMenos = [int64]0
foreach ($it in @(Get-ChildItem -LiteralPath "$src\sources" -Force -ErrorAction SilentlyContinue)) {
    if ($fica -contains $it.Name -or $it.Name -like 'install*.swm') { continue }
    $t = if ($it.PSIsContainer) { [int64](@(Get-ChildItem -LiteralPath $it.FullName -Recurse -Force -File -ErrorAction SilentlyContinue) | Measure-Object Length -Sum).Sum } else { [int64]$it.Length }
    Remove-Item -LiteralPath $it.FullName -Recurse -Force -ErrorAction SilentlyContinue
    if (-not (Test-Path -LiteralPath $it.FullName)) { $srcMenos += $t }
}
if ($srcMenos) { Write-Host ('  Pasta sources da ISO: {0:N0} MB a menos (ficaram o boot.wim, o install.esd, o $OEM$ e o setup.exe)' -f ($srcMenos / 1MB)) -ForegroundColor Green }

# ---------- 4) Gerar a ISO nova (boot BIOS + UEFI, igual a original) ----------
Write-Host "`n[4/4] Gerando $Saida ..." -ForegroundColor Cyan
$boot = if (Test-Path "$src\boot\etfsboot.com") { "2#p0,e,b$src\boot\etfsboot.com#pEF,e,b$src\efi\microsoft\boot\efisys.bin" } else { "1#pEF,e,b$src\efi\microsoft\boot\efisys.bin" }
& $oscdimg -m -o -u2 -udfver102 "-l$rotulo" "-bootdata:$boot" $src $Saida
if ($LASTEXITCODE -ne 0) { throw 'oscdimg falhou' }

Remove-Item $Work -Recurse -Force
Write-Host "`nPRONTO! ISO nova: $Saida" -ForegroundColor Green
foreach ($a in $avisos) { Write-Host "AVISO: $a" -ForegroundColor Yellow }
