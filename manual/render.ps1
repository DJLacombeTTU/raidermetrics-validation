# render.ps1: renders the raidermetrics Quick Start Guide and the
# raidermetrics Reference Manual, web and PDF, with the pinned tools
# (MANUAL_SPEC.md, MD-2, MD-3, MD-16, MD-23 and MD-24). From the repository
# root:
#   powershell -NoProfile -ExecutionPolicy Bypass -File manual\render.ps1 [-To html|typst|all] [-Doc manual|quick|all] [-OutputDir <folder>]
#
# The site (MD-24): the guide is the site's root and the Reference Manual is
# served at /reference/. The order, for -To all -Doc all:
#   1. the manual's web book, into _reference (its profile's output-dir);
#   2. the guide's web book, into _book (or -OutputDir), the site's root. Its
#      links to the manual's sections are numbered from _reference
#      (R/guide.R), so the manual's web book comes first; a render of the
#      guide alone (-Doc quick) uses the _reference already there and stops
#      if there is none. A full render of the guide empties _book first;
#   3. after any web render: _reference copied to _book\reference, replacing
#      any earlier copy, and _book\quick\index.html written, a redirect from
#      the old address /quick/ to the root (Write-Site);
#   4. the manual's PDF, _book\raidermetrics_reference_manual.pdf;
#   5. the guide's PDF, _book\raidermetrics_quick_start_guide.pdf.
#
# The tools, each overridable by an environment variable set in the same
# command (a gate's clone sets them; CLAUDE.md, "Set the environment
# variables in the command that starts the job"):
#   RM_QUARTO      Quarto 1.11.9's quarto.exe; default ..\tools\quarto-1.11.9\bin\quarto.exe
#                  from the repository root. Any other version stops here,
#                  and _quarto.yml's quarto-required stops it again.
#   RM_JAVA_HOME   a Java runtime for veraPDF (8 to 21); default ..\tools\temurin-jre-21.
#                  Quarto validates the PDF against PDF/UA-1 with veraPDF
#                  (quarto install verapdf, in %LOCALAPPDATA%\quarto\verapdf).
#   RM_MANUAL_LIB  the manual's R library (manual/00_setup_manual_lib.R);
#                  default ..\tools\r_manual_lib. It is put first on R's
#                  library path (R_LIBS), and R/setup.R checks every package.
#   RM_REPO        the repository whose package the book loads; default the
#                  folder above this script's project.
# R is R 4.5.3 (QUARTO_R). The render's success is judged from its output,
# never from the exit status alone (hard rule 2's spirit): the output ends
# with "Output created", and for each PDF veraPDF's "PASSED".
param(
  [ValidateSet('all', 'html', 'typst')][string]$To = 'all',
  [ValidateSet('all', 'manual', 'quick')][string]$Doc = 'all',
  [string]$OutputDir = '',
  [string]$Project = $PSScriptRoot
)
$ErrorActionPreference = 'Stop'
$repo = if ($env:RM_REPO) { $env:RM_REPO } else { Split-Path -Parent $PSScriptRoot }
$tools = Join-Path (Split-Path -Parent $repo) 'tools'
$quarto = if ($env:RM_QUARTO) { $env:RM_QUARTO } else { Join-Path $tools 'quarto-1.11.9\bin\quarto.exe' }
$java = if ($env:RM_JAVA_HOME) { $env:RM_JAVA_HOME } else { Join-Path $tools 'temurin-jre-21' }
$lib = if ($env:RM_MANUAL_LIB) { $env:RM_MANUAL_LIB } else { Join-Path $tools 'r_manual_lib' }

foreach ($p in @($quarto, (Join-Path $java 'bin\java.exe'), $lib, (Join-Path $repo 'DESCRIPTION'))) {
  if (-not (Test-Path $p)) { throw "Not found: $p" }
}
$v = (& $quarto --version).Trim()
if ($v -ne '1.11.9') { throw "Quarto is $v at $quarto, not the pinned 1.11.9." }
$vp = Join-Path $env:LOCALAPPDATA 'quarto\verapdf\version'
if ($To -ne 'html') {
  if (-not (Test-Path $vp)) { throw 'veraPDF is not installed: quarto install verapdf' }
  Write-Output ("veraPDF " + (Get-Content $vp -TotalCount 1))
}
# -OutputDir moves the site (the guide's web book, the manual's copy under
# reference/, the redirect and the PDFs); the manual's web book itself always
# renders into _reference, its profile's output-dir

