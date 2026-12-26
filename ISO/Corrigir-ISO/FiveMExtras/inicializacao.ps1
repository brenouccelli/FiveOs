# FiveM OS - Steam, Discord, Spotify e Rockstar Games Launcher NAO abrem sozinhos com o Windows (voce pediu).
# Roda a cada login, pela tarefa "FiveM OS Inicializacao" (como SYSTEM, escondida), e uma vez no primeiro login.
# Eles continuam abrindo normal quando voce clica neles. Em cada usuario logado e no PC:
#  - tira a entrada deles da inicializacao (Run do usuario e do PC, 64 e 32 bits, e atalho na pasta Inicializar);
#  - marca eles como "Disabled" na aba Startup do Task Manager. Assim o Windows nao abre nenhum deles nem se o
#    app se colocar de volta durante o uso (Steam, Discord e Spotify fazem isso quando a opcao "abrir com o
#    Windows" deles esta ligada).
# Log: C:\Windows\FiveMApps\inicializacao-log.txt (so quando tira alguma coisa).
$ErrorActionPreference = 'SilentlyContinue'
$log = "$env:SystemRoot\FiveMApps\inicializacao-log.txt"
function Log($t) { Add-Content -LiteralPath $log -Value "$(Get-Date -Format 'dd/MM/yyyy HH:mm:ss')  $t" }
if ((Test-Path -LiteralPath $log) -and (Get-Item -LiteralPath $log).Length -gt 100KB) { Remove-Item -LiteralPath $log -Force }

# os nomes que eles usam na inicializacao, e o programa (pega tambem se o nome mudar)
$nomes = @('Steam', 'Discord', 'Spotify', 'Spotify Web Helper', 'Rockstar Games Launcher')
$programas = '\\steam\.exe|\\Discord\\Update\.exe|\\Discord\.exe|\\Spotify\.exe|\\SpotifyWebHelper\.exe|\\Rockstar Games\\Launcher\\'
# "Disabled" no Task Manager: 03 00 00 00 e a data em que foi desabilitado
$desabilitado = [byte[]](@(3, 0, 0, 0) + [BitConverter]::GetBytes([DateTime]::Now.ToFileTime()))

function Desabilitar($raiz, [string]$aprovado, [string[]]$lista) {
    $k = $null
    try { $k = $raiz.CreateSubKey($aprovado) } catch { }
    if (-not $k) { return }
    try {
        foreach ($n in @($lista | Select-Object -Unique)) {
            $v = $k.GetValue($n)
            # numero par no primeiro byte = "Enabled": troca. Impar = ja esta "Disabled": deixa como esta.
            if (-not ($v -is [byte[]]) -or $v.Length -lt 4 -or ($v[0] % 2) -eq 0) {
                $k.SetValue($n, $desabilitado, [Microsoft.Win32.RegistryValueKind]::Binary)
            }
        }
    } finally { $k.Close() }
}

function LimparRun($raiz, [string]$run, [string]$aprovado, [string]$onde) {
    $tirados = @()
    $k = $null
    try { $k = $raiz.OpenSubKey($run, $true) } catch { }
    if ($k) {
        try {
            foreach ($n in @($k.GetValueNames())) {
                if (-not $n) { continue }
                $d = [string]$k.GetValue($n, '', [Microsoft.Win32.RegistryValueOptions]::DoNotExpandEnvironmentNames)
                if ($nomes -contains $n -or $d -match $programas) {
                    try { $k.DeleteValue($n, $false); $tirados += $n; Log "${onde}: tirado da inicializacao '$n' ($d)" }
                    catch { Log "AVISO ${onde}: nao deu para tirar '$n': $($_.Exception.Message)" }
                }
            }
        } finally { $k.Close() }
    }
    Desabilitar $raiz $aprovado (@($nomes) + $tirados)
}

$cv = 'Software\Microsoft\Windows\CurrentVersion'
# cada usuario logado (o HKEY_CURRENT_USER de cada um)
$hku = [Microsoft.Win32.RegistryKey]::OpenBaseKey([Microsoft.Win32.RegistryHive]::Users, [Microsoft.Win32.RegistryView]::Registry64)
foreach ($sid in @($hku.GetSubKeyNames() | Where-Object { $_ -match '^S-1-5-21-[\d-]+$' })) {
    LimparRun $hku "$sid\$cv\Run" "$sid\$cv\Explorer\StartupApproved\Run" "usuario $sid"
}
# o PC todo (HKEY_LOCAL_MACHINE), 64 e 32 bits
$hklm = [Microsoft.Win32.RegistryKey]::OpenBaseKey([Microsoft.Win32.RegistryHive]::LocalMachine, [Microsoft.Win32.RegistryView]::Registry64)
LimparRun $hklm "$cv\Run" "$cv\Explorer\StartupApproved\Run" 'PC'
LimparRun $hklm "Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Run" "$cv\Explorer\StartupApproved\Run32" 'PC (32 bits)'

# atalhos na pasta Inicializar (a de todos e a de cada usuario)
$pastas = @("$env:ProgramData\Microsoft\Windows\Start Menu\Programs\StartUp")
foreach ($u in @(Get-ChildItem -LiteralPath "$env:SystemDrive\Users" -Directory -Force)) {
    $pastas += Join-Path $u.FullName 'AppData\Roaming\Microsoft\Windows\Start Menu\Programs\Startup'
}
$sh = $null
try { $sh = New-Object -ComObject WScript.Shell } catch { }
foreach ($pasta in $pastas) {
    foreach ($a in @(Get-ChildItem -LiteralPath $pasta -Filter '*.lnk' -File -Force)) {
        $alvo = ''
        if ($sh) { try { $alvo = [string]$sh.CreateShortcut($a.FullName).TargetPath } catch { } }
        if ($nomes -contains $a.BaseName -or $alvo -match $programas) {
            try { Remove-Item -LiteralPath $a.FullName -Force -ErrorAction Stop; Log "pasta Inicializar: apagado '$($a.FullName)' ($alvo)" }
            catch { Log "AVISO pasta Inicializar: nao deu para apagar '$($a.FullName)': $($_.Exception.Message)" }
        }
    }
}
