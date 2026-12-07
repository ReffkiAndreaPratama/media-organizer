param(
    [Parameter(Mandatory = $true)]
    [string]$Path,
    [switch]$Apply,
    [switch]$Duplicates,
    [switch]$Json,
    [string]$TmdbKey = '',
    [string]$TmdbBase = 'https://api.themoviedb.org/3'
)

# Media Organizer - rapikan nama film/serial menjadi folder yang rapi.
#   .\organize.ps1 -Path "D:\Media"              # pratinjau (tidak mengubah apa pun)
#   .\organize.ps1 -Path "D:\Media" -Apply       # pindahkan file
#   .\organize.ps1 -Path "D:\Media" -Duplicates  # deteksi duplikat (hash)
#   .\organize.ps1 -Path "D:\Media" -Apply -Json # keluaran JSON (untuk integrasi)

$ErrorActionPreference = 'Stop'
if (-not (Test-Path -LiteralPath $Path -PathType Container)) { throw "Folder tidak ditemukan: $Path" }
$Root = [System.IO.Path]::GetFullPath($Path)

$videoExts = @('.mp4', '.mkv', '.avi', '.mov', '.webm', '.wmv', '.m4v', '.ts', '.flv', '.mpg', '.mpeg')

# Token sampah yang sering muncul di nama rilis
$junkPattern = '\b(1080p|720p|480p|2160p|4k|bluray|blu-ray|brrip|bdrip|webrip|web-dl|web|hdtv|hdrip|dvdrip|x264|x265|h264|h265|hevc|avc|aac|ac3|dts|dd5\.1|5\.1|10bit|hdr|remux|proper|repack|extended|directors?\.?cut)\b'

function Get-CleanTitle {
    param([string]$Name)
    $base = [System.IO.Path]::GetFileNameWithoutExtension($Name)
    $text = $base -replace '[._]', ' '
    $text = $text -replace '-\s*[A-Za-z0-9]+$', ''        # akhiran grup rilis ("-GROUP")
    $text = $text -replace '(?i)' + $junkPattern, ' '
    $text = $text -replace '\s+', ' '
    $text = $text.Trim(' ', '-', '[', ']', '(', ')')
    return $text
}

function Get-TitleCase {
    param([string]$Text)
    $small = @('dan', 'di', 'ke', 'dari', 'yang', 'of', 'the', 'and', 'a', 'an', 'in', 'on', 'for', 'to')
    $words = $Text.Split(' ') | Where-Object { $_ }
    $out = @()
    $i = 0
    foreach ($w in $words) {
        if ($i -gt 0 -and $small -contains $w.ToLowerInvariant()) {
            $out += $w.ToLowerInvariant()
        } else {
            $out += ([cultureinfo]::InvariantCulture).TextInfo.ToTitleCase($w.ToLowerInvariant())
        }
        $i++
    }
    return ($out -join ' ')
}

function Get-TmdbInfo {
    param([string]$Title, [string]$Year)
    if (-not $TmdbKey -or -not $Title) { return $null }
    try {
        $query = [uri]::EscapeDataString($Title)
        $url = "$($TmdbBase.TrimEnd('/'))/search/movie?api_key=$TmdbKey&query=$query&language=id"
        if ($Year) { $url += "&year=$Year" }
        $resp = Invoke-RestMethod -Uri $url -TimeoutSec 10
        $hit = @($resp.results) | Select-Object -First 1
        if (-not $hit) { return $null }
        $foundYear = $Year
        if ($hit.release_date) { $foundYear = ([string]$hit.release_date).Substring(0, 4) }
        return @{ title = [string]$hit.title; year = $foundYear }
    } catch {
        # stderr: jangan mengotori keluaran JSON
        [Console]::Error.WriteLine("  (TMDb gagal untuk '$Title': $($_.Exception.Message))")
        return $null
    }
}

function Get-MediaInfo {
    param([System.IO.FileInfo]$File)
    $clean = Get-CleanTitle -Name $File.Name

    $seriesMatch = [regex]::Match($clean, '(?i)\bS(\d{1,2})\s*E(\d{1,2})\b')
    if (-not $seriesMatch.Success) {
        $seriesMatch = [regex]::Match($clean, '(?i)\b(\d{1,2})x(\d{1,2})\b')
    }

    if ($seriesMatch.Success) {
        $season = [int]$seriesMatch.Groups[1].Value
        $episode = [int]$seriesMatch.Groups[2].Value
        $showPart = $clean.Substring(0, $seriesMatch.Index)
        $show = (Get-TitleCase -Text $showPart.Trim(' ', '-')).Trim()
        if (-not $show) { $show = 'Serial Tanpa Nama' }
        $ext = $File.Extension
        $target = Join-Path $Root (Join-Path 'Serial' (Join-Path $show (Join-Path ('Season {0:00}' -f $season) ('{0} S{1:00}E{2:00}{3}' -f $show, $season, $episode, $ext))))
        return @{ kind = 'serial'; title = $show; season = $season; episode = $episode; target = $target }
    }

    $yearMatch = [regex]::Match($clean, '\b(19\d{2}|20\d{2})\b')
    $year = ''
    $titlePart = $clean
    if ($yearMatch.Success) {
        $year = $yearMatch.Value
        $titlePart = $clean.Substring(0, $yearMatch.Index)
    }
    $title = (Get-TitleCase -Text $titlePart.Trim(' ', '-')).Trim()
    if (-not $title) { $title = (Get-TitleCase -Text $clean) }

    # metadata dari TMDb (opsional, butuh -TmdbKey)
    $meta = Get-TmdbInfo -Title (Get-CleanTitle -Name $File.Name) -Year $year
    if ($meta -and $meta.title) {
        $title = $meta.title
        $year = $meta.year
    }

    $folderName = $title
    if ($year) { $folderName = "$title ($year)" }
    $target = Join-Path $Root (Join-Path 'Film' (Join-Path $folderName ($folderName + $File.Extension)))
    return @{ kind = 'film'; title = $title; year = $year; target = $target }
}

