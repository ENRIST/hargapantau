import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';

import 'core/api_client.dart';
import 'core/app_router.dart';
import 'core/app_theme.dart';
import 'core/constants.dart';
import 'providers/auth_provider.dart';
import 'providers/master_provider.dart';
import 'providers/price_provider.dart';
import 'providers/report_provider.dart';
import 'repositories/auth_repository.dart';
import 'repositories/master_repository.dart';
import 'repositories/price_repository.dart';
import 'repositories/report_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await dotenv.load(fileName: '.env');
  } catch (_) {
    // Fallback ke default BASE_URL di AppConstants jika file .env tidak termuat.
  }
  await initializeDateFormatting('id_ID');

  final apiClient = ApiClient();
  final authProvider = AuthProvider(AuthRepository(apiClient));
  apiClient.onUnauthorized = authProvider.handleUnauthorized;

  // Pulihkan token sesi jika sudah tersimpan sebelumnya.
  authProvider.initialize();

  runApp(
    HargaPantauApp(
      apiClient: apiClient,
      authProvider: authProvider,
    ),
  );
}

/// Root widget aplikasi HargaPantau (Flutter Web Chrome).
class HargaPantauApp extends StatefulWidget {
  const HargaPantauApp({
    super.key,
    required this.apiClient,
    required this.authProvider,
  });

  final ApiClient apiClient;
  final AuthProvider authProvider;

  @override
  State<HargaPantauApp> createState() => _HargaPantauAppState();
}

class _HargaPantauAppState extends State<HargaPantauApp> {
  late final AppRouter _appRouter;

  @override
  void initState() {
    super.initState();
    _appRouter = AppRouter(widget.authProvider);
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthProvider>.value(value: widget.authProvider),
        ChangeNotifierProvider<MasterProvider>(
          create: (_) => MasterProvider(MasterRepository(widget.apiClient)),
        ),
        ChangeNotifierProvider<PriceProvider>(
          create: (_) => PriceProvider(PriceRepository(widget.apiClient)),
        ),
        ChangeNotifierProvider<ReportProvider>(
          create: (_) => ReportProvider(ReportRepository(widget.apiClient)),
        ),
      ],
      child: MaterialApp.router(
        title: AppConstants.appName,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        routerConfig: _appRouter.router,
      ),
    );
  }
}
