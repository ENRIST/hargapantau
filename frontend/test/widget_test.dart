import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:hargapantau/core/api_client.dart';
import 'package:hargapantau/core/constants.dart';
import 'package:hargapantau/main.dart';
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
