import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../providers/auth_provider.dart';
import '../screens/auth/login_screen.dart';
import '../screens/auth/register_screen.dart';
import '../screens/warga/dashboard_screen.dart';
import '../screens/warga/lapor_screen.dart';
import '../screens/warga/riwayat_screen.dart';
import '../widgets/app_drawer.dart';
import '../widgets/state_view.dart';

/// Konfigurasi GoRouter dengan guard autentikasi JWT dan pembatasan role (warga vs admin).
class AppRouter {
  AppRouter(this.authProvider);

  final AuthProvider authProvider;

  late final GoRouter router = GoRouter(
    initialLocation: '/',
    refreshListenable: authProvider,
    redirect: (context, state) {
      final path = state.matchedLocation;

      if (authProvider.isInitializing) {
        return null;
      }

      final isAuthPage = path == '/login' || path == '/register';

      if (!authProvider.isAuthenticated) {
        return isAuthPage ? null : '/login';
      }

      if (isAuthPage) {
        return '/';
      }

      // Guard khusus role admin
      if (path.startsWith('/admin') && !authProvider.isAdmin) {
        return '/';
      }

      // Guard khusus role warga (pelaporan & riwayat pribadi)
      if ((path == '/lapor' || path == '/riwayat') && !authProvider.isWarga) {
        return '/';
      }

      return null;
    },
    routes: [
      GoRoute(
        path: '/login',
        builder: (context, state) => _guardInitializing(
          authProvider,
          const LoginScreen(),
        ),
      ),
      GoRoute(
        path: '/register',
        builder: (context, state) => _guardInitializing(
          authProvider,
          const RegisterScreen(),
        ),
      ),
      GoRoute(
        path: '/',
        builder: (context, state) => _guardInitializing(
          authProvider,
          const DashboardScreen(),
        ),
      ),
      GoRoute(
        path: '/lapor',
        builder: (context, state) => _guardInitializing(
          authProvider,
          const LaporScreen(),
        ),
      ),
      GoRoute(
        path: '/riwayat',
        builder: (context, state) => _guardInitializing(
          authProvider,
          const RiwayatScreen(),
        ),
      ),
      GoRoute(
        path: '/banding',
        builder: (context, state) => _guardInitializing(
          authProvider,
          const _UpcomingFeatureScreen(
            title: 'Banding PIHPS',
            route: '/banding',
            description:
                'Layar perbandingan median pasar tradisional terhadap harga PIHPS akan segera diaktifkan pada tahap berikutnya.',
          ),
        ),
      ),
      GoRoute(
        path: '/admin/flagged',
        builder: (context, state) => _guardInitializing(
          authProvider,
          const _UpcomingFeatureScreen(
            title: 'Moderasi Laporan Flagged',
            route: '/admin/flagged',
            description:
                'Layar moderasi admin akan segera diaktifkan pada tahap berikutnya.',
          ),
        ),
      ),
      GoRoute(
        path: '/admin/komoditas',
        builder: (context, state) => _guardInitializing(
          authProvider,
          const _UpcomingFeatureScreen(
            title: 'Master Komoditas',
            route: '/admin/komoditas',
            description:
                'Layar kelola master komoditas admin akan segera diaktifkan pada tahap berikutnya.',
          ),
        ),
      ),
      GoRoute(
        path: '/admin/pasar',
        builder: (context, state) => _guardInitializing(
          authProvider,
          const _UpcomingFeatureScreen(
            title: 'Master Pasar & Warung',
            route: '/admin/pasar',
            description:
                'Layar kelola master pasar admin akan segera diaktifkan pada tahap berikutnya.',
          ),
        ),
      ),
    ],
  );

  static Widget _guardInitializing(AuthProvider auth, Widget child) {
    if (auth.isInitializing) {
      return Scaffold(
        body: StateView.loading(message: 'Memeriksa sesi login...'),
      );
    }
    return child;
  }
}

class _UpcomingFeatureScreen extends StatelessWidget {
  const _UpcomingFeatureScreen({
    required this.title,
    required this.route,
    required this.description,
  });

  final String title;
  final String route;
  final String description;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      drawer: AppDrawer(currentRoute: route),
      body: StateView.empty(
        title: title,
        message: description,
        icon: Icons.construction_rounded,
        actionLabel: 'Kembali ke Dashboard',
        onAction: () => context.go('/'),
      ),
    );
  }
}
