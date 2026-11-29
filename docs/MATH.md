# Rumus dan Variabel

Dokumen ini menjelaskan semua hitungan yang dipakai VaseDesigner: rumusnya,
gunanya, dan di file/fungsi mana rumus itu berada.

Semua ukuran memakai **milimeter (mm)**. Sumbu `x` dan `y` adalah bidang datar,
sumbu `z` adalah tinggi. Titik nol `(0, 0, 0)` ada di tengah alas vase.
Kamera hanya mengubah tampilan, jadi angka model dan isi STL tidak pernah
terpengaruh oleh putaran kamera.

---

## 1. Variabel (parameter)

Nama di kode tetap bahasa Inggris supaya cocok dengan skrip; artinya dijelaskan
dalam bahasa Indonesia.

| Nama di kode | Arti | Nilai awal | Satuan |
| --- | --- | --- | --- |
| `baseRadiusMm` | radius (jari-jari) di dasar vase | 55 | mm |
| `topRadiusMm` | radius di bibir atas vase | 38 | mm |
| `heightMm` | tinggi total vase | 150 | mm |
| `wallThicknessMm` | tebal dinding | 2,5 | mm |
| `bulge` | besar "perut" vase; 0 = lurus, makin besar makin gemuk | 0,25 | tanpa satuan |
| `ribCount` | jumlah gelombang (rib) di sekeliling vase | 8 | buah |
| `ribDepth` | dalam gelombang, relatif terhadap radius dasar (0,08 = 8 %) | 0,08 | tanpa satuan |
| `twistDegrees` | besar puntiran dari dasar ke bibir | 0 | derajat |
| `radialSegments` | jumlah titik di sekeliling (disebut `N`) | 72 | titik |
| `heightSegments` | jumlah ring dari bawah ke atas (disebut `R`) | 48 | ring |
| `revision` | nomor perubahan; naik 1 setiap slider berubah, penanda mesh perlu dibangun ulang | 0 | angka |

Variabel bantu di dalam rumus:

| Simbol | Arti |
| --- | --- |
| `θ` (theta) | sudut keliling, dalam radian (0 sampai 2π) |
| `t` | posisi tinggi, 0 = dasar, 1 = bibir |
| `z` | tinggi dalam mm |
| `N` | sama dengan `radialSegments` |
| `R` | sama dengan `heightSegments` |

---

## 2. Rumus bentuk permukaan

Semua ada di `VaseDesigner/ShapeGenerator.pde`.

| Rumus | Gunanya | Fungsi |
| --- | --- | --- |
| `wave(θ) = ribDepth × sin(ribCount × θ)` | memberi gelombang naik-turun pada radius; hasil 0 kalau `ribCount` atau `ribDepth` = 0 | `waveFactor()` |
| `R(θ) = max(1.5, baseRadiusMm × (1 + wave(θ)))` | radius keliling luar pada sudut `θ` | `getR()` |
| `smooth = t² × (3 − 2t)` | "smoothstep": peralihan halus dari dasar ke bibir, tidak ada sudut patah | `radiusAt()` |
| `profile = baseRadiusMm + (topRadiusMm − baseRadiusMm) × smooth` | radius menurut tinggi saja (dasar → bibir) | `radiusAt()` |
| `belly = 1 + bulge × 0.40 × sin(π × t)` | membuat perut; paling gemuk di tengah, nol di dasar dan bibir | `radiusAt()` |
| `angle = θ + radians(twistDegrees) × t` | sudut setelah dipuntir; makin tinggi makin berputar | `radiusAt()` |
| `waveScale = R(angle) / baseRadiusMm` | skala gelombang supaya kedalamannya tetap sama di semua tinggi | `radiusAt()` |
| `R(θ, t) = max(1.5, profile × waveScale × belly)` | **rumus utama**: radius luar di titik mana pun | `radiusAt()` |
| `t = clamp(z / heightMm, 0, 1)` | mengubah tinggi mm menjadi 0…1 | `radiusAtHeight()` |
| `θᵢ = i × 2π / N`, `x = R(θᵢ) × cos θᵢ`, `y = R(θᵢ) × sin θᵢ` | titik-titik outline untuk tampilan atas (Plan) | `outline2D()` |
| `angleStep = 2π / N` | jarak sudut antar titik; 5° saat `N = 72` | `angleStep()` |
| `maxR = max(R(θᵢ))` | radius terbesar, dipakai untuk skala gambar Plan | `maxOutlineRadius()` |

Kenapa rumusnya begitu:

- **`smooth`** bernilai 0 di dasar dan 1 di bibir, dan kemiringannya nol di kedua
  ujung. Jadi dinding bertemu alas dan bibir tanpa garis patah.
