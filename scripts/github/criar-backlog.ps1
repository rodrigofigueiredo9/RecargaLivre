<#
.SYNOPSIS
  Cria no GitHub o backlog do RecargaLivre: labels, milestones, uma issue por história
  e o Project (quadro Kanban) com os campos Prioridade e Fase.

.DESCRIPTION
  Fonte dos dados: docs/requirements/historias-de-usuario.md (texto e regras de cada história)
  e a tabela $Backlog abaixo, que espelha docs/requirements/backlog.md.
  Pode ser rodado de novo: o que já existe não é duplicado.

  Pré-requisitos (uma vez):
    winget install GitHub.cli
    gh auth login
    gh auth refresh -s project

.EXAMPLE
  cd C:\RecargaLivre
  .\scripts\github\criar-backlog.ps1
#>
[CmdletBinding()]
param(
    [string]$Repo = 'rodrigofigueiredo9/RecargaLivre',
    [string]$ProjectTitle = 'RecargaLivre'
)

$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [Text.Encoding]::UTF8
$OutputEncoding = [Text.Encoding]::UTF8
$Owner = $Repo.Split('/')[0]

function Invoke-Gh {
    $out = & gh @args
    if ($LASTEXITCODE -ne 0) { throw "gh $($args -join ' ') falhou (código $LASTEXITCODE)" }
    # Junta as linhas: o ConvertFrom-Json do Windows PowerShell 5.1 precisa do JSON inteiro de uma vez.
    return ($out -join "`n")
}

# Prioridade, épico, fases e dependências de cada história (espelha docs/requirements/backlog.md).
$Backlog = @(
    @{ Id = 'US-01'; P = 'Must';   Epic = 'E1-catalogo';       Fases = @(3);    Dep = '-' }
    @{ Id = 'US-02'; P = 'Should'; Epic = 'E1-catalogo';       Fases = @(3);    Dep = 'US-01' }
    @{ Id = 'US-03'; P = 'Must';   Epic = 'E1-catalogo';       Fases = @(3);    Dep = 'US-22' }
    @{ Id = 'US-04'; P = 'Should'; Epic = 'E1-catalogo';       Fases = @(3, 6); Dep = 'US-03, US-05' }
    @{ Id = 'US-23'; P = 'Could';  Epic = 'E1-catalogo';       Fases = @(3);    Dep = 'US-22' }
    @{ Id = 'US-05'; P = 'Must';   Epic = 'E2-reservas';       Fases = @(4, 6); Dep = 'US-03, US-15' }
    @{ Id = 'US-06'; P = 'Must';   Epic = 'E2-reservas';       Fases = @(5);    Dep = 'US-03' }
    @{ Id = 'US-07'; P = 'Must';   Epic = 'E2-reservas';       Fases = @(4, 6); Dep = 'US-05' }
    @{ Id = 'US-08'; P = 'Should'; Epic = 'E2-reservas';       Fases = @(4);    Dep = 'US-05' }
    @{ Id = 'US-09'; P = 'Must';   Epic = 'E2-reservas';       Fases = @(6);    Dep = 'US-05, US-15' }
    @{ Id = 'US-10'; P = 'Could';  Epic = 'E2-reservas';       Fases = @(4);    Dep = 'US-05' }
    @{ Id = 'US-11'; P = 'Must';   Epic = 'E3-recarga';        Fases = @(6, 7); Dep = 'US-05' }
    @{ Id = 'US-12'; P = 'Should'; Epic = 'E3-recarga';        Fases = @(7);    Dep = 'US-11' }
    @{ Id = 'US-13'; P = 'Must';   Epic = 'E3-recarga';        Fases = @(6, 7); Dep = 'US-11' }
    @{ Id = 'US-14'; P = 'Must';   Epic = 'E3-recarga';        Fases = @(6, 7); Dep = 'US-11' }
    @{ Id = 'US-15'; P = 'Must';   Epic = 'E4-pagamento';      Fases = @(5, 6); Dep = 'US-06' }
    @{ Id = 'US-16'; P = 'Must';   Epic = 'E4-pagamento';      Fases = @(5, 6); Dep = 'US-13' }
    @{ Id = 'US-17'; P = 'Should'; Epic = 'E4-pagamento';      Fases = @(5);    Dep = 'US-15' }
    @{ Id = 'US-18'; P = 'Must';   Epic = 'E4-pagamento';      Fases = @(4, 5); Dep = 'US-05' }
    @{ Id = 'US-19'; P = 'Should'; Epic = 'E5-administracao';  Fases = @(5);    Dep = 'US-22' }
    @{ Id = 'US-20'; P = 'Should'; Epic = 'E5-administracao';  Fases = @(5, 6); Dep = 'US-16' }
    @{ Id = 'US-21'; P = 'Should'; Epic = 'E5-administracao';  Fases = @(5);    Dep = 'US-15' }
    @{ Id = 'US-22'; P = 'Must';   Epic = 'E6-acesso';         Fases = @(2);    Dep = '-' }
)

