# Analisis Mutation Analysis — Iterasi 2 (Perbaikan MR)

Dokumen kerja eksperimen (bahan Bab IV), lanjutan dari `ANALISIS_MUTASI.md` (iterasi 1).
Laporan tool: `mutation-test-report-v2/` (run 2026-12-17, setelah revisi relasi MR-8 dan MR-11).
Laporan run sebelumnya (2026-12-07) dicadangkan di `backup-laporan-mutasi-20261217/mutation-test-report-v2/`.

## 1. Desain eksperimen iterasi 2

Satu-satunya yang berubah antara iterasi 1 dan iterasi 2 adalah **test suite**:

| Komponen | Iterasi 1 | Iterasi 2 |
|---|---|---|
| Kode yang diuji (`lib/utils/booking_logic.dart`) | sama | **sama, tidak diubah** |
| Baris & operator mutasi | `mutation_test.xml` | `mutation_test_v2.xml`: **identik**, hanya perintah test yang berbeda |
| Jumlah mutant | 72 | 72 (mutant yang sama persis) |
| Test suite | `test/booking_logic_mt_test.dart`: MR-1 s.d. MR-11 (12 blok `test()`) | `test/booking_logic_mt_v2_test.dart`: MR-1 s.d. MR-11 (identik, 12 blok `test()`) **+ MR-12 s.d. MR-18** (7 blok), total 19 blok |
| Lingkungan | Flutter 3.50.1 (stable), Dart 3.14.0 | Flutter 3.50.1 (stable), Dart 3.14.0 |

Perintah:
```bash
flutter test test/booking_logic_mt_v2_test.dart
dart run mutation_test mutation_test_v2.xml --no-builtin -f all -o mutation-test-report-v2
```

Eksekusi MT iterasi 2 pada program asli: **19/19 test lulus**, tidak ada pelanggaran MR.

Revisi 2026-12-17: relasi MR-8 dan MR-11 diubah secara identik di kedua suite (MR-8: source disetujui,
follow-up ditolak; MR-11: `category.index` follow-up > source). MR lain tidak diubah. Setelah revisi,
kedua iterasi dijalankan ulang pada versi Flutter yang sama. Skor dan daftar mutan survived kedua iterasi
identik dengan run sebelumnya, sehingga tidak ada mutan yang statusnya berubah.

## 2. MR tambahan iterasi 2

Setiap MR diturunkan dari **sifat domain** modul peminjaman, bukan dari isi kode mutant.
Arah perbaikannya ditentukan oleh analisis mutant survived pada iterasi 1.

| MR | Fungsi | Source input | Transformasi | Relasi output | Sifat domain | Menyasar survived iterasi 1 |
|---|---|---|---|---|---|---|
| MR-12 Penambahan Jadwal Tidak Beririsan | availableVehicleIds | jadwal acak + rentang query | tambah jadwal pemblokir yang **tidak beririsan** dengan query (termasuk bersentuhan tepat di tepi) | output identik | jadwal di luar rentang tidak memengaruhi ketersediaan | #1 (`&&` → `\|\|`) |
| MR-13 Status Pemblokir Lengkap | availableVehicleIds | satu jadwal SUBMITTED beririsan | status → APPROVAL_2 / APPROVAL_3 / ON_GOING | \|follow-up\| < \|source\| | setiap status pemblokir harus memblokir (perluasan MR-10) | #2 (APPROVAL_2 tidak memblokir) |
| MR-14 Invariansi Jadwal Sendiri | classifyVehicles | jadwal acak | tambah jadwal dengan id = booking yang sedang diedit | klasifikasi identik | jadwal milik sendiri tidak memengaruhi pilihan kendaraannya | #3 (booking sendiri tidak dilewati) |
| MR-15 Permutasi Daftar Kendaraan | classifyVehicles | daftar kendaraan | acak urutan `vehicleIds` | urutan kategori output identik | urutan tampilan tidak bergantung urutan data dari basis data | #4 (sort dihapus) |
| MR-16 Posisi Kendaraan Terblokir | classifyVehicles | kendaraan target free | tambah jadwal ON_GOING pada target | posisi target follow-up ≥ source | kendaraan yang tidak bisa dipilih tidak boleh naik ke atas daftar | #5 (komparator dibalik) |
| MR-17 Hierarki Persetujuan Lengkap | approveTransition | manager divisi pada SUBMITTED | → operator pada APPROVAL_1 → admin/manager_umum pada APPROVAL_2 (jabatan sama) | level status naik tegas di tiap tahap | rantai persetujuan berjenjang (perluasan MR-9) | #6–#11 (cabang manager divisi & manager_umum) |
| MR-18 Monotonisitas Waktu Akses Form | isFormAvailable | waktu pinjam, now | now + d (d > 0) | jika source tersedia, follow-up juga tersedia | form yang sudah terbuka tidak tertutup lagi seiring waktu | #12 (`isAfter` → `isBefore`) |

