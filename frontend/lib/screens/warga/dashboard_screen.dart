import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../core/constants.dart';
import '../../models/commodity_model.dart';
import '../../models/price_summary_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/master_provider.dart';
import '../../providers/price_provider.dart';
import '../../widgets/app_drawer.dart';
import '../../widgets/state_view.dart';

/// Layar Dashboard (`/`) menampilkan harga acuan (median, min, max), peringatan `< 3` data,
/// dan grafik garis tren harian 7/14 hari memakai `fl_chart`.
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _initDashboard());
  }

  Future<void> _initDashboard() async {
    final master = context.read<MasterProvider>();
    final price = context.read<PriceProvider>();

    await master.loadCommodities();
    if (!mounted) return;

    if (master.commodities.isNotEmpty) {
      final initialCommodityId =
          price.selectedCommodityId ?? master.commodities.first.id;
      await price.loadDashboardData(
        commodityId: initialCommodityId,
        area: price.selectedArea,
        days: price.selectedDays,
      );
    }
  }

  Future<void> _refresh() async {
    final master = context.read<MasterProvider>();
    final price = context.read<PriceProvider>();
    if (master.commodities.isEmpty) {
      await _initDashboard();
      return;
    }
    await price.loadDashboardData();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final master = context.watch<MasterProvider>();
    final price = context.watch<PriceProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard Harga Acuan'),
        actions: [
          IconButton(
            tooltip: 'Muat ulang data',
            onPressed: _refresh,
            icon: const Icon(Icons.refresh_rounded),
          ),
          if (auth.isWarga)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: TextButton.icon(
                style: TextButton.styleFrom(
                  foregroundColor: Colors.white,
                  backgroundColor: Colors.white.withValues(alpha: 0.16),
                ),
                onPressed: () => context.go('/lapor'),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Lapor Harga'),
              ),
            ),
        ],
      ),
      drawer: const AppDrawer(currentRoute: '/'),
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
        onRetry: _initDashboard,
      );
    }

    if (master.commodities.isEmpty) {
      return StateView.empty(
        title: 'Komoditas Belum Tersedia',
        message: 'Belum ada data komoditas aktif di server.',
        actionLabel: 'Muat Ulang',
        onAction: _initDashboard,
      );
    }

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 980),
        child: RefreshIndicator(
          onRefresh: _refresh,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              _FilterCard(
                commodities: master.commodities,
                selectedCommodityId:
                    price.selectedCommodityId ?? master.commodities.first.id,
                selectedArea: price.selectedArea,
                onCommodityChanged: (id) {
                  if (id != null) {
                    price.loadDashboardData(commodityId: id);
                  }
                },
                onAreaChanged: (area) {
                  if (area != null) {
                    price.loadDashboardData(area: area);
                  }
                },
              ),
              const SizedBox(height: 18),
              if (price.isLoading)
                SizedBox(
                  height: 320,
                  child: StateView.loading(
                    message: 'Menghitung median dan tren harga...',
                  ),
                )
              else if (price.errorMessage != null)
                SizedBox(
                  height: 320,
                  child: StateView.error(
                    message: price.errorMessage!,
                    onRetry: _refresh,
                  ),
                )
              else if (price.summary == null)
                SizedBox(
                  height: 280,
                  child: StateView.empty(
                    title: 'Pilih Filter',
                    message: 'Pilih komoditas dan wilayah baku untuk melihat harga acuan.',
                  ),
                )
              else ...[
                _PriceSummaryCard(summary: price.summary!),
                const SizedBox(height: 18),
                _PriceTrendCard(
                  trend: price.trend,
                  selectedDays: price.selectedDays,
                  onDaysChanged: (days) {
                    price.loadDashboardData(days: days);
                  },
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _FilterCard extends StatelessWidget {
  const _FilterCard({
    required this.commodities,
    required this.selectedCommodityId,
    required this.selectedArea,
    required this.onCommodityChanged,
    required this.onAreaChanged,
  });

  final List<CommodityModel> commodities;
  final int selectedCommodityId;
  final String selectedArea;
  final ValueChanged<int?> onCommodityChanged;
  final ValueChanged<String?> onAreaChanged;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth >= 600;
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
                      child: Text('${c.nama} (per ${c.satuanBaku})'),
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
                    (area) => DropdownMenuItem<String>(
                      value: area,
                      child: Text(area),
                    ),
                  )
                  .toList(),
              onChanged: onAreaChanged,
            );

            if (isWide) {
              return Row(
                children: [
                  Expanded(child: commodityField),
                  const SizedBox(width: 14),
                  Expanded(child: areaField),
                ],
              );
            }
            return Column(
              children: [
                commodityField,
                const SizedBox(height: 12),
                areaField,
              ],
            );
          },
        ),
      ),
    );
  }
}

