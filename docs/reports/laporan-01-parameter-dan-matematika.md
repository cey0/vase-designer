# Laporan Individu 1 — Parameter dan Matematika Bentuk

- **Nama:** \<isi nama anggota 1\>
- **NIM:** \<isi NIM\>
- **Kelas:** \<isi kelas\>
- **Peran:** model parameter dan rumus permukaan

## 1. Lingkup tugas

1. Menyusun `ShapeParameters.pde`: sepuluh parameter, nilai default, batas
   validasi, penomoran `revision`, dan penyimpanan `lastError`.
2. Menyusun `ShapeGenerator.pde`: `getR`, `radiusAt`, `outline2D`,
   `radiusAtHeight`, `angleStep`, `maxOutlineRadius`.
3. Menjaga agar outline selalu 72 titik dengan jarak 5°.

## 2. Yang dikerjakan

- Parameter default ditetapkan: base 55 mm, top 38 mm, tinggi 150 mm, wall
  2.5 mm, bulge 0.25, 8 rib dengan kedalaman 0.08, twist 0°, grid 72 × 48.
- Batas validasi ditulis eksplisit: radius 0–200 mm, tinggi 0–400 mm, wall
  1–10 mm, rib 0–32, kedalaman rib 0–0.35, twist −360…360°, radial 3–512,
  tinggi 8–128, ditambah dua aturan silang: radius terkecil > wall + 1 mm dan
  tinggi > wall + 2 mm.
- `radiusAt` disusun sebagai perkalian empat faktor: profil smoothstep, skala
  gelombang dari `getR`, belly `sin(πt)`, dan clamp 1.5 mm.
- Twist diterapkan sebagai pergeseran sudut `radians(twist) · t`, sehingga
  bentuk berubah tetapi topologi mesh tidak.

## 3. Bukti

- `VaseDesigner/ShapeParameters.pde`, `VaseDesigner/ShapeGenerator.pde`.
- Uji di aplikasi: dengan wave count 0, seluruh 72 radius sama dengan
  55.0000 mm (keluaran self test `[ok] outline is a circle`).
- `docs/MATHEMATICS.md` memuat rumus dan angka hasil pengukuran
  (119.894 × 119.894 × 150.000 mm).

## 4. Kendala dan solusi

| Kendala | Solusi |
| --- | --- |
| `PApplet.join` tidak menerima `ArrayList<String>` saat menyusun pesan validasi | diganti perulangan `StringBuilder` |
| Nilai ekstrem bisa membuat radius negatif | clamp 1.5 mm pada `getR` dan `radiusAt` |
| Rib bukan bilangan bulat membuat outline tidak menutup rapi | rib count dibatasi integer dan dibulatkan di GUI |

## 5. Pelajaran

Rumus yang tampak sederhana tetap perlu batas dan clamp. Tanpa clamp, kombinasi
top radius kecil dengan wall tebal dapat menghasilkan radius negatif dan mesh
yang rusak sebelum sempat divalidasi.
