import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../core/constants.dart';
import '../../models/report_model.dart';
import '../../providers/report_provider.dart';
import '../../widgets/app_drawer.dart';
import '../../widgets/state_view.dart';
import '../../widgets/status_chip.dart';

/// Layar Moderasi Admin (`/admin/flagged`) untuk meninjau laporan `flagged` beserta
/// `flag_reason`, ringkasan sebaran harga pembanding, dan tombol Setujui / Tolak (FR-34).
class FlaggedScreen extends StatefulWidget {
  const FlaggedScreen({super.key});

  @override
  State<FlaggedScreen> createState() => _FlaggedScreenState();
}

class _FlaggedScreenState extends State<FlaggedScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ReportProvider>().loadFlaggedReports();
    });
  }

  Future<void> _refresh() =>
      context.read<ReportProvider>().loadFlaggedReports();

  Future<void> _confirmAndModerate(
    FlaggedReportModel report,
    String targetStatus,
  ) async {
    final isApprove = targetStatus == 'approved';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(
            isApprove ? 'Setujui Laporan?' : 'Tolak Laporan?',
          ),
          content: Text(
            isApprove
                ? 'Laporan ${report.commodityNama} (${AppFormatters.rupiah(report.harga)}/${report.satuanBaku}) akan berstatus Disetujui dan ikut dihitung dalam median publik.'
                : 'Laporan ${report.commodityNama} (${AppFormatters.rupiah(report.harga)}/${report.satuanBaku}) akan berstatus Ditolak dan tidak masuk perhitungan harga acuan.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Batal'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor:
                    isApprove ? AppTheme.primaryColor : Colors.red.shade700,
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(isApprove ? 'Ya, Setujui' : 'Ya, Tolak'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    final provider = context.read<ReportProvider>();
    final ok = await provider.moderateReport(
      reportId: report.id,
      status: targetStatus,
    );
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? (isApprove
                  ? 'Laporan #${report.id} berhasil disetujui.'
                  : 'Laporan #${report.id} berhasil ditolak.')
              : (provider.moderationError ?? 'Gagal memoderasi laporan.'),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ReportProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Moderasi Laporan Flagged'),
        actions: [
          IconButton(
            tooltip: 'Muat ulang antrean',
            onPressed: _refresh,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      drawer: const AppDrawer(currentRoute: '/admin/flagged'),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 960),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 4),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Antrean menunggu moderasi: ${provider.flaggedReports.length} laporan',
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                        const Text(
                          'Sertakan data sintetis',
                          style: TextStyle(fontSize: 13),
                        ),
                        const SizedBox(width: 8),
                        Switch(
                          value: provider.includeSyntheticFlagged,
                          onChanged: (val) {
                            provider.loadFlaggedReports(includeSynthetic: val);
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Expanded(child: _buildBody(provider)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBody(ReportProvider provider) {
    if (provider.isLoadingFlagged && provider.flaggedReports.isEmpty) {
      return StateView.loading(message: 'Memuat antrean laporan flagged...');
    }

    if (provider.flaggedError != null && provider.flaggedReports.isEmpty) {
      return StateView.error(
        message: provider.flaggedError!,
        onRetry: _refresh,
      );
    }

    if (provider.flaggedReports.isEmpty) {
      return StateView.empty(
        title: 'Antrean Moderasi Kosong',
        message:
            'Tidak ada laporan berstatus flagged yang menunggu pemeriksaan admin saat ini.',
        icon: Icons.verified_user_outlined,
        actionLabel: 'Muat Ulang',
        onAction: _refresh,
      );
    }

    return RefreshIndicator(
      onRefresh: _refresh,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
        itemCount: provider.flaggedReports.length,
        separatorBuilder: (_, _) => const SizedBox(height: 14),
        itemBuilder: (context, index) {
          final item = provider.flaggedReports[index];
          return _FlaggedReportCard(
            report: item,
            isBusy: provider.isModerating(item.id),
            onApprove: () => _confirmAndModerate(item, 'approved'),
            onReject: () => _confirmAndModerate(item, 'rejected'),
          );
        },
      ),
    );
  }
}

class _FlaggedReportCard extends StatelessWidget {
  const _FlaggedReportCard({
    required this.report,
    required this.isBusy,
    required this.onApprove,
    required this.onReject,
  });

  final FlaggedReportModel report;
  final bool isBusy;
  final VoidCallback onApprove;
  final VoidCallback onReject;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dist = report.sebaranPembanding;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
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
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            '#${report.id} • ${report.commodityNama}',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          if (report.isSynthetic)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.purple.shade50,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: Colors.purple.shade200,
                                ),
                              ),
                              child: Text(
                                'Sintetis',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.purple.shade700,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${report.marketNama} • ${report.wilayah} (${AppConstants.labelJenisTempat(report.jenisTempat)})',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: Colors.grey.shade700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Pelapor: ${report.pelaporNama} • Amati: ${AppFormatters.fullDate(report.tanggalAmati)}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                StatusChip(status: report.status),
              ],
            ),
            const Divider(height: 22),
            Wrap(
              spacing: 24,
              runSpacing: 10,
              children: [
                _MiniStat(
                  label: 'Input Asli',
                  value:
                      '${AppFormatters.rupiah(report.hargaInput)} / ${report.satuanInput}',
                ),
                _MiniStat(
                  label: 'Harga Terkonversi (Baku)',
                  value:
                      '${AppFormatters.rupiah(report.harga)} / ${report.satuanBaku}',
                  color: const Color(0xFFB45309),
                ),
              ],
            ),
            const SizedBox(height: 12),
            // Alasan Penandaan (flag_reason)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFFFFBEB),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFFDE68A)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.flag_rounded,
                    size: 18,
                    color: Color(0xFFB45309),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      report.flagReason ?? 'Ditandai otomatis oleh sistem.',
                      style: const TextStyle(
                        color: Color(0xFF92400E),
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            // Ringkasan Sebaran Harga Pembanding
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    dist.metode == 'iqr'
                        ? 'Ringkasan Sebaran Pembanding (Metode IQR • ${dist.jumlahPembanding} laporan)'
                        : 'Ringkasan Pembanding (Aturan Cold-Start • ${dist.jumlahPembanding} laporan)',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: Colors.grey.shade800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (dist.metode == 'iqr')
                    Wrap(
                      spacing: 18,
                      runSpacing: 8,
                      children: [
                        _MiniStat(label: 'Q1', value: AppFormatters.rupiah(dist.q1)),
                        _MiniStat(
                          label: 'Median',
                          value: AppFormatters.rupiah(dist.median),
                        ),
                        _MiniStat(label: 'Q3', value: AppFormatters.rupiah(dist.q3)),
                        _MiniStat(label: 'IQR', value: AppFormatters.rupiah(dist.iqr)),
                        _MiniStat(
                          label: 'Batas Wajar',
                          value:
                              '${AppFormatters.rupiah(dist.batasBawah)} – ${AppFormatters.rupiah(dist.batasAtas)}',
                        ),
                      ],
                    )
                  else
                    Wrap(
                      spacing: 18,
                      runSpacing: 8,
                      children: [
                        _MiniStat(
                          label: 'Harga Referensi PIHPS',
                          value: AppFormatters.rupiah(dist.hargaPihps),
                        ),
                        if (dist.tanggalRujukanPihps != null)
                          _MiniStat(
                            label: 'Tanggal Rujukan PIHPS',
                            value: AppFormatters.fullDate(
                              dist.tanggalRujukanPihps!,
                            ),
                          ),
                      ],
                    ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.red.shade700,
                    side: BorderSide(color: Colors.red.shade300),
                  ),
                  onPressed: isBusy ? null : onReject,
                  icon: const Icon(Icons.close_rounded, size: 18),
                  label: const Text('Tolak'),
                ),
                const SizedBox(width: 10),
                FilledButton.icon(
                  onPressed: isBusy ? null : onApprove,
                  icon: isBusy
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.check_rounded, size: 18),
                  label: const Text('Setujui'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({
    required this.label,
    required this.value,
    this.color,
  });

  final String label;
  final String value;
  final Color? color;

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
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            color: color ?? Colors.black87,
          ),
        ),
      ],
    );
  }
}
