// Helper ekspor struk thermal & laporan omzet transaksi ke PDF (Live Tweak 3 - M14)
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/transaksi.dart';

class ReceiptPdfHelper {
  static final _currency = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  /// Mengekspor atau mencetak struk thermal 80mm untuk satu transaksi.
  static Future<void> cetakStrukThermal({
    required Transaksi transaksi,
    required List<DetailTransaksi> details,
    String? namaKasir,
    String? namaPelanggan,
    double diskonMember = 0,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final namaToko = prefs.getString('nama_toko') ?? 'SmartKasir Poliban';
    final alamatToko =
        prefs.getString('alamat_toko') ?? 'Jl. Brigjend H. Hasan Basry, Banjarmasin';
    final noWa = prefs.getString('no_wa') ?? '081234567890';
    final footerStruk = prefs.getString('footer_struk') ??
        'Terima Kasih Atas Kunjungan Anda!';

    String tglFormatted = transaksi.tanggalTransaksi;
    try {
      tglFormatted = DateFormat('dd/MM/yyyy HH:mm')
          .format(DateTime.parse(transaksi.tanggalTransaksi));
    } catch (_) {}

    final doc = pw.Document();
    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.roll80,
        margin: const pw.EdgeInsets.all(10),
        build: (context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: [
              pw.Text(
                namaToko.toUpperCase(),
                textAlign: pw.TextAlign.center,
                style: pw.TextStyle(
                  fontSize: 12,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.SizedBox(height: 2),
              pw.Text(
                alamatToko,
                textAlign: pw.TextAlign.center,
                style: const pw.TextStyle(fontSize: 8),
              ),
              pw.Text(
                'WA: $noWa',
                textAlign: pw.TextAlign.center,
                style: const pw.TextStyle(fontSize: 8),
              ),
              pw.Divider(thickness: 0.7),
              _rowInfo('No Faktur', transaksi.nomorFaktur),
              _rowInfo('Waktu', tglFormatted),
              _rowInfo('Kasir', namaKasir ?? transaksi.namaKaryawan ?? 'Kasir'),
              _rowInfo(
                'Pelanggan',
                namaPelanggan ?? transaksi.namaPelanggan ?? 'Pelanggan Umum',
              ),
              _rowInfo('Metode', transaksi.metodePembayaran),
              pw.Divider(thickness: 0.7),
              ...details.map((item) {
                return pw.Padding(
                  padding: const pw.EdgeInsets.symmetric(vertical: 2),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        item.namaProduk,
                        style: pw.TextStyle(
                          fontSize: 8.5,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                      pw.Row(
                        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                        children: [
                          pw.Text(
                            '${item.jumlahQty} x ${_currency.format(item.hargaSatuan)}',
                            style: const pw.TextStyle(fontSize: 8),
                          ),
                          pw.Text(
                            _currency.format(item.subtotal),
                            style: const pw.TextStyle(fontSize: 8),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              }),
              pw.Divider(thickness: 0.7),
              if (diskonMember > 0) ...[
                _rowInfo('Subtotal', _currency.format(transaksi.totalBelanja + diskonMember)),
                _rowInfo('Diskon Member 5%', '-${_currency.format(diskonMember)}'),
              ],
              _rowInfo('Total Tagihan', _currency.format(transaksi.totalBelanja), bold: true),
              _rowInfo('Bayar', _currency.format(transaksi.nominalBayar)),
              _rowInfo('Kembalian', _currency.format(transaksi.nominalKembali), bold: true),
              pw.SizedBox(height: 8),
              pw.Divider(thickness: 0.5),
              pw.Text(
                footerStruk,
                textAlign: pw.TextAlign.center,
                style: pw.TextStyle(fontSize: 7.5, fontStyle: pw.FontStyle.italic),
              ),
            ],
          );
        },
      ),
    );

    await Printing.layoutPdf(
      name: 'Struk_${transaksi.nomorFaktur}.pdf',
      onLayout: (format) async => doc.save(),
    );
  }

  /// Mengekspor ringkasan omzet dan daftar transaksi ke dokumen PDF A4.
  static Future<void> eksporLaporanOmzetPdf({
    required Map<String, dynamic> omzetHariIni,
    required List<Transaksi> daftarTransaksi,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final namaToko = prefs.getString('nama_toko') ?? 'SmartKasir Poliban';
    final alamatToko =
        prefs.getString('alamat_toko') ?? 'Jl. Brigjend H. Hasan Basry, Banjarmasin';

    final omzet = (omzetHariIni['total_omzet'] as num?)?.toDouble() ?? 0.0;
    final totalTrx = omzetHariIni['total_transaksi'] ?? 0;
    final totalItem = omzetHariIni['total_item_terjual'] ?? 0;

    final doc = pw.Document();
    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(24),
        build: (context) => [
          pw.Text(
            'LAPORAN RINGKASAN PENJUALAN - $namaToko',
            style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 4),
          pw.Text(alamatToko, style: const pw.TextStyle(fontSize: 10)),
          pw.Text(
            'Dicetak: ${DateFormat('dd MMMM yyyy, HH:mm').format(DateTime.now())}',
            style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700),
          ),
          pw.Divider(height: 20),
          pw.Container(
            padding: const pw.EdgeInsets.all(12),
            decoration: pw.BoxDecoration(
              color: PdfColors.blue50,
              borderRadius: pw.BorderRadius.circular(6),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                _summaryCol('Omzet Hari Ini', _currency.format(omzet)),
                _summaryCol('Total Transaksi', '$totalTrx Faktur'),
                _summaryCol('Produk Terjual', '$totalItem Pcs'),
              ],
            ),
          ),
          pw.SizedBox(height: 16),
          pw.Text(
            'Daftar Faktur Transaksi',
            style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 8),
          pw.TableHelper.fromTextArray(
            headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9),
            cellStyle: const pw.TextStyle(fontSize: 9),
            headerDecoration: const pw.BoxDecoration(color: PdfColors.grey200),
            headers: ['No Faktur', 'Tanggal', 'Kasir', 'Pelanggan', 'Metode', 'Total'],
            data: daftarTransaksi.map((t) {
              String tgl = t.tanggalTransaksi;
              try {
                tgl = DateFormat('dd/MM/yy HH:mm')
                    .format(DateTime.parse(t.tanggalTransaksi));
              } catch (_) {}
              return [
                t.nomorFaktur,
                tgl,
                t.namaKaryawan ?? 'Kasir',
                t.namaPelanggan ?? 'Umum',
                t.metodePembayaran,
                _currency.format(t.totalBelanja),
              ];
            }).toList(),
          ),
        ],
      ),
    );

    await Printing.layoutPdf(
      name: 'Laporan_Penjualan_SmartKasir.pdf',
      onLayout: (format) async => doc.save(),
    );
  }

  static pw.Widget _rowInfo(String label, String value, {bool bold = false}) {
    final style = pw.TextStyle(
      fontSize: 8.5,
      fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
    );
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 1),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(label, style: style),
          pw.Text(value, style: style),
        ],
      ),
    );
  }

  static pw.Widget _summaryCol(String title, String value) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(title, style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700)),
        pw.SizedBox(height: 2),
        pw.Text(
          value,
          style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold),
        ),
      ],
    );
  }
}
