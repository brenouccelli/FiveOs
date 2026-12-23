# FIVEM OS - MSI mode na placa de video (voce pediu menos atraso)
# Liga o "Message Signaled Interrupts" (MSI) na placa de video: ela avisa o processador por mensagem, em vez da linha de
# interrupcao antiga, e cada aviso chega com menos atraso. So liga se a propria placa disser que suporta (MSI ou MSI-X)
# e se ainda estiver desligado; nada mais muda. Roda em todo boot, como SYSTEM (tarefa "FiveM OS MSI"), porque instalar
# ou atualizar o driver de video pode voltar o valor. Vale a partir do boot seguinte.
# A placa de rede fica como o driver dela deixou: os drivers de rede novos ja ligam o MSI sozinhos, e quando nao ligam
# pode ser porque o driver nao funciona com ele.
# Log: C:\Windows\FiveMApps\msi-log.txt (so escreve quando liga alguma coisa)
$ErrorActionPreference = 'SilentlyContinue'
$log = "$env:SystemRoot\FiveMApps\msi-log.txt"
function Log($t) { Add-Content -LiteralPath $log -Value "$(Get-Date -Format 'dd/MM/yyyy HH:mm:ss')  $t" }
if ((Test-Path -LiteralPath $log) -and (Get-Item -LiteralPath $log).Length -gt 100KB) { Remove-Item -LiteralPath $log -Force }
# DEVPKEY_PciDevice_InterruptSupport (o mesmo valor, pelo nome ou pelo codigo): 1 = linha, 2 = MSI, 4 = MSI-X
$suporte = @('DEVPKEY_PciDevice_InterruptSupport', '{3ab22e31-8264-4b4e-9af5-a8d2d8e33e62} 14')
foreach ($d in @(Get-PnpDevice -PresentOnly -Class Display | Where-Object { $_.InstanceId -like 'PCI\*' })) {
    $tipos = 0
    foreach ($pr in @(Get-PnpDeviceProperty -InstanceId $d.InstanceId)) {
        if ($suporte -contains $pr.KeyName) { try { $tipos = [long]$pr.Data } catch { $tipos = 0 } }
    }
    if (($tipos -band 6) -eq 0) { continue }   # a placa nao diz que tem MSI: fica como esta
    $sub = "SYSTEM\CurrentControlSet\Enum\$($d.InstanceId)\Device Parameters\Interrupt Management\MessageSignaledInterruptProperties"
    try {
        $k = [Microsoft.Win32.Registry]::LocalMachine.CreateSubKey($sub)
        try {
            if ($k.GetValue('MSISupported') -ne 1) {
                $k.SetValue('MSISupported', 1, [Microsoft.Win32.RegistryValueKind]::DWord)
                Log "MSI ligado (vale no proximo boot): $($d.FriendlyName)"
            }
        } finally { $k.Close() }
    } catch { Log "AVISO: nao deu para ligar o MSI em $($d.FriendlyName): $($_.Exception.Message)" }
}
