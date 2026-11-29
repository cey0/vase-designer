# Laporan Individu 4 — Export STL dan Validator

- **Nama:** \<isi nama anggota 4\>
- **NIM:** \<isi NIM\>
- **Kelas:** \<isi kelas\>
- **Peran:** penulis binary STL dan alat validasi

## 1. Lingkup tugas

1. `StlExporter.pde`: validasi sebelum menulis, format binary STL, penulisan ke
   file sementara lalu rename.
2. `tools/validate_stl.py`: pemeriksa independen berbasis file, hanya memakai
   standard library Python.
3. Menyiapkan `docs/samples/vase-default.stl` sebagai acuan.

## 2. Yang dikerjakan

- Format ditulis manual: header 80 byte, `uint32` jumlah facet little-endian,
  50 byte per facet (3 float normal, 9 float vertex, 2 byte atribut). Tidak ada
  library STL eksternal dan tidak ada jalur ASCII.
- Urutan operasi export: `validate()` → tulis `vase-….stl.tmp` →
  `Files.move` ke `vase-yyyyMMdd-HHmmss-SSS.stl`. Jika gagal, file `.tmp`
  dihapus sehingga tidak ada file setengah jadi.
- Alasan kegagalan disimpan di `lastError` dan ditampilkan di baris status.
- Validator Python memeriksa: jumlah facet, ukuran file vs ukuran yang
  seharusnya, bounds, normal unit dan arahnya terhadap geometri, facet
  degenerate, pemakaian edge (harus tepat 2), dan signed volume.
- Validator mengembalikan exit code 0 (PASS), 1 (FAIL), 2 (file tidak terbaca),
  serta mendukung `--json`.

## 3. Bukti (keluaran nyata)

```
facet count   : 13824
file size     : 691284 byte (harus 691284 byte)
bounds min    : [-59.947, -59.947, 0.0]
bounds max    : [59.947, 59.947, 150.0]
size (mm)     : 119.894 x 119.894 x 150.000
unique edges  : 20736
bad edges     : 0
degenerate    : 0
bad normals   : 0
signed volume : 135234.255 mm^3
RESULT: PASS
```

- Uji independensi kamera: kamera diputar 0.9 rad lalu bounds diperiksa ulang,
  hasilnya tetap sama (`[ok] export independent of camera`).
- Uji jalur tombol: `gui.exportRequested` memicu export dan file benar-benar
  terbentuk di `VaseDesigner/exports/`.

## 4. Kendala dan solusi

| Kendala | Solusi |
| --- | --- |
| Java menulis big-endian secara default | setiap float ditulis byte demi byte little-endian |
| Risiko file rusak bila proses berhenti di tengah | tulis `.tmp` lalu pindahkan |
| Normal bisa menghadap ke dalam tanpa terlihat | volume bertanda diperiksa; negatif berarti winding salah |
| Edge dianggap beda karena `-0.0` vs `0.0` | nilai dinormalisasi (`+ 0.0f`) sebelum dijadikan kunci |

## 5. Pelajaran

Validasi harus dilakukan dua kali dengan cara berbeda: di dalam aplikasi
(memakai struktur data internal) dan dari file hasil (hanya memakai isi file).
Kesamaan hasil keduanya adalah bukti bahwa penulisan binary tidak merusak data.