$env:RM_REPO = (Resolve-Path $repo).Path
$env:RM_MANUAL_LIB = (Resolve-Path $lib).Path
$env:R_LIBS = $env:RM_MANUAL_LIB
$env:QUARTO_R = 'C:\Program Files\R\R-4.5.3\bin'
$env:PATH = (Join-Path $java 'bin') + ';' + $env:PATH
# Typst uses only the manual's font files (fonts/, through _brand.yml) and
# Quarto's own, never the machine's: a machine with other Noto Sans faces
# installed would otherwise give a different PDF (D1)
$env:TYPST_IGNORE_SYSTEM_FONTS = 'true'
Write-Output "Quarto $v; R library $($env:RM_MANUAL_LIB); repository $($env:RM_REPO)"

function Invoke-Quarto([string[]]$QuartoArgs) {
  # Quarto writes its progress to stderr; under 'Stop', PowerShell 5.1 would
  # turn the first such line into a terminating error (CLAUDE.md)
  $ErrorActionPreference = 'Continue'
  # Quarto's lines go to the host, so that the function returns only the
  # exit status
  & $quarto @QuartoArgs 2>&1 | ForEach-Object {
    if ($_ -is [System.Management.Automation.ErrorRecord]) {
      $m = $_.Exception.Message
      if ($m -eq 'System.Management.Automation.RemoteException') { '' } else { $m }
    } else { "$_" }
  } | Write-Host
  $LASTEXITCODE
}

# A PDF's single document (_quarto-pdf.yml for the manual, _quarto-quickpdf.yml
# for the guide): every chapter of the book's list in its profile file
# (_quarto-manual.yml or _quarto-quick.yml), in order, with the appendices
# lettered. The title, subtitle and author come from the profile file, or
# from _quarto.yml's book: (the author). Each part: line becomes the part's
# title on a page of its own (rm-part in rm-header.typ), as the web book's
# sidebar groups the chapters, and the appendices get the title
# "Appendices", as on the web. rm-appendix tells the figure, table and
# equation numbers to use the appendix's letter.
function Write-PdfDocument([string]$Book, [string]$Target) {
  # $doc holds the lines; not $out, which PowerShell would read as $Out
  $q = Get-Content $Book
  $meta = @{}
  foreach ($k in 'title', 'subtitle', 'author') {
    $line = ($q + (Get-Content '_quarto.yml')) | Where-Object { $_ -match "^  ${k}: `"(.*)`"$" } | Select-Object -First 1
    $meta[$k] = if ($line -match "^  ${k}: `"(.*)`"$") { $Matches[1] } else { '' }
  }
  $doc = @('---', "title: `"$($meta.title)`"")
  if ($meta.subtitle) { $doc += "subtitle: `"$($meta.subtitle)`"" }
  $doc += @("author: `"$($meta.author)`"", 'format: typst', '---', '',
           "<!-- ${Target}: written by render.ps1 from the chapter list in ${Book}; do not edit. -->", '')
  foreach ($line in $q) {
    if ($line -match '^\s+- part: "(.*)"\s*$') {
      $title = $Matches[1].Replace('\', '\\').Replace('"', '\"')
      $doc += @('```{=typst}', "#rm-part(`"$title`")", '```', '')
    }
    if ($line -match '^  appendices:\s*$') {
      $doc += @('```{=typst}', '#rm-part("Appendices")', '#counter(heading).update(0)', '#rm-appendix.update(true)',
                '#set heading(numbering: "A.1")', '```', '')
    }
    if ($line -match '^\s+- ((index[^\s/]*|chapters/[^\s]+|quick/[^\s]+)\.qmd)\s*$') {
      $doc += @("{{< include $($Matches[1]) >}}", '')
    }
  }
  [IO.File]::WriteAllText((Join-Path (Get-Location) $Target), ($doc -join "`n"))
}

