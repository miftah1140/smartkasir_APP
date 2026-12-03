// Unit & Widget Test untuk SmartKasir App (M10 - M15)
import 'package:flutter_test/flutter_test.dart';
import 'package:smartkasir_app/helpers/thermal_receipt_helper.dart';
import 'package:smartkasir_app/main.dart';
import 'package:smartkasir_app/models/cart_item.dart';
import 'package:smartkasir_app/models/produk.dart';
import 'package:smartkasir_app/models/transaksi.dart';

void main() {
  testWidgets('SmartKasir app smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const SmartKasirApp());
    expect(find.text('SmartKasir'), findsOneWidget);
  });

  group('CartItem & Boundary Stok Tests', () {
    test('tambahKuantiti dan kurangiKuantiti menghormati batas stok fisik', () {
      const produk = Produk(
        id: 1,
        kodeProduk: 'PRD-001',
        nama: 'Kopi Susu',
        kategori: 'Minuman',
        hargaBeli: 10000,
        hargaJual: 18000,
        stok: 2,
        gambarUrl: '',
      );

      final item = CartItem(produk: produk);
      expect(item.kuantiti, 1);
      expect(item.subtotal, 18000);

      // Tambah menjadi 2 (batas stok) -> sukses
      expect(item.tambahKuantiti(), isTrue);
      expect(item.kuantiti, 2);
      expect(item.subtotal, 36000);

      // Tambah melebihi stok (3 > 2) -> ditolak
      expect(item.tambahKuantiti(), isFalse);
      expect(item.kuantiti, 2);

      // Kurangi menjadi 1 -> sukses, kurang dari 1 -> ditolak
      expect(item.kurangiKuantiti(), isTrue);
      expect(item.kuantiti, 1);
      expect(item.kurangiKuantiti(), isFalse);
      expect(item.kuantiti, 1);
    });
  });

  group('Transaksi & ThermalReceiptHelper Tests (M14-M15)', () {
    test('Serialisasi dan deserialisasi Transaksi & DetailTransaksi konsisten', () {
      const trx = Transaksi(
        id: 10,
        nomorFaktur: 'INV-20261203-001',
        tanggalTransaksi: '2026-12-03T10:00:00.000',
        idKaryawan: 1,
        idPelanggan: 2,
        totalItem: 2,
        totalBelanja: 36000,
        nominalBayar: 50000,
        nominalKembali: 14000,
        metodePembayaran: 'TUNAI',
      );

      final map = trx.toMap();
      final decoded = Transaksi.fromMap(map);
      expect(decoded.nomorFaktur, 'INV-20261203-001');
      expect(decoded.totalBelanja, 36000);
      expect(decoded.nominalKembali, 14000);

      const detail = DetailTransaksi(
        id: 1,
        idTransaksi: 10,
        idProduk: 1,
        namaProduk: 'Kopi Susu',
        hargaSatuan: 18000,
        jumlahQty: 2,
        subtotal: 36000,
      );
      final detailDecoded = DetailTransaksi.fromMap(detail.toMap());
      expect(detailDecoded.namaProduk, 'Kopi Susu');
      expect(detailDecoded.subtotal, 36000);
    });

    test('generateThermalText58mm menghasilkan format 32 kolom dan slogan promo', () {
      const trx = Transaksi(
        id: 1,
        nomorFaktur: 'INV-20261203-001',
        tanggalTransaksi: '2026-12-03T10:00:00.000',
        idKaryawan: 1,
        totalItem: 1,
        totalBelanja: 18000,
        nominalBayar: 20000,
        nominalKembali: 2000,
        metodePembayaran: 'TUNAI',
        namaKaryawan: 'Ahmad Kasir',
        namaPelanggan: 'Umum',
      );
      const details = [
        DetailTransaksi(
          idTransaksi: 1,
          idProduk: 1,
          namaProduk: 'Kopi Susu Gula Aren',
          hargaSatuan: 18000,
          jumlahQty: 1,
          subtotal: 18000,
        ),
      ];
      final teks = ThermalReceiptHelper.generateThermalText58mm(
        transaksi: trx,
        details: details,
        profilToko: {
          'nama_toko': 'SmartKasir Poliban',
          'alamat_toko': 'Banjarmasin',
          'no_wa': '081234567890',
          'footer_struk': 'Terima Kasih!',
        },
      );

      expect(teks, contains('SMARTKASIR POLIBAN'));
      expect(teks, contains('PROMO HEMAT & BERKAH HARI INI'));
      expect(teks, contains('INV-20261203-001'));
      expect(teks, contains('*** LUNAS & SAH ***'));
    });

    test('generateCsvReport menghasilkan header dan baris transaksi CSV valid', () {
      const trx = Transaksi(
        nomorFaktur: 'INV-20261203-001',
        tanggalTransaksi: '2026-12-03T10:00:00.000',
        idKaryawan: 1,
        totalItem: 2,
        totalBelanja: 36000,
        nominalBayar: 50000,
        nominalKembali: 14000,
        metodePembayaran: 'QRIS',
        namaKaryawan: 'Ahmad',
        namaPelanggan: 'Budi',
      );
      final csv = ThermalReceiptHelper.generateCsvReport([trx]);
      final lines = csv.trim().split('\n');
      expect(lines.length, 2);
      expect(lines[0], startsWith('Nomor Faktur,Tanggal Transaksi'));
      expect(lines[1], contains('INV-20261203-001'));
      expect(lines[1], contains('QRIS'));
    });
  });
}
