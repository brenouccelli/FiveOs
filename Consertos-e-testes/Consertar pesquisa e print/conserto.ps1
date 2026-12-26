#Requires -RunAsAdministrator
# CONSERTAR PESQUISA E PRINT - corrige:
#   1) menu Iniciar: botao do Windows com delay e pesquisa parada
#   2) print (Win+Shift+S): aparece a tela de recorte, mas a imagem nao vai para a area de transferencia
# Use o Consertar.cmd (dois cliques). Pode rodar mais de uma vez.
$ErrorActionPreference = 'Continue'
if (-not (Test-Path "$env:windir\WindowsUltraLite")) { Write-Host 'Este Windows nao foi instalado com a nossa ISO. Nada foi alterado.' -ForegroundColor Yellow; return }

# Pesquisa do Iniciar
$pasta = "$env:windir\SystemApps\Microsoft.Windows.Search_cw5n1h2txyewy"
if ((Test-Path "$pasta\SearchApp.exe.off") -and -not (Test-Path "$pasta\SearchApp.exe")) { Rename-Item "$pasta\SearchApp.exe.off" 'SearchApp.exe' }
$cv = 'HKCU:\Software\Microsoft\Windows\CurrentVersion'
$pol = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\AppPrivacy'
Remove-ItemProperty $pol -Name LetAppsRunInBackground -ErrorAction SilentlyContinue
foreach ($v in @("$cv\BackgroundAccessApplications", 'GlobalUserDisabled', 0),
               @("$cv\Search", 'BackgroundAppGlobalToggle', 1),
               @("$cv\Search", 'BingSearchEnabled', 0),
               @('HKCU:\Software\Policies\Microsoft\Windows\Explorer', 'DisableSearchBoxSuggestions', 1)) {
    if (-not (Test-Path $v[0])) { New-Item $v[0] -Force | Out-Null }
    Set-ItemProperty $v[0] $v[1] $v[2] -Type DWord
}

# Os scripts da ISO que rodam de novo (ex.: ajustes-fps a cada login) nao podem desligar a pesquisa outra vez.
# Nao troca os scripts: so comenta, dentro deles, as linhas que desligam a pesquisa. O resto deles fica igual.
$quebra = '(?im)^(?![ \t]*#)([^\r\n]*(?:LetAppsRunInBackground[''"]?\s+(?:(?:REG_DWORD|/t|/d|-Value|-Type|-PropertyType|DWord)\s+)*2\b|GlobalUserDisabled[''"]?\s+(?:(?:REG_DWORD|/t|/d|-Value|-Type|-PropertyType|DWord)\s+)*1\b|BackgroundAppGlobalToggle[''"]?\s+(?:(?:REG_DWORD|/t|/d|-Value|-Type|-PropertyType|DWord)\s+)*0\b|(?=[^\r\n]*(?:SearchApp|busca))Rename-Item\s+(?:-Path\s+)?([''"]?)(?:(?!\.off)[^\s''"])+\2\s+(?:-NewName\s+)?[''"]?[^\s''"]*\.off[''"]?(?:\s|\)|\}|$))[^\r\n]*)(?=\r?$)'
foreach ($d in "$env:windir\WindowsUltraLite", "$env:windir\Setup\Scripts") {
    Get-ChildItem $d -Filter *.ps1 -File -ErrorAction SilentlyContinue | ForEach-Object {
        $t = [IO.File]::ReadAllText($_.FullName)
        $n = [regex]::Replace($t, $quebra, '# (desligado pelo patch: quebrava a pesquisa) $1')
        $bom = ([IO.File]::ReadAllBytes($_.FullName))[0] -eq 0xEF   # mantem o arquivo no mesmo formato
        if ($n -ne $t) { [IO.File]::WriteAllText($_.FullName, $n, (New-Object Text.UTF8Encoding($bom))); Write-Host "  Linha que desligava a pesquisa comentada em: $($_.Name)" }
    }
}

# Print: a Ferramenta de Captura copia a imagem pelo servico da area de transferencia (cbdhsvc).
# O ram.ps1 da ISO o desligava (Start 4). Volta ao padrao do Windows (3 = manual): no modelo e na copia do usuario.
$svc = 'HKLM:\SYSTEM\CurrentControlSet\Services'
Get-ChildItem $svc | Where-Object { $_.PSChildName -match '^cbdhsvc(_[0-9a-f]+)?$' } |
    ForEach-Object { Set-ItemProperty $_.PSPath Start 3 -Type DWord }
Get-Service 'cbdhsvc_*' -ErrorAction SilentlyContinue | Start-Service -ErrorAction SilentlyContinue
# Se o ram.ps1 rodar de novo, nao pode desligar o servico outra vez: comenta so a linha do cbdhsvc
foreach ($d in "$env:windir\WindowsUltraLite", "$env:windir\Setup\Scripts") {
    $f = "$d\ram.ps1"
    if (Test-Path $f) {
        $t = [IO.File]::ReadAllText($f)
        $n = [regex]::Replace($t, '(?m)^([ \t]*cbdhsvc[ \t]*=[^\r\n]*)(?=\r?$)', '# (desligado pelo patch: quebrava o print) $1')
        $bom = ([IO.File]::ReadAllBytes($f))[0] -eq 0xEF
        if ($n -ne $t) { [IO.File]::WriteAllText($f, $n, (New-Object Text.UTF8Encoding($bom))); Write-Host "  Linha do cbdhsvc comentada em: $f" }
    }
}

# Conferencia
$ok = (Test-Path "$pasta\SearchApp.exe") -and $null -eq (Get-ItemProperty $pol -ErrorAction SilentlyContinue).LetAppsRunInBackground
Write-Host ''
Write-Host "Menu Iniciar / Pesquisa:  $(if ($ok) { 'corrigido' } else { 'NAO corrigido (SearchApp.exe nao encontrado ou politica presa)' })"
$ok2 = (Get-ItemProperty "$svc\cbdhsvc" -ErrorAction SilentlyContinue).Start -eq 3
Write-Host "Print (Win+Shift+S):      $(if ($ok2) { 'corrigido' } else { 'NAO corrigido (servico cbdhsvc nao encontrado)' })"
Write-Host ''
Write-Host 'REINICIE o PC para valer.' -ForegroundColor Green