$code = 0
$dest = if ($OutputDir) { $OutputDir } else { '_book' }
Push-Location $Project
# The site's two documents in $Dest (step 3): the Reference Manual's web book
# copied from _reference to reference\, and the redirect from the old address
# /quick/ to the root. Run after every web render, when $Dest holds the guide
function Write-Site([string]$Dest) {
  if (-not (Test-Path (Join-Path $Dest 'index.html'))) { Write-Output "No guide in $Dest yet: the site is assembled after the guide's render."; return }
  if (-not (Test-Path '_reference\index.reference.html')) { throw "The Reference Manual's web book is not in _reference: render it first (-Doc manual)." }
  $ref = Join-Path $Dest 'reference'
  if (Test-Path $ref) { Remove-Item -LiteralPath $ref -Recurse -Force }
  Copy-Item -LiteralPath '_reference' -Destination $ref -Recurse
  $q = Join-Path $Dest 'quick'
  New-Item -ItemType Directory -Force $q | Out-Null
  $html = @('<!DOCTYPE html>', '<html lang="en-US">', '<head>', '<meta charset="utf-8">',
            '<title>raidermetrics Quick Start Guide</title>', '<link rel="canonical" href="../">',
            '<meta http-equiv="refresh" content="0; url=../">', '</head>', '<body>',
            '<main><p>The raidermetrics Quick Start Guide is now at the front page of this site: <a href="../">raidermetrics Quick Start Guide</a>.</p></main>',
            '</body>', '</html>', '')
  [IO.File]::WriteAllText((Join-Path (Resolve-Path $q).Path 'index.html'), ($html -join "`n"))
  Write-Output "Reference Manual copied to $ref; redirect written to $(Join-Path $q 'index.html')"
}
try {
  if ($To -in 'all', 'html') {
    if ($Doc -in 'all', 'manual') {
      $code = Invoke-Quarto @('render', '--to', 'html')
      Write-Output "quarto exit status (Reference Manual web book) $code"
    }
    if ($code -eq 0 -and $Doc -in 'all', 'quick') {
      if (-not (Test-Path '_reference\chapters\24-messages.html')) { throw "The guide links to the Reference Manual's web book, and _reference holds none: render the manual's web book first." }
      $quartoArgs = @('render', '--profile', 'quick', '--to', 'html')
      if ($OutputDir) { $quartoArgs += @('--output-dir', $OutputDir) }
      $code = Invoke-Quarto $quartoArgs
      Write-Output "quarto exit status (guide web book) $code"
    }
    if ($code -eq 0) { Write-Site $dest }
  }
  if ($code -eq 0 -and $To -in 'all', 'typst' -and $Doc -in 'all', 'manual') {
    Write-PdfDocument '_quarto-manual.yml' '_pdf.qmd'
    $code = Invoke-Quarto @('render', '_pdf.qmd', '--profile', 'pdf', '--to', 'typst')
    Write-Output "quarto exit status (Reference Manual PDF) $code"
    if ($code -eq 0) {
      New-Item -ItemType Directory -Force $dest | Out-Null
      Copy-Item '_pdf\_pdf.pdf' (Join-Path $dest 'raidermetrics_reference_manual.pdf') -Force
      Write-Output "PDF copied to $(Join-Path $dest 'raidermetrics_reference_manual.pdf')"
    }
  }
  if ($code -eq 0 -and $To -in 'all', 'typst' -and $Doc -in 'all', 'quick') {
    if (-not (Test-Path '_reference\chapters\24-messages.html')) { throw "The guide links to the Reference Manual's web book, and _reference holds none: render the manual's web book first." }
    Write-PdfDocument '_quarto-quick.yml' '_quick-pdf.qmd'
    $code = Invoke-Quarto @('render', '_quick-pdf.qmd', '--profile', 'quickpdf', '--to', 'typst')
    Write-Output "quarto exit status (guide PDF) $code"
    if ($code -eq 0) {
      New-Item -ItemType Directory -Force $dest | Out-Null
      Copy-Item '_quickpdf\_quick-pdf.pdf' (Join-Path $dest 'raidermetrics_quick_start_guide.pdf') -Force
      Write-Output "PDF copied to $(Join-Path $dest 'raidermetrics_quick_start_guide.pdf')"
    }
  }
} finally {
  Pop-Location
}
exit $code
