import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../core/app_theme.dart';
import '../providers/auth_provider.dart';
import '../providers/master_provider.dart';
import '../providers/price_provider.dart';
import '../providers/report_provider.dart';

/// Drawer navigasi utama yang menyesuaikan daftar menu berdasarkan role (warga / admin).
class AppDrawer extends StatelessWidget {
  const AppDrawer({
    super.key,
    required this.currentRoute,
  });

  final String currentRoute;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.user;

    return Drawer(
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(20, 44, 20, 20),
            color: AppTheme.primaryColor,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.storefront_rounded, color: Colors.white, size: 28),
                    SizedBox(width: 10),
                    Text(
                      'HargaPantau',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  user?.nama ?? 'Pengguna',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  user?.email ?? '',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.85),
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    auth.isAdmin ? 'Role: Admin' : 'Role: Warga',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: 8),
              children: [
                _NavTile(
                  icon: Icons.dashboard_outlined,
                  label: 'Dashboard Harga',
                  route: '/',
                  currentRoute: currentRoute,
                ),
                if (auth.isWarga) ...[
                  _NavTile(
                    icon: Icons.add_circle_outline_rounded,
                    label: 'Lapor Harga',
                    route: '/lapor',
                    currentRoute: currentRoute,
                  ),
                  _NavTile(
                    icon: Icons.history_rounded,
                    label: 'Riwayat Laporan',
                    route: '/riwayat',
                    currentRoute: currentRoute,
                  ),
                ],
                _NavTile(
                  icon: Icons.compare_arrows_rounded,
                  label: 'Banding PIHPS',
                  route: '/banding',
                  currentRoute: currentRoute,
                ),
                if (auth.isAdmin) ...[
                  const Divider(height: 24),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                    child: Text(
                      'MENU ADMIN',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ),
                  _NavTile(
                    icon: Icons.flag_outlined,
                    label: 'Moderasi Laporan',
                    route: '/admin/flagged',
                    currentRoute: currentRoute,
                  ),
                  _NavTile(
                    icon: Icons.inventory_2_outlined,
                    label: 'Master Komoditas',
                    route: '/admin/komoditas',
                    currentRoute: currentRoute,
                  ),
                  _NavTile(
                    icon: Icons.store_mall_directory_outlined,
                    label: 'Master Pasar & Warung',
                    route: '/admin/pasar',
                    currentRoute: currentRoute,
                  ),
                ],
              ],
            ),
          ),
          const Divider(height: 1),
          ListTile(
            leading: Icon(Icons.logout_rounded, color: Colors.red.shade700),
            title: Text(
              'Keluar',
              style: TextStyle(
                color: Colors.red.shade700,
                fontWeight: FontWeight.w600,
              ),
            ),
            onTap: () async {
              Navigator.of(context).pop();
              context.read<MasterProvider>().reset();
              context.read<PriceProvider>().reset();
              context.read<ReportProvider>().reset();
              await context.read<AuthProvider>().logout();
              if (context.mounted) {
                context.go('/login');
              }
            },
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}

class _NavTile extends StatelessWidget {
  const _NavTile({
    required this.icon,
    required this.label,
    required this.route,
    required this.currentRoute,
  });

  final IconData icon;
  final String label;
  final String route;
  final String currentRoute;

  @override
  Widget build(BuildContext context) {
    final selected = currentRoute == route;
    return ListTile(
      selected: selected,
      selectedTileColor: AppTheme.primaryColor.withValues(alpha: 0.1),
      selectedColor: AppTheme.primaryColor,
      leading: Icon(icon),
      title: Text(
        label,
        style: TextStyle(
          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
        ),
      ),
      onTap: () {
        Navigator.of(context).pop();
        if (!selected) {
          context.go(route);
        }
      },
    );
  }
}
