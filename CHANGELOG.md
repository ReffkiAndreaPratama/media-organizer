# Changelog

All notable changes to Media Organizer are documented here.
The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/)
and this project uses [Semantic Versioning](https://semver.org/).

## 1.0.0 - 2026-12-06

First public release.

### Added

- Preview mode (default), `-Apply` to move files.
- Movie detection with title case, year extraction and release-junk stripping.
- Series detection for `S01E02` and `1x02` patterns into `Season NN` folders.
- Duplicate detection by size + MD5 with `-Duplicates`, extras moved to `_duplikat/`.
- `-Json` output for scripting.
- Self test (`Test-Organizer.ps1`) and GitHub Actions CI.
