import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../core/constants.dart';
import '../../models/market_model.dart';
import '../../providers/master_provider.dart';
import '../../widgets/app_drawer.dart';
import '../../widgets/state_view.dart';

/// Layar Master Pasar & Lokasi Admin (`/admin/pasar`): CRUD + soft delete (FR-51, FR-52).
class MasterPasarScreen extends StatefulWidget {
  const MasterPasarScreen({super.key});

  @override
  State<MasterPasarScreen> createState() => _MasterPasarScreenState();
}

class _MasterPasarScreenState extends State<MasterPasarScreen> {
  String _selectedAreaFilter = 'Semua';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<MasterProvider>().loadAdminMarkets();
    });
  }

  Future<void> _refresh() => context.read<MasterProvider>().loadAdminMarkets(
        area: _selectedAreaFilter == 'Semua' ? null : _selectedAreaFilter,
      );

  Future<void> _openFormDialog({MarketModel? existing}) async {
    final formKey = GlobalKey<FormState>();
    final namaController = TextEditingController(text: existing?.nama ?? '');
    String wilayah = existing?.wilayah ?? AppConstants.wilayahBaku.first;
    String jenisTempat = existing?.jenisTempat ?? 'pasar_tradisional';
    bool isActive = existing?.isActive ?? true;
    final master = context.read<MasterProvider>();
    final messenger = ScaffoldMessenger.of(context);
    master.clearMutationError();

    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text(
                existing == null ? 'Tambah Pasar / Lokasi' : 'Ubah Pasar / Lokasi',
              ),
              content: SizedBox(
                width: 420,
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextFormField(
                        controller: namaController,
                        decoration: const InputDecoration(
                          labelText: 'Nama Pasar / Warung / Swalayan',
                          hintText: 'Contoh: Pasar Keputran',
                        ),
                        validator: (val) {
                          if ((val?.trim().length ?? 0) < 2) {
                            return 'Nama lokasi minimal 2 karakter.';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),
                      DropdownButtonFormField<String>(
                        initialValue: wilayah,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Wilayah Baku',
                        ),
                        items: AppConstants.wilayahBaku
                            .map(
                              (w) => DropdownMenuItem<String>(
                                value: w,
                                child: Text(w),
                              ),
                            )
                            .toList(),
                        onChanged: (val) {
                          if (val != null) setDialogState(() => wilayah = val);
                        },
                      ),
                      const SizedBox(height: 14),
                      DropdownButtonFormField<String>(
                        initialValue: jenisTempat,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Jenis Tempat',
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 'pasar_tradisional',
                            child: Text('Pasar Tradisional'),
                          ),
                          DropdownMenuItem(
                            value: 'warung',
                            child: Text('Warung'),
                          ),
                          DropdownMenuItem(
                            value: 'swalayan',
                            child: Text('Swalayan'),
                          ),
                        ],
                        onChanged: (val) {
                          if (val != null) {
                            setDialogState(() => jenisTempat = val);
                          }
                        },
                      ),
                      if (existing != null) ...[
                        const SizedBox(height: 12),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Status Aktif'),
                          value: isActive,
                          onChanged: (val) {
                            setDialogState(() => isActive = val);
                          },
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(false),
                  child: const Text('Batal'),
                ),
                FilledButton(
                  onPressed: () async {
                    if (!formKey.currentState!.validate()) return;
                    final ok = await master.saveMarket(
                      id: existing?.id,
                      nama: namaController.text.trim(),
                      wilayah: wilayah,
                      jenisTempat: jenisTempat,
                      isActive: isActive,
                    );
                    if (dialogContext.mounted) {
                      if (ok) {
                        Navigator.of(dialogContext).pop(true);
                      } else {
                        messenger.showSnackBar(
                          SnackBar(
                            content: Text(
                              master.mutationError ??
                                  'Gagal menyimpan pasar/lokasi.',
                            ),
                          ),
                        );
                      }
                    }
                  },
                  child: const Text('Simpan'),
                ),
              ],
            );
          },
        );
      },
    );

    namaController.dispose();
    if (saved == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            existing == null
                ? 'Pasar/lokasi berhasil ditambahkan.'
                : 'Pasar/lokasi berhasil diperbarui.',
          ),
        ),
      );
    }
  }

  Future<void> _confirmDeactivate(MarketModel market) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Nonaktifkan Lokasi?'),
        content: Text(
          "Lokasi '${market.nama}' (${market.wilayah}) akan dinonaktifkan (soft delete) sehingga tidak muncul pada dropdown laporan baru.",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red.shade700),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Nonaktifkan'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    final master = context.read<MasterProvider>();
    final ok = await master.deactivateMarket(market.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? "Lokasi '${market.nama}' berhasil dinonaktifkan."
              : (master.mutationError ?? 'Gagal menonaktifkan lokasi.'),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final master = context.watch<MasterProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Master Pasar & Warung'),
        actions: [
          IconButton(
            tooltip: 'Muat ulang',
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
              onPressed: master.isMutatingMaster
                  ? null
                  : () => _openFormDialog(),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Tambah'),
            ),
          ),
        ],
      ),
      drawer: const AppDrawer(currentRoute: '/admin/pasar'),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 920),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 4),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: DropdownButtonFormField<String>(
                      initialValue: _selectedAreaFilter,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Filter Wilayah Baku',
                        prefixIcon: Icon(Icons.filter_list_rounded),
                      ),
                      items: [
                        const DropdownMenuItem(
                          value: 'Semua',
                          child: Text('Semua Wilayah (Surabaya & Sidoarjo)'),
                        ),
                        ...AppConstants.wilayahBaku.map(
                          (w) => DropdownMenuItem(value: w, child: Text(w)),
                        ),
                      ],
                      onChanged: (val) {
                        if (val == null) return;
                        setState(() => _selectedAreaFilter = val);
                        master.loadAdminMarkets(
                          area: val == 'Semua' ? null : val,
                        );
                      },
                    ),
                  ),
                ),
              ),
              Expanded(child: _buildList(master)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildList(MasterProvider master) {
    if (master.isLoadingAdminMarkets && master.adminMarkets.isEmpty) {
      return StateView.loading(message: 'Memuat master pasar dan warung...');
    }

    if (master.adminMarketsError != null && master.adminMarkets.isEmpty) {
      return StateView.error(
        message: master.adminMarketsError!,
        onRetry: _refresh,
      );
    }

    if (master.adminMarkets.isEmpty) {
      return StateView.empty(
        title: 'Belum Ada Pasar / Lokasi',
        message: 'Belum ada data pasar atau warung untuk filter wilayah ini.',
        icon: Icons.store_mall_directory_outlined,
        actionLabel: 'Tambah Pasar / Lokasi',
        onAction: () => _openFormDialog(),
      );
    }

    return RefreshIndicator(
      onRefresh: _refresh,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
        itemCount: master.adminMarkets.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          final item = master.adminMarkets[index];
          return Card(
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 8,
              ),
              leading: CircleAvatar(
                backgroundColor: item.isActive
                    ? AppTheme.primaryColor.withValues(alpha: 0.12)
                    : Colors.grey.shade200,
                child: Icon(
                  item.jenisTempat == 'warung'
                      ? Icons.storefront_outlined
                      : Icons.store_mall_directory_outlined,
                  color: item.isActive
                      ? AppTheme.primaryColor
                      : Colors.grey.shade600,
                ),
              ),
              title: Wrap(
                spacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    item.nama,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: item.isActive ? Colors.black87 : Colors.grey,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: item.isActive
                          ? const Color(0xFFECFDF5)
                          : Colors.grey.shade200,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      item.isActive ? 'Aktif' : 'Nonaktif',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: item.isActive
                            ? const Color(0xFF047857)
                            : Colors.grey.shade700,
                      ),
                    ),
                  ),
                ],
              ),
              subtitle: Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  '${item.wilayah} • ${AppConstants.labelJenisTempat(item.jenisTempat)}',
                  style: const TextStyle(fontSize: 12.5),
                ),
              ),
              trailing: Wrap(
                spacing: 4,
                children: [
                  IconButton(
                    tooltip: 'Ubah lokasi',
                    onPressed: master.isMutatingMaster
                        ? null
                        : () => _openFormDialog(existing: item),
                    icon: const Icon(Icons.edit_outlined),
                  ),
                  if (item.isActive)
                    IconButton(
                      tooltip: 'Nonaktifkan (soft delete)',
                      onPressed: master.isMutatingMaster
                          ? null
                          : () => _confirmDeactivate(item),
                      icon: Icon(
                        Icons.block_rounded,
                        color: Colors.red.shade700,
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
