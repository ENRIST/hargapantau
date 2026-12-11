/// Model master pasar tradisional, warung generik, atau swalayan.
class MarketModel {
  const MarketModel({
    required this.id,
    required this.nama,
    required this.wilayah,
    required this.jenisTempat,
    required this.isActive,
  });

  final int id;
  final String nama;
  final String wilayah;
  final String jenisTempat;
  final bool isActive;

  factory MarketModel.fromJson(Map<String, dynamic> json) {
    return MarketModel(
      id: (json['id'] as num).toInt(),
      nama: (json['nama'] ?? '').toString(),
      wilayah: (json['wilayah'] ?? '').toString(),
      jenisTempat: (json['jenis_tempat'] ?? 'pasar_tradisional').toString(),
      isActive: json['is_active'] == true || json['is_active'] == 1,
    );
  }
}
