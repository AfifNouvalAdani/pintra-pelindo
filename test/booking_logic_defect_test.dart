// Lokasi: test/booking_logic_defect_test.dart
//
// Test pendeteksi defect (BUKAN bagian suite MT dan TIDAK dimasukkan ke
// konfigurasi mutasi mutation_test.xml / mutation_test_v2.xml).
//
// Relasi: permutasi urutan `bookings` tidak boleh mengubah hasil
// classifyVehicles, termasuk `otherBookingId` (berbeda dari MR-6 yang hanya
// memeriksa vehicleId dan category).
//
// Test ini DIPERKIRAKAN GAGAL pada kode saat ini. Kegagalannya adalah
// pelanggaran relasi invariansi terhadap urutan jadwal: dua eksekusi dengan
// himpunan bookings yang sama tetapi urutan berbeda menghasilkan
// `otherBookingId` yang berbeda untuk kendaraan yang sama. Test ini tidak
// menetapkan booking mana yang benar. Penyebabnya, classifyVehicles menyimpan
// `soft[b.vehicleId] = b.id`, sehingga bila satu kendaraan memiliki lebih dari
// satu booking soft, nilai yang tersimpan adalah booking yang diproses terakhir.
// Jangan mengubah test ini agar lulus.

import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:pintra/utils/booking_logic.dart';

final baseTime = DateTime(2026, 9, 1, 0, 0);
const vehicles = ['v0', 'v1', 'v2'];

List<VehicleClass> classify(List<BookingSlot> bookings) =>
    BookingLogic.classifyVehicles(
      vehicleIds: vehicles,
      bookings: bookings,
      currentBookingId: 'current',
      currentVehicleId: null,
    );

void expectSameClassification(List<VehicleClass> follow, List<VehicleClass> source, String ctx) {
  expect(follow.length, equals(source.length), reason: ctx);
  for (var i = 0; i < source.length; i++) {
    expect(follow[i].vehicleId, equals(source[i].vehicleId), reason: ctx);
    expect(follow[i].category, equals(source[i].category), reason: ctx);
    expect(follow[i].otherBookingId, equals(source[i].otherBookingId), reason: 'pelanggaran relasi invariansi terhadap urutan jadwal: '
            'otherBookingId berbeda antara urutan source dan follow-up '
            '($ctx, kendaraan ${source[i].vehicleId})');
  }
}

void main() {
  group('Defect: classifyVehicles otherBookingId bergantung urutan bookings', () {
    // Contoh minimal: dua booking soft pada kendaraan yang sama.
    final s1 = BookingSlot(
      id: 's1', vehicleId: 'v0', status: 'SUBMITTED',
      start: baseTime, end: baseTime.add(const Duration(hours: 2)),
    );
    final s2 = BookingSlot(
      id: 's2', vehicleId: 'v0', status: 'APPROVAL_1',
      start: baseTime.add(const Duration(hours: 1)), end: baseTime.add(const Duration(hours: 3)),
    );

    test('permutasi bookings (seed tetap) tidak mengubah otherBookingId', () {
      final source = classify([s1, s2]);
      final rnd = Random(2026);
      for (var n = 0; n < 20; n++) {
        final shuffled = [s1, s2]..shuffle(rnd);
        final followUp = classify(shuffled);
        expectSameClassification(
          followUp, source,
          'iterasi $n, urutan ${shuffled.map((b) => b.id).toList()}',
        );
      }
    });
  });
}