# 1. Lê as histórias do Markdown: título, frase "Como..." e regras.
$root = Resolve-Path (Join-Path $PSScriptRoot '..\..')
$md = Get-Content -Raw -Encoding UTF8 (Join-Path $root 'docs\requirements\historias-de-usuario.md')
$stories = @{}
foreach ($m in [regex]::Matches($md, '(?m)^### (US-\d+): (.+?)\r?\n(.+?)\r?\nRegras: (.+?)\r?$')) {
    $stories[$m.Groups[1].Value] = @{
        Title = $m.Groups[2].Value.Trim()
        Story = $m.Groups[3].Value.Trim()
        Rules = $m.Groups[4].Value.Trim().TrimEnd('.')
        Heading = "$($m.Groups[1].Value): $($m.Groups[2].Value.Trim())"
    }
}
if ($stories.Count -ne $Backlog.Count) {
    throw "Encontrei $($stories.Count) histórias no Markdown e $($Backlog.Count) no backlog. Confira os dois arquivos."
}

# 2. Labels (--force atualiza cor e descrição se já existirem).
Write-Host 'Labels...'
$labels = @(
    @('historia', '1d76db', 'História de usuário'),
    @('tecnica', '5319e7', 'Tarefa técnica'),
    @('must', 'b60205', 'MoSCoW: sem ela o fluxo principal não funciona'),
    @('should', 'fbca04', 'MoSCoW: importante, pode esperar'),
    @('could', 'c2e0c6', 'MoSCoW: desejável'),
    @('E1-catalogo', 'bfdadc', 'Épico: catálogo de eletropostos'),
    @('E2-reservas', 'bfdadc', 'Épico: reservas'),
    @('E3-recarga', 'bfdadc', 'Épico: recarga'),
    @('E4-pagamento', 'bfdadc', 'Épico: pagamento'),
    @('E5-administracao', 'bfdadc', 'Épico: administração'),
    @('E6-acesso', 'bfdadc', 'Épico: acesso')
)
foreach ($l in $labels) {
    Invoke-Gh label create $l[0] --repo $Repo --color $l[1] --description $l[2] --force | Out-Null
}

# 3. Milestones "Fase 2" a "Fase 8".
Write-Host 'Milestones...'
$phaseNames = @{ 2 = 'Base técnica'; 3 = 'Stations API'; 4 = 'Reservations API'; 5 = 'Billing API'; 6 = 'Saga'; 7 = 'Charger Simulator'; 8 = 'Front-end' }
$existing = (Invoke-Gh api "repos/$Repo/milestones?state=all&per_page=100" | ConvertFrom-Json) | ForEach-Object { $_.title }
foreach ($n in 2..8) {
    $t = "Fase $n"
    if ($existing -notcontains $t) {
        Invoke-Gh api "repos/$Repo/milestones" -f "title=$t" -f "description=$($phaseNames[$n])" | Out-Null
    }
}

