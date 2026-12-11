import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../core/constants.dart';
import '../../models/report_model.dart';
import '../../providers/report_provider.dart';
import '../../widgets/app_drawer.dart';
import '../../widgets/state_view.dart';
import '../../widgets/status_chip.dart';

/// Layar Riwayat Laporan Pribadi (`/riwayat`) khusus warga (FR-13).
class RiwayatScreen extends StatefulWidget {
  const RiwayatScreen({super.key});

  @override
  State<RiwayatScreen> createState() => _RiwayatScreenState();
}

class _RiwayatScreenState extends State<RiwayatScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ReportProvider>().loadMyReports();
    });
  }

  Future<void> _refresh() => context.read<ReportProvider>().loadMyReports();

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ReportProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Riwayat Laporan Saya'),
        actions: [
          IconButton(
            tooltip: 'Muat ulang riwayat',
            onPressed: _refresh,
            icon: const Icon(Icons.refresh_rounded),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: TextButton.icon(
              style: TextButton.styleFrom(
                foregroundColor: Colors.white,
                backgroundColor: Colors.white.withValues(alpha: 0.16),
              ),
              onPressed: () => context.go('/lapor'),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Lapor Baru'),
            ),
          ),
        ],
      ),
      drawer: const AppDrawer(currentRoute: '/riwayat'),
      body: _buildBody(provider),
    );
  }

  Widget _buildBody(ReportProvider provider) {
    if (provider.isLoadingHistory && provider.myReports.isEmpty) {
      return StateView.loading(message: 'Memuat riwayat laporan Anda...');
    }

    if (provider.historyError != null && provider.myReports.isEmpty) {
      return StateView.error(
        message: provider.historyError!,
        onRetry: _refresh,
      );
    }

    if (provider.myReports.isEmpty) {
      return StateView.empty(
        title: 'Belum Ada Riwayat Laporan',
        message:
            'Anda belum pernah mengirimkan laporan harga. Mulai laporkan harga bahan pokok di sekitar Anda.',
        icon: Icons.receipt_long_outlined,
        actionLabel: 'Buat Laporan Pertama',
        onAction: () => context.go('/lapor'),
      );
    }

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 860),
        child: RefreshIndicator(
          onRefresh: _refresh,
          child: ListView.separated(
            padding: const EdgeInsets.all(20),
            itemCount: provider.myReports.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              return _ReportHistoryCard(report: provider.myReports[index]);
            },
          ),
        ),
      ),
    );
  }
}

class _ReportHistoryCard extends StatelessWidget {
  const _ReportHistoryCard({required this.report});

  final ReportModel report;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        report.commodityNama,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${report.marketNama} • ${report.wilayah} (${AppConstants.labelJenisTempat(report.jenisTempat)})',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: Colors.grey.shade700,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                StatusChip(status: report.status),
              ],
            ),
            const Divider(height: 20),
            Wrap(
              spacing: 20,
              runSpacing: 8,
              children: [
                _InfoColumn(
                  label: 'Harga Beli (Input)',
                  value:
                      '${AppFormatters.rupiah(report.hargaInput)} / ${report.satuanInput}',
                ),
                _InfoColumn(
                  label: 'Harga Terkonversi (Baku)',
                  value:
                      '${AppFormatters.rupiah(report.harga)} / ${report.satuanBaku}',
                  highlight: true,
                ),
                _InfoColumn(
                  label: 'Tanggal Amati',
                  value: AppFormatters.fullDate(report.tanggalAmati),
                ),
              ],
            ),
            if (report.flagReason != null && report.flagReason!.isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFFBEB),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFFFDE68A)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.info_outline_rounded,
                      size: 16,
                      color: Color(0xFFB45309),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Alasan Penandaan: ${report.flagReason}',
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: Color(0xFF92400E),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _InfoColumn extends StatelessWidget {
  const _InfoColumn({
    required this.label,
    required this.value,
    this.highlight = false,
  });

  final String label;
  final String value;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            fontSize: 14,
            fontWeight: highlight ? FontWeight.w800 : FontWeight.w600,
            color: highlight ? AppTheme.primaryColor : Colors.black87,
          ),
        ),
      ],
    );
  }
}