# ---------------------------------------------------------------- kumpulkan
$files = @(Get-ChildItem -LiteralPath $Root -File -Recurse -ErrorAction SilentlyContinue |
    Where-Object { $videoExts -contains $_.Extension.ToLowerInvariant() })

# jangan sentuh file yang sudah berada di folder tujuan rapi
# (kecuali mode -Duplicates: duplikat justru dicari di semua folder)
if ($Duplicates) {
    $files = @($files | Where-Object { $_.FullName -notmatch '\\_duplikat\\' })
} else {
    $files = @($files | Where-Object { $_.FullName -notmatch '\\Film\\' -and $_.FullName -notmatch '\\Serial\\' -and $_.FullName -notmatch '\\_duplikat\\' })
}

if (-not $files.Count) {
    Write-Host 'Tidak ada file video yang perlu dirapikan.'
    return
}

$plan = @()
foreach ($file in $files) {
    $info = Get-MediaInfo -File $file
    $plan += [pscustomobject]@{
        File   = $file.Name
        Jenis  = $info.kind
        Tujuan = $info.target.Substring($Root.Length + 1)
        Sumber = $file.FullName
        Target = $info.target
        Size   = $file.Length
    }
}

# ---------------------------------------------------------------- duplikat
if ($Duplicates) {
    $bySize = $plan | Group-Object Size | Where-Object { $_.Count -gt 1 }
    $dupGroups = @()
    foreach ($group in $bySize) {
        $byHash = @{}
        foreach ($item in $group.Group) {
            $hash = (Get-FileHash -LiteralPath $item.Sumber -Algorithm MD5).Hash
            if (-not $byHash.ContainsKey($hash)) { $byHash[$hash] = @() }
            $byHash[$hash] += $item
        }
        foreach ($hash in $byHash.Keys) {
            if ($byHash[$hash].Count -gt 1) {
                $dupGroups += [pscustomobject]@{
                    Hash  = $hash.Substring(0, 10)
                    Size  = $ByHash[$hash][0].Size
                    Files = @($byHash[$hash] | ForEach-Object { $_.Sumber })
                }
            }
        }
    }
    if (-not $dupGroups.Count) {
        Write-Host 'Tidak ada file duplikat.'
    } else {
        Write-Host "Ditemukan $($dupGroups.Count) grup duplikat:" -ForegroundColor Yellow
        foreach ($g in $dupGroups) {
            Write-Host "  [$($g.Hash)] $([math]::Round($g.Size/1MB,1)) MB" -ForegroundColor Yellow
            $g.Files | ForEach-Object { Write-Host "    $_" }
        }
        if ($Apply) {
            $dupDir = Join-Path $Root '_duplikat'
            if (-not (Test-Path $dupDir)) { New-Item -ItemType Directory -Path $dupDir -Force | Out-Null }
            foreach ($g in $dupGroups) {
                foreach ($file in ($g.Files | Select-Object -Skip 1)) {
                    $dest = Join-Path $dupDir ([System.IO.Path]::GetFileName($file))
                    $n = 1
                    while (Test-Path $dest) {
                        $dest = Join-Path $dupDir ([System.IO.Path]::GetFileNameWithoutExtension($file) + " ($n)" + [System.IO.Path]::GetExtension($file))
                        $n++
                    }
                    Move-Item -LiteralPath $file -Destination $dest
                    Write-Host "  dipindah ke _duplikat: $(Split-Path -Leaf $file)" -ForegroundColor DarkGray
                }
            }
        }
    }
    return
}

# ---------------------------------------------------------------- tampilkan / terapkan
if ($Json) {
    ConvertTo-Json -InputObject @($plan | Select-Object File, Jenis, Tujuan) -Depth 5
    return
}

$plan | Format-Table File, Jenis, Tujuan -AutoSize | Out-String | Write-Host

if (-not $Apply) {
    Write-Host "$($plan.Count) file akan dirapikan. Jalankan dengan -Apply untuk memindahkan." -ForegroundColor DarkGray
    return
}

$moved = 0
$errors = @()
foreach ($item in $plan) {
    try {
        $targetDir = Split-Path -Parent $item.Target
        if (-not (Test-Path -LiteralPath $targetDir)) { New-Item -ItemType Directory -Path $targetDir -Force | Out-Null }
        $target = $item.Target
        if (Test-Path -LiteralPath $target) {
            $baseName = [System.IO.Path]::GetFileNameWithoutExtension($target)
            $ext = [System.IO.Path]::GetExtension($target)
            $n = 1
            while (Test-Path -LiteralPath $target) {
                $target = Join-Path $targetDir ("$baseName ($n)$ext")
                $n++
            }
        }
        Move-Item -LiteralPath $item.Sumber -Destination $target
        $moved++
    } catch {
        $errors += "$($item.File): $($_.Exception.Message)"
    }
}
Write-Host "$moved file dirapikan." -ForegroundColor Green
if ($errors.Count) {
    Write-Host 'Gagal:' -ForegroundColor Red
    $errors | ForEach-Object { Write-Host "  $_" -ForegroundColor Red }
}