class _PriceSummaryCard extends StatelessWidget {
  const _PriceSummaryCard({required this.summary});

  final PriceSummaryModel summary;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasData = summary.jumlahLaporan > 0 && summary.median != null;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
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
                        '${summary.commodityNama} • ${summary.wilayah}',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Harga acuan median ${summary.periodeHari} hari terakhir (laporan valid & disetujui)',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '${summary.jumlahLaporan} laporan',
                    style: const TextStyle(
                      color: AppTheme.primaryColor,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (summary.dataBelumCukup) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFFBEB),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFFDE68A)),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.warning_amber_rounded,
                      color: Color(0xFFB45309),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        '${summary.peringatan ?? 'Data belum cukup'} — dibutuhkan minimal 3 laporan valid dalam 7 hari terakhir agar harga acuan lebih representatif.',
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
              const SizedBox(height: 16),
            ],
            if (!hasData)
              StateView.empty(
                title: 'Belum Ada Laporan Valid',
                message:
                    'Belum ada laporan harga valid untuk ${summary.commodityNama} di ${summary.wilayah} dalam 7 hari terakhir.',
                icon: Icons.bar_chart_rounded,
              )
            else ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: AppTheme.primaryColor.withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppTheme.primaryColor.withValues(alpha: 0.18),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Median Harga Acuan',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: AppTheme.primaryColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(
                          AppFormatters.rupiah(summary.median),
                          style: theme.textTheme.headlineMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: AppTheme.primaryColor,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '/ ${summary.satuanBaku}',
                          style: theme.textTheme.titleSmall?.copyWith(
                            color: Colors.grey.shade700,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  _MetricTile(
                    label: 'Harga Terendah (Min)',
                    value: AppFormatters.rupiah(summary.minHarga),
                    icon: Icons.arrow_downward_rounded,
                    color: const Color(0xFF047857),
                  ),
                  _MetricTile(
                    label: 'Harga Tertinggi (Max)',
                    value: AppFormatters.rupiah(summary.maxHarga),
                    icon: Icons.arrow_upward_rounded,
                    color: const Color(0xFFB45309),
                  ),
                  _MetricTile(
                    label: 'Pembaruan Terakhir',
                    value: AppFormatters.fullDateTime(summary.terakhirDiperbarui),
                    icon: Icons.schedule_rounded,
                    color: Colors.blueGrey.shade700,
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minWidth: 185),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 10),
          Column(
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
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PriceTrendCard extends StatelessWidget {
  const _PriceTrendCard({
    required this.trend,
    required this.selectedDays,
    required this.onDaysChanged,
  });

  final PriceTrendModel? trend;
  final int selectedDays;
  final ValueChanged<int> onDaysChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 12,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Grafik Tren Harga Harian',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      'Pergerakan median harian periode $selectedDays hari terakhir',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
                SegmentedButton<int>(
                  segments: const [
                    ButtonSegment<int>(value: 7, label: Text('7 Hari')),
                    ButtonSegment<int>(value: 14, label: Text('14 Hari')),
                  ],
                  selected: {selectedDays},
                  onSelectionChanged: (selection) {
                    if (selection.isNotEmpty) {
                      onDaysChanged(selection.first);
                    }
                  },
                ),
              ],
            ),
            const SizedBox(height: 20),
            if (trend == null || !trend!.hasAnyPricePoint)
              StateView.empty(
                title: 'Belum Ada Data Tren',
                message:
                    'Belum ada laporan valid pada rentang $selectedDays hari terakhir untuk ditampilkan pada grafik.',
                icon: Icons.show_chart_rounded,
              )
            else
              SizedBox(
                height: 280,
                child: _TrendLineChart(trend: trend!),
              ),
          ],
        ),
      ),
    );
  }
}

