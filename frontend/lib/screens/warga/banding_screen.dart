import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../core/constants.dart';
import '../../models/commodity_model.dart';
import '../../models/price_summary_model.dart';
import '../../providers/master_provider.dart';
import '../../providers/price_provider.dart';
import '../../widgets/app_drawer.dart';
import '../../widgets/state_view.dart';

/// Layar Perbandingan PIHPS (`/banding`): membandingkan median pasar tradisional aplikasi
/// terhadap harga resmi PIHPS beserta badge informasi fallback hari kerja terakhir (FR-41 s.d. FR-43).
class BandingScreen extends StatefulWidget {
  const BandingScreen({super.key});

  @override
  State<BandingScreen> createState() => _BandingScreenState();
}

class _BandingScreenState extends State<BandingScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _initCompare());
  }

  Future<void> _initCompare() async {
    final master = context.read<MasterProvider>();
    final price = context.read<PriceProvider>();

    await master.loadCommodities();
    if (!mounted) return;

    if (master.commodities.isNotEmpty) {
      final initialId = price.compareCommodityId ?? master.commodities.first.id;
      await price.loadComparison(
        commodityId: initialId,
        area: price.compareArea,
        date: price.compareDate,
      );
    }
  }

  Future<void> _pickDate(PriceProvider price) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: price.compareDate,
      firstDate: now.subtract(const Duration(days: 60)),
      lastDate: now,
      helpText: 'Pilih Tanggal Perbandingan',
      cancelText: 'Batal',
      confirmText: 'Pilih',
    );
    if (picked != null) {
      await price.loadComparison(date: picked);
    }
  }

  Future<void> _refresh() async {
    final master = context.read<MasterProvider>();
    final price = context.read<PriceProvider>();
    if (master.commodities.isEmpty) {
      await _initCompare();
      return;
    }
    await price.loadComparison();
  }

  @override
  Widget build(BuildContext context) {
    final master = context.watch<MasterProvider>();
    final price = context.watch<PriceProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Banding Harga vs PIHPS'),
        actions: [
          IconButton(
            tooltip: 'Muat ulang perbandingan',
            onPressed: _refresh,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      drawer: const AppDrawer(currentRoute: '/banding'),
      body: _buildBody(master: master, price: price),
    );
  }

  Widget _buildBody({
    required MasterProvider master,
    required PriceProvider price,
  }) {
    if (master.isLoadingCommodities && master.commodities.isEmpty) {
      return StateView.loading(message: 'Memuat daftar komoditas...');
    }

    if (master.commoditiesError != null && master.commodities.isEmpty) {
      return StateView.error(
        message: master.commoditiesError!,
        onRetry: _initCompare,
      );
    }

    if (master.commodities.isEmpty) {
      return StateView.empty(
        title: 'Komoditas Belum Tersedia',
        message: 'Belum ada komoditas aktif untuk dibandingkan dengan PIHPS.',
        actionLabel: 'Muat Ulang',
        onAction: _initCompare,
      );
    }

    final selectedCommodityId =
        price.compareCommodityId ?? master.commodities.first.id;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 960),
        child: RefreshIndicator(
          onRefresh: _refresh,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              _CompareFilterCard(
                commodities: master.commodities,
                selectedCommodityId: selectedCommodityId,
                selectedArea: price.compareArea,
                selectedDate: price.compareDate,
                onCommodityChanged: (id) {
                  if (id != null) price.loadComparison(commodityId: id);
                },
                onAreaChanged: (area) {
                  if (area != null) price.loadComparison(area: area);
                },
                onPickDate: () => _pickDate(price),
              ),
              const SizedBox(height: 18),
              if (price.isLoadingCompare)
                SizedBox(
                  height: 300,
                  child: StateView.loading(
                    message: 'Membandingkan median pasar tradisional dengan PIHPS...',
                  ),
                )
              else if (price.compareError != null)
                SizedBox(
                  height: 300,
                  child: StateView.error(
                    message: price.compareError!,
                    onRetry: _refresh,
                  ),
                )
              else if (price.comparison == null)
                SizedBox(
                  height: 260,
                  child: StateView.empty(
                    title: 'Pilih Parameter Perbandingan',
                    message:
                        'Pilih komoditas, wilayah baku, dan tanggal untuk melihat perbandingan PIHPS.',
                  ),
                )
              else
                _ComparisonResultSection(comparison: price.comparison!),
            ],
          ),
        ),
      ),
    );
  }
}

