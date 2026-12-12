# Guia Forever - Atualizador (roda escondido a cada 15 minutos)
# 1. Se houver versao nova do addon no GitHub, troca os arquivos sozinho.
# 2. Baixa os precos do Leilao ja prontos (gerados pelo robo do Guia Forever na nuvem).
# 3. Avisa no Windows quando um material que voce tem bate recorde.
# Nao pede nada: nenhuma chave, nenhuma conta. Configuracao: %LOCALAPPDATA%\GuiaForever\config.json

param([string]$Pasta, [switch]$Repetir)

$ErrorActionPreference = 'Stop'
$PASTA = if ($Pasta) { $Pasta } else { Join-Path $env:LOCALAPPDATA 'GuiaForever' }
$REPO = 'PMoraesf/GuiaForever'
$LOG = Join-Path $PASTA 'registro.txt'
$AVISADOS = Join-Path $PASTA 'avisados.json'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
Add-Type -AssemblyName System.IO.Compression.FileSystem

function Registrar([string]$t) {
    $linha = (Get-Date -Format 'dd/MM/yyyy HH:mm:ss') + '  ' + $t
    Write-Host $linha
    try {
        if ((Test-Path $LOG) -and (Get-Item $LOG).Length -gt 200KB) {
            Set-Content -Path $LOG -Value (Get-Content $LOG -Tail 300) -Encoding UTF8
        }
        Add-Content -Path $LOG -Value $linha -Encoding UTF8
    } catch {}
}

function Baixar([string]$url, [string]$destino) {
    $wc = New-Object System.Net.WebClient
    $wc.Headers.Add('User-Agent', 'GuiaForever')
    try { $wc.DownloadFile($url + $(if ($url.Contains('?')) { '&' } else { '?' }) + 't=' + [DateTime]::UtcNow.Ticks, $destino) } finally { $wc.Dispose() }
}

function Texto([string]$url) {
    $tmp = [IO.Path]::GetTempFileName()
    try { Baixar $url $tmp; return [IO.File]::ReadAllText($tmp).Trim() } finally { Remove-Item $tmp -ErrorAction SilentlyContinue }
}

# O que o addon salvou no jogo: faccao, casa de leilao e materiais que voce tem.
function Ler-Jogo($wow) {
    $res = @{ faccao = 'Alliance'; casa = $null; posse = @{} }
    $conta = Join-Path $wow 'WTF\Account'
    if (-not (Test-Path $conta)) { return $res }
    $arquivos = @(Get-ChildItem -Path $conta -Directory | ForEach-Object { Join-Path $_.FullName 'SavedVariables\GuiaForever.lua' } |
        Where-Object { Test-Path $_ } | Sort-Object { (Get-Item $_).LastWriteTime } -Descending)
    $primeiro = $true
    foreach ($arq in $arquivos) {
        $t = [IO.File]::ReadAllText($arq, [Text.Encoding]::UTF8)
        if ($primeiro) {
            $m = [regex]::Match($t, '\["faccao"\] = "(\w+)"'); if ($m.Success) { $res.faccao = $m.Groups[1].Value }
            $m = [regex]::Match($t, '\["casa"\] = (\d+)'); if ($m.Success) { $res.casa = [int]$m.Groups[1].Value }
            $primeiro = $false
        }
        foreach ($bloco in [regex]::Matches($t, '\["itens"\] = \{((?:[^{}]|\{[^{}]*\})*)\}')) {
            foreach ($e in [regex]::Matches($bloco.Groups[1].Value, '\[(\d+)\] = \{([^{}]*)\}')) {
                $id = [int]$e.Groups[1].Value
                $mn = [regex]::Match($e.Groups[2].Value, '\["n"\] = (\d+)')
                $mt = [regex]::Match($e.Groups[2].Value, '\["nome"\] = "([^"]*)"')
                $p = $res.posse[$id]; if (-not $p) { $p = @{ n = 0; nome = $null }; $res.posse[$id] = $p }
                if ($mn.Success) { $p.n += [int]$mn.Groups[1].Value }
                if ($mt.Success) { $p.nome = $mt.Groups[1].Value }
            }
        }
    }
    return $res
}