## 3. Hasil

| | Iterasi 1 | Iterasi 2 |
|---|---|---|
| Jumlah MR | 11 | 18 |
| Total mutant | 72 | 72 |
| Killed | 56 | **68** |
| Survived | 16 | **4** |
| Equivalent | 0 | 0 |
| Timeout | 0 | 0 |
| **Mutation score** | **77,78%** | **94,44%** |

Mutation score = Killed / (Total − Equivalent) × 100% = 68 / (72 − 0) × 100% = **94,44%**

Per fungsi:

| Fungsi | Iterasi 1 | Iterasi 2 |
|---|---|---|
| isTimeConflict | 4/5 (80,0%) | 5/5 (100%) |
| calculateCompleteness | 2/2 (100%) | 2/2 (100%) |
| availableVehicleIds | 7/8 (87,5%) | 8/8 (100%) |
| classifyVehicles | 14/17 (82,4%) | 17/17 (100%) |
| swapVehicles | 10/10 (100%) | 10/10 (100%) |
| approveTransition | 19/25 (76,0%) | 25/25 (100%) |
| isFormAvailable | 0/5 (0%) | 1/5 (20,0%) |

## 4. Verifikasi: MR mana yang membunuh mutant survived iterasi 1

Ke-12 mutant yang survived pada iterasi 1 lalu killed pada iterasi 2 diterapkan satu per satu,
dan suite iterasi 2 dijalankan untuk mencatat MR yang gagal:

| # | Mutant (survived di iterasi 1) | MR yang gagal di iterasi 2 |
|---|---|---|
| 1 | L36 `&&` → `\|\|` | MR-12 |
| 2 | L92 `APPROVAL_2` dihapus dari `blockingStatuses` | MR-13 |
| 3 | L120 `continue` booking sendiri dihapus | MR-14 |
| 4 | L147 `result.sort(...)` dihapus | MR-15 |
| 5 | L149 komparator sort dibalik | MR-16 |
| 6 | L168 `!=` → `==` | MR-17 |
| 7 | L168 `'SUBMITTED'` → `'APPROVAL_1'` | MR-17 |
| 8 | L168 negasi kondisi if | MR-17 |
| 9 | L171 `'APPROVAL_1'` → `'APPROVAL_2'` | MR-17 |
| 10 | L183 `role == 'manager_umum'` → `!=` | MR-17 |
| 11 | L183 negasi operand `manager_umum` | MR-17 |
| 12 | L193 `isAfter` → `isBefore` | MR-18 |

Setiap mutant hanya dibunuh oleh MR baru yang dirancang untuk sifat domain terkait.
MR-1 s.d. MR-11 tetap tidak mendeteksinya, konsisten dengan hasil iterasi 1.
Tabel di atas berasal dari verifikasi per mutant pada run 2026-12-07 dan tetap berlaku setelah revisi
MR-8/MR-11 (2026-12-17), karena:
- ke-12 mutant tersebut masih survived pada iterasi 1 yang baru (run 2026-12-17), sehingga MR-1 s.d. MR-11
  hasil revisi tetap tidak mendeteksinya; dan
- MR-12 s.d. MR-18 tidak berubah, sehingga MR yang gagal untuk setiap mutant tetap sama.

## 5. Mutant yang tetap survived (4) — tidak terdeteksi oleh MR yang dirancang

