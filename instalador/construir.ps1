# Monta o instalador final: icone, pacote de arquivos e "Instalar Guia Forever.exe".
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing, System.IO.Compression.FileSystem
$base = Split-Path -Parent $MyInvocation.MyCommand.Path
# Antes de montar: todos os testes (inclusive o instalador com mouse e teclado).
& powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path (Split-Path -Parent $base) 'testes\rodar-tudo.ps1') | Out-Host
if ($LASTEXITCODE -ne 0) { throw 'Testes falharam. Instalador NAO foi montado.' }
$arquivos = Join-Path $base 'MagoGuia-Instalador\arquivos'
$saida = Join-Path $base 'saida'
$obra = Join-Path $base 'obra'
New-Item -ItemType Directory -Force -Path $saida, $obra | Out-Null

# Fontes unicas: o addon da pasta addon\ e o atualizador da pasta github\cliente.
$addonFonte = Join-Path (Split-Path $base) 'addon\GuiaForever'
# GUIA_FONTE: montar o instalador com outra pasta do addon (a publicada em github\addon, por exemplo).
if ($env:GUIA_FONTE) { $addonFonte = $env:GUIA_FONTE }
$alvoAddon = Join-Path $arquivos 'GuiaForever'
if (Test-Path $alvoAddon) { Remove-Item -Recurse -Force $alvoAddon }
New-Item -ItemType Directory -Force -Path $alvoAddon | Out-Null
Get-ChildItem $addonFonte -File | Where-Object { $_.Extension -in '.lua', '.toc' -and $_.Name -ne 'PrecosBlizzard.lua' } | Copy-Item -Destination $alvoAddon
# Atualizador: programa unico (Atualizador.cs). So recompila quando o codigo mudou, para o .exe publicado nao mudar a toa.
$cliente = Join-Path (Split-Path $base) 'github\cliente'
$atuCs = Join-Path $cliente 'Atualizador.cs'
$atuExe = Join-Path $cliente 'GuiaForeverAtualizar.exe'
if (-not (Test-Path $atuExe) -or (Get-Item $atuCs).LastWriteTime -gt (Get-Item $atuExe).LastWriteTime) {
    $netA = Join-Path $env:WINDIR 'Microsoft.NET\Framework64\v4.0.30319'
    & (Join-Path $netA 'csc.exe') /nologo /target:winexe /optimize+ /codepage:65001 "/reference:$netA\System.IO.Compression.dll" `
        "/reference:$netA\System.IO.Compression.FileSystem.dll" "/out:$atuExe" $atuCs
    if ($LASTEXITCODE -ne 0) { throw 'Falha ao compilar o atualizador.' }
}
# O instalador e um programa so (pacote\Instalador.cs): nada de PowerShell dentro do pacote.
foreach ($velho in 'GuiaForeverAtualizar.ps1', 'Desinstalar.ps1', 'Instalador.ps1') { Remove-Item -Force (Join-Path $arquivos $velho) -ErrorAction SilentlyContinue }
Copy-Item -Force $atuExe $arquivos

# ---------------------------------------------------------------- Icone (losango dourado)
function Desenhar([int]$t) {
    $bmp = New-Object System.Drawing.Bitmap($t, $t, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.SmoothingMode = 'AntiAlias'; $g.Clear([System.Drawing.Color]::Transparent)
    $m = $t / 2.0; $r = $t * 0.47
    $fundo = New-Object System.Drawing.Drawing2D.GraphicsPath
    $raio = $t * 0.22
    $fundo.AddArc(0, 0, $raio, $raio, 180, 90); $fundo.AddArc($t - $raio - 1, 0, $raio, $raio, 270, 90)
    $fundo.AddArc($t - $raio - 1, $t - $raio - 1, $raio, $raio, 0, 90); $fundo.AddArc(0, $t - $raio - 1, $raio, $raio, 90, 90)
    $fundo.CloseFigure()
    $gb = New-Object System.Drawing.Drawing2D.LinearGradientBrush((New-Object System.Drawing.RectangleF(0, 0, $t, $t)),
        [System.Drawing.ColorTranslator]::FromHtml('#221B12'), [System.Drawing.ColorTranslator]::FromHtml('#0D0B08'), 90)
    $g.FillPath($gb, $fundo)
    $rr = $t * 0.34
    $pts = @((New-Object System.Drawing.PointF($m, ($m - $rr))), (New-Object System.Drawing.PointF(($m + $rr), $m)),
             (New-Object System.Drawing.PointF($m, ($m + $rr))), (New-Object System.Drawing.PointF(($m - $rr), $m)))
    $ouro = New-Object System.Drawing.Drawing2D.LinearGradientBrush((New-Object System.Drawing.RectangleF(($m - $rr), ($m - $rr), (2 * $rr), (2 * $rr))),
        [System.Drawing.ColorTranslator]::FromHtml('#F0CF85'), [System.Drawing.ColorTranslator]::FromHtml('#8C6B30'), 45)
    $g.FillPolygon($ouro, $pts)
    $ri = $rr * 0.5
    $pts2 = @((New-Object System.Drawing.PointF($m, ($m - $ri))), (New-Object System.Drawing.PointF(($m + $ri), $m)),
              (New-Object System.Drawing.PointF($m, ($m + $ri))), (New-Object System.Drawing.PointF(($m - $ri), $m)))
    $esc = New-Object System.Drawing.SolidBrush([System.Drawing.ColorTranslator]::FromHtml('#120F0B'))
    $g.FillPolygon($esc, $pts2)
    $pt = $t * 0.07
    $g.FillEllipse((New-Object System.Drawing.SolidBrush([System.Drawing.ColorTranslator]::FromHtml('#D1A85A'))), ($m - $pt), ($m - $pt), (2 * $pt), (2 * $pt))
    $borda = New-Object System.Drawing.Pen([System.Drawing.ColorTranslator]::FromHtml('#3A2F1E'), [math]::Max(1, $t / 64))
    $g.DrawPath($borda, $fundo)
    $g.Dispose()
    return $bmp
}
$tamanhos = @(256, 64, 48, 32, 16)
$pngs = foreach ($tam in $tamanhos) { $ms = New-Object IO.MemoryStream; $b = Desenhar $tam; $b.Save($ms, [System.Drawing.Imaging.ImageFormat]::Png); $b.Dispose(); , $ms.ToArray() }
$ico = New-Object IO.MemoryStream
$w = New-Object IO.BinaryWriter($ico)
$w.Write([uint16]0); $w.Write([uint16]1); $w.Write([uint16]$tamanhos.Count)
$offset = 6 + 16 * $tamanhos.Count
for ($i = 0; $i -lt $tamanhos.Count; $i++) {
    $tam = $tamanhos[$i]; $d = $pngs[$i]
    $w.Write([byte]($(if ($tam -ge 256) { 0 } else { $tam }))); $w.Write([byte]($(if ($tam -ge 256) { 0 } else { $tam })))
    $w.Write([byte]0); $w.Write([byte]0); $w.Write([uint16]1); $w.Write([uint16]32)
    $w.Write([uint32]$d.Length); $w.Write([uint32]$offset); $offset += $d.Length
}
foreach ($d in $pngs) { $w.Write($d) }
$w.Flush()
$icoArq = Join-Path $arquivos 'GuiaForever.ico'
[IO.File]::WriteAllBytes($icoArq, $ico.ToArray())
[IO.File]::WriteAllBytes((Join-Path $obra 'icone-256.png'), $pngs[0])

# ---------------------------------------------------------------- Pacote de arquivos
$zip = Join-Path $obra 'pacote.zip'
if (Test-Path $zip) { Remove-Item $zip }
[System.IO.Compression.ZipFile]::CreateFromDirectory($arquivos, $zip, 'Optimal', $false)

# ---------------------------------------------------------------- Executavel (pacote\Instalador.cs, sem PowerShell)
$csArq = Join-Path $base 'Instalador.cs'
$net = Join-Path $env:WINDIR 'Microsoft.NET\Framework64\v4.0.30319'
$exe = Join-Path $saida 'Instalar Guia Forever.exe'
& (Join-Path $net 'csc.exe') /nologo /target:winexe /optimize+ /codepage:65001 "/win32icon:$icoArq" "/resource:$zip,pacote.zip" `
    "/reference:$net\System.IO.Compression.dll" "/reference:$net\System.IO.Compression.FileSystem.dll" "/reference:$net\System.Windows.Forms.dll" `
    "/reference:$net\System.Drawing.dll" "/out:$exe" $csArq
if ($LASTEXITCODE -ne 0) { throw 'Falha ao compilar o instalador.' }
Write-Output ("Pronto: " + $exe + "  (" + [math]::Round((Get-Item $exe).Length / 1KB) + " KB)")
