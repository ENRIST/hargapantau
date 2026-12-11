/// Model master komoditas beserta daftar opsi satuan beli praktis (FR-11).
class CommodityModel {
  const CommodityModel({
    required this.id,
    required this.nama,
    required this.satuanBaku,
    required this.isActive,
    required this.opsiSatuan,
  });

  final int id;
  final String nama;
  final String satuanBaku;
  final bool isActive;
  final List<String> opsiSatuan;

  factory CommodityModel.fromJson(Map<String, dynamic> json) {
    final rawOpsi = json['opsi_satuan'];
    final opsiList = rawOpsi is List
        ? rawOpsi.map((e) => e.toString()).toList()
        : (json['satuan_baku'] == 'liter'
            ? const ['250ml', '500ml', '1L', '2L']
            : const ['100g', '250g', '500g', '1kg']);

    return CommodityModel(
      id: (json['id'] as num).toInt(),
      nama: (json['nama'] ?? '').toString(),
      satuanBaku: (json['satuan_baku'] ?? 'kg').toString(),
      isActive: json['is_active'] == true || json['is_active'] == 1,
      opsiSatuan: opsiList,
    );
  }
}
