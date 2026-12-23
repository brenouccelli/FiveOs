@echo off
fltmc >nul 2>&1 || (powershell -NoProfile -Command "Start-Process '%~f0' -Verb RunAs" & exit /b)
title Teste do Gerenciador de Tarefas
powershell -NoProfile -ExecutionPolicy Bypass -Command "$f='%~f0'; $s=[IO.File]::ReadAllText($f); $i=$s.LastIndexOf('#INICIO'+'-PS'); Invoke-Expression $s.Substring($i)"
echo.
pause
exit /b

#INICIO-PS
# Teste do Gerenciador de Tarefas (FiveM OS): o erro ao fechar vem de algum servico que a ISO desliga?
# Liga um servico (ou grupo) por vez, abre o Gerenciador, voce fecha no X, e o teste ve se deu erro.
# Nao mexe em mais nada. No final todos os servicos voltam como estavam.
$ErrorActionPreference = 'Continue'
$txt = Join-Path ([Environment]::GetFolderPath('Desktop')) 'Teste-Gerenciador.txt'
Set-Content -Path $txt -Value "Teste do Gerenciador de Tarefas - $(Get-Date -Format 'dd/MM/yyyy HH:mm')" -Encoding ASCII
function Log([string]$t, [string]$cor = 'Gray') { Write-Host $t -ForegroundColor $cor; Add-Content -Path $txt -Value $t -Encoding ASCII }

$svcKey = 'HKLM:\SYSTEM\CurrentControlSet\Services'
$orig = @{}
function Guardar([string]$s) {
    if ($orig.ContainsKey($s)) { return }
    if (-not (Test-Path "$svcKey\$s")) { $orig[$s] = $null; return }
    $p = Get-ItemProperty "$svcKey\$s" -ErrorAction SilentlyContinue
    $orig[$s] = @{ Start = $p.Start; Delayed = $p.DelayedAutostart; Rodando = ((Get-Service -Name $s -ErrorAction SilentlyContinue).Status -eq 'Running') }
}
function Ligar([string[]]$lista) {
    foreach ($s in $lista) {
        Guardar $s
        if ($null -eq $orig[$s]) { Log "   ($s nao existe neste Windows)" 'DarkGray'; continue }
        if ($orig[$s].Start -eq 4) { & sc.exe config $s start= demand | Out-Null }
    }
    foreach ($s in $lista) {
        if ($null -eq $orig[$s]) { continue }
        Start-Service -Name $s -ErrorAction SilentlyContinue -WarningAction SilentlyContinue
        Log "   $s -> $((Get-Service -Name $s -ErrorAction SilentlyContinue).Status)" 'DarkGray'
    }
}
function Voltar([string[]]$lista) {
    foreach ($s in $lista) {
        $o = $orig[$s]
        if ($null -eq $o) { continue }
        if (-not $o.Rodando) { Stop-Service -Name $s -Force -ErrorAction SilentlyContinue -WarningAction SilentlyContinue }
        $tipo = switch ($o.Start) { 2 { if ($o.Delayed -eq 1) { 'delayed-auto' } else { 'auto' } } 3 { 'demand' } 4 { 'disabled' } default { '' } }
        if ($tipo) { & sc.exe config $s start= $tipo | Out-Null }
    }
}

$tm = Join-Path $env:windir 'System32\Taskmgr.exe'
function AbrirEsperar {
    Get-Process -Name Taskmgr -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
    Start-Sleep -Milliseconds 800
    $p = [Diagnostics.Process]::Start($tm)
    $null = $p.Handle
    $p.WaitForExit()
    return $p.ExitCode
}
# $true = deu erro ao fechar, $false = fechou normal, $null = nao abriu
function Testar([string]$nome, [switch]$Abas) {
    Write-Host ''
    Write-Host "== $nome" -ForegroundColor Cyan
    if ($Abas) { Write-Host '   O Gerenciador vai abrir: clique em "More details", passe por todas as abas e depois FECHE no X.' -ForegroundColor White }
    else { Write-Host '   O Gerenciador vai abrir: espere uns 5 segundos e FECHE no X.' -ForegroundColor White }
    Write-Host '   Se aparecer janela de erro, clique em OK (ou Close program).' -ForegroundColor White
    $ini = Get-Date
    try { $c = AbrirEsperar } catch { Log "   ${nome}: nao consegui abrir o Gerenciador ($($_.Exception.Message))" 'Red'; return $null }
    if ($c -lt 0) {
        Log ('   {0}: ERRO ao fechar (codigo 0x{1:X8})' -f $nome, $c) 'Red'
        Start-Sleep -Seconds 2
        Get-WinEvent -FilterHashtable @{ LogName = 'Application'; Id = 1000, 1001; StartTime = $ini } -ErrorAction SilentlyContinue |
            Where-Object { $_.Message -match 'taskmgr' } | ForEach-Object {
                ($_.Message -split "`r?`n") | Where-Object { $_ -match '^\s*(Faulting module name|Exception code|Fault offset|P4|P7|P8|P9):' } |
                    ForEach-Object { Log "      $($_.Trim())" 'DarkGray' }
            }
        return $true
    }
    Log ('   {0}: fechou normal (codigo {1})' -f $nome, $c) 'Green'
    return $false
}