function Versao-Maior([string]$a, [string]$b) {
    try { return ([version]$a) -gt ([version]$b) } catch { return $a -ne $b }
}

# ---------------------------------------------------------------- 1. Addon
function Atualizar-Addon($cfg) {
    $nova = Texto "https://raw.githubusercontent.com/$REPO/main/versao.txt"
    if ($nova -notmatch '^\d+(\.\d+)+$') { return }
    $arqVersao = Join-Path $PASTA 'versao.txt'
    $atual = if (Test-Path $arqVersao) { (Get-Content $arqVersao -Raw).Trim() } else { '0' }
    if (-not (Versao-Maior $nova $atual)) { return }

    $tmp = Join-Path ([IO.Path]::GetTempPath()) ('GuiaForever-' + [Guid]::NewGuid().ToString('N').Substring(0, 8))
    New-Item -ItemType Directory -Force -Path $tmp | Out-Null
    try {
        $zip = Join-Path $tmp 'novo.zip'
        Baixar "https://codeload.github.com/$REPO/zip/refs/heads/main" $zip
        [IO.Compression.ZipFile]::ExtractToDirectory($zip, (Join-Path $tmp 'x'))
        $raiz = Get-ChildItem (Join-Path $tmp 'x') -Directory | Select-Object -First 1
        $origem = Join-Path $raiz.FullName 'addon\GuiaForever'
        if (-not (Test-Path (Join-Path $origem 'GuiaForever.toc'))) { throw 'Pacote do addon incompleto.' }

        $alvo = Join-Path $cfg.wow 'Interface\AddOns\GuiaForever'
        New-Item -ItemType Directory -Force -Path $alvo | Out-Null
        foreach ($f in Get-ChildItem $origem -File) { Copy-Item -Force $f.FullName (Join-Path $alvo $f.Name) }
        # Arquivos que sairam do addon (menos os precos, que sao gerados aqui).
        $novos = @(Get-ChildItem $origem -File | ForEach-Object Name) + 'PrecosBlizzard.lua'
        Get-ChildItem $alvo -File | Where-Object { $novos -notcontains $_.Name } | Remove-Item -Force

        # O proprio atualizador tambem se atualiza.
        $cliente = Join-Path $raiz.FullName 'cliente'
        foreach ($f in @(Get-ChildItem $cliente -File -Filter *.ps1 -ErrorAction SilentlyContinue)) { Copy-Item -Force $f.FullName (Join-Path $PASTA $f.Name) }
        $lanc = Join-Path $cliente 'GuiaForeverAtualizar.exe'
        if (Test-Path $lanc) { try { Copy-Item -Force $lanc (Join-Path $PASTA 'GuiaForeverAtualizar.exe') -ErrorAction Stop } catch {} }
        Get-ChildItem $PASTA -File | Unblock-File -ErrorAction SilentlyContinue
        Set-Content -Path $arqVersao -Value $nova -Encoding ASCII
        Registrar "Addon atualizado: $atual -> $nova."
    } finally { Remove-Item -Recurse -Force $tmp -ErrorAction SilentlyContinue }
}

# ---------------------------------------------------------------- 2. Precos
function Decodificar([string]$txt) {
    $t = @{}
    foreach ($m in [regex]::Matches($txt, '(\d+):(\d+):(\d+)')) { $t[[int]$m.Groups[1].Value] = @([long]$m.Groups[2].Value, [long]$m.Groups[3].Value) }
    return $t
}

function Atualizar-Precos($cfg, $jogo) {
    $destino = Join-Path $cfg.wow 'Interface\AddOns\GuiaForever\PrecosBlizzard.lua'
    if (-not (Test-Path (Split-Path $destino))) { return $null }
    # So baixa o arquivo grande quando a Blizzard soltou foto nova (ou trocou de faccao).
    $marca = Join-Path $PASTA 'precos-tempo.txt'
    $tempo = Texto "https://github.com/$REPO/releases/download/dados/tempo.txt"
    $assinatura = "$tempo $($jogo.faccao)"
    if ((Test-Path $marca) -and (Test-Path $destino) -and ((Get-Content $marca -Raw).Trim() -eq $assinatura)) { return $null }
    $tmp = $destino + '.novo'
    Baixar "https://github.com/$REPO/releases/download/dados/precos-$($jogo.faccao).lua" $tmp
    $lua = [IO.File]::ReadAllText($tmp)
    if (-not $lua.StartsWith('-- Precos') -or $lua.Length -lt 1000) { Remove-Item $tmp -Force; throw 'Arquivo de precos invalido.' }
    Move-Item -Force $tmp $destino
    Set-Content -Path $marca -Value $assinatura -Encoding ASCII
    return $lua
}

