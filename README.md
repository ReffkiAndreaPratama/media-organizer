# Media Organizer

Merapikan koleksi film/serial yang berantakan menjadi struktur folder yang rapi -
pratinjau dulu, baru pindahkan.

```
Media/
  The.Matrix.1999.1080p.BluRay.x264-GROUP.mkv
  Breaking.Bad.S01E02.720p.HDTV.mkv
        │
        ▼
Media/
  Film/
    The Matrix (1999)/
      The Matrix (1999).mkv
  Serial/
    Breaking Bad/
      Season 01/
        Breaking Bad S01E02.mkv
```

## Pakai

```powershell
# pratinjau (default - tidak mengubah apa pun)
.\organize.ps1 -Path "D:\Media"

# jalankan
.\organize.ps1 -Path "D:\Media" -Apply

# cari & pindahkan duplikat (hash MD5) ke _duplikat/
.\organize.ps1 -Path "D:\Media" -Duplicates
.\organize.ps1 -Path "D:\Media" -Duplicates -Apply

# keluaran JSON (untuk integrasi)
.\organize.ps1 -Path "D:\Media" -Json
```

## Yang dikenali

- **Film**: `Judul.2019.1080p.BluRay.x264-GROUP.mkv` → `Film\Judul (2019)\Judul (2019).mkv`
- **Serial**: `S01E02` atau `1x02` → `Serial\Judul\Season 01\Judul S01E02.mkv`
- Token rilis (1080p, x264, WEB-DL, DTS, …) dibuang dari judul.
- Nama bentrok di folder tujuan otomatis diberi `(1)`, `(2)`.
- File yang sudah rapi (di `Film/`, `Serial/`) tidak diproses ulang.

## Sudah diuji

- 7 file berantakan: pratinjau tidak memindahkan apa pun.
- `-Apply`: semua masuk struktur `Film\...` / `Serial\...` dengan nama bersih;
  dua file "Dune" yang bentrok menjadi `Dune (2021).mkv` + `Dune (2021) (1).mkv`.
- `-Duplicates`: satu grup duplikat terdeteksi (isi sama, nama beda), lalu
  `-Duplicates -Apply` memindahkan salinannya ke `_duplikat`.
- Bug ditemukan & diperbaiki: pemindaian duplikat melewati folder `Film/`
  sehingga tidak menemukan apa pun setelah organize - sekarang mode duplikat memindai semua.

## Batasan

- Penamaan berbasis pola nama file (tanpa metadata internet/TMDb).
- Satu folder kerja per jalan; jalankan per folder koleksi.

## Metadata TMDb (opsional)

Dengan API key TMDb, judul & tahun diambil dari database film resmi (butuh internet):

```powershell
.\organize.ps1 -Path "D:\Media" -TmdbKey "API_KEY" 
.\organize.ps1 -Path "D:\Media" -TmdbKey "API_KEY" -TmdbBase "https://api.themoviedb.org/3"
```

Contoh: `inception.mkv` (tanpa tahun) menjadi `Film\Inception (2010)\Inception (2010).mkv`.
Jika TMDb tidak bisa dihubungi, organizer tetap jalan memakai nama file (peringatan di stderr,
keluaran JSON tetap valid). Dapatkan key gratis di themoviedb.org.