# 4. Project (quadro) com os campos Prioridade e Fase.
Write-Host 'Project...'
$projects = (Invoke-Gh project list --owner $Owner --format json | ConvertFrom-Json).projects
$project = $projects | Where-Object { $_.title -eq $ProjectTitle } | Select-Object -First 1
if (-not $project) {
    $project = Invoke-Gh project create --owner $Owner --title $ProjectTitle --format json | ConvertFrom-Json
    Invoke-Gh project link $project.number --owner $Owner --repo $Repo | Out-Null
}
$fields = (Invoke-Gh project field-list $project.number --owner $Owner --format json | ConvertFrom-Json).fields
if (-not ($fields | Where-Object { $_.name -eq 'Prioridade' })) {
    Invoke-Gh project field-create $project.number --owner $Owner --name 'Prioridade' --data-type SINGLE_SELECT --single-select-options 'Must,Should,Could' | Out-Null
}
if (-not ($fields | Where-Object { $_.name -eq 'Fase' })) {
    Invoke-Gh project field-create $project.number --owner $Owner --name 'Fase' --data-type SINGLE_SELECT --single-select-options ((2..8 | ForEach-Object { "Fase $_" }) -join ',') | Out-Null
}
$fields = (Invoke-Gh project field-list $project.number --owner $Owner --format json | ConvertFrom-Json).fields
$fPri = $fields | Where-Object { $_.name -eq 'Prioridade' }
$fFase = $fields | Where-Object { $_.name -eq 'Fase' }

# 5. Issues: uma por história, adicionadas ao Project com Prioridade e Fase.
Write-Host 'Issues...'
$issues = Invoke-Gh issue list --repo $Repo --state all --limit 500 --json number,title,url | ConvertFrom-Json
$utf8 = New-Object Text.UTF8Encoding $false
$docUrl = "https://github.com/$Repo/blob/main/docs/requirements/historias-de-usuario.md"

foreach ($b in $Backlog) {
    $s = $stories[$b.Id]
    $title = $s.Heading
    $milestone = "Fase $($b.Fases[-1])"
    $issue = $issues | Where-Object { $_.title -like "$($b.Id):*" } | Select-Object -First 1

    if (-not $issue) {
        $anchor = ($s.Heading.ToLowerInvariant() -replace '[^\p{L}\p{N}\s-]', '') -replace '\s', '-'
        $body = @"
## História
$($s.Story)

## Regras de negócio
$($s.Rules) ([regras](https://github.com/$Repo/blob/main/docs/requirements/regras-de-negocio.md))

## Critérios de aceite
Cenários em Gherkin: [$($b.Id)]($docUrl#$anchor)

## Planejamento
- Prioridade: **$($b.P)**
- Fases: $($b.Fases -join ', ') (fica pronta na $milestone)
- Depende de: $($b.Dep)

## Definition of Done
- [ ] Cada cenário Gherkin tem teste automatizado, citando a regra no nome
- [ ] CI verde
- [ ] Documentação atualizada (ADR, catálogo de mensagens, BUILDLOG)
"@
        $tmp = [IO.Path]::GetTempFileName()
        [IO.File]::WriteAllText($tmp, $body, $utf8)
        $url = Invoke-Gh issue create --repo $Repo --title $title --body-file $tmp `
            --label "historia,$($b.P.ToLowerInvariant()),$($b.Epic)" --milestone $milestone
        Remove-Item $tmp
        $url = ($url -split "`n" | Select-Object -Last 1).Trim()
        Write-Host "  criada  $title"
    }
    else {
        $url = $issue.url
        Write-Host "  existe  $title"
    }

    $item = Invoke-Gh project item-add $project.number --owner $Owner --url $url --format json | ConvertFrom-Json
    $optP = $fPri.options | Where-Object { $_.name -eq $b.P }
    $optF = $fFase.options | Where-Object { $_.name -eq $milestone }
    Invoke-Gh project item-edit --id $item.id --project-id $project.id --field-id $fPri.id --single-select-option-id $optP.id | Out-Null
    Invoke-Gh project item-edit --id $item.id --project-id $project.id --field-id $fFase.id --single-select-option-id $optF.id | Out-Null
}

Write-Host ''
Write-Host "Pronto. Project: https://github.com/users/$Owner/projects/$($project.number)"
Write-Host 'Passos manuais no Project: renomear as opções de Status para Backlog, Ready, In progress, In review e Done;'
Write-Host 'ligar os workflows (item adicionado -> Backlog, PR com merge -> Done); definir os limites de WIP nas colunas.'