# ---------------------------------------------------------------- 3. Recordes
function Moedas([long]$c) {
    $o = [math]::Floor($c / 10000); $p = [math]::Floor(($c % 10000) / 100); $co = $c % 100
    $t = @(); if ($o) { $t += "${o}o" }; if ($p) { $t += "${p}p" }; if ($co -or -not $t.Count) { $t += "${co}c" }
    return ($t -join ' ')
}

function Avisar-Recordes($lua, $jogo) {
    if ($jogo.posse.Count -eq 0) { return }
    $casas = @{}
    foreach ($m in [regex]::Matches($lua, '(?m)^    \[(\d+)\] = "([^"]*)",$')) {
        if (-not $casas.ContainsKey([int]$m.Groups[1].Value)) { $casas[[int]$m.Groups[1].Value] = $m.Groups[2].Value }
    }
    $iBases = $lua.IndexOf('bases = {')
    $bases = @{}
    foreach ($m in [regex]::Matches($lua.Substring($iBases), '(?m)^    \[(\d+)\] = "([^"]*)",$')) { $bases[[int]$m.Groups[1].Value] = $m.Groups[2].Value }
    $mBase = [regex]::Match($lua, '(?m)^  base = "([^"]*)"')

    if ($jogo.casa -and $bases.ContainsKey($jogo.casa)) {
        $hist = Decodificar $bases[$jogo.casa]; $atual = Decodificar $casas[$jogo.casa]
    } else {
        $hist = Decodificar $mBase.Groups[1].Value
        $tabs = @($casas.Values | ForEach-Object { Decodificar $_ })
        $atual = @{}
        foreach ($id in $jogo.posse.Keys) {
            $mins = @(); $ns = @()
            foreach ($t in $tabs) { if ($t.ContainsKey($id)) { $mins += $t[$id][0]; $ns += $t[$id][1] } }
            if ($mins.Count) { $mins = @($mins | Sort-Object); $ns = @($ns | Sort-Object); $atual[$id] = @($mins[[math]::Floor($mins.Count / 2)], $ns[[math]::Floor($ns.Count / 2)]) }
        }
    }

    $avisados = @{}
    if (Test-Path $AVISADOS) { try { (Get-Content $AVISADOS -Raw | ConvertFrom-Json).PSObject.Properties | ForEach-Object { $avisados[[int]$_.Name] = [long]$_.Value } } catch {} }
    $novos = @()
    foreach ($id in $jogo.posse.Keys) {
        $p = $jogo.posse[$id]; $h = $hist[$id]; $x = $atual[$id]
        if (-not $p.n -or -not $h -or -not $x) { continue }
        $preco = $x[0]; $base = $h[0]; $recorde = $h[1]
        $ok = $x[1] -ge 2 -and $preco -ge $recorde * 0.97 -and $preco -ge $base * 1.15 -and ($preco - $base) -ge 20
        if ($ok -and (-not $avisados.ContainsKey($id) -or $recorde -gt $avisados[$id])) {
            $novos += @{ id = $id; nome = $(if ($p.nome) { $p.nome } else { "item $id" }); preco = $preco }
            $avisados[$id] = $recorde
        }
    }
    $saida = @{}; foreach ($k in $avisados.Keys) { $saida["$k"] = $avisados[$k] }
    $saida | ConvertTo-Json | Set-Content -Path $AVISADOS -Encoding UTF8
    if (-not $novos.Count) { return }

    $texto = (($novos | Select-Object -First 3 | ForEach-Object { $_.nome + ' ' + (Moedas $_.preco) }) -join ' / ')
    if ($novos.Count -gt 3) { $texto += " e mais $($novos.Count - 3)" }
    Registrar "Recorde: $texto"
    Add-Type -AssemblyName System.Windows.Forms, System.Drawing
    $n = New-Object System.Windows.Forms.NotifyIcon
    $ico = Join-Path $PASTA 'GuiaForever.ico'
    $n.Icon = if (Test-Path $ico) { New-Object System.Drawing.Icon($ico) } else { [System.Drawing.SystemIcons]::Information }
    $n.BalloonTipTitle = 'Recorde no Leil' + [char]0xE3 + 'o'
    $n.BalloonTipText = $texto + '. Bom momento para vender.'
    $n.Visible = $true
    $n.ShowBalloonTip(10000)
    Start-Sleep -Seconds 11
    $n.Dispose()
}