class _CompareFilterCard extends StatelessWidget {
  const _CompareFilterCard({
    required this.commodities,
    required this.selectedCommodityId,
    required this.selectedArea,
    required this.selectedDate,
    required this.onCommodityChanged,
    required this.onAreaChanged,
    required this.onPickDate,
  });

  final List<CommodityModel> commodities;
  final int selectedCommodityId;
  final String selectedArea;
  final DateTime selectedDate;
  final ValueChanged<int?> onCommodityChanged;
  final ValueChanged<String?> onAreaChanged;
  final VoidCallback onPickDate;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth >= 720;

            final commodityField = DropdownButtonFormField<int>(
              initialValue: selectedCommodityId,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Komoditas',
                prefixIcon: Icon(Icons.shopping_basket_outlined),
              ),
              items: commodities
                  .map(
                    (c) => DropdownMenuItem<int>(
                      value: c.id,
                      child: Text('${c.nama} (/${c.satuanBaku})'),
                    ),
                  )
                  .toList(),
              onChanged: onCommodityChanged,
            );

            final areaField = DropdownButtonFormField<String>(
              initialValue: selectedArea,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Wilayah Baku',
                prefixIcon: Icon(Icons.location_on_outlined),
              ),
              items: AppConstants.wilayahBaku
                  .map(
                    (w) => DropdownMenuItem<String>(
                      value: w,
                      child: Text(w),
                    ),
                  )
                  .toList(),
              onChanged: onAreaChanged,
            );

            final dateField = InkWell(
              onTap: onPickDate,
              borderRadius: BorderRadius.circular(10),
              child: InputDecorator(
                decoration: const InputDecoration(
                  labelText: 'Tanggal Banding',
                  prefixIcon: Icon(Icons.calendar_today_outlined),
                  suffixIcon: Icon(Icons.edit_calendar_outlined),
                ),
                child: Text(AppFormatters.fullDate(selectedDate)),
              ),
            );

            if (isWide) {
              return Row(
                children: [
                  Expanded(flex: 3, child: commodityField),
                  const SizedBox(width: 12),
                  Expanded(flex: 3, child: areaField),
                  const SizedBox(width: 12),
                  Expanded(flex: 2, child: dateField),
                ],
              );
            }

            return Column(
              children: [
                commodityField,
                const SizedBox(height: 12),
                areaField,
                const SizedBox(height: 12),
                dateField,
              ],
            );
          },
        ),
      ),
    );
  }
}

class _ComparisonResultSection extends StatelessWidget {
  const _ComparisonResultSection({required this.comparison});

  final PihpsComparisonModel comparison;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasBoth =
        comparison.medianAplikasi != null && comparison.hargaPihps != null;

