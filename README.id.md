# Media Organizer

Rapikan folder film/serial yang berantakan: ubah nama file gaya rilis menjadi
folder rapi `Film/Judul (tahun)/` dan `Serial/Judul/Season NN/`. Lihat pratinjau
dulu, terapkan saat siap, dan deteksi duplikat lewat hash.

![Platform: Windows](https://img.shields.io/badge/platform-Windows%2010%2F11-0078D6)
![PowerShell 5.1+](https://img.shields.io/badge/PowerShell-5.1%2B-5391FE)
![Dependencies: none](https://img.shields.io/badge/dependencies-none-success)
![License: MIT](https://img.shields.io/badge/license-MIT-green)

English: [README.md](README.md)

## Pemakaian

```powershell
# pratinjau saja - tidak ada yang diubah
.\organize.ps1 -Path "D:\Media"

# pindahkan file ke folder Film/ dan Serial/
.\organize.ps1 -Path "D:\Media" -Apply

# cari duplikat (ukuran + MD5 sama), sisanya dipindah ke _duplikat/
.\organize.ps1 -Path "D:\Media" -Duplicates -Apply

# keluaran JSON untuk skrip lain
.\organize.ps1 -Path "D:\Media" -Json
```

## Yang dikerjakan

| File masukan | Hasil |
| --- | --- |
| `Inception.2010.1080p.BluRay.x264-GROUP.mkv` | `Film\Inception (2010)\Inception (2010).mkv` |
| `Breaking.Bad.S01E02.720p.HDTV.mkv` | `Serial\Breaking Bad\Season 01\Breaking Bad S01E02.mkv` |

- Membuang token sampah rilis (`1080p`, `BluRay`, `x264`, `WEB-DL`, `HDR`, ...) dan akhiran grup.
- Mendeteksi pola episode `S01E02` dan `1x02`.
- Merapikan kapitalisasi judul dan mengambil tahun untuk film.
- File yang sudah ada di `Film\`, `Serial\` atau `_duplikat\` tidak disentuh.
- Tidak pernah menimpa: benturan nama diberi ` (1)`, ` (2)`, ...

Ekstensi video yang didukung: `.mp4 .mkv .avi .mov .webm .wmv .m4v .ts .flv .mpg .mpeg`

## Opsi

| Opsi | Arti |
| --- | --- |
| `-Path <folder>` | folder yang dipindai (wajib) |
| `-Apply` | benar-benar memindahkan file (default: pratinjau) |
| `-Duplicates` | cari duplikat berdasarkan ukuran + hash MD5 |
| `-Json` | cetak rencana sebagai JSON |

## Kebutuhan

- PowerShell 5.1+ (sudah ada di Windows 10/11)
- Tanpa dependensi eksternal

## Tes

```powershell
powershell -ExecutionPolicy Bypass -File .\Test-Organizer.ps1
```

## Lisensi

[MIT](LICENSE) © Reffki Andrea Pratama
