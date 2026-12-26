# FiveM OS - QoS Packet Scheduler > "Limit reservable bandwidth": Enabled, 0% (voce pediu, igual a foto do gpedit).
# Grava o valor da politica no registro (vale na hora) e na Politica de Grupo local (Registry.pol + gpt.ini), para o
# gpedit mostrar "Enabled" com 0 e o Windows manter o valor quando reaplicar as politicas.
# Roda 1 vez, no primeiro boot, chamado pelo extras.cmd (como administrador).
param([string]$Pasta = "$env:SystemRoot\System32\GroupPolicy")
$ErrorActionPreference = 'Stop'
$chave = 'Software\Policies\Microsoft\Windows\Psched'
$nome  = 'NonBestEffortLimit'
$valor = 0

# 1) Registro (o que o Windows usa de verdade)
try {
    $k = "HKLM:\$chave"
    if (-not (Test-Path $k)) { New-Item -Path $k -Force | Out-Null }
    New-ItemProperty -Path $k -Name $nome -Value $valor -PropertyType DWord -Force | Out-Null
    Write-Output "QoS: $nome = $valor no registro"
} catch { Write-Output "AVISO: QoS no registro falhou: $($_.Exception.Message)" }

# 2) Registry.pol da politica local (formato PReg: [chave;valor;tipo;tamanho;dados], textos em UTF-16 com \0 no fim)
$u = [Text.Encoding]::Unicode
function Texto([byte[]]$b, [ref]$i) {
    $ini = $i.Value
    while ($i.Value + 1 -lt $b.Length -and -not ($b[$i.Value] -eq 0 -and $b[$i.Value + 1] -eq 0)) { $i.Value += 2 }
    if ($i.Value + 1 -ge $b.Length) { throw 'texto sem fim' }
    $s = $u.GetString($b, $ini, $i.Value - $ini)
    $i.Value += 2
    return $s
}
function Simbolo([byte[]]$b, [ref]$i, [char]$c) {
    if ($i.Value + 1 -ge $b.Length -or $b[$i.Value] -ne [byte][int]$c -or $b[$i.Value + 1] -ne 0) { throw "esperava '$c' no byte $($i.Value)" }
    $i.Value += 2
}
function Entrada([string]$ch, [string]$vn, [int]$tipo, [byte[]]$dados) {
    $s = New-Object IO.MemoryStream
    $p = { param([byte[]]$x) $s.Write($x, 0, $x.Length) }
    & $p $u.GetBytes('['); & $p $u.GetBytes($ch + [char]0); & $p $u.GetBytes(';')
    & $p $u.GetBytes($vn + [char]0); & $p $u.GetBytes(';')
    & $p ([BitConverter]::GetBytes([int]$tipo)); & $p $u.GetBytes(';')
    & $p ([BitConverter]::GetBytes([int]$dados.Length)); & $p $u.GetBytes(';')
    & $p $dados; & $p $u.GetBytes(']')
    return ,$s.ToArray()
}
try {
    $maq = Join-Path $Pasta 'Machine'
    $pol = Join-Path $maq 'Registry.pol'
    $cab = [byte[]](0x50, 0x52, 0x65, 0x67, 1, 0, 0, 0)   # "PReg", versao 1
    $manter = New-Object Collections.Generic.List[byte[]]
    if (Test-Path -LiteralPath $pol) {
        $b = [IO.File]::ReadAllBytes($pol)
        if ($b.Length -lt 8 -or [Text.Encoding]::ASCII.GetString($b, 0, 4) -ne 'PReg') { throw 'o Registry.pol atual nao e um arquivo PReg' }
        $i = 8
        while ($i -lt $b.Length) {
            $ini = $i
            Simbolo $b ([ref]$i) '['
            $ch = Texto $b ([ref]$i); Simbolo $b ([ref]$i) ';'
            $vn = Texto $b ([ref]$i); Simbolo $b ([ref]$i) ';'
            if ($i + 4 -gt $b.Length) { throw 'entrada cortada' }
            $i += 4; Simbolo $b ([ref]$i) ';'
            if ($i + 4 -gt $b.Length) { throw 'entrada cortada' }
            $tam = [BitConverter]::ToInt32($b, $i); $i += 4; Simbolo $b ([ref]$i) ';'
            if ($tam -lt 0 -or $i + $tam -gt $b.Length) { throw 'tamanho invalido' }
            $i += $tam; Simbolo $b ([ref]$i) ']'
            # tira o valor antigo desta politica (inclusive "**del." de quando ela estava Disabled)
            $mesma = $ch -eq $chave -and ($vn -eq $nome -or $vn -eq "**del.$nome")
            if (-not $mesma) { $manter.Add([byte[]]$b[$ini..($i - 1)]) }
        }
    }
    $manter.Add((Entrada $chave $nome 4 ([BitConverter]::GetBytes([int]$valor))))
    $s = New-Object IO.MemoryStream
    $s.Write($cab, 0, $cab.Length)
    foreach ($e in $manter) { $s.Write($e, 0, $e.Length) }
    New-Item -ItemType Directory -Path $maq -Force | Out-Null
    [IO.File]::WriteAllBytes($pol, $s.ToArray())

    # 3) gpt.ini: avisa o Windows que a politica local tem "Modelos Administrativos" e sobe a versao do computador
    $ini = Join-Path $Pasta 'gpt.ini'
    $par = '[{35378EAC-683F-11D2-A89A-00C04FBBCFA2}{D02B1F72-3407-48AE-BA88-E8213C6761F1}]'
    $linhas = @(if (Test-Path -LiteralPath $ini) { Get-Content -LiteralPath $ini } else { '[General]' })
    if (-not ($linhas | Where-Object { $_ -match '^\s*\[General\]\s*$' })) { $linhas = @('[General]') + $linhas }
    $fim = New-Object Collections.Generic.List[string]
    $temExt = $false; $temVer = $false; $sec = ''
    foreach ($l in $linhas) {
        if ($l -match '^\s*\[(.+)\]\s*$') {
            if ($sec -eq 'General') {
                if (-not $temExt) { $fim.Add("gPCMachineExtensionNames=$par"); $temExt = $true }
                if (-not $temVer) { $fim.Add('Version=1'); $temVer = $true }
            }
            $sec = $Matches[1]; $fim.Add($l); continue
        }
        if ($sec -eq 'General' -and $l -match '^\s*gPCMachineExtensionNames\s*=(.*)$') {
            # cada [...] e uma extensao (a 1a GUID) com as ferramentas dela; a do registro precisa da de Modelos Administrativos
            $grupos = @([regex]::Matches($Matches[1], '\[[^\]]*\]') | ForEach-Object { $_.Value.ToUpper() })
            $reg = '[{35378EAC-683F-11D2-A89A-00C04FBBCFA2}'
            $adm = '{D02B1F72-3407-48AE-BA88-E8213C6761F1}'
            $j = @(for ($n = 0; $n -lt $grupos.Count; $n++) { if ($grupos[$n].StartsWith($reg)) { $n } })
            if (-not $j.Count) { $grupos += $par }
            elseif (-not $grupos[$j[0]].Contains($adm)) {
                $ferr = @([regex]::Matches($grupos[$j[0]].Substring($reg.Length), '\{[^}]*\}') | ForEach-Object { $_.Value }) + $adm
                $grupos[$j[0]] = $reg + (($ferr | Sort-Object -Unique) -join '') + ']'
            }
            $fim.Add('gPCMachineExtensionNames=' + (($grupos | Sort-Object -Unique) -join '')); $temExt = $true; continue
        }
        if ($sec -eq 'General' -and $l -match '^\s*Version\s*=\s*(\d+)\s*$') {
            $v = [uint32]$Matches[1]
            $usu = $v -band 0xFFFF0000; $comp = (($v -band 0xFFFF) + 1) -band 0xFFFF
            if ($comp -eq 0) { $comp = 1 }
            $fim.Add("Version=$($usu -bor $comp)"); $temVer = $true; continue
        }
        $fim.Add($l)
    }
    if ($sec -eq 'General') {
        if (-not $temExt) { $fim.Add("gPCMachineExtensionNames=$par") }
        if (-not $temVer) { $fim.Add('Version=1') }
    }
    [IO.File]::WriteAllText($ini, (($fim -join "`r`n") + "`r`n"), [Text.Encoding]::ASCII)
    Write-Output "QoS: politica local gravada (gpedit: Limit reservable bandwidth = Enabled, $valor%)"
} catch { Write-Output "AVISO: QoS na politica local (gpedit) falhou: $($_.Exception.Message). O valor do registro continua valendo." }