# ---------------------------------------------------------------- Lancador
# Instalacoes antigas abriam o atualizador por arquivos .vbs, que alguns antivirus apagam
# (e ai o Windows mostra erro). Troca para o lancador .exe, que nunca mostra erro na tela.
function Trocar-Lancador {
    if ($Pasta) { return }   # so na instalacao real (testes usam -Pasta)
    $exe = Join-Path $PASTA 'GuiaForeverAtualizar.exe'
    if (-not (Test-Path $exe)) { return }
    $ok = $true
    try {
        $t = Get-ScheduledTask -TaskName 'Guia Forever - Atualizacao' -ErrorAction Stop
        if (@($t.Actions | Where-Object { $_.Execute -like '*wscript*' }).Count -gt 0) {
            Set-ScheduledTask -TaskName 'Guia Forever - Atualizacao' -Action (New-ScheduledTaskAction -Execute $exe) -ErrorAction Stop | Out-Null
            Registrar 'Tarefa trocada para o lancador novo.'
        }
    } catch { if ($_.FullyQualifiedErrorId -notlike '*CmdletizationQuery_NotFound*') { $ok = $false } }
    $run = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run'
    $v = (Get-ItemProperty -Path $run -Name 'GuiaForever' -ErrorAction SilentlyContinue).GuiaForever
    if ($v -and $v -like '*wscript*') {
        try { Set-ItemProperty -Path $run -Name 'GuiaForever' -Value ('"' + $exe + '" -Repetir') -ErrorAction Stop; Registrar 'Inicio com o Windows trocado para o lancador novo.' } catch { $ok = $false }
    }
    if ($ok) { foreach ($n in @('rodar-escondido.vbs', 'rodar-sempre.vbs')) { Remove-Item -Force (Join-Path $PASTA $n) -ErrorAction SilentlyContinue } }
}

# ---------------------------------------------------------------- Principal
function Rodar {
try {
    $cfg = Get-Content (Join-Path $PASTA 'config.json') -Raw | ConvertFrom-Json
    if (-not $cfg.wow -or -not (Test-Path $cfg.wow)) { throw 'Pasta do jogo nao encontrada.' }
    try { Atualizar-Addon $cfg } catch { Registrar ('Atualizacao do addon falhou: ' + $_.Exception.Message) }
    try { Trocar-Lancador } catch {}
    $jogo = Ler-Jogo $cfg.wow
    $lua = Atualizar-Precos $cfg $jogo
    if ($lua) {
        Registrar "Precos atualizados ($($jogo.faccao)$(if ($jogo.casa) { ", casa $($jogo.casa)" }))."
        try { Avisar-Recordes $lua $jogo } catch { Registrar ('Aviso de recorde falhou: ' + $_.Exception.Message) }
    }
} catch {
    Registrar ('ERRO: ' + $_.Exception.Message)
    return $false
}
return $true
}

if ($Repetir) {
    # Plano B (sem Agendador de Tarefas): fica rodando escondido e repete a cada 15 minutos.
    $unico = New-Object System.Threading.Mutex($false, 'Local\GuiaForeverAtualizar')
    if (-not $unico.WaitOne(0)) { exit 0 }
    while ($true) { [void](Rodar); Start-Sleep -Seconds 900 }
}
if (-not (Rodar)) { exit 1 }
