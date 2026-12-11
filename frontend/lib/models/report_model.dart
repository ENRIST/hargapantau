/// Model laporan harga dari endpoint `/api/v1/reports/*`.
class ReportModel {
  const ReportModel({
    required this.id,
    required this.userId,
    required this.commodityId,
    required this.commodityNama,
    required this.satuanBaku,
    required this.marketId,
    required this.marketNama,
    required this.wilayah,
    required this.jenisTempat,
    required this.hargaInput,
    required this.satuanInput,
    required this.harga,
    required this.tanggalAmati,
    required this.status,
    required this.isSynthetic,
    required this.isAnomalyGroundTruth,
    required this.createdAt,
    this.flagReason,
    this.reviewedBy,
  });

  final int id;
  final int userId;
  final int commodityId;
  final String commodityNama;
  final String satuanBaku;
  final int marketId;
  final String marketNama;
  final String wilayah;
  final String jenisTempat;
  final double hargaInput;
  final String satuanInput;
  final double harga;
  final DateTime tanggalAmati;
  final String status;
  final String? flagReason;
  final bool isSynthetic;
  final bool isAnomalyGroundTruth;
  final int? reviewedBy;
  final DateTime createdAt;

  factory ReportModel.fromJson(Map<String, dynamic> json) {
    return ReportModel(
      id: (json['id'] as num).toInt(),
      userId: (json['user_id'] as num).toInt(),
      commodityId: (json['commodity_id'] as num).toInt(),
      commodityNama: (json['commodity_nama'] ?? '').toString(),
      satuanBaku: (json['satuan_baku'] ?? 'kg').toString(),
      marketId: (json['market_id'] as num).toInt(),
      marketNama: (json['market_nama'] ?? '').toString(),
      wilayah: (json['wilayah'] ?? '').toString(),
      jenisTempat: (json['jenis_tempat'] ?? '').toString(),
      hargaInput: (json['harga_input'] as num).toDouble(),
      satuanInput: (json['satuan_input'] ?? '').toString(),
      harga: (json['harga'] as num).toDouble(),
      tanggalAmati:
          DateTime.tryParse(json['tanggal_amati']?.toString() ?? '') ??
              DateTime.now(),
      status: (json['status'] ?? 'valid').toString(),
      flagReason: json['flag_reason']?.toString(),
      isSynthetic: json['is_synthetic'] == true || json['is_synthetic'] == 1,
      isAnomalyGroundTruth: json['is_anomaly_ground_truth'] == true ||
          json['is_anomaly_ground_truth'] == 1,
      reviewedBy: (json['reviewed_by'] as num?)?.toInt(),
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? '') ??
          DateTime.now(),
    );
  }
}
