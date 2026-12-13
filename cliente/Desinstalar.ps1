# Guia Forever - Desinstalar: remove o addon, a atualizacao invisivel e a configuracao.
Add-Type -AssemblyName System.Windows.Forms
$pasta = Join-Path $env:LOCALAPPDATA 'GuiaForever'
$r = [System.Windows.Forms.MessageBox]::Show('Remover o Guia Forever do jogo e do computador?', 'Guia Forever', 'YesNo', 'Question')
if ($r -ne 'Yes') { exit }
foreach ($t in @('Guia Forever - Atualizacao', 'MagoGuia - Atualizacao', 'MagoGuia - Precos do Leilao')) {
    try { Unregister-ScheduledTask -TaskName $t -Confirm:$false -ErrorAction Stop } catch {}
}
Remove-ItemProperty -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run' -Name 'GuiaForever' -ErrorAction SilentlyContinue
Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" | Where-Object { $_.CommandLine -like '*GuiaForeverAtualizar.ps1*-Repetir*' } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
Get-Process -Name 'GuiaForeverAtualizar' -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
$cfg = Join-Path $pasta 'config.json'
if (Test-Path $cfg) {
    try {
        $c = Get-Content $cfg -Raw | ConvertFrom-Json
        $addon = Join-Path $c.wow 'Interface\AddOns\GuiaForever'
        if (Test-Path $addon) { Remove-Item -Recurse -Force $addon }
    } catch {}
}
Remove-Item -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\GuiaForever' -Recurse -Force -ErrorAction SilentlyContinue
Remove-Item -Recurse -Force $pasta -ErrorAction SilentlyContinue
[System.Windows.Forms.MessageBox]::Show('Guia Forever removido.', 'Guia Forever', 'OK', 'Information') | Out-Null
