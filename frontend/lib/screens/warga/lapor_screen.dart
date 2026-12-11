import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../core/constants.dart';
import '../../models/commodity_model.dart';
import '../../models/report_model.dart';
import '../../providers/master_provider.dart';
import '../../providers/report_provider.dart';
import '../../widgets/app_drawer.dart';
import '../../widgets/state_view.dart';
import '../../widgets/status_chip.dart';

/// Layar Form Lapor Harga (`/lapor`) khusus warga dengan dropdown berantai wilayah -> pasar/warung
/// dan preview real-time harga terkonversi ke satuan baku (`kg` / `liter`).
class LaporScreen extends StatefulWidget {
  const LaporScreen({super.key});

  @override
  State<LaporScreen> createState() => _LaporScreenState();
}

class _LaporScreenState extends State<LaporScreen> {
  final _formKey = GlobalKey<FormState>();
  final _hargaController = TextEditingController();

  String _selectedWilayah = AppConstants.wilayahBaku.first;
  int? _selectedMarketId;
  int? _selectedCommodityId;
  String? _selectedSatuan;
  DateTime _selectedDate = DateTime.now();

  @override
  void initState() {
    super.initState();
    _hargaController.addListener(_onPriceChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) => _initForm());
  }

  @override
  void dispose() {
    _hargaController.removeListener(_onPriceChanged);
    _hargaController.dispose();
    super.dispose();
  }

  void _onPriceChanged() {
    setState(() {});
  }

  Future<void> _initForm() async {
    final master = context.read<MasterProvider>();
    context.read<ReportProvider>().clearSubmitState();

    await Future.wait([
      master.loadCommodities(),
      master.loadMarketsByArea(_selectedWilayah),
    ]);
    if (!mounted) return;

    setState(() {
      if (master.commodities.isNotEmpty) {
        final first = master.commodities.first;
        _selectedCommodityId ??= first.id;
        _selectedSatuan ??= _defaultUnitFor(first);
      }
      if (master.markets.isNotEmpty) {
        _selectedMarketId = master.markets.first.id;
      }
    });
  }

  String _defaultUnitFor(CommodityModel commodity) {
    if (commodity.satuanBaku == 'liter' && commodity.opsiSatuan.contains('1L')) {
      return '1L';
    }
    if (commodity.satuanBaku == 'kg' && commodity.opsiSatuan.contains('1kg')) {
      return '1kg';
    }
    return commodity.opsiSatuan.first;
  }

  Future<void> _onWilayahChanged(String? wilayah) async {
    if (wilayah == null || wilayah == _selectedWilayah) return;
    setState(() {
      _selectedWilayah = wilayah;
      _selectedMarketId = null;
    });

    final master = context.read<MasterProvider>();
    await master.loadMarketsByArea(wilayah, forceRefresh: true);
    if (!mounted) return;

    setState(() {
      if (master.markets.isNotEmpty) {
        _selectedMarketId = master.markets.first.id;
      }
    });
  }

  void _onCommodityChanged(int? id, List<CommodityModel> commodities) {
    if (id == null) return;
    final found = commodities.where((c) => c.id == id).firstOrNull;
    if (found == null) return;
    setState(() {
      _selectedCommodityId = found.id;
      _selectedSatuan = _defaultUnitFor(found);
    });
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: now.subtract(const Duration(days: 30)),
      lastDate: now,
      helpText: 'Pilih Tanggal Pengamatan',
      cancelText: 'Batal',
      confirmText: 'Pilih',
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  double? _parseHargaInput() {
    final cleaned = _hargaController.text.replaceAll('.', '').replaceAll(',', '.').trim();
    if (cleaned.isEmpty) return null;
    return double.tryParse(cleaned);
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedCommodityId == null ||
        _selectedMarketId == null ||
        _selectedSatuan == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Lengkapi pilihan wilayah, lokasi, komoditas, dan satuan.'),
        ),
      );
      return;
    }

    final harga = _parseHargaInput();
    if (harga == null || harga <= 0) return;

    final reportProvider = context.read<ReportProvider>();
    final created = await reportProvider.submitReport(
      commodityId: _selectedCommodityId!,
      marketId: _selectedMarketId!,
      hargaInput: harga,
      satuanInput: _selectedSatuan!,
      tanggalAmati: _selectedDate,
    );

    if (created != null && mounted) {
      _hargaController.clear();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            created.status == 'flagged'
                ? 'Laporan tersimpan dan ditandai untuk moderasi admin.'
                : 'Laporan harga berhasil dikirim!',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final master = context.watch<MasterProvider>();
    final report = context.watch<ReportProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Lapor Harga Komoditas'),
      ),
      drawer: const AppDrawer(currentRoute: '/lapor'),
      body: _buildBody(master: master, report: report),
    );
  }

  Widget _buildBody({
    required MasterProvider master,
    required ReportProvider report,
  }) {
    if (master.isLoadingCommodities && master.commodities.isEmpty) {
      return StateView.loading(message: 'Menyiapkan formulir laporan...');
    }

    if (master.commoditiesError != null && master.commodities.isEmpty) {
      return StateView.error(
        message: master.commoditiesError!,
        onRetry: _initForm,
      );
    }

    if (master.commodities.isEmpty) {
      return StateView.empty(
        title: 'Komoditas Kosong',
        message: 'Belum ada komoditas aktif yang dapat dilaporkan.',
        actionLabel: 'Muat Ulang',
        onAction: _initForm,
      );
    }

    final selectedCommodity = master.commodities
            .where((c) => c.id == _selectedCommodityId)
            .firstOrNull ??
        master.commodities.first;
    final opsiSatuan = selectedCommodity.opsiSatuan;
    final effectiveSatuan = opsiSatuan.contains(_selectedSatuan)
        ? _selectedSatuan!
        : _defaultUnitFor(selectedCommodity);

    final hargaInput = _parseHargaInput();
    final previewHargaBaku = hargaInput != null
        ? AppConstants.previewConvertedPrice(
            hargaInput: hargaInput,
            satuanInput: effectiveSatuan,
            satuanBaku: selectedCommodity.satuanBaku,
          )
        : null;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            if (report.lastSubmittedReport != null) ...[
              _SubmitResultCard(report: report.lastSubmittedReport!),
              const SizedBox(height: 16),
            ],
            Card(
              child: Padding(
                padding: const EdgeInsets.all(22),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Formulir Pelaporan Harga',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Harga beli dalam pecahan satuan (ons/250g/500g/ml) otomatis dikonversi ke satuan baku.',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: Colors.grey.shade600,
                            ),
                      ),
                      const SizedBox(height: 20),
                      if (report.submitError != null) ...[
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFEF2F2),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: const Color(0xFFFECACA)),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(
                                Icons.error_outline_rounded,
                                size: 18,
                                color: Color(0xFFB91C1C),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  report.submitError!,
                                  style: const TextStyle(
                                    color: Color(0xFFB91C1C),
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],
                      // 1. Wilayah Baku
                      DropdownButtonFormField<String>(
                        initialValue: _selectedWilayah,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Wilayah Baku',
                          prefixIcon: Icon(Icons.location_city_outlined),
                        ),
                        items: AppConstants.wilayahBaku
                            .map(
                              (w) => DropdownMenuItem<String>(
                                value: w,
                                child: Text(w),
                              ),
                            )
                            .toList(),
                        onChanged: report.isSubmitting ? null : _onWilayahChanged,
                      ),
                      const SizedBox(height: 14),
                      // 2. Pasar / Warung (berantai berdasarkan wilayah)
                      if (master.isLoadingMarkets)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 10),
                          child: LinearProgressIndicator(),
                        )
                      else if (master.marketsError != null)
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                master.marketsError!,
                                style: const TextStyle(
                                  color: Color(0xFFB91C1C),
                                  fontSize: 13,
                                ),
                              ),
                            ),
                            TextButton(
                              onPressed: () => master.loadMarketsByArea(
                                _selectedWilayah,
                                forceRefresh: true,
                              ),
                              child: const Text('Coba Lagi'),
                            ),
                          ],
                        )
                      else
                        DropdownButtonFormField<int>(
                          initialValue: master.markets
                                  .any((m) => m.id == _selectedMarketId)
                              ? _selectedMarketId
                              : null,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Pasar / Warung / Swalayan',
                            prefixIcon: Icon(Icons.store_mall_directory_outlined),
                          ),
                          items: master.markets
                              .map(
                                (m) => DropdownMenuItem<int>(
                                  value: m.id,
                                  child: Text(
                                    '${m.nama} (${AppConstants.labelJenisTempat(m.jenisTempat)})',
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              )
                              .toList(),
                          validator: (value) => value == null
                              ? 'Pilih lokasi pasar atau warung.'
                              : null,
                          onChanged: report.isSubmitting
                              ? null
                              : (val) => setState(() => _selectedMarketId = val),
                        ),
                      const SizedBox(height: 14),
                      // 3. Komoditas
                      DropdownButtonFormField<int>(
                        initialValue: selectedCommodity.id,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Komoditas',
                          prefixIcon: Icon(Icons.shopping_basket_outlined),
                        ),
                        items: master.commodities
                            .map(
                              (c) => DropdownMenuItem<int>(
                                value: c.id,
                                child: Text('${c.nama} (baku: ${c.satuanBaku})'),
                              ),
                            )
                            .toList(),
                        onChanged: report.isSubmitting
                            ? null
                            : (val) => _onCommodityChanged(val, master.commodities),
                      ),
                      const SizedBox(height: 14),
                      // 4. Harga Beli + Satuan Beli Praktis
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final isWide = constraints.maxWidth >= 480;
                          final priceField = TextFormField(
                            controller: _hargaController,
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                            ],
                            decoration: const InputDecoration(
                              labelText: 'Harga Beli (Rp)',
                              hintText: 'Contoh: 7500',
                              prefixText: 'Rp ',
                            ),
                            validator: (value) {
                              final parsed = _parseHargaInput();
                              if (parsed == null || parsed <= 0) {
                                return 'Masukkan nominal harga lebih dari 0.';
                              }
                              return null;
                            },
                          );

                          final unitField = DropdownButtonFormField<String>(
                            key: ValueKey('${selectedCommodity.id}_$effectiveSatuan'),
                            initialValue: effectiveSatuan,
                            isExpanded: true,
                            decoration: const InputDecoration(
                              labelText: 'Satuan Beli',
                              prefixIcon: Icon(Icons.scale_outlined),
                            ),
                            items: opsiSatuan
                                .map(
                                  (u) => DropdownMenuItem<String>(
                                    value: u,
                                    child: Text(u),
                                  ),
                                )
                                .toList(),
                            onChanged: report.isSubmitting
                                ? null
                                : (val) => setState(() => _selectedSatuan = val),
                          );

                          if (isWide) {
                            return Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(flex: 3, child: priceField),
                                const SizedBox(width: 12),
                                Expanded(flex: 2, child: unitField),
                              ],
                            );
                          }
                          return Column(
                            children: [
                              priceField,
                              const SizedBox(height: 14),
                              unitField,
                            ],
                          );
                        },
                      ),
                      const SizedBox(height: 14),
                      // 5. Tanggal Amati
                      InkWell(
                        onTap: report.isSubmitting ? null : _pickDate,
                        borderRadius: BorderRadius.circular(10),
                        child: InputDecorator(
                          decoration: const InputDecoration(
                            labelText: 'Tanggal Pengamatan',
                            prefixIcon: Icon(Icons.calendar_today_outlined),
                            suffixIcon: Icon(Icons.edit_calendar_outlined),
                          ),
                          child: Text(AppFormatters.fullDate(_selectedDate)),
                        ),
                      ),
                      const SizedBox(height: 18),
                      // 6. Preview Real-time Harga Terkonversi
                      _ConversionPreviewCard(
                        hargaInput: hargaInput,
                        satuanInput: effectiveSatuan,
                        satuanBaku: selectedCommodity.satuanBaku,
                        convertedPrice: previewHargaBaku,
                      ),
                      const SizedBox(height: 20),
                      FilledButton.icon(
                        onPressed: report.isSubmitting ? null : _submit,
                        icon: report.isSubmitting
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.send_rounded, size: 18),
                        label: Text(
                          report.isSubmitting
                              ? 'Mengirim Laporan...'
                              : 'Kirim Laporan Harga',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ConversionPreviewCard extends StatelessWidget {
  const _ConversionPreviewCard({
    required this.hargaInput,
    required this.satuanInput,
    required this.satuanBaku,
    required this.convertedPrice,
  });

  final double? hargaInput;
  final String satuanInput;
  final String satuanBaku;
  final double? convertedPrice;

  @override
  Widget build(BuildContext context) {
    final hasPreview = convertedPrice != null && hargaInput != null;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.primaryColor.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppTheme.primaryColor.withValues(alpha: 0.25),
        ),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.calculate_outlined,
            color: AppTheme.primaryColor,
            size: 26,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Pratinjau Harga Terkonversi (Satuan Baku)',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.primaryColor,
                  ),
                ),
                const SizedBox(height: 4),
                if (hasPreview)
                  Text(
                    '${AppFormatters.rupiah(hargaInput)} / $satuanInput  →  ${AppFormatters.rupiah(convertedPrice)} / $satuanBaku',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.primaryColor,
                    ),
                  )
                else
                  Text(
                    'Masukkan nominal harga beli untuk melihat hasil konversi otomatis per $satuanBaku.',
                    style: TextStyle(
                      fontSize: 13,
                      color: Colors.grey.shade700,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SubmitResultCard extends StatelessWidget {
  const _SubmitResultCard({required this.report});

  final ReportModel report;

  @override
  Widget build(BuildContext context) {
    final isFlagged = report.status == 'flagged';

    return Card(
      color: isFlagged ? const Color(0xFFFFFBEB) : const Color(0xFFECFDF5),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    isFlagged
                        ? 'Laporan Tersimpan (Menunggu Moderasi Admin)'
                        : 'Laporan Berhasil Tercatat!',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                  ),
                ),
                StatusChip(status: report.status),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              '${report.commodityNama} di ${report.marketNama} (${report.wilayah})',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 4),
            Text(
              'Input: ${AppFormatters.rupiah(report.hargaInput)} / ${report.satuanInput}  •  '
              'Terkonversi: ${AppFormatters.rupiah(report.harga)} / ${report.satuanBaku}',
              style: const TextStyle(fontSize: 13),
            ),
            if (report.flagReason != null && report.flagReason!.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                'Alasan penandaan: ${report.flagReason}',
                style: const TextStyle(
                  color: Color(0xFFB45309),
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerRight,
              child: OutlinedButton.icon(
                onPressed: () => context.go('/riwayat'),
                icon: const Icon(Icons.history_rounded, size: 18),
                label: const Text('Lihat Riwayat Laporan'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
