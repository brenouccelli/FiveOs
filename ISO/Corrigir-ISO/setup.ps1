# FIVEM OS - primeiro login (vem do Corrigir-ISO e entra no lugar do setup.ps1 da ISO)
# Agora e UMA janela so, com uma barra de 0 a 100%. A janela so mostra o andamento: o trabalho roda escondido
# (este mesmo arquivo, com -Trabalho), uma coisa depois da outra:
#   1) os ajustes da ISO, os mesmos de antes: tarefas de telemetria, fundo preto, efeitos visuais, modo escuro,
#      notificacoes, energia, teclado e mouse, boot, FPS, Spotify Lite, FiveM, RAM e tweaks;
#   2) o FiveMExtras (antes era a segunda janela): 7-Zip, K-Lite, Chrome, Steam, Discord, Rockstar, registro e
#      limpeza;
#   3) Remote Desktop Connection fora (desinstalador do proprio Windows, fora da tela).
# Enquanto tudo isso roda, um vigia fecha o aviso "Restrictions" e minimiza o Chrome se ele abrir sozinho (e, se o
# Spotify Lite precisar da janela do instalador dele, poe essa janela na frente de tudo).
# Para ser mais rapido, os downloads (Spotify Lite, FiveM, Chrome, Steam, Discord e Rockstar) comecam logo no inicio,
# enquanto o Windows ainda prepara a area de trabalho. Durante a instalacao o som do Windows fica parado
# (sem barulho de aviso); ele volta em 99%.
# No fim aparece "Aproveite Seu ABUTRE By Claude Brenkz Ousado & QTA" no lugar do aviso "You're about to be signed
# out" e o PC reinicia sozinho (reinicio completo).
# Se o PC desligar no meio, a tarefa WindowsUltraLite-Retomar roda tudo de novo no proximo login.
# Logs: C:\Windows\Setup\Scripts\setup-log.txt (esta parte) e C:\Windows\FiveMExtras-log.txt (FiveMExtras).
param([switch]$Trabalho, [int]$Janela = 0)
$ErrorActionPreference = 'Continue'
$ProgressPreference = 'SilentlyContinue'
$pasta = 'C:\Windows\Setup\Scripts'
$marca = "$pasta\concluido.txt"
$prog = "$env:SystemRoot\FiveMOS-progresso.txt"   # "NN texto": quem trabalha escreve, a janela da barra le
$frase = 'Aproveite Seu ABUTRE By Claude Brenkz Ousado & QTA'

# Tela final (no lugar do aviso "You're about to be signed out" do Windows). 5 segundos e reinicia (antes eram 15).
# O botao Close so fecha a janela, como no aviso do Windows: o reinicio vem do mesmo jeito.
function TelaFinal {
    $fim = (Get-Date).AddSeconds(5)
    $mostrou = $false
    try {
        Add-Type -AssemblyName System.Windows.Forms, System.Drawing -ErrorAction Stop
        try { Add-Type -Namespace FiveMOS -Name Frente -ErrorAction Stop -MemberDefinition '[DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int c);' } catch { }
        $azul = [Drawing.Color]::FromArgb(0, 99, 177)
        $f = New-Object Windows.Forms.Form
        $f.Text = 'FiveM OS'
        $f.FormBorderStyle = [Windows.Forms.FormBorderStyle]::None
        $f.StartPosition = [Windows.Forms.FormStartPosition]::CenterScreen
        $f.TopMost = $true
        $f.BackColor = $azul
        $f.ForeColor = [Drawing.Color]::White
        $titulo = New-Object Windows.Forms.Label
        $titulo.UseMnemonic = $false   # sem isto o "&" da frase sumia
        $titulo.AutoSize = $true
        $titulo.Font = New-Object Drawing.Font('Segoe UI Light', 20)
        $titulo.Text = $frase
        $titulo.Location = New-Object Drawing.Point(26, 22)
        $texto = New-Object Windows.Forms.Label
        $texto.UseMnemonic = $false
        $texto.AutoSize = $true
        $texto.Font = New-Object Drawing.Font('Segoe UI', 10)
        $texto.Text = 'FiveM OS: instalacao finalizada. O PC vai reiniciar.'
        $texto.Location = New-Object Drawing.Point(29, 84)
        $botao = New-Object Windows.Forms.Button
        $botao.Text = 'Close'
        $botao.FlatStyle = [Windows.Forms.FlatStyle]::Flat
        $botao.FlatAppearance.BorderColor = [Drawing.Color]::White
        $botao.BackColor = $azul
        $botao.ForeColor = [Drawing.Color]::White
        $botao.Font = New-Object Drawing.Font('Segoe UI', 10)
        $botao.Size = New-Object Drawing.Size(120, 34)
        $f.Controls.AddRange(@($titulo, $texto, $botao))
        $larg = [Math]::Max(640, $titulo.PreferredWidth + 56)
        $f.ClientSize = New-Object Drawing.Size($larg, 190)
        $botao.Location = New-Object Drawing.Point(($larg - 144), 134)
        $f.AcceptButton = $botao
        $botao.Add_Click({ $f.Close() })
        $tempo = New-Object Windows.Forms.Timer
        $tempo.Interval = 5000
        $tempo.Add_Tick({ $tempo.Stop(); $f.Close() })
        # aberta pelo trabalho escondido, a janela pode herdar o "escondido" na primeira vez: mostra de novo
        $f.Add_Shown({ $tempo.Start(); try { [void][FiveMOS.Frente]::ShowWindow($f.Handle, 5) } catch { }; $f.Activate() })
        [void]$f.ShowDialog()
        $tempo.Dispose(); $f.Dispose()
        $mostrou = $true
    } catch { }
    Remove-Item $prog -Force -ErrorAction SilentlyContinue
    if (-not $mostrou) {
        # sem a janela: o aviso do proprio Windows, com a frase no texto dele
        shutdown.exe /r /t 5 /c $frase
        if ($LASTEXITCODE -eq 0) { Start-Sleep 120; return }
    }
    $resta = ($fim - (Get-Date)).TotalMilliseconds
    if ($resta -gt 0) { Start-Sleep -Milliseconds ([int]$resta) }
    shutdown.exe /r /f /t 0
    if ($LASTEXITCODE -ne 0) { Restart-Computer -Force }
    Start-Sleep 120   # o reinicio fecha esta janela
}

function LerProgresso {
    try {
        $fs = New-Object IO.FileStream($prog, [IO.FileMode]::Open, [IO.FileAccess]::Read, [IO.FileShare]'ReadWrite, Delete')
        try { $t = (New-Object IO.StreamReader($fs)).ReadToEnd() } finally { $fs.Dispose() }
        if ($t -match '^\s*(\d{1,3})\s+([^\r\n]*)') { return @([Math]::Min(100, [int]$Matches[1]), $Matches[2].Trim()) }
    } catch { }
    return $null
}

