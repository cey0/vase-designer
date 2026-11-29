# Laporan Individu 3 — GUI ControlP5

- **Nama:** \<isi nama anggota 3\>
- **NIM:** \<isi NIM\>
- **Kelas:** \<isi kelas\>
- **Peran:** panel kontrol dan interaksi pengguna

## 1. Lingkup tugas

1. `GuiController.pde`: tujuh slider, tiga tombol, tata letak dock kanan bergaya editor (top bar, panel Properties dengan grup Shape/Rim, panel Plan, status bar).
2. Memastikan setiap perubahan menaikkan `revision` dan memicu rebuild.
3. Menangani interaksi mouse: drag hanya boleh mulai di area 3D, bukan di panel.

## 2. Yang dikerjakan

- Slider: Radius 25–90 mm, Wave count 0–24 (integer), Wave depth 0–0.35,
  Height 100–220 mm, Top radius 15–80 mm, Twist −180…180°, Wall 1.2–6 mm.
- Tombol: Reset params, Export STL, Reset view.
- Nama kontrol diberi awalan `ui` (`uiBaseRadius`, `uiHeight`, …) agar tidak
  bentrok dengan field `PApplet` seperti `height` dan `width`.
- Caption dan nilai slider digambar sendiri oleh sketsa; ControlP5 hanya
  menggambar track dan isi tombol. Caption bawaan ControlP5 jatuh ke font
  bitmap berjarak lebar yang tidak bisa diganti lewat `setFont` (dan tanpa
  caption ia malah menampilkan nama kontrol di ujung track), jadi kedua label
  bawaannya disembunyikan. Label diletakkan di atas track, nilai rata kanan
  pada baris yang sama.
- Nilai slider dibaca dengan polling sekali per frame, bukan lewat callback
  ControlP5. Cara ini menghindari ketergantungan pada mekanisme refleksi
  ControlP5 dan tetap memenuhi syarat “setiap perubahan menaikkan revision”.
- Tombol memakai deteksi tepi: satu klik menghasilkan satu permintaan.
- Status di layar: `Rebuilding` saat parameter berubah, `Mesh ready` setelah
  selesai, `Saved STL …` setelah export, `Error: …` bila gagal.

## 3. Bukti

- Self test mengubah slider melalui jalur GUI yang sama
  (`gui.sWaveCount.setValue(0)`), lalu memeriksa parameter dan mesh:
  `[ok] ribCount applied 0`, `[ok] outline is a circle`.
- Reset params melalui jalur GUI memulihkan semua default:
  `[ok] reset params: base 55.0`, `[ok] reset params: height 150.0`.
- Simulasi drag: `[ok] drag rotates the camera` dan
  `[ok] panel drag does not orbit`.
- Tangkapan layar panel: `docs/images/app-default.png`.

## 4. Kendala dan solusi

| Kendala | Solusi |
| --- | --- |
| Caption panjang terpotong di dalam slider | caption dipindah ke atas track |
| Tampilan terasa seperti template generik | panel dirombak menjadi dock bergaya editor: top bar, grup Shape/Rim, tombol aksen, panel Plan ter-dock, status bar |
| Nama kontrol `height`/`width` berpotensi bentrok dengan PApplet | semua nama diberi awalan `ui` |
| Event ControlP5 tidak selalu terpanggil saat dipanggil dari kode uji | nilai dibaca dengan polling, bukan callback |
| Panel ikut ter-orbit saat drag dimulai di atas slider | `isOverPanel()` menolak drag yang mulai di panel |

## 5. Pelajaran

GUI yang baik bukan hanya tampil rapi: ia harus punya satu sumber kebenaran
(`ShapeParameters`), perubahan yang dapat dihitung (`revision`), dan batas
interaksi yang jelas antara area 3D dan panel.
