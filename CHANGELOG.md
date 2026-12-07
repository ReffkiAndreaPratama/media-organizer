# Changelog

All notable changes to Media Organizer are documented here.
The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/)
and this project uses [Semantic Versioning](https://semver.org/).

## 1.1.0 - 2026-12-06

### Added

- Optional TMDb metadata: `-TmdbKey` (and `-TmdbBase`) looks up the official
  title and year, e.g. `inception.mkv` becomes `Film\Inception (2010)\...`.
  Falls back to the file name when TMDb is unreachable.
- `-Json` now always outputs an array (even for a single file).

## 1.0.0 - 2026-12-06

First public release.

### Added

- Preview mode (default), `-Apply` to move files.
- Movie detection with title case, year extraction and release-junk stripping.
- Series detection for `S01E02` and `1x02` patterns into `Season NN` folders.
- Duplicate detection by size + MD5 with `-Duplicates`, extras moved to `_duplikat/`.
- `-Json` output for scripting.
- Self test (`Test-Organizer.ps1`) and GitHub Actions CI.