function Barra([int]$p, [string]$txt, [TimeSpan]$dt) {
    try {
        $w = [Console]::WindowWidth
        if ($w -lt 30) { $w = 80 }
        $n = [Math]::Max(10, [Math]::Min(50, $w - 14))
        $c = [int][Math]::Floor($n * $p / 100)
        [Console]::SetCursorPosition(0, 6)
        Write-Host '   ' -NoNewline
        Write-Host ([string][char]0x2588 * $c) -NoNewline -ForegroundColor Green
        Write-Host ([string][char]0x2591 * ($n - $c)) -NoNewline -ForegroundColor DarkGray
        Write-Host (' {0,3}%  ' -f $p) -ForegroundColor White
        [Console]::SetCursorPosition(0, 8)
        $l = ('   ' + $txt).PadRight($w - 1)
        Write-Host $l.Substring(0, $w - 1)
        Write-Host (('   Tempo: {0:00}:{1:00}' -f [Math]::Floor($dt.TotalMinutes), $dt.Seconds).PadRight($w - 1)) -ForegroundColor DarkGray
        $Host.UI.RawUI.WindowTitle = "FiveM OS - $p%"
    } catch { }
}

# ==================== JANELA (so a barra) ====================
if (-not $Trabalho) {
    if (Test-Path $marca) { Write-Host 'FiveM OS: configuracao ja concluida antes.'; exit }
    try {
        Add-Type -Namespace FiveMOS -Name Tela -ErrorAction Stop -MemberDefinition @'
[DllImport("kernel32.dll")] public static extern IntPtr GetStdHandle(int h);
[DllImport("kernel32.dll")] public static extern bool GetConsoleMode(IntPtr h, out uint m);
[DllImport("kernel32.dll")] public static extern bool SetConsoleMode(IntPtr h, uint m);
[DllImport("kernel32.dll")] public static extern IntPtr GetConsoleWindow();
[DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int c);
'@
        # sem "edicao rapida": um clique dentro da janela nao pausa nada
        $h = [FiveMOS.Tela]::GetStdHandle(-10); [uint32]$m = 0
        if ([FiveMOS.Tela]::GetConsoleMode($h, [ref]$m)) { [void][FiveMOS.Tela]::SetConsoleMode($h, [uint32](([int64]$m -band (-bnot [int64]0x40)) -bor 0x80)) }
        [void][FiveMOS.Tela]::ShowWindow([FiveMOS.Tela]::GetConsoleWindow(), 9)   # se ela abriu minimizada, aparece
    } catch { }
    try { [Console]::CursorVisible = $false } catch { }
    Clear-Host
    Write-Host ''
    Write-Host '  ==============================================================' -ForegroundColor DarkCyan
    Write-Host '    FIVEM OS - deixando o Windows pronto' -ForegroundColor Cyan
    Write-Host '    NAO desligue o PC. Ele reinicia sozinho quando chegar em 100%.' -ForegroundColor Yellow
    Write-Host '  ==============================================================' -ForegroundColor DarkCyan
    Remove-Item $prog -Force -ErrorAction SilentlyContinue
    $eu = if ($PSCommandPath) { $PSCommandPath } else { "$pasta\setup.ps1" }
    $trab = $null
    try {
        $trab = Start-Process powershell.exe -WindowStyle Hidden -PassThru -ErrorAction Stop -ArgumentList "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$eu`" -Trabalho -Janela $PID"
        $null = $trab.Handle
    } catch { $trab = $null }
    if ($trab) {
        $inicio = Get-Date; $pct = 0; $txt = 'Esperando a area de trabalho ficar pronta...'
        while ($true) {
            $l = LerProgresso
            if ($l -and $l[0] -ge $pct) { $pct = $l[0]; $txt = $l[1] }
            Barra $pct $txt ((Get-Date) - $inicio)
            if ($pct -ge 100 -or $trab.HasExited) { break }
            Start-Sleep -Milliseconds 500
        }
        $l = LerProgresso
        if ($l -and $l[0] -ge $pct) { $pct = $l[0]; $txt = $l[1] }
        Barra $pct $txt ((Get-Date) - $inicio)
        if ($pct -ge 100) { TelaFinal; exit }
        try { [Console]::SetCursorPosition(0, 11); [Console]::CursorVisible = $true } catch { }
        if (Test-Path $marca) { Write-Host '  FiveM OS: configuracao ja concluida antes.'; exit }
        Write-Host "  A configuracao parou antes do fim (codigo $($trab.ExitCode)). Veja C:\Windows\Setup\Scripts\setup-log.txt" -ForegroundColor Yellow
        Write-Host '  Ela recomeca sozinha no proximo login: reinicie o PC.' -ForegroundColor Yellow
        Read-Host '  Enter para fechar' | Out-Null
        exit 1
    }
    # nao deu para abrir o trabalho escondido: roda aqui mesmo, nesta janela (sem a barra)
    try { [Console]::CursorVisible = $true } catch { }
    Write-Host ''
}

# ==================== TRABALHO (escondido) ====================
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
Start-Transcript -Path "$pasta\setup-log.txt" -Append | Out-Null
function Chave($k) { if (-not (Test-Path $k)) { New-Item $k -Force | Out-Null } }  # cria a chave so se nao existir
function Progresso([int]$n, [string]$t) {
    Write-Host "[$n%] $t" -ForegroundColor Cyan
    for ($i = 0; $i -lt 10; $i++) { try { [IO.File]::WriteAllText($prog, "$n $t"); return } catch { Start-Sleep -Milliseconds 100 } }
}

Write-Host "===== FIVEM OS - CONFIGURACAO FINAL ($(Get-Date)) =====" -ForegroundColor Green
if (Test-Path $marca) { Write-Host 'Configuracao ja concluida antes.'; Stop-Transcript | Out-Null; exit }
Progresso 0 'Esperando a area de trabalho ficar pronta...'
# Mais rapido (voce pediu): o que nao mexe na area de trabalho comeca ja, enquanto o Windows ainda prepara o primeiro
# login (na VM essa parte leva mais de 1 minuto): o som parado, os downloads, a tarefa que retoma e o vigia.

# Sem barulho de erro (voce pediu): o som do Windows (servico Windows Audio) fica parado durante a instalacao. O aviso
# "Restrictions" e o aviso de administrador que o Discord pede (e que e recusado sozinho) tocavam som. O servico NAO e
# desligado: volta em 99% e, de qualquer jeito, no reinicio do fim.
$somParado = $false
try {
    if ((Get-Service Audiosrv -ErrorAction Stop).Status -eq 'Running') {
        Stop-Service Audiosrv -Force -NoWait -ErrorAction Stop
        $somParado = $true
        Write-Host 'Som: parado durante a instalacao (volta em 99%)'
    }
} catch { Write-Host "  (nao deu para parar o som: $($_.Exception.Message))" -ForegroundColor DarkYellow }

