import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../models/commodity_model.dart';
import '../../providers/master_provider.dart';
import '../../widgets/app_drawer.dart';
import '../../widgets/state_view.dart';

/// Layar Master Komoditas Admin (`/admin/komoditas`): CRUD + soft delete (FR-50, FR-52).
class MasterKomoditasScreen extends StatefulWidget {
  const MasterKomoditasScreen({super.key});

  @override
  State<MasterKomoditasScreen> createState() => _MasterKomoditasScreenState();
}

class _MasterKomoditasScreenState extends State<MasterKomoditasScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<MasterProvider>().loadAdminCommodities();
    });
  }

  Future<void> _refresh() =>
      context.read<MasterProvider>().loadAdminCommodities();

  Future<void> _openFormDialog({CommodityModel? existing}) async {
    final formKey = GlobalKey<FormState>();
    final namaController = TextEditingController(text: existing?.nama ?? '');
    String satuanBaku = existing?.satuanBaku ?? 'kg';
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
                existing == null ? 'Tambah Komoditas Baru' : 'Ubah Komoditas',
              ),
              content: SizedBox(
                width: 400,
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextFormField(
                        controller: namaController,
                        decoration: const InputDecoration(
                          labelText: 'Nama Komoditas',
                          hintText: 'Contoh: Beras Premium',
                        ),
                        validator: (val) {
                          if ((val?.trim().length ?? 0) < 2) {
                            return 'Nama komoditas minimal 2 karakter.';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),
                      DropdownButtonFormField<String>(
                        initialValue: satuanBaku,
                        decoration: const InputDecoration(
                          labelText: 'Satuan Baku',
                        ),
                        items: const [
                          DropdownMenuItem(value: 'kg', child: Text('Kilogram (kg)')),
                          DropdownMenuItem(value: 'liter', child: Text('Liter (liter)')),
                        ],
                        onChanged: (val) {
                          if (val != null) {
                            setDialogState(() => satuanBaku = val);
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
                    final ok = await master.saveCommodity(
                      id: existing?.id,
                      nama: namaController.text.trim(),
                      satuanBaku: satuanBaku,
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
                                  'Gagal menyimpan komoditas.',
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
                ? 'Komoditas berhasil ditambahkan.'
                : 'Komoditas berhasil diperbarui.',
          ),
        ),
      );
    }
  }

  Future<void> _confirmDeactivate(CommodityModel commodity) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Nonaktifkan Komoditas?'),
        content: Text(
          "Komoditas '${commodity.nama}' akan dinonaktifkan (soft delete) sehingga tidak muncul di form pelaporan baru, sementara data laporan lama tetap aman.",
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
    final ok = await master.deactivateCommodity(commodity.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? "Komoditas '${commodity.nama}' berhasil dinonaktifkan."
              : (master.mutationError ?? 'Gagal menonaktifkan komoditas.'),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final master = context.watch<MasterProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Master Komoditas'),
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
      drawer: const AppDrawer(currentRoute: '/admin/komoditas'),
      body: _buildBody(master),
    );
  }

  Widget _buildBody(MasterProvider master) {
    if (master.isLoadingAdminCommodities && master.adminCommodities.isEmpty) {
      return StateView.loading(message: 'Memuat master komoditas...');
    }

    if (master.adminCommoditiesError != null &&
        master.adminCommodities.isEmpty) {
      return StateView.error(
        message: master.adminCommoditiesError!,
        onRetry: _refresh,
      );
    }

    if (master.adminCommodities.isEmpty) {
      return StateView.empty(
        title: 'Belum Ada Komoditas',
        message: 'Tambahkan komoditas bahan pokok pertama untuk mulai memantau harga.',
        icon: Icons.inventory_2_outlined,
        actionLabel: 'Tambah Komoditas',
        onAction: () => _openFormDialog(),
      );
    }

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 860),
        child: RefreshIndicator(
          onRefresh: _refresh,
          child: ListView.separated(
            padding: const EdgeInsets.all(20),
            itemCount: master.adminCommodities.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final item = master.adminCommodities[index];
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
                      Icons.shopping_basket_outlined,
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
                      _ActiveBadge(isActive: item.isActive),
                    ],
                  ),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      'Satuan baku: ${item.satuanBaku} • Opsi beli: ${item.opsiSatuan.join(", ")}',
                      style: const TextStyle(fontSize: 12.5),
                    ),
                  ),
                  trailing: Wrap(
                    spacing: 4,
                    children: [
                      IconButton(
                        tooltip: 'Ubah komoditas',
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
        ),
      ),
    );
  }
}

class _ActiveBadge extends StatelessWidget {
  const _ActiveBadge({required this.isActive});

  final bool isActive;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: isActive ? const Color(0xFFECFDF5) : Colors.grey.shade200,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        isActive ? 'Aktif' : 'Nonaktif',
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: isActive ? const Color(0xFF047857) : Colors.grey.shade700,
        ),
      ),
    );
  }
}
