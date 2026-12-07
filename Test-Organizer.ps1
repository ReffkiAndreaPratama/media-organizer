$ErrorActionPreference = 'Stop'
$Root = Split-Path -Parent $PSCommandPath
$Organizer = Join-Path $Root 'organize.ps1'
$tmp = Join-Path ([System.IO.Path]::GetTempPath()) ('media_organizer_test_' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $tmp -Force | Out-Null

$script:Pass = 0
$script:Fail = 0
function Test-Item {
    param([string]$Name, [scriptblock]$Block)
    try {
        & $Block
        Write-Host "  PASS  $Name" -ForegroundColor Green
        $script:Pass++
    } catch {
        Write-Host "  FAIL  $Name" -ForegroundColor Red
        Write-Host "        $($_.Exception.Message)" -ForegroundColor Red
        $script:Fail++
    }
}

function Assert-File {
    param([string]$Path, [string]$Message)
    if (-not (Test-Path -LiteralPath $Path)) { throw "$Message ($Path)" }
}

try {
    Write-Host ''
    Write-Host '  Media Organizer - Self Test' -ForegroundColor Cyan
    Write-Host '  ---------------------------' -ForegroundColor Cyan
    Write-Host ''

    New-Item -ItemType File -Path (Join-Path $tmp 'Inception.2010.1080p.BluRay.x264-GROUP.mkv') -Force | Out-Null
    New-Item -ItemType File -Path (Join-Path $tmp 'Breaking.Bad.S01E02.720p.HDTV.mkv') -Force | Out-Null
    Set-Content -LiteralPath (Join-Path $tmp 'Inception.2010.1080p.BluRay.x264-GROUP.mkv') -Value 'movie sample content' -Encoding UTF8
    Set-Content -LiteralPath (Join-Path $tmp 'Breaking.Bad.S01E02.720p.HDTV.mkv') -Value 'episode sample content, a bit longer' -Encoding UTF8

    Test-Item 'preview JSON classifies a movie and a series episode' {
        $plan = (& $Organizer -Path $tmp -Json | ConvertFrom-Json)
        $plan = @($plan)
        if ($plan.Count -ne 2) { throw "expected 2 plan items, got $($plan.Count)" }
        $film = $plan | Where-Object { $_.Jenis -eq 'film' }
        $serial = $plan | Where-Object { $_.Jenis -eq 'serial' }
        if (-not $film) { throw 'movie not detected' }
        if ($film.Tujuan -ne 'Film\Inception (2010)\Inception (2010).mkv') { throw "wrong movie target: $($film.Tujuan)" }
        if (-not $serial) { throw 'series not detected' }
        if ($serial.Tujuan -ne 'Serial\Breaking Bad\Season 01\Breaking Bad S01E02.mkv') { throw "wrong series target: $($serial.Tujuan)" }
    }

    Test-Item 'preview does not touch the filesystem' {
        if (Test-Path -LiteralPath (Join-Path $tmp 'Film')) { throw 'preview created the Film folder' }
        if (Test-Path -LiteralPath (Join-Path $tmp 'Serial')) { throw 'preview created the Serial folder' }
    }

    Test-Item '-Apply moves files into Film and Serial folders' {
        & $Organizer -Path $tmp -Apply | Out-Null
        Assert-File (Join-Path $tmp 'Film\Inception (2010)\Inception (2010).mkv') 'movie was not moved'
        Assert-File (Join-Path $tmp 'Serial\Breaking Bad\Season 01\Breaking Bad S01E02.mkv') 'episode was not moved'
    }

    Test-Item '-Duplicates -Apply moves the extra copy to _duplikat' {
        $dupA = Join-Path $tmp 'dup-a.mkv'
        Set-Content -LiteralPath $dupA -Value 'same content' -Encoding UTF8
        New-Item -ItemType Directory -Path (Join-Path $tmp 'sub') -Force | Out-Null
        Copy-Item $dupA (Join-Path $tmp 'sub\dup-b.mkv')
        & $Organizer -Path $tmp -Duplicates -Apply | Out-Null
        $dupes = @(Get-ChildItem (Join-Path $tmp '_duplikat') -File)
        if ($dupes.Count -ne 1) { throw "expected 1 duplicate moved, got $($dupes.Count)" }
    }
} finally {
    Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue
    Write-Host ''
    Write-Host "  Result: $script:Pass passed, $script:Fail failed" -ForegroundColor $(if ($script:Fail -eq 0) { 'Green' } else { 'Red' })
    Write-Host ''
}

if ($script:Fail -gt 0) { exit 1 }
