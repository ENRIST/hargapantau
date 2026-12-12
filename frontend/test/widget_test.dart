import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:hargapantau/core/api_client.dart';
import 'package:hargapantau/core/constants.dart';
import 'package:hargapantau/main.dart';
import 'package:hargapantau/models/price_summary_model.dart';
import 'package:hargapantau/models/report_model.dart';
import 'package:hargapantau/providers/auth_provider.dart';
import 'package:hargapantau/repositories/auth_repository.dart';
import 'package:hargapantau/widgets/state_view.dart';
import 'package:hargapantau/widgets/status_chip.dart';

class _InMemoryAuthRepository extends AuthRepository {
  _InMemoryAuthRepository(super.apiClient);

  String? _token;

  @override
  Future<String?> getStoredToken() async => _token;

  @override
  Future<void> clearToken() async {
    _token = null;
  }
}

void main() {
  test('Preview konversi satuan beli ke satuan baku akurat', () {
    expect(
      AppConstants.previewConvertedPrice(
        hargaInput: 7500,
        satuanInput: '500g',
        satuanBaku: 'kg',
      ),
      15000.0,
    );
    expect(
      AppConstants.previewConvertedPrice(
        hargaInput: 36000,
        satuanInput: '2L',
        satuanBaku: 'liter',
      ),
      18000.0,
    );
    expect(
      AppConstants.previewConvertedPrice(
        hargaInput: 10000,
        satuanInput: '250ml',
        satuanBaku: 'kg',
      ),
      isNull,
    );
  });

  test('PihpsComparisonModel mem-parsing fallback hari kerja terakhir dengan benar',
      () {
    final comp = PihpsComparisonModel.fromJson({
      'commodity_id': 1,
      'commodity_nama': 'Beras',
      'satuan_baku': 'kg',
      'wilayah': 'Surabaya Pusat',
      'tanggal_diminta': '2026-12-13',
      'median_aplikasi': 15750.0,
      'jumlah_laporan_pasar_tradisional': 4,
      'harga_pihps': 15000.0,
      'tanggal_rujukan_pihps': '2026-12-11',
      'is_fallback': true,
      'selisih_nominal': 750.0,
      'selisih_persen': 5.0,
    });

    expect(comp.isFallback, isTrue);
    expect(comp.selisihPersen, 5.0);
    expect(comp.tanggalRujukanPihps, DateTime(2026, 12, 11));
  });

  test('FlaggedReportModel mem-parsing sebaran pembanding IQR dengan benar', () {
    final flagged = FlaggedReportModel.fromJson({
      'id': 99,
      'user_id': 2,
      'commodity_id': 1,
      'commodity_nama': 'Beras',
      'satuan_baku': 'kg',
      'market_id': 1,
      'market_nama': 'Pasar Genteng Baru',
      'wilayah': 'Surabaya Pusat',
      'jenis_tempat': 'pasar_tradisional',
      'harga_input': 150000.0,
      'satuan_input': '1kg',
      'harga': 150000.0,
      'tanggal_amati': '2026-12-13',
      'status': 'flagged',
      'flag_reason': 'Harga berada di atas batas atas wajar IQR',
      'is_synthetic': false,
      'is_anomaly_ground_truth': false,
      'created_at': '2026-12-13T01:00:00',
      'pelapor_nama': 'Warga Uji',
      'sebaran_pembanding': {
        'metode': 'iqr',
        'jumlah_pembanding': 6,
        'q1': 14500.0,
        'median': 15000.0,
        'q3': 15500.0,
        'iqr': 1000.0,
        'batas_bawah': 13000.0,
        'batas_atas': 17000.0,
      },
    });

    expect(flagged.pelaporNama, 'Warga Uji');
    expect(flagged.sebaranPembanding.metode, 'iqr');
    expect(flagged.sebaranPembanding.batasAtas, 17000.0);
  });

  testWidgets('StateView error menampilkan tombol Coba Lagi dan memicu callback',
      (WidgetTester tester) async {
    var retried = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StateView.error(
            message: 'Koneksi gagal',
            onRetry: () => retried = true,
          ),
        ),
      ),
    );

    expect(find.text('Koneksi gagal'), findsOneWidget);
    expect(find.text('Coba Lagi'), findsOneWidget);

    await tester.tap(find.text('Coba Lagi'));
    expect(retried, isTrue);
  });

  testWidgets('StatusChip menampilkan label Bahasa Indonesia yang sesuai',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              StatusChip(status: 'valid'),
              StatusChip(status: 'flagged'),
              StatusChip(status: 'approved'),
              StatusChip(status: 'rejected'),
            ],
          ),
        ),
      ),
    );

    expect(find.text('Valid'), findsOneWidget);
    expect(find.text('Perlu Moderasi'), findsOneWidget);
    expect(find.text('Disetujui'), findsOneWidget);
    expect(find.text('Ditolak'), findsOneWidget);
  });

  testWidgets('HargaPantauApp mengarahkan pengguna belum login ke layar Login',
      (WidgetTester tester) async {
    final apiClient = ApiClient(baseUrl: AppConstants.defaultBaseUrl);
    final authProvider = AuthProvider(_InMemoryAuthRepository(apiClient));
    await authProvider.initialize();

    await tester.pumpWidget(
      HargaPantauApp(
        apiClient: apiClient,
        authProvider: authProvider,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('HargaPantau'), findsOneWidget);
    expect(find.text('Masuk'), findsOneWidget);
    expect(find.text('Daftar Warga'), findsOneWidget);
  });
}