| # | Baris | Mutasi | Bukti non-equivalent |
|---|---|---|---|
| 1 | 193 | H-1 jam → H+1 jam (`.subtract` → `.add`) | waktuPinjam 10:00, now 09:30 → asli `true`, mutant `false` |
| 2 | 193 | H-1 jam → H-0 jam | now 09:30 → asli `true`, mutant `false` |
| 3 | 193 | H-1 jam → H-2 jam | now 08:30 → asli `false`, mutant `true` |
| 4 | 193 | `>` → `≥` | now tepat 09:00 → asli `false`, mutant `true` |

Keempatnya **bukan equivalent mutant**, tetapi tidak terdeteksi oleh MR yang dirancang:
- Mutant tetap bergantung hanya pada selisih `now − waktuPinjam`, sehingga **MR-3 (translasi)** tetap terpenuhi.
- Mutant tetap monoton terhadap waktu, sehingga **MR-18 (monotonisitas)** tetap terpenuhi.
- Yang berubah hanya **letak titik batas** (H-1 jam). Tidak ada MR dalam suite ini yang relasinya
  bergantung pada letak titik batas tersebut.

Kesimpulannya, fault berupa pergeseran konstanta batas ini **tidak terdeteksi oleh MR yang dirancang**
(MR-3 dan MR-18). Dokumen ini tidak menyimpulkan bahwa fault tersebut mustahil dideteksi dengan MT pada umumnya.

## 6. Ancaman terhadap validitas (untuk Bab IV / V)

1. **Bias perancangan (overfitting).** MR-12 s.d. MR-18 dirancang setelah melihat mutant survived iterasi 1,
   sehingga kenaikan skor sebagian dipengaruhi pengetahuan tentang mutant tersebut. Mitigasi: setiap MR baru
   dirumuskan dari sifat domain yang dapat dijelaskan tanpa merujuk ke kode mutant (kolom "Sifat domain"
   pada bagian 2), dan himpunan mutant serta operator tidak diubah antar-iterasi.
2. **Mutant yang sama.** Kedua iterasi diuji pada 72 mutant yang identik, sehingga perbandingan skor sebanding.
3. **Kode tidak diubah.** Seluruh peningkatan berasal dari test suite; `lib/utils/booking_logic.dart` identik
   pada kedua iterasi.
4. **Lingkungan.** Pada run 2026-12-17, mutation analysis kedua iterasi dijalankan berurutan pada versi
   yang sama: Flutter 3.50.1 (channel stable), Dart 3.14.0, `mutation_test` 1.8.0.

## 7. Temuan kesalahan program: `otherBookingId`

Bagian ini memisahkan dua jenis pernyataan:
- **[Dibuktikan test]**: teramati langsung dari eksekusi `test/booking_logic_defect_test.dart`.
- **[Pembacaan kode]**: kesimpulan dari membaca kode sumber, belum dibuktikan oleh test yang dijalankan.

### 7.1 Relasi yang diuji dan data uji [Dibuktikan test]

- **Relasi:** invariansi terhadap urutan jadwal. Jika daftar `bookings` hanya diubah urutannya, hasil
  `classifyVehicles` harus identik, termasuk `otherBookingId` untuk setiap kendaraan. MR-6 hanya memeriksa
  `vehicleId` dan `category`, tidak memeriksa `otherBookingId`.
- **Data uji (contoh minimal):** kendaraan `['v0', 'v1', 'v2']`, `currentBookingId: 'current'`,
  `currentVehicleId: null`, dan dua booking soft pada kendaraan yang sama:
  - `s1`: `v0`, `SUBMITTED`, 2026-09-01 00:00–02:00
  - `s2`: `v0`, `APPROVAL_1`, 2026-09-01 01:00–03:00
- **Source:** urutan `[s1, s2]`. **Follow-up:** permutasi acak `[s1, s2]` dengan `Random(2026)`, 20 iterasi.

### 7.2 Hasil aktual [Dibuktikan test]

Perintah: `flutter test test/booking_logic_defect_test.dart` (Flutter 3.50.1, Dart 3.14.0), exit code 1.
Output apa adanya:

```
00:00 +0: loading C:/Users/LENOVO/pintra/test/booking_logic_defect_test.dart
00:00 +0: Defect: classifyVehicles otherBookingId bergantung urutan bookings permutasi bookings (seed tetap) tidak mengubah otherBookingId
00:00 +0 -1: Defect: classifyVehicles otherBookingId bergantung urutan bookings permutasi bookings (seed tetap) tidak mengubah otherBookingId [E]
  Expected: 's2'
    Actual: 's1'
     Which: is different.
            Expected: s2
              Actual: s1
                       ^
             Differ at offset 1
  pelanggaran relasi invariansi terhadap urutan jadwal: otherBookingId berbeda antara urutan source dan follow-up (iterasi 1, urutan [s2, s1], kendaraan v0)
  
  package:matcher                                     expect
  package:flutter_test/src/widget_tester.dart 473:18  expect
  test\booking_logic_defect_test.dart 39:5            expectSameClassification
  test\booking_logic_defect_test.dart 63:9            main.<fn>.<fn>
  
00:00 +0 -1: Some tests failed.

Failing tests:
  C:/Users/LENOVO/pintra/test/booking_logic_defect_test.dart: Defect: classifyVehicles otherBookingId bergantung urutan bookings permutasi bookings (seed tetap) tidak mengubah otherBookingId
```

Pada output ini, `Expected` adalah nilai dari eksekusi source (`[s1, s2]` menghasilkan `s2`) dan `Actual`
adalah nilai dari eksekusi follow-up (`[s2, s1]` menghasilkan `s1`). Test tidak menetapkan booking mana yang
benar. Yang dibuktikan hanya bahwa `otherBookingId` untuk `v0` **berubah ketika urutan jadwal diubah**,
sehingga relasi invariansi dilanggar.

### 7.3 Penyebab di `classifyVehicles` [Pembacaan kode]

Di `lib/utils/booking_logic.dart`, booking soft disimpan dalam peta `soft` (vehicleId → bookingId):

```dart
soft[b.vehicleId] = b.id;
```

Jika satu kendaraan memiliki lebih dari satu booking soft, setiap penulisan menimpa nilai sebelumnya.
Akibatnya, `otherBookingId` bernilai booking soft yang diproses **terakhir**. Penjelasan ini konsisten dengan
hasil 7.2, tetapi test hanya membuktikan gejalanya (ketergantungan pada urutan), bukan baris penyebabnya.

### 7.4 Dampak di `detail_peminjaman_page.dart` [Pembacaan kode]

Dampak di aplikasi **belum dibuktikan oleh test**. Bagian ini hanya hasil pembacaan kode
`lib/features/vehicle/detail_peminjaman_page.dart`:

- `_showSelectVehicleDialog` menggabungkan hasil dua query Firestore (ON_GOING, lalu status soft) tanpa
  `orderBy`, lalu meneruskannya ke `classifyVehicles`. `otherBookingId` hasil klasifikasi disimpan pada
  item kendaraan yang dapat dipilih.
- `_updateVehicle` memakai `otherBookingId` untuk menentukan **booking lain yang kendaraannya ditukar**.
  Booking tersebut menerima kendaraan lama milik booking ini (`swapVehicles`), lalu dokumen dan riwayatnya
  diperbarui di Firestore.
- Jika kendaraan yang dipilih memiliki lebih dari satu booking soft, hanya satu yang ikut ditukar, yaitu
  booking yang kebetulan diproses terakhir. Booking soft lain pada kendaraan itu tidak ikut diubah.
- **Penukaran tidak memeriksa bentrok waktu.** `isTimeConflict` hanya dipanggil di `_approveBooking`, tidak
  di `_updateVehicle`. `classifyVehicles` juga tidak mempertimbangkan waktu jadwal sama sekali. Jadi booking
  lain dapat dipindahkan ke kendaraan lama tanpa pemeriksaan apakah kendaraan itu sudah terpakai pada rentang
  waktunya, dan booking yang dipilih untuk ditukar belum tentu beririsan waktunya dengan booking ini.

### 7.5 Hubungan dengan mutation analysis

- `test/booking_logic_defect_test.dart` **berada di luar mutation analysis**. File ini tidak dijalankan oleh
  `mutation_test.xml` maupun `mutation_test_v2.xml`.
- Karena itu, test ini **tidak memengaruhi mutation score** iterasi 1 (77,78%) maupun iterasi 2 (94,44%).
- Kode `classifyVehicles` **sengaja belum diperbaiki**, supaya mutan dan skor kedua iterasi tetap dihitung
  pada kode yang sama. Test ini diperkirakan tetap gagal sampai kode diperbaiki.