$grupos = [ordered]@{
    'Area de Trabalho Remota (TermService)'                       = @('TermService')
    'Diagnostico do Windows (DPS, WdiServiceHost, WdiSystemHost)' = @('DPS', 'WdiServiceHost', 'WdiSystemHost')
    'Relatorio de erros (WerSvc)'                                 = @('WerSvc', 'wercplsupport')
    'Telemetria (DiagTrack)'                                      = @('DiagTrack')
    'Uso de dados (DusmSvc)'                                      = @('DusmSvc')
    'Assistente de compatibilidade (PcaSvc)'                      = @('PcaSvc')
    'SysMain'                                                     = @('SysMain')
    'Outros (iphlpsvc, LanmanServer, WpnService, CDPSvc, ShellHWDetection, lmhosts, TrkWks)' =
        @('iphlpsvc', 'LanmanServer', 'WpnService', 'CDPSvc', 'ShellHWDetection', 'lmhosts', 'TrkWks')
}

Write-Host 'TESTE DO GERENCIADOR DE TAREFAS' -ForegroundColor Cyan
Write-Host 'Liga, um de cada vez, servicos que a ISO desliga e ve com qual deles o Gerenciador para de dar erro ao fechar.'
Write-Host 'Em cada etapa o Gerenciador abre sozinho: e so fechar no X. No final tudo volta como estava.'
$cv = Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion' -ErrorAction SilentlyContinue
Log ('Windows {0} build {1}.{2}' -f $cv.DisplayVersion, $cv.CurrentBuild, $cv.UBR)
$todos = @($grupos.Values | ForEach-Object { $_ })
foreach ($s in $todos) { Guardar $s }
Log ('Antes do teste (Start: 2 auto, 3 manual, 4 desligado): ' + (($todos | ForEach-Object { if ($orig[$_]) { "$_=$($orig[$_].Start)" } else { "$_=nao existe" } }) -join ', '))

$achou = $null
$base = Testar 'Teste 1 - sem mudar nada'
if ($base -eq $false) { $base = Testar 'Teste 1b - sem mudar nada, passando pelas abas' -Abas }
if ($base -ne $true) {
    Log ''
    Log 'O Gerenciador fechou sem erro (ou nao abriu), entao nao da pra comparar.' 'Yellow'
    Log 'Me conta o que voce faz antes de fechar quando o erro aparece.' 'Yellow'
} else {
    foreach ($g in $grupos.GetEnumerator()) {
        Write-Host ''
        Log "Ligando: $($g.Key)" 'Cyan'
        Ligar $g.Value
        $r = Testar "Com $($g.Key) ligado"
        if ($r -eq $true -and $g.Value -contains 'WerSvc') {
            $resp = Read-Host '   Apareceu a janela de erro dessa vez? (S/N)'
            Log "   Janela de erro com o WerSvc ligado: $resp"
        }
        Voltar $g.Value
        if ($r -eq $false) {
            $achou = $g.Key
            $conf = Testar "Confirmacao: $($g.Key) desligado de novo"
            Log ''
            if ($conf -eq $true) { Log "ACHEI: o erro some com $achou ligado e volta quando ele e desligado." 'Green' }
            else { Log "Com $achou ligado nao deu erro, mas desligado de novo tambem nao deu. Resultado inconclusivo." 'Yellow' }
            break
        }
    }
    if (-not $achou) {
        Write-Host ''
        Log 'Nenhum sozinho resolveu. Ligando TODOS juntos...' 'Cyan'
        Ligar $todos
        $r = Testar 'Com todos os servicos acima ligados'
        Voltar $todos
        Log ''
        if ($r -eq $false) {
            Log 'Com todos juntos resolveu: precisa de mais de um. Agora todos menos um, um por vez...' 'Cyan'
            foreach ($g in $grupos.GetEnumerator()) {
                $sem = @($grupos.GetEnumerator() | Where-Object { $_.Key -ne $g.Key } | ForEach-Object { $_.Value } | ForEach-Object { $_ })
                Ligar $sem
                $r2 = Testar "Todos menos $($g.Key)"
                Voltar $sem
                if ($r2 -eq $true) { Log "   -> precisa deste: $($g.Key)" 'Yellow' }
            }
        } elseif ($r -eq $true) {
            Log 'Nem com todos juntos resolveu: a causa nao e servico desligado (o proximo teste precisa reiniciar).' 'Yellow'
        }
    }
}
Voltar @($orig.Keys)
Get-Process -Name Taskmgr -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
Write-Host ''
Log 'Pronto. Todos os servicos voltaram como estavam.' 'Green'
Write-Host "Resultado salvo em: $txt" -ForegroundColor Green
Write-Host 'Me manda um print desta tela (ou esse arquivo).' -ForegroundColor Green