- **`sin(π × t)`** bernilai 0 di dasar dan bibir, 1 di tengah. Karena itu radius
  bibir tetap sama dengan `topRadiusMm`. Dengan `bulge = 0,25`, perut paling
  besar `1 + 0,25 × 0,40 = 1,10`, yaitu +10 %.
- **`waveScale`** membuat gelombang ikut mengecil saat radius mengecil, jadi
  kedalaman rib terlihat sama di bawah dan di atas. Kalau `twistDegrees = 0`,
  rib berjalan lurus vertikal; kalau tidak nol, rib jadi spiral.
- **`max(1.5, …)`** mencegah radius terlalu kecil (bahkan negatif) saat slider
  diatur ekstrem.

---

## 3. Rumus mesh (dinding dan tutup)

Semua ada di `VaseDesigner/ModelBuilder.pde`.

| Rumus | Gunanya | Fungsi |
| --- | --- | --- |
| `tᵢ = i / (R − 1)`, lalu `z = heightMm × tᵢ` | tinggi tiap ring luar, dari 0 sampai `heightMm` | `buildVertices()` |
| `zInner = wall + (height − wall) × tᵢ` | tinggi ring dalam; rongga mulai satu tebal dinding di atas alas | `buildVertices()` |
| `tInner = zInner / heightMm` | posisi ring dalam dalam skala 0…1 | `buildVertices()` |
| `rInner = max(0.3, R(θ, tInner) − wall)` | radius dinding dalam = permukaan luar dikurangi tebal dinding | `buildVertices()` |
| `x = r × cos θ`, `y = r × sin θ` | mengubah radius + sudut menjadi koordinat `x, y` | `buildVertices()` |
| `F = 4 × R × N` | jumlah segitiga: 4 × 48 × 72 = **13.824** | `buildTriangles()` |
| `V = 2 × R × N + 2` | jumlah titik sudut: **6.914** (dua titik pusat + dua dinding) | `buildVertices()` |
| `E = 3F / 2` | jumlah sisi (edge): **20.736** | `TriangleSoup.edgeCounts()` |

Rincian 13.824 segitiga:

| Bagian | Rumus | Jumlah |
| --- | --- | --- |
| dinding luar | `(R − 1) × N × 2` | 47 × 72 × 2 = 6.768 |
| dinding dalam | `(R − 1) × N × 2` | 47 × 72 × 2 = 6.768 |
| alas bawah | `N` | 72 |
| dasar rongga | `N` | 72 |
| bibir (penyambung luar–dalam) | `N × 2` | 144 |
| **total** | `4 × R × N` | **13.824** |

Cek Euler: `V − E + F = 6.914 − 20.736 + 13.824 = 2`. Artinya bentuknya tertutup
rapat (satu rongga terbuka di atas), bukan permukaan berlubang.

Urutan segitiga (winding) diatur supaya normal menghadap ke luar:

- dinding luar: `(i,j) → (i,j+1) → (i+1,j+1)`;
- dinding dalam: urutan dibalik, normal menghadap ke rongga;
- alas: titik pusat → ring luar `j+1` → ring luar `j`, normal ke bawah (`−z`);
- dasar rongga: titik pusat → ring dalam `j` → ring dalam `j+1`, normal ke atas;
- bibir: `outer[j] → outer[j+1] → inner[j+1]`, normal ke atas.

---

## 4. Rumus pemeriksaan bentuk dan export

| Rumus | Gunanya | Lokasi |
| --- | --- | --- |
| `n = (b − a) × (c − a)` | normal segitiga; panjangnya = 2 × luas | `Triangle.pde` → `rawNormal()` |
| `luas = panjang(n) / 2`, segitiga rusak kalau `panjang(n)² < 1e-12` | mendeteksi segitiga tanpa luas | `Triangle.pde` → `isDegenerate()` |
| `n̂ = n / panjang(n)` | normal satuan yang ditulis ke STL | `Triangle.pde` → `normal()` |
| setiap sisi dihitung; sah kalau muncul **tepat 2 kali** | bukti mesh rapat (watertight) | `TriangleSoup.pde` → `edgeCounts()`, `badEdgeCount()`, `validate()` |
| `V = Σ ⅙ × (a · (b × c))` | volume bertanda; positif = normal menghadap keluar | `TriangleSoup.pde` → `signedVolume()` |
| `ukuran file = 84 + 50 × F` | ukuran STL biner yang benar | `StlExporter.pde` → `expectedBytes()` |
| `min(base, top) > wall + 1`, `height > wall + 2` | batas aman agar dinding masuk akal | `ShapeParameters.pde` → `validate()` |
| luas, normal, volume, sisi (versi Python) | pemeriksaan ulang file STL di luar aplikasi | `tools/validate_stl.py` → `validate()` |

Dengan nilai awal, hasilnya: **13.824 segitiga**, ukuran file
`84 + 50 × 13.824 = 691.284 byte`, volume **135.234,255 mm³**.

