# ============================================================
#  Desativar recursos de IA do Windows 11 e liberar espaco
#  Executar pelo LimparIA.cmd (pede administrador sozinho).
#  Windows PowerShell 5.1 - texto sem acentos de proposito.
#  Copyright (C) 2026 Giuseppe Trevizan - SPDX-License-Identifier: GPL-3.0-only
# ============================================================

$Host.UI.RawUI.WindowTitle = 'Desativar IA do Windows e liberar espaco'

# ---------- Verificacao de administrador ----------
$identidade = [Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()
if (-not $identidade.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    Write-Host 'Este utilitario precisa ser executado como administrador.' -ForegroundColor Red
    Write-Host 'Abra pelo arquivo LimparIA.cmd.'
    Read-Host 'Pressione Enter para sair' | Out-Null
    exit 1
}

# ---------- Configuracao ----------

# Apps / pacotes de IA (padrao do nome do pacote => descricao)
$PacotesIA = [ordered]@{
    'Microsoft.Copilot'                     = 'Copilot (app)'
    'Microsoft.Windows.Ai.Copilot.Provider' = 'Copilot (integracao do Windows)'
    'Microsoft.MicrosoftOfficeHub'          = 'Microsoft 365 Copilot (atalho do Office)'
    'MicrosoftWindows.Client.AIX'           = 'Experiencias de IA (Recall / Click to Do)'
    'WindowsWorkload.*'                     = 'Modelo de IA local (Copilot+ PC)'
}

# Politicas que desligam os recursos de IA: caminho, valor, dado
$PoliticasIA = @(
    @('HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsCopilot', 'TurnOffWindowsCopilot', 1),
    @('HKCU:\Software\Policies\Microsoft\Windows\WindowsCopilot', 'TurnOffWindowsCopilot', 1),
    @('HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced', 'ShowCopilotButton', 0),
    @('HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsAI', 'DisableAIDataAnalysis', 1),
    @('HKCU:\Software\Policies\Microsoft\Windows\WindowsAI', 'DisableAIDataAnalysis', 1),
    @('HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsAI', 'AllowRecallEnablement', 0),
    @('HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsAI', 'DisableClickToDo', 1),
    @('HKCU:\Software\Policies\Microsoft\Windows\WindowsAI', 'DisableClickToDo', 1),
    @('HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\Paint', 'DisableCocreator', 1),
    @('HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\Paint', 'DisableGenerativeFill', 1),
    @('HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\Paint', 'DisableImageCreator', 1),
    @('HKLM:\SOFTWARE\Policies\WindowsNotepad', 'DisableAIFeatures', 1)
)

$PastaRecall  = Join-Path $env:LOCALAPPDATA 'CoreAIPlatform.00'
$PastaWinOld  = Join-Path $env:SystemDrive 'Windows.old'
$ArqHiber     = Join-Path $env:SystemDrive 'hiberfil.sys'
$PastaLixeira = Join-Path $env:SystemDrive '$Recycle.Bin'
$PastaWU      = Join-Path $env:windir 'SoftwareDistribution\Download'
$PastaWinTemp = Join-Path $env:windir 'Temp'
$PastasWER    = @(
    (Join-Path $env:ProgramData 'Microsoft\Windows\WER\ReportArchive'),
    (Join-Path $env:ProgramData 'Microsoft\Windows\WER\ReportQueue')
)

# ---------- Funcoes auxiliares ----------

function Write-Titulo($texto) {
    Write-Host ('=' * 62) -ForegroundColor DarkCyan
    Write-Host "  $texto" -ForegroundColor Cyan
    Write-Host ('=' * 62) -ForegroundColor DarkCyan
    Write-Host ''
}
function Write-Ok($texto)    { Write-Host "  [OK]     $texto" -ForegroundColor Green }
function Write-Falha($texto) { Write-Host "  [FALHOU] $texto" -ForegroundColor Red }
function Write-Pulo($texto)  { Write-Host "  [--]     $texto" -ForegroundColor DarkGray }

function Perguntar($texto) {
    $r = Read-Host "  $texto (S/N)"
    return ($r -match '^\s*[sS]')
}

function Format-Tam([double]$bytes) {
    if ($bytes -lt 0) { $bytes = 0 }
    if ($bytes -ge 1GB) { return ('{0:N2} GB' -f ($bytes / 1GB)) }
    if ($bytes -ge 1MB) { return ('{0:N0} MB' -f ($bytes / 1MB)) }
    return ('{0:N0} KB' -f ($bytes / 1KB))
}

function Get-Livre {
    $drive = New-Object System.IO.DriveInfo ($env:SystemDrive)
    return [int64]$drive.AvailableFreeSpace
}

function Get-TamPasta($caminho) {
    if (-not $caminho -or -not (Test-Path -LiteralPath $caminho)) { return [int64]0 }
    $soma = (Get-ChildItem -LiteralPath $caminho -Recurse -Force -File -ErrorAction SilentlyContinue |
             Measure-Object -Property Length -Sum).Sum
    if ($soma) { return [int64]$soma } else { return [int64]0 }
}

function Get-TamArquivo($caminho) {
    $item = Get-Item -LiteralPath $caminho -Force -ErrorAction SilentlyContinue
    if ($item) { return [int64]$item.Length } else { return [int64]0 }
}

function Limpar-Conteudo($pasta) {
    if (Test-Path -LiteralPath $pasta) {
        Get-ChildItem -LiteralPath $pasta -Force -ErrorAction SilentlyContinue |
            Remove-Item -Recurse -Force -ErrorAction SilentlyContinue
    }
}

function Write-Linha($rotulo, $bytes, $extra) {
    Write-Host ('  {0,-46} {1,10}  {2}' -f $rotulo, (Format-Tam $bytes), $extra)
}

function Get-PacotesIA {
    $resultado = @()
    foreach ($padrao in $PacotesIA.Keys) {
        $achados = @(Get-AppxPackage -AllUsers -Name $padrao -ErrorAction SilentlyContinue)
        foreach ($grupo in ($achados | Group-Object -Property Name)) {
            $tam = [int64]0
            $locais = $grupo.Group | ForEach-Object { $_.InstallLocation } | Where-Object { $_ } | Select-Object -Unique
            foreach ($l in $locais) { $tam += Get-TamPasta $l }
            $protegido = @($grupo.Group | Where-Object { $_.NonRemovable }).Count -gt 0
            $resultado += [pscustomobject]@{
                Rotulo    = $PacotesIA[$padrao]
                Nome      = $grupo.Name
                Pacotes   = @($grupo.Group | ForEach-Object { $_.PackageFullName } | Select-Object -Unique)
                Tamanho   = $tam
                Protegido = $protegido
            }
        }
    }
    return $resultado
}

function Get-EstadoRecall {
    try {
        $f = Get-WindowsOptionalFeature -Online -FeatureName 'Recall' -ErrorAction Stop
        if ($f) { return [string]$f.State }
    } catch { }
    return $null
}

function Executar-Passo($titulo, [scriptblock]$acao) {
    $antes = Get-Livre
    try {
        & $acao
        $ganho = (Get-Livre) - $antes
        Write-Ok ('{0}: {1} liberados' -f $titulo, (Format-Tam $ganho))
    } catch {
        Write-Falha ('{0}: {1}' -f $titulo, $_.Exception.Message)
    }
}

function Write-Resumo($livreAntes) {
    $depois = Get-Livre
    Write-Host ''
    Write-Host ('  Espaco livre antes : {0}' -f (Format-Tam $livreAntes))
    Write-Host ('  Espaco livre agora : {0}' -f (Format-Tam $depois))
    Write-Host ('  Total liberado     : {0}' -f (Format-Tam ($depois - $livreAntes))) -ForegroundColor Green
}

# ---------- 1. Diagnostico ----------

function Show-Diagnostico {
    Clear-Host
    Write-Titulo 'DIAGNOSTICO (nada e alterado)'
    Write-Host '  Calculando tamanhos, pode levar alguns minutos...' -ForegroundColor DarkGray
    Write-Host ''
    Write-Host ('  Espaco livre em {0} {1}' -f $env:SystemDrive, (Format-Tam (Get-Livre))) -ForegroundColor Yellow
    Write-Host ''

    Write-Host '  RECURSOS DE IA' -ForegroundColor Cyan
    $pacotes = Get-PacotesIA
    if (-not $pacotes) {
        Write-Pulo 'Nenhum app ou modelo de IA instalado'
    }
    foreach ($p in $pacotes) {
        $extra = ''
        if ($p.Protegido) { $extra = '(protegido pelo Windows)' }
        Write-Linha $p.Rotulo $p.Tamanho $extra
        Write-Host ('      {0}' -f $p.Nome) -ForegroundColor DarkGray
    }
    $recall = Get-EstadoRecall
    if ($recall) { Write-Host ('  Recurso Recall do Windows: {0}' -f $recall) }
    if (Test-Path -LiteralPath $PastaRecall) { Write-Linha 'Capturas de tela do Recall' (Get-TamPasta $PastaRecall) '' }

    $aplicadas = 0
    foreach ($pol in $PoliticasIA) {
        $v = Get-ItemProperty -Path $pol[0] -Name $pol[1] -ErrorAction SilentlyContinue
        if ($v -and ($v.($pol[1]) -eq $pol[2])) { $aplicadas++ }
    }
    Write-Host ('  Bloqueios de IA aplicados: {0} de {1}' -f $aplicadas, $PoliticasIA.Count)
    Write-Host ''

    Write-Host '  OUTROS ITENS QUE OCUPAM ESPACO' -ForegroundColor Cyan
    Write-Linha 'Temporarios do usuario' (Get-TamPasta $env:TEMP) ''
    Write-Linha 'Temporarios do Windows' (Get-TamPasta $PastaWinTemp) ''
    Write-Linha 'Downloads do Windows Update' (Get-TamPasta $PastaWU) ''
    $wer = [int64]0; foreach ($p in $PastasWER) { $wer += Get-TamPasta $p }
    Write-Linha 'Relatorios de erro' $wer ''
    Write-Linha 'Lixeira' (Get-TamPasta $PastaLixeira) ''
    if (Test-Path -LiteralPath $PastaWinOld) {
        Write-Linha 'Windows anterior (Windows.old)' (Get-TamPasta $PastaWinOld) ''
    }
    if (Test-Path -LiteralPath $ArqHiber) {
        Write-Linha 'Arquivo de hibernacao (hiberfil.sys)' (Get-TamArquivo $ArqHiber) ''
    }
}

# ---------- 2. Desativar recursos de IA ----------

function Set-Politicas {
    Clear-Host
    Write-Titulo 'DESATIVAR RECURSOS DE IA'
    foreach ($pol in $PoliticasIA) {
        try {
            if (-not (Test-Path -Path $pol[0])) { New-Item -Path $pol[0] -Force | Out-Null }
            New-ItemProperty -Path $pol[0] -Name $pol[1] -Value $pol[2] -PropertyType DWord -Force -ErrorAction Stop | Out-Null
            Write-Ok ('{0} = {1}   ({2})' -f $pol[1], $pol[2], $pol[0])
        } catch {
            Write-Falha ('{0}   ({1}): {2}' -f $pol[1], $pol[0], $_.Exception.Message)
        }
    }
    Write-Host ''
    Write-Host '  Reinicie o computador para aplicar.' -ForegroundColor Yellow
}

# ---------- 3. Remover apps e dados de IA ----------

function Remove-IA {
    Clear-Host
    Write-Titulo 'REMOVER APPS E DADOS DE IA'
    $livreAntes = Get-Livre

    Write-Host '  Procurando apps e modelos de IA...' -ForegroundColor DarkGray
    $pacotes = Get-PacotesIA
    if (-not $pacotes) { Write-Pulo 'Nenhum app ou modelo de IA instalado' }

    foreach ($p in $pacotes) {
        Write-Host ''
        if ($p.Protegido) {
            Write-Pulo ('{0} [{1}]: protegido pelo Windows, nao pode ser removido' -f $p.Rotulo, $p.Nome)
            continue
        }
        if (-not (Perguntar ('Remover {0} [{1}] - {2}?' -f $p.Rotulo, $p.Nome, (Format-Tam $p.Tamanho)))) {
            Write-Pulo 'Mantido'
            continue
        }
        $ok = $true
        foreach ($nomeCompleto in $p.Pacotes) {
            try {
                Remove-AppxPackage -Package $nomeCompleto -AllUsers -ErrorAction Stop
            } catch {
                $ok = $false
                Write-Falha ('{0}: {1}' -f $nomeCompleto, $_.Exception.Message)
            }
        }
        # Impede que o app volte em contas novas
        Get-AppxProvisionedPackage -Online -ErrorAction SilentlyContinue |
            Where-Object { $_.DisplayName -eq $p.Nome } |
            ForEach-Object {
                try { Remove-AppxProvisionedPackage -Online -PackageName $_.PackageName -ErrorAction Stop | Out-Null } catch { }
            }
        if ($ok) { Write-Ok ('{0} removido' -f $p.Rotulo) }
    }

    $recall = Get-EstadoRecall
    if ($recall -and $recall -ne 'DisabledWithPayloadRemoved') {
        Write-Host ''
        if (Perguntar 'Remover o recurso Recall do Windows?') {
            try {
                Disable-WindowsOptionalFeature -Online -FeatureName 'Recall' -Remove -NoRestart -ErrorAction Stop | Out-Null
                Write-Ok 'Recall removido (termina de ser aplicado ao reiniciar)'
            } catch {
                Write-Falha ('Recall: {0}' -f $_.Exception.Message)
            }
        }
    }

    if (Test-Path -LiteralPath $PastaRecall) {
        Write-Host ''
        if (Perguntar ('Apagar as capturas de tela salvas pelo Recall ({0})?' -f (Format-Tam (Get-TamPasta $PastaRecall)))) {
            Executar-Passo 'Capturas do Recall' { Remove-Item -LiteralPath $PastaRecall -Recurse -Force -ErrorAction SilentlyContinue }
        }
    }

    Write-Resumo $livreAntes
    Write-Host ''
    Write-Host '  Recomendado: use tambem a opcao 2 para a IA nao voltar com as atualizacoes.' -ForegroundColor Yellow
}

# ---------- 4. Limpeza geral ----------

function Start-Limpeza {
    Clear-Host
    Write-Titulo 'LIMPEZA GERAL DO DISCO'
    $livreAntes = Get-Livre

    Executar-Passo 'Temporarios do usuario' { Limpar-Conteudo $env:TEMP }
    Executar-Passo 'Temporarios do Windows' { Limpar-Conteudo $PastaWinTemp }
    Executar-Passo 'Downloads do Windows Update' {
        Stop-Service -Name wuauserv, bits -Force -ErrorAction SilentlyContinue
        Limpar-Conteudo $PastaWU
        Start-Service -Name bits, wuauserv -ErrorAction SilentlyContinue
    }
    Executar-Passo 'Cache de Otimizacao de Entrega' {
        if (Get-Command Delete-DeliveryOptimizationCache -ErrorAction SilentlyContinue) {
            Delete-DeliveryOptimizationCache -Force -ErrorAction SilentlyContinue | Out-Null
        }
    }
    Executar-Passo 'Relatorios de erro' { foreach ($p in $PastasWER) { Limpar-Conteudo $p } }

    Write-Host ''
    Write-Host '  ITENS OPCIONAIS' -ForegroundColor Cyan

    if (Perguntar 'Limpar componentes antigos de atualizacoes (DISM)? Pode levar de 5 a 30 minutos') {
        Executar-Passo 'Componentes antigos do Windows Update' {
            & dism.exe /Online /Cleanup-Image /StartComponentCleanup
        }
    }

    $tamLixeira = Get-TamPasta $PastaLixeira
    if ($tamLixeira -gt 0) {
        if (Perguntar ('Esvaziar a lixeira ({0})? Os arquivos nela serao apagados de vez' -f (Format-Tam $tamLixeira))) {
            Executar-Passo 'Lixeira' { Clear-RecycleBin -DriveLetter ($env:SystemDrive.TrimEnd(':')) -Force -ErrorAction SilentlyContinue }
        }
    }

    if (Test-Path -LiteralPath $PastaWinOld) {
        $tamOld = Get-TamPasta $PastaWinOld
        Write-Host '  Windows.old guarda a versao anterior do Windows. Sem ela nao da para voltar a versao anterior.' -ForegroundColor DarkGray
        if (Perguntar ('Apagar o Windows anterior (Windows.old, {0})?' -f (Format-Tam $tamOld))) {
            Executar-Passo 'Windows.old' {
                $chave = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\VolumeCaches\Previous Installations'
                New-ItemProperty -Path $chave -Name 'StateFlags4242' -Value 2 -PropertyType DWord -Force | Out-Null
                Start-Process -FilePath 'cleanmgr.exe' -ArgumentList '/sagerun:4242' -Wait
                Remove-ItemProperty -Path $chave -Name 'StateFlags4242' -ErrorAction SilentlyContinue
            }
        }
    }

    if (Test-Path -LiteralPath $ArqHiber) {
        $tamHiber = Get-TamArquivo $ArqHiber
        Write-Host '  Desligar a hibernacao tambem desliga a Inicializacao Rapida. Para religar: powercfg /h on' -ForegroundColor DarkGray
        if (Perguntar ('Desligar a hibernacao e apagar o hiberfil.sys ({0})?' -f (Format-Tam $tamHiber))) {
            Executar-Passo 'Hibernacao' { & powercfg.exe /hibernate off }
        }
    }

    Write-Resumo $livreAntes
}

# ---------- 5. Restaurar ----------

function Restore-Politicas {
    Clear-Host
    Write-Titulo 'RESTAURAR RECURSOS DE IA'
    foreach ($pol in $PoliticasIA) {
        try {
            Remove-ItemProperty -Path $pol[0] -Name $pol[1] -ErrorAction Stop
            Write-Ok ('{0} removido   ({1})' -f $pol[1], $pol[0])
        } catch {
            Write-Pulo ('{0} ja estava no padrao   ({1})' -f $pol[1], $pol[0])
        }
    }
    Write-Host ''
    Write-Host '  Os bloqueios foram removidos. Apps apagados voltam pela Microsoft Store.' -ForegroundColor Yellow
    Write-Host '  Reinicie o computador para aplicar.' -ForegroundColor Yellow
}

# ---------- Menu ----------

while ($true) {
    Clear-Host
    Write-Titulo 'Desativar IA do Windows e liberar espaco'
    Write-Host ('  Espaco livre em {0} {1}' -f $env:SystemDrive, (Format-Tam (Get-Livre))) -ForegroundColor Yellow
    Write-Host ''
    Write-Host '  [1] Diagnostico (so mostra, nao altera nada)'
    Write-Host '  [2] Desativar recursos de IA (Copilot, Recall, Paint, Bloco de Notas)'
    Write-Host '  [3] Remover apps e dados de IA (libera espaco)'
    Write-Host '  [4] Limpeza geral do disco (libera espaco)'
    Write-Host '  [5] Restaurar recursos de IA (desfaz a opcao 2)'
    Write-Host '  [0] Sair'
    Write-Host ''
    $op = Read-Host '  Escolha uma opcao'
    switch ($op.Trim()) {
        '1' { Show-Diagnostico }
        '2' { Set-Politicas }
        '3' { Remove-IA }
        '4' { Start-Limpeza }
        '5' { Restore-Politicas }
        '0' { exit 0 }
        default { Write-Host '  Opcao invalida.' -ForegroundColor Red }
    }
    Write-Host ''
    Read-Host '  Pressione Enter para voltar ao menu' | Out-Null
}
