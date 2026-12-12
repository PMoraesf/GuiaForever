# MagoGuia - Desinstalar: remove o addon, a atualizacao invisivel e a configuracao.
Add-Type -AssemblyName System.Windows.Forms
$pasta = Join-Path $env:LOCALAPPDATA 'MagoGuia'
$r = [System.Windows.Forms.MessageBox]::Show('Remover o MagoGuia do jogo e do computador?', 'MagoGuia', 'YesNo', 'Question')
if ($r -ne 'Yes') { exit }
foreach ($t in @('MagoGuia - Atualizacao', 'MagoGuia - Precos do Leilao')) {
    try { Unregister-ScheduledTask -TaskName $t -Confirm:$false -ErrorAction Stop } catch {}
}
$cfg = Join-Path $pasta 'config.json'
if (Test-Path $cfg) {
    try {
        $c = Get-Content $cfg -Raw | ConvertFrom-Json
        $addon = Join-Path $c.wow 'Interface\AddOns\MagoGuia'
        if (Test-Path $addon) { Remove-Item -Recurse -Force $addon }
    } catch {}
}
Remove-Item -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\MagoGuia' -Recurse -Force -ErrorAction SilentlyContinue
Remove-Item -Recurse -Force $pasta -ErrorAction SilentlyContinue
[System.Windows.Forms.MessageBox]::Show('MagoGuia removido.', 'MagoGuia', 'OK', 'Information') | Out-Null