---

## 5. Rumus kamera dan tampilan

Bagian ini hanya untuk melihat model; tidak pernah dipakai saat menulis STL.

| Rumus | Gunanya | Lokasi |
| --- | --- | --- |
| `q = (cos(φ/2), ax × sin(φ/2), ay × sin(φ/2), az × sin(φ/2))` | membuat quaternion dari sumbu putar dan sudut | `Quaternion.pde` → `fromAxisAngle()` |
| `q₁ × q₂` (rumus Hamilton 4 komponen) | menggabungkan dua putaran | `Quaternion.pde` → `multiply()` |
| `q̂ = q / √(w² + x² + y² + z²)` | menjaga quaternion tetap panjang 1 | `Quaternion.pde` → `normalized()` |
| `R = [[1 − 2(y² + z²), 2(xy − wz), 2(xz + wy)], …]` | mengubah quaternion jadi matriks 4×4 untuk `applyMatrix()` | `Quaternion.pde` → `toMatrix()` |
| `yaw = putar sumbu (0,1,0) sebesar dx × 0.006`, `pitch = putar sumbu (1,0,0) sebesar dy × 0.006`, lalu `camera = yaw × pitch × camera` | orbit memakai drag mouse; 0,006 rad ≈ 0,34° per piksel | `VaseDesigner.pde` → `mouseDragged()` |
| `zoom = zoom × 1.1^(−notch)`, dibatasi 0,3…6 | zoom dengan roda mouse; satu klik = 10 % | `VaseDesigner.pde` → `mouseWheel()` |
| urutan tampilan: `translate(tengah kanvas)` → matriks kamera → `scale(zoom × 3.2 piksel/mm)` → `rotateX(90°)` → `translate(0, 0, −height/2)` | memusatkan model, karena di P3D sumbu `y` ke bawah sedangkan model memakai `z` ke atas | `VaseDesigner.pde` → `drawModelScene()` |
| `slope = (r(i+1) − r(i−1)) / (z(i+1) − z(i−1))`, normal luar `(x/r, y/r, −slope)`, normal dalam `(−x/r, −y/r, +slope)` | normal halus supaya permukaan terlihat mulus tanpa menghitung 13.824 normal tiap frame | `VaseDesigner.pde` → `outerVertex()`, `innerVertex()` |
| `scalePlan = (lebar Plan / 2 − 16) / maxR` | skala gambar tampak atas agar selalu muat di panel | `VaseDesigner.pde` → `rebuildPlanImage()` |
| `cm³ = mm³ / 1000`, `zoom % = zoom × 100` | angka di status bar | `VaseDesigner.pde` → `drawOverlay()` |

---

## 6. Rumus tata letak UI

Semua ada di `VaseDesigner/GuiController.pde`.

| Rumus | Gunanya | Fungsi |
| --- | --- | --- |
| `panelX = width − 300` | kolom Properties selebar 300 piksel di kanan | `GuiController()` |
| `planX = panelX + (300 − 160) / 2`, `planY = 480 + 28 + 10` | panel Plan 160 piksel di tengah kolom | `GuiController()` |
| `y = 116 + i × 52` (grup SHAPE), 342 / 394 / 446 (grup RIM) | jarak antar baris slider | `buildControls()` |
| `ghostW = (lebar − 8) / 2` | dua tombol reset berdampingan | `buildControls()` |
| selisih nilai lama dan baru `> 1e-4` | mesh hanya dibangun ulang kalau nilai benar-benar berubah | `poll()` |

---

## 7. Angka hasil dengan nilai awal

| Hal | Hasil | Dari rumus |
| --- | --- | --- |
| ukuran model | 119,894 × 119,894 × 150,000 mm | `maxR` dengan rib 8 × 8 % |
| jumlah segitiga | 13.824 | `4 × R × N` |
| jumlah titik | 6.914 | `2 × R × N + 2` |
| jumlah sisi | 20.736 | `3F / 2` |
| volume | 135.234,255 mm³ (135,2 cm³) | rumus volume bertanda |
| ukuran file STL | 691.284 byte | `84 + 50 × F` |

---

## 8. Catatan

- Tebal dinding dihitung **mendatar** (`rInner = rOuter − wall`), bukan tegak
  lurus permukaan. Di bagian yang kemiringannya tajam, dinding aslinya sedikit
  lebih tipis.
- Radius dalam dijaga minimal 0,3 mm dan radius luar minimal 1,5 mm supaya mesh
  tidak pernah terbalik atau berlubang pada pengaturan ekstrem.
- Kamera, zoom, dan panel tidak pernah mengubah koordinat model. Export STL
  selalu membaca koordinat dalam mm dari `TriangleSoup`, bukan dari layar.
