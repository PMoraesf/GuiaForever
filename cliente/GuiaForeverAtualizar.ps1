# Guia Forever - Atualizador (roda escondido a cada 15 minutos)
# 1. Se houver versao nova do addon no GitHub, troca os arquivos sozinho.
# 2. Baixa os precos do Leilao ja prontos (gerados pelo robo do Guia Forever na nuvem).
# 3. Avisa no Windows quando um material que voce tem bate recorde.
# Nao pede nada: nenhuma chave, nenhuma conta. Configuracao: %LOCALAPPDATA%\GuiaForever\config.json

param([string]$Pasta, [switch]$Repetir)

$ErrorActionPreference = 'Stop'
# Nomes globais em MAIUSCULO e sem par em minusculo: o PowerShell nao diferencia ($Pasta e $DIR seriam a mesma variavel).
$TESTE = $PSBoundParameters.ContainsKey('Pasta')
$DIR = if ($TESTE) { $Pasta } else { Join-Path $env:LOCALAPPDATA 'GuiaForever' }
$REPO = 'PMoraesf/GuiaForever'
$LOG = Join-Path $DIR 'registro.txt'
$AVISOS_LIGADOS = $false
$ARQ_AVISADOS = Join-Path $DIR 'avisados.json'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
Add-Type -AssemblyName System.IO.Compression.FileSystem

function Registrar([string]$t) {
    $linha = (Get-Date -Format 'dd/MM/yyyy HH:mm:ss') + '  ' + $t
    Write-Host $linha
    try {
        if ((Test-Path -LiteralPath $LOG) -and (Get-Item -LiteralPath $LOG).Length -gt 200KB) {
            Set-Content -LiteralPath $LOG -Value (Get-Content -LiteralPath $LOG -Tail 300) -Encoding UTF8
        }
        Add-Content -LiteralPath $LOG -Value $linha -Encoding UTF8
    } catch {}
}

function Baixar([string]$url, [string]$destino) {
    $wc = New-Object System.Net.WebClient
    $wc.Headers.Add('User-Agent', 'GuiaForever')
    try { $wc.DownloadFile($url + $(if ($url.Contains('?')) { '&' } else { '?' }) + 't=' + [DateTime]::UtcNow.Ticks, $destino) } finally { $wc.Dispose() }
}

function Texto([string]$url) {
    $tmp = [IO.Path]::GetTempFileName()
    try { Baixar $url $tmp; return [IO.File]::ReadAllText($tmp).Trim() } finally { Remove-Item -LiteralPath $tmp -ErrorAction SilentlyContinue }
}