# Downloads adiantados: Spotify Lite, FiveM, Chrome, Steam, Discord e Rockstar Games Launcher ja comecam a baixar agora,
# escondido (FiveMExtras\baixar.ps1, 2 de cada vez), enquanto o resto anda. Antes cada um era baixado so na hora de
# instalar. Quem usa espera o arquivo dele chegar; se algum download falhar, ele e baixado do jeito de antes.
$preDir = Join-Path $env:TEMP 'FiveMApps'
$prePid = Join-Path $preDir 'baixando.pid'
$pre = $null
try {
    New-Item -ItemType Directory -Force -Path $preDir -ErrorAction Stop | Out-Null
    Remove-Item $prePid -Force -ErrorAction SilentlyContinue
    $preScript = 'C:\Windows\FiveMExtras\baixar.ps1'
    if (Test-Path $preScript) {
        $pre = Start-Process powershell.exe -WindowStyle Hidden -PassThru -ErrorAction Stop -ArgumentList "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$preScript`" -Pasta `"$preDir`""
        $null = $pre.Handle   # (segura o processo: o numero dele nao vai para outro programa enquanto a instalacao roda)
        [IO.File]::WriteAllText($prePid, "$($pre.Id)")
        Write-Host "Downloads adiantados: comecaram ($preDir)"
    }
} catch { Write-Host "  (os downloads adiantados nao comecaram: $($_.Exception.Message))" -ForegroundColor DarkYellow }
# Um arquivo do download adiantado: espera ele chegar (enquanto o baixar.ps1 roda) e devolve o caminho, ou nada.
# A barra mostra quantos MB ja vieram.
function Adiantado([string]$nome, [int]$n, [string]$txt, [int]$totalMB = 0) {
    $f = Join-Path $preDir $nome
    while (-not (Test-Path $f) -and -not (Test-Path "$f.falhou")) {
        if (-not $pre -or $pre.HasExited) { break }
        $mb = [Math]::Floor([double](Get-Item "$f.part" -ErrorAction SilentlyContinue).Length / 1MB)
        $de = if ($totalMB) { " de $totalMB" } else { '' }
        try { [IO.File]::WriteAllText($prog, "$n $txt $mb$de MB") } catch { }
        Start-Sleep -Milliseconds 500
    }
    if ((Test-Path $f) -and (Get-Item $f).Length -gt 100KB) { return $f }
    return $null
}

# Se o PC reiniciar no meio, esta tarefa roda o script de novo no proximo login (removida no final)
try {
    $acao = New-ScheduledTaskAction -Execute "powershell.exe" -Argument "-NoProfile -ExecutionPolicy Bypass -File C:\Windows\Setup\Scripts\setup.ps1"
    $gat  = New-ScheduledTaskTrigger -AtLogOn -User $env:USERNAME
    $pri  = New-ScheduledTaskPrincipal -UserId $env:USERNAME -LogonType Interactive -RunLevel Highest
    Register-ScheduledTask -TaskName "WindowsUltraLite-Retomar" -Action $acao -Trigger $gat -Principal $pri -Force | Out-Null
} catch { }

