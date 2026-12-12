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

/// Ringkasan sebaran harga pembanding untuk antrean moderasi admin (FR-34).
class DistributionSummaryModel {
  const DistributionSummaryModel({
    required this.metode,
    required this.jumlahPembanding,
    this.q1,
    this.median,
    this.q3,
    this.iqr,
    this.batasBawah,
    this.batasAtas,
    this.hargaPihps,
    this.tanggalRujukanPihps,
  });

  final String metode;
  final int jumlahPembanding;
  final double? q1;
  final double? median;
  final double? q3;
  final double? iqr;
  final double? batasBawah;
  final double? batasAtas;
  final double? hargaPihps;
  final DateTime? tanggalRujukanPihps;

  factory DistributionSummaryModel.fromJson(Map<String, dynamic> json) {
    return DistributionSummaryModel(
      metode: (json['metode'] ?? 'iqr').toString(),
      jumlahPembanding: (json['jumlah_pembanding'] as num?)?.toInt() ?? 0,
      q1: (json['q1'] as num?)?.toDouble(),
      median: (json['median'] as num?)?.toDouble(),
      q3: (json['q3'] as num?)?.toDouble(),
      iqr: (json['iqr'] as num?)?.toDouble(),
      batasBawah: (json['batas_bawah'] as num?)?.toDouble(),
      batasAtas: (json['batas_atas'] as num?)?.toDouble(),
      hargaPihps: (json['harga_pihps'] as num?)?.toDouble(),
      tanggalRujukanPihps: json['tanggal_rujukan_pihps'] != null
          ? DateTime.tryParse(json['tanggal_rujukan_pihps'].toString())
          : null,
    );
  }
}

/// Item antrean moderasi admin (`GET /api/v1/reports/flagged`).
class FlaggedReportModel extends ReportModel {
  const FlaggedReportModel({
    required super.id,
    required super.userId,
    required super.commodityId,
    required super.commodityNama,
    required super.satuanBaku,
    required super.marketId,
    required super.marketNama,
    required super.wilayah,
    required super.jenisTempat,
    required super.hargaInput,
    required super.satuanInput,
    required super.harga,
    required super.tanggalAmati,
    required super.status,
    required super.isSynthetic,
    required super.isAnomalyGroundTruth,
    required super.createdAt,
    required this.pelaporNama,
    required this.sebaranPembanding,
    super.flagReason,
    super.reviewedBy,
  });

  final String pelaporNama;
  final DistributionSummaryModel sebaranPembanding;

  factory FlaggedReportModel.fromJson(Map<String, dynamic> json) {
    final base = ReportModel.fromJson(json);
    final rawDist = json['sebaran_pembanding'] as Map<String, dynamic>? ??
        const <String, dynamic>{};
    return FlaggedReportModel(
      id: base.id,
      userId: base.userId,
      commodityId: base.commodityId,
      commodityNama: base.commodityNama,
      satuanBaku: base.satuanBaku,
      marketId: base.marketId,
      marketNama: base.marketNama,
      wilayah: base.wilayah,
      jenisTempat: base.jenisTempat,
      hargaInput: base.hargaInput,
      satuanInput: base.satuanInput,
      harga: base.harga,
      tanggalAmati: base.tanggalAmati,
      status: base.status,
      flagReason: base.flagReason,
      isSynthetic: base.isSynthetic,
      isAnomalyGroundTruth: base.isAnomalyGroundTruth,
      reviewedBy: base.reviewedBy,
      createdAt: base.createdAt,
      pelaporNama: (json['pelapor_nama'] ?? 'Warga').toString(),
      sebaranPembanding: DistributionSummaryModel.fromJson(rawDist),
    );
  }
}