# O que o addon salvou no jogo: faccao, casa de leilao e materiais que voce tem.
function Ler-Jogo($wow) {
    $res = @{ faccao = 'Alliance'; casa = $null; posse = @{} }
    $conta = Join-Path $wow 'WTF\Account'
    if (-not (Test-Path -LiteralPath $conta)) { return $res }
    $arquivos = @(Get-ChildItem -LiteralPath $conta -Directory | ForEach-Object { Join-Path $_.FullName 'SavedVariables\GuiaForever.lua' } |
        Where-Object { Test-Path -LiteralPath $_ } | Sort-Object { (Get-Item -LiteralPath $_).LastWriteTime } -Descending)
    $primeiro = $true
    foreach ($arq in $arquivos) {
        $t = [IO.File]::ReadAllText($arq, [Text.Encoding]::UTF8)
        if ($primeiro) {
            $m = [regex]::Match($t, '\["faccao"\] = "(\w+)"'); if ($m.Success -and $m.Groups[1].Value -in @('Alliance', 'Horde')) { $res.faccao = $m.Groups[1].Value }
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

# Le um arquivo de marca pequeno; vazio ou faltando vira ''.
function Ler-Marca([string]$f) {
    if (-not (Test-Path -LiteralPath $f)) { return '' }
    return ([string](Get-Content -LiteralPath $f -Raw -ErrorAction SilentlyContinue)).Trim()
}

function Versao-Maior([string]$a, [string]$b) {
    try { return ([version]$a) -gt ([version]$b) } catch { return $a -ne $b }
}

# ---------------------------------------------------------------- 1. Addon
function Atualizar-Addon($cfg) {
    $nova = Texto "https://raw.githubusercontent.com/$REPO/main/versao.txt"
    if ($nova -notmatch '^\d+(\.\d+)+$') { return }
    $arqVersao = Join-Path $DIR 'versao.txt'
    $atual = Ler-Marca $arqVersao
    if (-not $atual) { $atual = '0' }
    if (-not (Versao-Maior $nova $atual)) { return }

    $tmp = Join-Path ([IO.Path]::GetTempPath()) ('GuiaForever-' + [Guid]::NewGuid().ToString('N').Substring(0, 8))
    New-Item -ItemType Directory -Force -Path $tmp | Out-Null
    try {
        $zip = Join-Path $tmp 'novo.zip'
        Baixar "https://codeload.github.com/$REPO/zip/refs/heads/main" $zip
        [IO.Compression.ZipFile]::ExtractToDirectory($zip, (Join-Path $tmp 'x'))
        $raiz = Get-ChildItem -LiteralPath (Join-Path $tmp 'x') -Directory | Select-Object -First 1
        $origem = Join-Path $raiz.FullName 'addon\GuiaForever'
        if (-not (Test-Path -LiteralPath (Join-Path $origem 'GuiaForever.toc'))) { throw 'Pacote do addon incompleto.' }

        $alvo = Join-Path $cfg.wow 'Interface\AddOns\GuiaForever'
        # Se a pessoa apagou o addon, respeita: nao instala de novo.
        if (-not (Test-Path -LiteralPath $alvo)) { return }
        $arquivos = @(Get-ChildItem -LiteralPath $origem -File)
        # Com o WoW aberto: se a versao nova tem os MESMOS arquivos (so o conteudo mudou), troca agora
        # e a pessoa recebe no proximo /reload. Se entrou ou saiu arquivo, o WoW so ve isso abrindo
        # o jogo de novo: ai espera o jogo fechar.
        if (Get-Process -Name 'Wow*' -ErrorAction SilentlyContinue) {
            $nomesNovos = @($arquivos | ForEach-Object Name | Sort-Object)
            $nomesAtuais = @(Get-ChildItem -LiteralPath $alvo -File | Where-Object { $_.Name -ne 'PrecosBlizzard.lua' -and $_.Name -notlike '*.novo' } | ForEach-Object Name | Sort-Object)
            if (($nomesNovos -join '|') -ne ($nomesAtuais -join '|')) { return }
        }
        # Duas fases: copia tudo como .novo e so depois troca (se algo falhar, nada fica pela metade).
        foreach ($f in $arquivos) { Copy-Item -Force -LiteralPath $f.FullName -Destination (Join-Path $alvo ($f.Name + '.novo')) }
        foreach ($f in $arquivos) { Move-Item -Force -LiteralPath (Join-Path $alvo ($f.Name + '.novo')) -Destination (Join-Path $alvo $f.Name) }
        # Arquivos que sairam do addon (menos os precos, que sao gerados aqui).
        $novos = @($arquivos | ForEach-Object Name) + 'PrecosBlizzard.lua'
        Get-ChildItem -LiteralPath $alvo -File | Where-Object { $novos -notcontains $_.Name } | Remove-Item -Force

        # O proprio atualizador tambem se atualiza, mas so se o arquivo novo estiver inteiro e sem erro.
        $cliente = Join-Path $raiz.FullName 'cliente'
        foreach ($f in @(Get-ChildItem -LiteralPath $cliente -File -Filter *.ps1 -ErrorAction SilentlyContinue)) {
            $erros = $null
            [void][Management.Automation.Language.Parser]::ParseFile($f.FullName, [ref]$null, [ref]$erros)
            if ($erros -and $erros.Count) { Registrar ("Atualizador novo com erro, mantido o antigo: " + $f.Name); continue }
            Copy-Item -Force -LiteralPath $f.FullName -Destination (Join-Path $DIR ($f.Name + '.novo'))
            Move-Item -Force -LiteralPath (Join-Path $DIR ($f.Name + '.novo')) -Destination (Join-Path $DIR $f.Name)
        }
        $lanc = Join-Path $cliente 'GuiaForeverAtualizar.exe'
        if (Test-Path -LiteralPath $lanc) { try { Copy-Item -Force -LiteralPath $lanc -Destination (Join-Path $DIR 'GuiaForeverAtualizar.exe') -ErrorAction Stop } catch {} }
        Get-ChildItem -LiteralPath $DIR -File | Unblock-File -ErrorAction SilentlyContinue
        Set-Content -LiteralPath $arqVersao -Value $nova -Encoding ASCII
        Registrar "Addon atualizado: $atual -> $nova."
    } finally { Remove-Item -Recurse -Force -LiteralPath $tmp -ErrorAction SilentlyContinue }
}

# ---------------------------------------------------------------- 2. Precos
function Decodificar([string]$txt) {
    $t = @{}
    foreach ($m in [regex]::Matches($txt, '(\d+):(\d+):(\d+)')) { $t[[int]$m.Groups[1].Value] = @([long]$m.Groups[2].Value, [long]$m.Groups[3].Value) }
    return $t
}

function Atualizar-Precos($cfg, $jogo) {
    $destino = Join-Path $cfg.wow 'Interface\AddOns\GuiaForever\PrecosBlizzard.lua'
    if (-not (Test-Path -LiteralPath (Split-Path $destino))) { return $null }
    # So baixa o arquivo grande quando a Blizzard soltou foto nova (ou trocou de faccao).
    $marca = Join-Path $DIR 'precos-tempo.txt'
    $tempo = Texto "https://github.com/$REPO/releases/download/dados/tempo.txt"
    $assinatura = "$tempo $($jogo.faccao)"
    if ((Test-Path -LiteralPath $destino) -and ((Ler-Marca $marca) -eq $assinatura)) { return $null }
    $tmp = $destino + '.novo'
    Baixar "https://github.com/$REPO/releases/download/dados/precos-$($jogo.faccao).lua" $tmp
    $lua = [IO.File]::ReadAllText($tmp)
    if (-not $lua.StartsWith('-- Precos') -or $lua.Length -lt 1000 -or -not $lua.TrimEnd().EndsWith('}')) { Remove-Item -LiteralPath $tmp -Force; throw 'Arquivo de precos invalido.' }
    Move-Item -Force -LiteralPath $tmp -Destination $destino
    Set-Content -LiteralPath $marca -Value $assinatura -Encoding ASCII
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
    if (Test-Path -LiteralPath $ARQ_AVISADOS) { try { (Get-Content -LiteralPath $ARQ_AVISADOS -Raw | ConvertFrom-Json).PSObject.Properties | ForEach-Object { $avisados[[int]$_.Name] = [long]$_.Value } } catch {} }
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
    $saida | ConvertTo-Json | Set-Content -LiteralPath $ARQ_AVISADOS -Encoding UTF8
    if (-not $novos.Count) { return }

    $texto = (($novos | Select-Object -First 3 | ForEach-Object { $_.nome + ' ' + (Moedas $_.preco) }) -join ' / ')
    if ($novos.Count -gt 3) { $texto += " e mais $($novos.Count - 3)" }
    Registrar "Recorde: $texto"
    # Sem balao no Windows por padrao: os amigos nao querem avisos. So aparece se config.json tiver "avisos": true.
    if (-not $AVISOS_LIGADOS) { return }
    Add-Type -AssemblyName System.Windows.Forms, System.Drawing
    $n = New-Object System.Windows.Forms.NotifyIcon
    $ico = Join-Path $DIR 'GuiaForever.ico'
    $n.Icon = if (Test-Path -LiteralPath $ico) { New-Object System.Drawing.Icon($ico) } else { [System.Drawing.SystemIcons]::Information }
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
    if ($TESTE) { return }   # so na instalacao real (testes usam -Pasta)
    $exe = Join-Path $DIR 'GuiaForeverAtualizar.exe'
    if (-not (Test-Path -LiteralPath $exe)) {
        # Instalacao antiga sem o lancador: baixa direto (nao depende de versao nova do addon).
        $tmpExe = $exe + '.novo'
        try {
            Baixar "https://raw.githubusercontent.com/$REPO/main/cliente/GuiaForeverAtualizar.exe" $tmpExe
            $b = [IO.File]::ReadAllBytes($tmpExe)
            if ($b.Length -lt 5000 -or $b[0] -ne 0x4D -or $b[1] -ne 0x5A) { throw 'lancador invalido' }
            Move-Item -Force -LiteralPath $tmpExe -Destination $exe
            Unblock-File -LiteralPath $exe -ErrorAction SilentlyContinue
            Registrar 'Lancador novo baixado.'
        } catch { Remove-Item -LiteralPath $tmpExe -Force -ErrorAction SilentlyContinue; return }
    }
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
    if ($ok) { foreach ($n in @('rodar-escondido.vbs', 'rodar-sempre.vbs')) { Remove-Item -Force -LiteralPath (Join-Path $DIR $n) -ErrorAction SilentlyContinue } }
}

# ---------------------------------------------------------------- Principal
function Rodar {
try {
    $cfg = Get-Content -LiteralPath (Join-Path $DIR 'config.json') -Raw | ConvertFrom-Json
    $script:AVISOS_LIGADOS = [bool]$cfg.avisos
    if (-not $cfg.wow -or -not (Test-Path -LiteralPath $cfg.wow)) { throw 'Pasta do jogo nao encontrada.' }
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
    $hashInicio = (Get-FileHash -LiteralPath $PSCommandPath).Hash
    while ($true) {
        [void](Rodar)
        # O atualizador se atualizou: solta a vez e abre a versao nova (senao o codigo velho ficaria rodando na memoria).
        $hashAgora = (Get-FileHash -LiteralPath $PSCommandPath -ErrorAction SilentlyContinue).Hash
        if ($hashAgora -and $hashAgora -ne $hashInicio) {
            Registrar 'Atualizador novo: reiniciando o laco.'
            $unico.ReleaseMutex(); $unico.Dispose()
            $exeLaco = Join-Path $DIR 'GuiaForeverAtualizar.exe'
            $extra = $(if ($TESTE) { ' -Pasta "' + $DIR + '"' } else { '' })
            if (Test-Path -LiteralPath $exeLaco) { Start-Process -FilePath $exeLaco -ArgumentList ('-Repetir' + $extra) }
            else { Start-Process -FilePath 'powershell.exe' -WindowStyle Hidden -ArgumentList ('-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File "' + $PSCommandPath + '" -Repetir' + $extra) }
            exit 0
        }
        Start-Sleep -Seconds 900
    }
}
if (-not (Rodar)) { exit 1 }