# Vigia da instalacao (voce pediu, depois da -10): enquanto a instalacao roda, o aviso "Restrictions" ("This operation
# has been cancelled due to restrictions in effect on this computer") e fechado assim que aparece, e cada janela nova
# do Google Chrome e minimizada (uma vez so: se voce abrir ela de novo depois de 10 segundos, ela fica aberta). Na -10
# os dois apareceram na primeira execucao do Discord (63%); na -8, em 97%. Roda em segundo plano, junto com o resto,
# e acaba no reinicio. Frente(): usado pelo plano B do Spotify Lite (a janela do instalador dele na frente de tudo).
try {
    Add-Type -ErrorAction Stop -TypeDefinition @'
using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Runtime.InteropServices;
using System.Text;
using System.Threading;

public static class FiveMOSVigia {
    delegate bool Cada(IntPtr h, IntPtr l);
    [DllImport("user32.dll")] static extern bool EnumWindows(Cada f, IntPtr l);
    [DllImport("user32.dll")] static extern bool IsWindowVisible(IntPtr h);
    [DllImport("user32.dll")] static extern bool IsIconic(IntPtr h);
    [DllImport("user32.dll")] static extern IntPtr GetWindow(IntPtr h, uint c);
    [DllImport("user32.dll")] static extern int GetWindowLong(IntPtr h, int i);
    [DllImport("user32.dll")] static extern int GetWindowTextLength(IntPtr h);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern int GetClassName(IntPtr h, StringBuilder s, int n);
    [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
    [DllImport("user32.dll")] static extern bool PostMessage(IntPtr h, uint m, IntPtr w, IntPtr l);
    [DllImport("user32.dll")] static extern bool ShowWindowAsync(IntPtr h, int c);
    [DllImport("user32.dll")] static extern bool SetWindowPos(IntPtr h, IntPtr depois, int x, int y, int cx, int cy, uint f);
    [DllImport("user32.dll")] static extern bool SetForegroundWindow(IntPtr h);

    static readonly object trava = new object();
    static readonly HashSet<IntPtr> avisosFechados = new HashSet<IntPtr>();
    static readonly Dictionary<IntPtr, DateTime> chromeMinimizado = new Dictionary<IntPtr, DateTime>();
    static readonly Dictionary<uint, string> nomes = new Dictionary<uint, string>();
    static readonly List<string> registro = new List<string>();
    static Thread fio;

    public static int Avisos() { lock (trava) { return avisosFechados.Count; } }
    public static int Chrome() { lock (trava) { return chromeMinimizado.Count; } }
    // a hora de cada aviso fechado (e de qual programa ele era) e de cada Chrome minimizado, para o log
    public static string[] Registro() { lock (trava) { return registro.ToArray(); } }

    static string Nome(uint pid) {
        string n;
        if (nomes.TryGetValue(pid, out n)) return n;
        try { using (Process p = Process.GetProcessById((int)pid)) { n = p.ProcessName.ToLowerInvariant(); } } catch { n = ""; }
        nomes[pid] = n;
        return n;
    }

    static void Rodada() {
        DateTime agora = DateTime.UtcNow;
        EnumWindows(delegate (IntPtr h, IntPtr l) {
            if (!IsWindowVisible(h)) return true;
            StringBuilder c = new StringBuilder(64);
            GetClassName(h, c, 64);
            if (c.ToString() == "#32770") {
                // aviso "Restrictions": fecha (WM_CLOSE, o mesmo que clicar em OK)
                StringBuilder t = new StringBuilder(64);
                GetWindowText(h, t, 64);
                if (t.ToString().StartsWith("Restri")) {
                    PostMessage(h, 0x0010, IntPtr.Zero, IntPtr.Zero);
                    bool novo;
                    lock (trava) { novo = avisosFechados.Add(h); }
                    if (novo) {
                        uint dono;
                        GetWindowThreadProcessId(h, out dono);
                        string quem = Nome(dono);
                        lock (trava) { registro.Add(DateTime.Now.ToString("HH:mm:ss") + " aviso Restrictions fechado (janela do " + quem + ")"); }
                    }
                }
                return true;
            }
            // Chrome: so a janela principal (sem dona, com titulo, que nao e janela de ferramenta)
            if (IsIconic(h) || GetWindow(h, 4) != IntPtr.Zero) return true;
            if ((GetWindowLong(h, -20) & 0x80) != 0 || GetWindowTextLength(h) == 0) return true;
            DateTime quando = DateTime.MinValue;
            bool conhecida;
            lock (trava) { conhecida = chromeMinimizado.TryGetValue(h, out quando); }
            if (conhecida && (agora - quando).TotalSeconds > 10) return true;   // voce abriu de novo: fica aberta
            uint pid;
            GetWindowThreadProcessId(h, out pid);
            if (Nome(pid) != "chrome") return true;
            ShowWindowAsync(h, 6);   // SW_MINIMIZE
            if (!conhecida) { lock (trava) { chromeMinimizado[h] = agora; registro.Add(DateTime.Now.ToString("HH:mm:ss") + " Chrome minimizado"); } }
            return true;
        }, IntPtr.Zero);
    }

    // Janelas de um programa que precisa de clique (o instalador do Spotify Lite no plano B): se estiver minimizada,
    // volta; e fica por cima de todas as outras (HWND_TOPMOST), sem mudar de lugar nem de tamanho.
    public static int Frente(int pid) {
        int n = 0;
        EnumWindows(delegate (IntPtr h, IntPtr l) {
            if (!IsWindowVisible(h)) return true;
            uint dono;
            GetWindowThreadProcessId(h, out dono);
            if (dono != (uint)pid) return true;
            if (IsIconic(h)) ShowWindowAsync(h, 9);   // SW_RESTORE
            SetWindowPos(h, new IntPtr(-1), 0, 0, 0, 0, 0x0001 | 0x0002 | 0x0040);   // NOSIZE | NOMOVE | SHOWWINDOW
            if (n == 0) SetForegroundWindow(h);
            n++;
            return true;
        }, IntPtr.Zero);
        return n;
    }

    public static void Iniciar() {
        if (fio != null) return;
        fio = new Thread(delegate () {
            int n = 0;
            while (true) {
                try { if (++n % 50 == 0) nomes.Clear(); Rodada(); } catch { }
                Thread.Sleep(100);
            }
        });
        fio.IsBackground = true;
        fio.Start();
    }
}
'@
    [FiveMOSVigia]::Iniciar()
    Write-Host 'Vigia: aviso "Restrictions" fechado e Chrome minimizado durante a instalacao'
} catch { Write-Host "  (o vigia do aviso Restrictions e do Chrome nao carregou: $($_.Exception.Message))" -ForegroundColor DarkYellow }

# Esperar a area de trabalho ficar pronta (nao mexer em nada durante a tela de boas-vindas do primeiro login). Confere a
# cada 1 segundo (antes a cada 5) e, depois que a tela some, espera 5 segundos (antes eram 20) para o Windows terminar
# de abrir a area de trabalho.
$t = 0
while (-not (Get-Process explorer -ErrorAction SilentlyContinue) -and $t -lt 600) { Start-Sleep 1; $t++ }
Progresso 1 'Esperando a tela de boas-vindas do Windows terminar...'
while ((Get-Process LogonUI, FirstLogonAnim -ErrorAction SilentlyContinue) -and $t -lt 900) { Start-Sleep 1; $t++ }
Progresso 2 'Area de trabalho pronta. Comecando...'
Start-Sleep 5

# 1) Tarefas agendadas de telemetria/diagnostico (Defrag/TRIM sao MANTIDOS)
Progresso 3 'Desligando tarefas agendadas de telemetria...'
$tarefas = @(
 '\Microsoft\Windows\Application Experience\Microsoft Compatibility Appraiser',
 '\Microsoft\Windows\Application Experience\Microsoft Compatibility Appraiser Exp',
 '\Microsoft\Windows\Application Experience\ProgramDataUpdater',
 '\Microsoft\Windows\Application Experience\StartupAppTask',
 '\Microsoft\Windows\Application Experience\MareBackup',
 '\Microsoft\Windows\Application Experience\PcaPatchDbTask',
 '\Microsoft\Windows\Autochk\Proxy',
 '\Microsoft\Windows\Customer Experience Improvement Program\Consolidator',
 '\Microsoft\Windows\Customer Experience Improvement Program\UsbCeip',
 '\Microsoft\Windows\DiskDiagnostic\Microsoft-Windows-DiskDiagnosticDataCollector',
 '\Microsoft\Windows\DiskFootprint\Diagnostics',
 '\Microsoft\Windows\Feedback\Siuf\DmClient',
 '\Microsoft\Windows\Feedback\Siuf\DmClientOnScenarioDownload',
 '\Microsoft\Windows\Windows Error Reporting\QueueReporting',
 '\Microsoft\Windows\Maps\MapsUpdateTask',
 '\Microsoft\Windows\Maps\MapsToastTask',
 '\Microsoft\Windows\CloudExperienceHost\CreateObjectTask',
 '\Microsoft\Windows\Flighting\FeatureConfig\UsageDataReporting',
 '\Microsoft\Windows\Flighting\OneSettings\RefreshCache',
 '\Microsoft\Windows\PI\Sqm-Tasks',
 '\Microsoft\Windows\Power Efficiency Diagnostics\AnalyzeSystem',
 '\Microsoft\Windows\Maintenance\WinSAT',
 '\Microsoft\Windows\Location\Notifications',
 '\Microsoft\Windows\Location\WindowsActionDialog',
 '\Microsoft\Windows\XblGameSave\XblGameSaveTask',
 '\Microsoft\Windows\Shell\FamilySafetyMonitor',
 '\Microsoft\Windows\Shell\FamilySafetyRefreshTask',
 '\Microsoft\Windows\Windows Media Sharing\UpdateLibrary'
)
foreach ($tf in $tarefas) {
    $i = $tf.LastIndexOf('\')
    Disable-ScheduledTask -TaskPath ($tf.Substring(0, $i + 1)) -TaskName ($tf.Substring($i + 1)) -ErrorAction SilentlyContinue | Out-Null
}

# 1b) Fundo de tela preto, sem imagem
Progresso 5 'Fundo de tela preto...'
Set-ItemProperty "HKCU:\Control Panel\Desktop" WallPaper ""
Set-ItemProperty "HKCU:\Control Panel\Colors" Background "0 0 0"
Add-Type 'using System.Runtime.InteropServices; public class W { [DllImport("user32.dll")] public static extern int SystemParametersInfo(int a, int b, string c, int d); [DllImport("user32.dll")] public static extern bool SetSysColors(int n, int[] e, int[] v); }'
[W]::SystemParametersInfo(20, 0, "", 3) | Out-Null
[W]::SetSysColors(1, @(1), @(0)) | Out-Null

# 1b2) Efeitos visuais personalizados
Progresso 6 'Efeitos visuais...'
& "$pasta\visual.ps1"

# 1c) Modo escuro e notificacoes desligadas
Progresso 7 'Modo escuro e notificacoes desligadas...'
$tp = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize"
Chave $tp
Set-ItemProperty $tp AppsUseLightTheme 0 -Type DWord
Set-ItemProperty $tp SystemUsesLightTheme 0 -Type DWord
# Notificacoes OFF e sem icone da central (politica da maquina + usuario)
foreach ($r in "HKLM:\SOFTWARE\Policies\Microsoft\Windows\Explorer","HKCU:\Software\Policies\Microsoft\Windows\Explorer") { Chave $r; Set-ItemProperty $r DisableNotificationCenter 1 -Type DWord }
foreach ($r in "HKLM:\SOFTWARE\Policies\Microsoft\Windows\CurrentVersion\PushNotifications","HKCU:\Software\Policies\Microsoft\Windows\CurrentVersion\PushNotifications") { Chave $r; Set-ItemProperty $r NoToastApplicationNotification 1 -Type DWord; Set-ItemProperty $r NoToastApplicationNotificationOnLockScreen 1 -Type DWord }
$pn = "HKCU:\Software\Microsoft\Windows\CurrentVersion\PushNotifications"; Chave $pn
Set-ItemProperty $pn ToastEnabled 0 -Type DWord; Set-ItemProperty $pn LockScreenToastEnabled 0 -Type DWord
$ns = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Notifications\Settings"; Chave $ns
Set-ItemProperty $ns NOC_GLOBAL_SETTING_ALLOW_TOASTS_ABOVE_LOCK 0 -Type DWord
Set-ItemProperty $ns NOC_GLOBAL_SETTING_ALLOW_CRITICAL_TOASTS_ABOVE_LOCK 0 -Type DWord
Set-ItemProperty $ns NOC_GLOBAL_SETTING_ALLOW_NOTIFICATION_SOUND 0 -Type DWord
# Pesquisa e Visao de Tarefas ocultas, teclado rapido, regras do Assistente de Foco desligadas
Progresso 8 'Pesquisa, teclado e Assistente de Foco...'
& "$pasta\preferencias.ps1"
# Aplicar ja (a area de trabalho esta pronta, entao e seguro reiniciar o Explorador)
Progresso 9 'Aplicando (o Explorador reinicia)...'
Stop-Process -Name explorer -Force -ErrorAction SilentlyContinue
# o Windows abre o Explorador de novo sozinho: espera ele voltar (no maximo 5 segundos; antes eram sempre 5)
Start-Sleep 1
for ($i = 0; $i -lt 16 -and -not (Get-Process explorer -ErrorAction SilentlyContinue); $i++) { Start-Sleep -Milliseconds 250 }

# 2) Energia: plano promax (instalado pelo SetupComplete; reaplicado em todo boot/login pela
#    tarefa WindowsUltraLite-PlanoEnergia). Se algo falhou la, instala agora.
Progresso 10 'Plano de energia promax...'
$pe = "$env:windir\WindowsUltraLite\plano-energia.ps1"
if (-not (Get-ScheduledTask 'WindowsUltraLite-PlanoEnergia' -ErrorAction SilentlyContinue)) { $pe = "$pasta\plano-energia.ps1"; & $pe -Instalar }
else { & $pe }
# Menos atraso e interrupcoes no teclado e no mouse
Progresso 11 'Teclado e mouse com menos atraso...'
& "$pasta\entrada.ps1"
# Boot sem logo e sem textos (mantem a bolinha)
Progresso 12 'Boot sem logo...'
foreach ($c in 'custom:16000067', 'custom:16000068') { bcdedit /set "{globalsettings}" $c true 2>$null | Out-Null }

# 3) Ajustes para FiveM + tarefa que aplica a parte NVIDIA quando o driver for instalado
Progresso 13 'Ajustes de FPS...'
& "$pasta\ajustes-fps.ps1" -Instalar

# 4) Spotify Lite: nao vem na ISO. Baixa do GitHub dos criadores (TeamAntiLag), confere se e o mesmo arquivo e instala
#    SOZINHO, sem janela (voce pediu). O instalador dele (InstallForge) nao tem modo silencioso: o /S de antes era
#    ignorado e a janela pedia Avancar. Agora o script faz o mesmo que "Avancar em tudo" faz: copia os arquivos para a pasta padrao dele
#    (%APPDATA%\Spotify), cria os atalhos na Area de Trabalho e no Iniciar (Team AntiLag\Spotify Lite) e a entrada em
#    Apps & features. O instalador e um programa com um pacote 7z grudado no fim; o 7-Zip abre esse pacote.
#    Na -10 e na -11 isso falhava no Windows (e abria o instalador com janela): 5 arquivos do pacote tem "\" no nome, e
#    o 7-Zip do Windows troca esse "\" por outro caractere. Agora esses 5 ficam de fora (ver ExtrairSpotifyLite).
#    Se mesmo assim falhar, o instalador dele abre NA FRENTE de tudo para clicar em Next (plano B, la embaixo).
$spot = "$pasta\Apps\Spotify-Lite.exe"
$slHash = '5D65D6D83611BD8881472A880BD3960A66F252D54BA32D1B135212F4262E7EB2'
if (-not (Test-Path $spot)) {
    # normalmente ele ja veio no download adiantado: confere se e o mesmo arquivo e poe no lugar
    Progresso 14 'Baixando o Spotify Lite (github.com/TeamAntiLag)...'
    $slPre = Adiantado 'Spotify-Lite.exe' 14 'Baixando o Spotify Lite (github.com/TeamAntiLag)...' 85
    if ($slPre) {
        try {
            if ((Get-FileHash $slPre -Algorithm SHA256 -ErrorAction Stop).Hash -eq $slHash) {
                New-Item -ItemType Directory -Path (Split-Path $spot) -Force | Out-Null
                Move-Item $slPre $spot -Force -ErrorAction Stop
                Write-Host '  Spotify Lite: veio no download adiantado (conferido)'
            } else {
                Write-Host '  download adiantado do Spotify Lite: nao e o mesmo arquivo que vinha na ISO; baixando de novo' -ForegroundColor Yellow
                Remove-Item $slPre -Force -ErrorAction SilentlyContinue
            }
        } catch { Write-Host "  (download adiantado do Spotify Lite: $($_.Exception.Message))" -ForegroundColor DarkYellow }
    }
}
if (-not (Test-Path $spot)) {
    Progresso 14 'Baixando o Spotify Lite (github.com/TeamAntiLag)...'
    $slUrl = 'https://github.com/TeamAntiLag/SpotifyLite/releases/download/v1.0.0/Spotify-Lite.exe'
    $slMB = 85   # tamanho do arquivo: 89.453.998 bytes
    New-Item -ItemType Directory -Path (Split-Path $spot) -Force | Out-Null
    # internet: espera o github.com responder (no maximo 2 minutos). Sem ping: tem rede que bloqueia ping.
    for ($slI = 0; $slI -lt 24; $slI++) { try { [void][Net.Dns]::GetHostAddresses('github.com'); break } catch { Start-Sleep 5 } }
    $curl = "$env:SystemRoot\System32\curl.exe"
    $cerr = Join-Path $env:TEMP 'FiveMOS-curl.txt'
    for ($slI = 1; $slI -le 3 -and -not (Test-Path $spot); $slI++) {
        Remove-Item "$spot.part" -Force -ErrorAction SilentlyContinue
        try {
            if ((Test-Path $curl) -and $slI -lt 3) {
                # curl.exe do Windows: desiste se ficar abaixo de 50 KB/s por 1 minuto (antes uma tentativa parada podia
                # ficar 10 minutos sem dar sinal) e a barra mostra quantos MB ja vieram. --ssl-no-revoke: nao para se o
                # Windows nao conseguir consultar a revogacao do certificado (o arquivo e conferido pelo SHA-256 de qualquer jeito)
                Remove-Item $cerr -Force -ErrorAction SilentlyContinue
                $c = Start-Process $curl -WindowStyle Hidden -PassThru -ArgumentList "-L -f -s -S --ssl-no-revoke --connect-timeout 30 --speed-limit 51200 --speed-time 60 --max-time 1800 --stderr `"$cerr`" -o `"$spot.part`" $slUrl"
                $null = $c.Handle
                while (-not $c.WaitForExit(2000)) {
                    $mb = [Math]::Floor([double](Get-Item "$spot.part" -ErrorAction SilentlyContinue).Length / 1MB)
                    try { [IO.File]::WriteAllText($prog, "14 Baixando o Spotify Lite (github.com/TeamAntiLag)... $mb de $slMB MB") } catch { }
                }
                if ($c.ExitCode -ne 0) { throw "curl parou com o codigo $($c.ExitCode) $((Get-Content $cerr -ErrorAction SilentlyContinue) -join ' ')" }
            } else {
                # ultima tentativa (ou Windows sem curl.exe): o download do proprio PowerShell
                Progresso 14 'Baixando o Spotify Lite (github.com/TeamAntiLag), outra tentativa...'
                Invoke-WebRequest -Uri $slUrl -OutFile "$spot.part" -UseBasicParsing -TimeoutSec 120 -ErrorAction Stop
            }
            if ((Get-FileHash "$spot.part" -Algorithm SHA256 -ErrorAction Stop).Hash -eq $slHash) { Move-Item "$spot.part" $spot -Force }
            else { Write-Host "  tentativa ${slI}: o arquivo baixado nao e o mesmo que vinha na ISO" -ForegroundColor Yellow }
        } catch { Write-Host "  tentativa ${slI} falhou: $($_.Exception.Message)" -ForegroundColor Yellow }
        Remove-Item "$spot.part", $cerr -Force -ErrorAction SilentlyContinue
        if (-not (Test-Path $spot) -and $slI -lt 3) { Start-Sleep 10 }
    }
    if (-not (Test-Path $spot)) { Write-Host "  Spotify Lite NAO baixou (sem internet?). Baixe em teamantilag.com/downloads" -ForegroundColor Yellow }
}
# Abre o pacote do instalador e poe os arquivos em $destino, com os nomes de verdade (dentro do pacote cada parte do
# caminho esta em Base64; "empty.empty" so marca pasta vazia). O desinstalador dele fica de fora: ele precisa de um
# arquivo que so o instalador grava. Devolve quantos arquivos copiou.
function ExtrairSpotifyLite([string]$instalador, [string]$destino, [string]$sz, [string]$tmp) {
    Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue
    New-Item -ItemType Directory -Path $tmp -Force | Out-Null
    try {
        # o pacote 7z comeca neste byte (o arquivo foi conferido pelo SHA-256, entao e sempre o mesmo lugar)
        $ini = 1462293
        $fs = [IO.File]::OpenRead($instalador)
        try {
            $sig = New-Object byte[] 6; [void]$fs.Seek($ini, 'Begin'); [void]$fs.Read($sig, 0, 6)
            if (($sig -join ',') -ne '55,122,188,175,39,28') { throw 'o pacote 7z nao esta no lugar esperado' }
            [void]$fs.Seek($ini, 'Begin')
            $out = [IO.File]::Create((Join-Path $tmp 'pacote.7z'))
            try { $fs.CopyTo($out) } finally { $out.Dispose() }
        } finally { $fs.Dispose() }
        $raiz = Join-Path $tmp 'x'
        # As 5 marcas de pasta vazia ("empty.empty") ficam de fora: no pacote o nome delas tem "\" (os outros arquivos
        # usam "/"), e o 7-Zip do Windows (desde a versao 22) troca esse "\" pelo caractere U+F05C em vez de criar a
        # pasta. O nome deixava de ser Base64 e a instalacao sozinha falhava. Todas as pastas tem arquivos: as marcas
        # nao fazem falta.
        $saida7z = & $sz x -y "-o$raiz" '-xr!*empty.empty' (Join-Path $tmp 'pacote.7z') 2>&1 | Out-String
        if ($LASTEXITCODE -gt 1) {
            $fim7z = ($saida7z -replace '\s+', ' ').Trim(); if ($fim7z.Length -gt 300) { $fim7z = $fim7z.Substring($fim7z.Length - 300) }
            throw "o 7-Zip parou com o codigo $LASTEXITCODE ($fim7z)"
        }
        $base = (Get-Item -LiteralPath $raiz -ErrorAction Stop).FullName.TrimEnd('\', '/')
        $sep = [IO.Path]::DirectorySeparatorChar   # "\" no Windows
        $n = 0
        foreach ($a in @(Get-ChildItem -LiteralPath $base -Recurse -File -Force)) {
            if (-not $a.FullName.StartsWith($base, [StringComparison]::OrdinalIgnoreCase)) { throw "caminho estranho: $($a.FullName)" }
            # "\" e "/" separam as pastas; U+F05C e o "\" que o 7-Zip do Windows troca (se alguma marca escapar)
            $partes = @(foreach ($p in ($a.FullName.Substring($base.Length).TrimStart('\', '/') -split '[\\/\uF05C]')) {
                if ($p -eq 'empty.empty') { $p; continue }
                $d = [Text.Encoding]::Unicode.GetString([Convert]::FromBase64String($p))
                if ($d -match '[\\/:*?"<>|]' -or $d -eq '.' -or $d -eq '..' -or -not $d) { throw "nome estranho no pacote: $d" }
                $d })
            if ($partes[-1] -eq 'empty.empty') {
                if ($partes.Count -gt 1) { New-Item -ItemType Directory -Force -Path (Join-Path $destino ($partes[0..($partes.Count - 2)] -join $sep)) | Out-Null }
                continue
            }
            if ($partes.Count -eq 1 -and $partes[0] -eq 'Uninstall.exe') { continue }
            $alvo = Join-Path $destino ($partes -join $sep)
            New-Item -ItemType Directory -Force -Path (Split-Path $alvo) | Out-Null
            Move-Item -LiteralPath $a.FullName -Destination $alvo -Force -ErrorAction Stop
            $n++
        }
        return $n
    } finally {
        Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue
    }
}
if (Test-Path $spot) {
    Progresso 20 'Instalando o Spotify Lite (sozinho, sem janela)...'
    $slDir = Join-Path $env:APPDATA 'Spotify'   # a pasta padrao do instalador dele (<ApplicationData>\Spotify)
    try {
        if ((Get-FileHash $spot -Algorithm SHA256).Hash -ne $slHash) { throw 'o instalador nao e o conferido' }
        # 7-Zip: o FiveMExtras instala mais para frente; se ainda nao estiver aqui, instala agora (o mesmo instalador)
        $sz = @("$env:ProgramW6432\7-Zip\7z.exe", "$env:ProgramFiles\7-Zip\7z.exe") | Where-Object { $_ -and (Test-Path $_) } | Select-Object -First 1
        $msi = 'C:\Windows\FiveMExtras\7z2301-x64.msi'
        # (ate 3 tentativas: se outro instalador estiver rodando nessa hora, o Windows recusa este)
        for ($t7 = 1; -not $sz -and $t7 -le 3 -and (Test-Path $msi); $t7++) {
            if ($t7 -gt 1) { Start-Sleep 15 }
            Start-Process msiexec.exe -ArgumentList "/i `"$msi`" /quiet /norestart" -Wait -WindowStyle Hidden
            $sz = @("$env:ProgramW6432\7-Zip\7z.exe", "$env:ProgramFiles\7-Zip\7z.exe") | Where-Object { $_ -and (Test-Path $_) } | Select-Object -First 1
        }
        if (-not $sz) { throw 'o 7-Zip nao esta instalado' }
        Get-Process SpotifyLite, Spotify -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
        $slN = ExtrairSpotifyLite $spot $slDir $sz (Join-Path $env:TEMP 'FiveMOS-SpotifyLite')
        if (-not (Test-Path "$slDir\SpotifyLite.exe") -or -not (Test-Path "$slDir\Spotify.exe")) { throw 'faltou o SpotifyLite.exe ou o Spotify.exe' }
        # atalhos iguais aos do instalador: Area de Trabalho e Iniciar\Team AntiLag\Spotify Lite, icone Ico.ico
        $menu = Join-Path ([Environment]::GetFolderPath('Programs')) 'Team AntiLag\Spotify Lite'
        New-Item -ItemType Directory -Force -Path $menu | Out-Null
        $ws = New-Object -ComObject WScript.Shell
        foreach ($l in @((Join-Path ([Environment]::GetFolderPath('Desktop')) 'Spotify Lite.lnk'), (Join-Path $menu 'Spotify Lite.lnk'))) {
            $s = $ws.CreateShortcut($l)
            $s.TargetPath = "$slDir\SpotifyLite.exe"; $s.WorkingDirectory = $slDir; $s.IconLocation = "$slDir\Ico.ico,0"
            $s.Description = 'Spotify Lite by Team AntiLag'
            $s.Save()
        }
        # Apps & features (o instalador dele tambem cria): o "Uninstall" roda o Desinstalar.ps1 da pasta dele
        Set-Content -LiteralPath "$slDir\Desinstalar.ps1" -Encoding ASCII -Value @(
            'Get-Process SpotifyLite, Spotify -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue',
            'Start-Sleep 2',
            'Remove-Item -LiteralPath (Join-Path ([Environment]::GetFolderPath(''Desktop'')) ''Spotify Lite.lnk'') -Force -ErrorAction SilentlyContinue',
            'Remove-Item -LiteralPath (Join-Path ([Environment]::GetFolderPath(''Programs'')) ''Team AntiLag\Spotify Lite'') -Recurse -Force -ErrorAction SilentlyContinue',
            '$t = Join-Path ([Environment]::GetFolderPath(''Programs'')) ''Team AntiLag''',
            'if (-not (Get-ChildItem -LiteralPath $t -Force -ErrorAction SilentlyContinue)) { Remove-Item -LiteralPath $t -Force -ErrorAction SilentlyContinue }',
            'Remove-Item -LiteralPath ''HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\Spotify Lite'' -Recurse -Force -ErrorAction SilentlyContinue',
            'Remove-Item -LiteralPath (Join-Path $env:APPDATA ''Spotify'') -Recurse -Force -ErrorAction SilentlyContinue')
        $un = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\Spotify Lite'
        New-Item $un -Force | Out-Null
        $kb = [int]((Get-ChildItem -LiteralPath $slDir -Recurse -File -Force | Measure-Object Length -Sum).Sum / 1KB)
        foreach ($v in @(@('DisplayName', 'Spotify Lite', 'String'), @('DisplayVersion', '3.0.0', 'String'), @('Publisher', 'Team AntiLag', 'String'),
                         @('DisplayIcon', "$slDir\Ico.ico", 'String'), @('InstallLocation', $slDir, 'String'), @('URLInfoAbout', 'https://teamantilag.com', 'String'),
                         @('UninstallString', "powershell.exe -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$slDir\Desinstalar.ps1`"", 'String'),
                         @('NoModify', 1, 'DWord'), @('NoRepair', 1, 'DWord'), @('EstimatedSize', $kb, 'DWord'))) {
            New-ItemProperty $un -Name $v[0] -Value $v[1] -PropertyType $v[2] -Force | Out-Null
        }
        Write-Host "  Spotify Lite: instalado sozinho em $slDir ($slN arquivos, atalhos na Area de Trabalho e no Iniciar)"
    } catch {
        # Plano B (voce pediu): se nao deu sozinho, o instalador dele abre NA FRENTE de tudo para a pessoa clicar em Next.
        # Antes ele abria minimizado (ou por tras da barra) e a barra ficava parada esperando sem ninguem ver. Agora,
        # enquanto ele estiver aberto, o vigia desminimiza a janela e deixa ela por cima das outras (no maximo 10 minutos).
        Write-Host "  AVISO: Spotify Lite nao instalou sozinho ($($_.Exception.Message)); abrindo o instalador dele na frente da tela" -ForegroundColor Yellow
        Progresso 20 'Spotify Lite: clique em Next ate o fim na janela dele (na frente)...'
        Unblock-File $spot -ErrorAction SilentlyContinue
        $p = Start-Process $spot -PassThru
        $null = $p.Handle
        $t0 = Get-Date
        while (-not $p.HasExited -and ((Get-Date) - $t0).TotalMinutes -lt 10) {
            try { [void][FiveMOSVigia]::Frente($p.Id) } catch { }
            Start-Sleep -Milliseconds 500
        }
        if (-not $p.HasExited) {
            Write-Host "  AVISO: ninguem terminou o instalador do Spotify Lite em 10 minutos; ele foi fechado e o resto continua" -ForegroundColor Yellow
            try { $p.Kill() } catch { }
        }
        Start-Sleep 5
        Get-Process SpotifyLite, Spotify -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
    }
}

# 5) FiveM (se ele veio no download adiantado, so vai para a pasta dele; o rockstar-fivem.ps1 cria os atalhos)
Progresso 24 'Baixando o FiveM...'
$fmPre = $null
if (-not (Test-Path "$env:LOCALAPPDATA\FiveM\FiveM.exe")) { $fmPre = Adiantado 'FiveM.exe' 24 'Baixando o FiveM...' }
if ($fmPre) {
    try {
        New-Item -ItemType Directory -Force -Path "$env:LOCALAPPDATA\FiveM" -ErrorAction Stop | Out-Null
        Move-Item $fmPre "$env:LOCALAPPDATA\FiveM\FiveM.exe" -Force -ErrorAction Stop
        Write-Host '  FiveM: veio no download adiantado'
    } catch { Write-Host "  (download adiantado do FiveM: $($_.Exception.Message))" -ForegroundColor DarkYellow }
}
if (Test-Path "$pasta\rockstar-fivem.ps1") { & "$pasta\rockstar-fivem.ps1" }

# 6) Menos uso de RAM em repouso e tweaks do Memory, RenanFilg e GGOS que ajudam (valem depois de reiniciar)
Progresso 27 'Menos uso de RAM...'
& "$pasta\ram.ps1"
Progresso 30 'Tweaks (Memory, Renan Filg, GGOS)...'
& "$pasta\tweaks.ps1"

# 7) FiveMExtras (antes rodava numa segunda janela). Ele escreve o andamento dele no mesmo arquivo (34 a 96%).
$x = 'C:\Windows\FiveMExtras\extras.cmd'
if (Test-Path $x) {
    Progresso 33 'FiveMExtras: comecando...'
    & "$env:SystemRoot\System32\cmd.exe" /c $x
    Write-Host 'FiveMExtras: terminou (log em C:\Windows\FiveMExtras-log.txt)'
} else { Write-Host 'FiveMExtras: nao achei o extras.cmd (ja tinha rodado?)' -ForegroundColor Yellow }

# 8) Remote Desktop Connection (mstsc, para controlar OUTRO PC pela rede; nao e de celular) fora, voce pediu.
#    Desinstalador do proprio Windows (o mesmo do botao Uninstall em Apps & features). Ele roda como SYSTEM, numa
#    sessao do Windows que nao aparece na tela: o que ele abrir la, e o aviso "reinicie para terminar", sao fechados
#    aqui (o PC ja reinicia no fim desta instalacao). Se como SYSTEM nao der, roda na sua sessao, como na -8.
#    O aviso "Restrictions" e o Chrome na sua tela ficam por conta do vigia (la em cima).
Progresso 97 'Tirando o Remote Desktop Connection...'
$rdc = "$env:SystemRoot\System32\mstsc.exe"
$naLista = { @(foreach ($u in 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall', 'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall') {
    Get-ChildItem $u -ErrorAction SilentlyContinue | Where-Object { (Get-ItemProperty $_.PSPath -ErrorAction SilentlyContinue).DisplayName -eq 'Remote Desktop Connection' } }).Count }
if (-not (Test-Path $rdc)) { Write-Host 'Remote Desktop Connection: ja nao estava no Windows' }
elseif (-not (& $naLista)) { Write-Host 'Remote Desktop Connection: nao aparece em Apps & features (nada para tirar)' }
else {
    $como = 'desinstalador do Windows'
    $tarefa = 'FiveM OS - Remote Desktop'
    try {
        $acao = New-ScheduledTaskAction -Execute $rdc -Argument '/uninstall'
        $quem = New-ScheduledTaskPrincipal -UserId 'SYSTEM' -LogonType ServiceAccount -RunLevel Highest
        $cfg  = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -ExecutionTimeLimit (New-TimeSpan -Minutes 5)
        Register-ScheduledTask -TaskName $tarefa -Action $acao -Principal $quem -Settings $cfg -Force -ErrorAction Stop | Out-Null
        Start-ScheduledTask -TaskName $tarefa -ErrorAction Stop
        # pronto quando sai de Apps & features (no maximo 2,5 minutos)
        for ($i = 0; $i -lt 150; $i++) {
            Start-Sleep 1
            if (-not (& $naLista)) { $como = 'como SYSTEM, fora da sua tela'; Start-Sleep 3; break }
            if ($i -ge 10 -and (Get-ScheduledTask -TaskName $tarefa -ErrorAction SilentlyContinue).State -ne 'Running') { break }
        }
    } catch { Write-Host "  (Remote Desktop Connection: como SYSTEM nao deu: $($_.Exception.Message))" -ForegroundColor DarkYellow }
    Stop-ScheduledTask -TaskName $tarefa -ErrorAction SilentlyContinue
    Unregister-ScheduledTask -TaskName $tarefa -Confirm:$false -ErrorAction SilentlyContinue
    # o desinstalador, e o que ele abriu na sessao escondida (sessao 0, onde nenhum programa seu roda), fecham agora
    taskkill.exe /f /t /im mstsc.exe 2>&1 | Out-Null
    foreach ($n in 'chrome.exe', 'explorer.exe', 'iexplore.exe', 'msedge.exe') { taskkill.exe /f /t /fi 'SESSION eq 0' /im $n 2>&1 | Out-Null }
    if (& $naLista) {
        # como SYSTEM nao tirou: do jeito da -8 (na sua sessao)
        Write-Host '  (Remote Desktop Connection: como SYSTEM nao saiu da lista; tentando do jeito da -8)'
        try {
            $p = Start-Process $rdc -ArgumentList '/uninstall' -PassThru -ErrorAction Stop
            $janela = -1
            for ($i = 0; $i -lt 120 -and -not $p.HasExited; $i++) {
                Start-Sleep 1
                if (-not (& $naLista)) { $como = 'na sua sessao'; Start-Sleep 2; break }
                $p.Refresh()
                if ($janela -lt 0 -and $p.MainWindowHandle -ne [IntPtr]::Zero) { $janela = $i }
                if ($janela -ge 0 -and $i -ge $janela + 5) { break }   # o aviso dele apareceu e a lista nao mudou
            }
        } catch { Write-Host "AVISO: o desinstalador do Remote Desktop Connection nao abriu: $($_.Exception.Message)" -ForegroundColor Yellow }
        taskkill.exe /f /t /im mstsc.exe 2>&1 | Out-Null
    }
    $exe = if (Test-Path $rdc) { 'o mstsc.exe sai no reinicio' } else { 'o mstsc.exe ja saiu' }
    if (-not (& $naLista)) { Write-Host "Remote Desktop Connection: desinstalado ($como; $exe)" }
    else { Write-Host 'AVISO: o Remote Desktop Connection continua em Apps & features' -ForegroundColor Yellow }
}

# 9) Finalizar
Progresso 99 'Finalizando...'
try {
    Write-Host "Vigia: avisos `"Restrictions`" fechados: $([FiveMOSVigia]::Avisos()); janelas do Chrome minimizadas: $([FiveMOSVigia]::Chrome())"
    foreach ($r in [FiveMOSVigia]::Registro()) { Write-Host "  vigia: $r" }
    # se o Chrome abriu sozinho: com que endereco e quem abriu (para achar a causa se ainda acontecer)
    if ([FiveMOSVigia]::Chrome() -gt 0) {
        foreach ($c in @(Get-CimInstance Win32_Process -Filter "Name='chrome.exe'" -ErrorAction Stop | Where-Object { $_.CommandLine -notmatch ' --type=' })) {
            $pai = (Get-Process -Id $c.ParentProcessId -ErrorAction SilentlyContinue).ProcessName
            Write-Host "  vigia: Chrome aberto por '$pai': $($c.CommandLine)"
        }
    }
} catch { }
# downloads adiantados: nao deve sobrar nenhum rodando; se sobrar, fecha
if ($pre -and -not $pre.HasExited) { taskkill.exe /f /t /pid $pre.Id 2>&1 | Out-Null; Write-Host '  (downloads adiantados: um ainda rodava e foi fechado)' }
# o som volta
if ($somParado) {
    try { Start-Service Audiosrv -ErrorAction Stop; Write-Host 'Som: de volta' } catch { Write-Host "  (o som volta no reinicio: $($_.Exception.Message))" -ForegroundColor DarkYellow }
}
Unregister-ScheduledTask -TaskName "WindowsUltraLite-Retomar" -Confirm:$false -ErrorAction SilentlyContinue
Set-Content $marca (Get-Date)
Write-Host "`n===== PRONTO ($(Get-Date)) =====" -ForegroundColor Green
Write-Host "Instale o driver da sua placa (NVIDIA ou AMD) e reinicie. Os ajustes da placa entram sozinhos no login seguinte."
Progresso 100 'Pronto! O PC vai reiniciar.'
Stop-Transcript | Out-Null

# A janela da barra mostra a tela final e reinicia o PC. Se ela foi fechada (ou travou), este faz isso.
$t = 0
while ($Janela -and $t -lt 60 -and @(Get-Process -Id $Janela -ErrorAction SilentlyContinue | Where-Object { $_.ProcessName -eq 'powershell' }).Count) {
    # a janela ja mostrou a tela final e pediu o reinicio (ela apaga o arquivo do andamento antes): so espera
    if (-not (Test-Path $prog)) { Start-Sleep 120; break }
    Start-Sleep 1; $t++
}
TelaFinal