class _TrendLineChart extends StatelessWidget {
  const _TrendLineChart({required this.trend});

  final PriceTrendModel trend;

  @override
  Widget build(BuildContext context) {
    final points = trend.data;
    final spots = <FlSpot>[];
    final values = <double>[];

    for (var i = 0; i < points.length; i++) {
      final median = points[i].median;
      if (median != null) {
        spots.add(FlSpot(i.toDouble(), median));
        values.add(median);
      }
    }

    final rawMin = values.reduce(math.min);
    final rawMax = values.reduce(math.max);
    final padding = rawMax == rawMin ? math.max(rawMax * 0.1, 1000.0) : (rawMax - rawMin) * 0.2;
    final minY = math.max(0.0, rawMin - padding);
    final maxY = rawMax + padding;
    final stepX = points.length <= 7 ? 1 : 2;

    return Padding(
      padding: const EdgeInsets.only(right: 16, top: 8, bottom: 4),
      child: LineChart(
        LineChartData(
          minX: 0,
          maxX: (points.length - 1).toDouble(),
          minY: minY,
          maxY: maxY,
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            getDrawingHorizontalLine: (_) => FlLine(
              color: Colors.grey.shade200,
              strokeWidth: 1,
            ),
          ),
          borderData: FlBorderData(
            show: true,
            border: Border(
              left: BorderSide(color: Colors.grey.shade300),
              bottom: BorderSide(color: Colors.grey.shade300),
            ),
          ),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 56,
                getTitlesWidget: (value, meta) {
                  if (value == meta.min || value == meta.max) {
                    return const SizedBox.shrink();
                  }
                  return Text(
                    AppFormatters.compactRupiah(value),
                    style: TextStyle(fontSize: 11, color: Colors.grey.shade700),
                  );
                },
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 30,
                interval: 1,
                getTitlesWidget: (value, meta) {
                  final idx = value.toInt();
                  if (idx < 0 || idx >= points.length) {
                    return const SizedBox.shrink();
                  }
                  if (idx % stepX != 0 && idx != points.length - 1) {
                    return const SizedBox.shrink();
                  }
                  return Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      AppFormatters.shortDate(points[idx].tanggal),
                      style: TextStyle(fontSize: 11, color: Colors.grey.shade700),
                    ),
                  );
                },
              ),
            ),
          ),
          lineTouchData: LineTouchData(
            touchTooltipData: LineTouchTooltipData(
              getTooltipItems: (touchedSpots) {
                return touchedSpots.map((spot) {
                  final idx = spot.x.toInt().clamp(0, points.length - 1);
                  final item = points[idx];
                  return LineTooltipItem(
                    '${AppFormatters.fullDate(item.tanggal)}\n'
                    '${AppFormatters.rupiah(item.median)} / ${trend.satuanBaku}\n'
                    '(${item.jumlahLaporan} laporan)',
                    const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                  );
                }).toList();
              },
            ),
          ),
          lineBarsData: [
            LineChartBarData(
              spots: spots,
              isCurved: true,
              preventCurveOverShooting: true,
              color: AppTheme.primaryColor,
              barWidth: 3,
              dotData: const FlDotData(show: true),
              belowBarData: BarAreaData(
                show: true,
                color: AppTheme.primaryColor.withValues(alpha: 0.12),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