    if (comparison.medianAplikasi == null && comparison.hargaPihps == null) {
      return Card(
        child: StateView.empty(
          title: 'Data Perbandingan Belum Tersedia',
          message: comparison.catatan ??
              'Belum ada data pasar tradisional maupun referensi PIHPS pada filter yang dipilih.',
          icon: Icons.compare_arrows_rounded,
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Badge Informasi Fallback Hari Kerja Terakhir (FR-43)
        if (comparison.isFallback && comparison.tanggalRujukanPihps != null) ...[
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFEFF6FF),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFBFDBFE)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.event_repeat_rounded,
                  color: Color(0xFF1D4ED8),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Fallback Hari Kerja Terakhir PIHPS Aktif',
                        style: TextStyle(
                          color: Color(0xFF1E40AF),
                          fontWeight: FontWeight.w700,
                          fontSize: 13.5,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Data PIHPS tidak terbit pada ${AppFormatters.fullDate(comparison.tanggalDiminta)}. '
                        'Sistem otomatis memakai tanggal rujukan hari kerja terakhir: '
                        '${AppFormatters.fullDate(comparison.tanggalRujukanPihps!)}.',
                        style: const TextStyle(
                          color: Color(0xFF1E3A8A),
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
        ],

        // Kartu Perbandingan Utama
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 12,
                  runSpacing: 8,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${comparison.commodityNama} • ${comparison.wilayah}',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Cakupan khusus Pasar Tradisional (setara metodologi survei PIHPS)',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                    if (comparison.tanggalRujukanPihps != null)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: comparison.isFallback
                              ? const Color(0xFFDBEAFE)
                              : const Color(0xFFECFDF5),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.calendar_month_outlined,
                              size: 14,
                              color: comparison.isFallback
                                  ? const Color(0xFF1D4ED8)
                                  : const Color(0xFF047857),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'Rujukan PIHPS: ${AppFormatters.fullDate(comparison.tanggalRujukanPihps!)}',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: comparison.isFallback
                                    ? const Color(0xFF1D4ED8)
                                    : const Color(0xFF047857),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 18),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final isWide = constraints.maxWidth >= 600;
                    final appCard = _PriceBox(
                      title: 'Median Aplikasi (Pasar Tradisional)',
                      value: AppFormatters.rupiah(comparison.medianAplikasi),
                      unit: '/ ${comparison.satuanBaku}',
                      subtitle:
                          '${comparison.jumlahLaporanPasarTradisional} laporan valid (7 hari)',
                      accentColor: AppTheme.primaryColor,
                      icon: Icons.people_outline_rounded,
                    );
                    final pihpsCard = _PriceBox(
                      title: 'Harga Referensi Resmi PIHPS',
                      value: AppFormatters.rupiah(comparison.hargaPihps),
                      unit: '/ ${comparison.satuanBaku}',
                      subtitle: comparison.tanggalRujukanPihps != null
                          ? 'Tanggal: ${AppFormatters.fullDate(comparison.tanggalRujukanPihps!)}'
                          : 'Data PIHPS belum tersedia',
                      accentColor: const Color(0xFF1D4ED8),
                      icon: Icons.account_balance_outlined,
                    );

                    if (isWide) {
                      return Row(
                        children: [
                          Expanded(child: appCard),
                          const SizedBox(width: 14),
                          Expanded(child: pihpsCard),
                        ],
                      );
                    }
                    return Column(
                      children: [
                        appCard,
                        const SizedBox(height: 12),
                        pihpsCard,
                      ],
                    );
                  },
                ),
                const SizedBox(height: 16),
                if (hasBoth && comparison.selisihPersen != null)
                  _DifferenceBanner(comparison: comparison)
                else if (comparison.catatan != null)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFFBEB),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFFFDE68A)),
                    ),
                    child: Text(
                      comparison.catatan!,
                      style: const TextStyle(
                        color: Color(0xFF92400E),
                        fontSize: 13,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _PriceBox extends StatelessWidget {
  const _PriceBox({
    required this.title,
    required this.value,
    required this.unit,
    required this.subtitle,
    required this.accentColor,
    required this.icon,
  });

  final String title;
  final String value;
  final String unit;
  final String subtitle;
  final Color accentColor;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: accentColor.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: accentColor.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: accentColor),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: accentColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                value,
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: accentColor,
                ),
              ),
              const SizedBox(width: 5),
              Text(
                unit,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey.shade700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
          ),
        ],
      ),
    );
  }
}

class _DifferenceBanner extends StatelessWidget {
  const _DifferenceBanner({required this.comparison});

  final PihpsComparisonModel comparison;

  @override
  Widget build(BuildContext context) {
    final pct = comparison.selisihPersen ?? 0.0;
    final nom = comparison.selisihNominal ?? 0.0;
    final isWithinTarget = pct <= 15.0;
    final arah = nom > 0
        ? 'lebih tinggi dari PIHPS'
        : nom < 0
            ? 'lebih rendah dari PIHPS'
            : 'sama persis dengan PIHPS';

    final bg = isWithinTarget
        ? const Color(0xFFECFDF5)
        : const Color(0xFFFFFBEB);
    final border = isWithinTarget
        ? const Color(0xFFA7F3D0)
        : const Color(0xFFFDE68A);
    final fg = isWithinTarget
        ? const Color(0xFF047857)
        : const Color(0xFFB45309);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: border),
      ),
      child: Row(
        children: [
          Icon(
            isWithinTarget
                ? Icons.check_circle_outline_rounded
                : Icons.warning_amber_rounded,
            color: fg,
            size: 28,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Selisih terhadap PIHPS: ${pct.toStringAsFixed(2)}%',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: fg,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'Median pasar tradisional ${AppFormatters.rupiah(nom.abs())} $arah '
                  '(${isWithinTarget ? "dalam batas wajar ≤ 15%" : "melebihi selisih 15%"}).',
                  style: TextStyle(fontSize: 13, color: fg),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
