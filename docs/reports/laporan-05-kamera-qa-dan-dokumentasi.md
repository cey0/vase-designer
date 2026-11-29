# Laporan Individu 5 — Kamera, Integrasi, QA, dan Dokumentasi

- **Nama:** \<isi nama anggota 5\>
- **NIM:** \<isi NIM\>
- **Kelas:** \<isi kelas\>
- **Peran:** kamera quaternion, integrasi sketch, pengujian, dokumentasi

## 1. Lingkup tugas

1. `Quaternion.pde` dan pengendalian kamera di `VaseDesigner.pde`.
2. Integrasi seluruh modul: urutan `poll → rebuild → render → HUD → panel`.
3. Menjalankan build CLI, self test, validasi STL, dan menyiapkan tangkapan layar
   serta dokumentasi.
4. Memastikan klaim di dokumentasi sesuai dengan bukti yang benar-benar ada.

## 2. Yang dikerjakan

- Quaternion dengan `fromAxisAngle`, `multiply`, `normalized`, `toMatrix`.
  Drag mouse menyusun `q = q_yaw ⊗ q_pitch ⊗ q` dengan sensitivitas
  0.006 radian per piksel; scroll mengubah zoom 0.3×–6×; Reset view kembali ke
  identitas.
- Kamera hanya memengaruhi matriks tampilan. `TriangleSoup` tetap berisi
  koordinat milimeter, sehingga export tidak pernah terpengaruh rotasi.
- Drag yang dimulai di area panel diabaikan (`isOverPanel`).
- Overlay: judul, statistik (revision, jumlah segitiga, edge, watertight,
  volume), baris status, dan plan view 200 × 200 px di kanan bawah.
- Hook pengujian: `VD_SELFTEST=1` menjalankan pemeriksaan otomatis, mengekspor
  sampel, menyimpan tangkapan layar ke `docs/images`, lalu keluar.

## 3. Bukti

| Pemeriksaan | Hasil |
| --- | --- |
| Build CLI | `Finished.`, exit 0 |
| Jendela P3D + panel ControlP5 | terlihat pada `docs/images/app-default.png` |
| Self test keseluruhan | `=== SELF TEST PASS ===` |
| Validator STL | `RESULT: PASS` |
| Tangkapan layar | `app-default.png`, `app-wave-0.png`, `app-twist-60.png`, `app-reset.png` |

Perbaikan yang dilakukan saat QA:

| Temuan | Perbaikan |
| --- | --- |
| Teks HUD dan plan view tidak terlihat | `resetMatrix()` membuang kamera default P3D; diganti `camera()` |
| Teks petunjuk menimpa plan view | plan view dipindah ke kanan bawah, teks dipersingkat |
| Static method ditolak compiler Processing | diubah menjadi instance method + helper `rotationAround()` |
| `PVector.isFinite()` tidak ada | diganti pemeriksaan NaN/Inf manual |
| Panel dan HUD ikut gelap saat kamera diputar | cahaya model bocor ke lapisan 2D; ditambahkan `noLights()` sebelum panel, HUD, dan plan view. Piksel latar panel terbaca (22, 25, 33) dan slider (46, 52, 66) — persis warna yang diminta kode |
| Alas bawah tampak seperti bolongan | alas tertutup tapi tidak pernah kena cahaya; ditambahkan `directionalLight` dari bawah. Alas tetap 72 facet di bidang `z = 0`, normal `(0, 0, -1)` |
| Ada celah gelap tipis di alas saat di-zoom | `TRIANGLE_FAN` tidak ditutup: sektor 5° terakhir tidak pernah digambar. Vertex perimeter pertama diulang di akhir kedua fan; dibuktikan dengan render zoom dari bawah (alas penuh) dan dari atas. STL tidak terpengaruh, karena mesh selalu menulis 72 facet per cakram |

## 4. Klaim yang sengaja tidak dibuat

- Slicer import dan cetak fisik **belum** dijalankan.
- Klik manusia pada setiap widget tidak direkam; widget digerakkan melalui
  jalur kode yang sama (nilai slider dan flag permintaan tombol), dan panel
  divisualkan lewat tangkapan layar.
- Pengujian hanya pada Windows dengan Processing 4.5.7.

## 5. Pelajaran

Bagian tersulit bukan menulis fitur, melainkan memisahkan “sudah dikompilasi”
dari “sudah diuji”. Menyimpan keluaran nyata (angka validator, tangkapan layar,
log self test) membuat laporan bisa diperiksa ulang dan menghindari klaim
berlebihan.
