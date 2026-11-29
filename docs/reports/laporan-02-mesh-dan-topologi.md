# Laporan Individu 2 — Mesh, Topologi, dan Watertight

- **Nama:** \<isi nama anggota 2\>
- **NIM:** \<isi NIM\>
- **Kelas:** \<isi kelas\>
- **Peran:** pembangun mesh dan pemeriksa topologi

## 1. Lingkup tugas

1. `ModelBuilder.pde`: menyusun ring luar, ring dalam, dua piringan, dan bibir
   atas; menentukan arah winding setiap bagian.
2. `Triangle.pde` dan `TriangleSoup.pde`: struktur facet, normal, bounding box,
   hitung edge, volume bertanda, dan fungsi `validate()`.
3. Menjaga target 13.824 segitiga dan 20.736 edge unik pada parameter default.

## 2. Yang dikerjakan

- Grid: 48 ring × 72 segmen untuk dinding luar dan 48 ring × 72 untuk dinding
  dalam, ditambah dua vertex pusat untuk piringan dasar dan dasar rongga.
- Dinding luar memakai winding CCW dilihat dari luar; dinding dalam dibalik
  sehingga normal menghadap rongga; piringan dasar normal −Z; dasar rongga
  normal +Z; bibir atas annulus normal +Z.
- Setiap quad dipecah menjadi dua segitiga, sehingga hitungannya
  `4 · 48 · 72 = 13.824`.
- Pemeriksaan watertight memakai kunci vertex dari bit float yang sama
  (`Float.floatToIntBits`), sehingga dua vertex hanya dianggap sama bila memang
  berasal dari nilai yang identik. Karena mesh dibangun dari array vertex yang
  dipakai bersama, setiap edge pasti muncul tepat dua kali.

## 3. Bukti

- Self test aplikasi: `[ok] triangle count 13824`, `[ok] unique edges 20736`,
  `[ok] bad edges 0`, `[ok] degenerate facets 0`, `[ok] positive volume`.
- Pemeriksaan Euler: 6914 − 20736 + 13824 = 2 (permukaan tertutup genus 0).
- Validator Python dari file STL: `unique edges 20736`, `bad edges 0`.

## 4. Kendala dan solusi

| Kendala | Solusi |
| --- | --- |
| Normal menghadap ke dalam membuat volume negatif | urutan vertex dinding dalam dan piringan dasar diperbaiki, lalu diverifikasi lewat `signedVolume()` |
| Risiko edge “hampir sama” dianggap berbeda karena pembulatan | semua vertex dibangun sekali dalam array, lalu segitiga hanya merujuk ke array itu |
| Radius dalam bisa menjadi negatif pada wall tebal | radius dalam di-clamp minimum 0.3 mm |

## 5. Pelajaran

Watertight bukan sifat yang muncul otomatis dari rumus; ia ditentukan oleh cara
vertex dipakai bersama dan urutan winding. Menambah pemeriksaan edge dan volume
sebelum export membuat kesalahan topologi langsung terlihat, bukan baru ketahuan
di slicer.
