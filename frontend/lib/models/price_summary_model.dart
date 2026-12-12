/// Model ringkasan harga acuan 7 hari (`GET /api/v1/prices`).
class PriceSummaryModel {
  const PriceSummaryModel({
    required this.commodityId,
    required this.commodityNama,
    required this.satuanBaku,
    required this.wilayah,
    required this.periodeHari,
    required this.jumlahLaporan,
    required this.dataBelumCukup,
    this.median,
    this.minHarga,
    this.maxHarga,
    this.peringatan,
    this.terakhirDiperbarui,
  });

  final int commodityId;
  final String commodityNama;
  final String satuanBaku;
  final String wilayah;
  final int periodeHari;
  final double? median;
  final double? minHarga;
  final double? maxHarga;
  final int jumlahLaporan;
  final bool dataBelumCukup;
  final String? peringatan;
  final DateTime? terakhirDiperbarui;

  factory PriceSummaryModel.fromJson(Map<String, dynamic> json) {
    return PriceSummaryModel(
      commodityId: (json['commodity_id'] as num).toInt(),
      commodityNama: (json['commodity_nama'] ?? '').toString(),
      satuanBaku: (json['satuan_baku'] ?? 'kg').toString(),
      wilayah: (json['wilayah'] ?? '').toString(),
      periodeHari: (json['periode_hari'] as num?)?.toInt() ?? 7,
      median: (json['median'] as num?)?.toDouble(),
      minHarga: (json['min_harga'] as num?)?.toDouble(),
      maxHarga: (json['max_harga'] as num?)?.toDouble(),
      jumlahLaporan: (json['jumlah_laporan'] as num?)?.toInt() ?? 0,
      dataBelumCukup: json['data_belum_cukup'] == true,
      peringatan: json['peringatan']?.toString(),
      terakhirDiperbarui: json['terakhir_diperbarui'] != null
          ? DateTime.tryParse(json['terakhir_diperbarui'].toString())
          : null,
    );
  }
}

/// Satu titik harian pada grafik tren harga (`GET /api/v1/prices/trend`).
class TrendPointModel {
  const TrendPointModel({
    required this.tanggal,
    required this.jumlahLaporan,
    this.median,
    this.minHarga,
    this.maxHarga,
  });

  final DateTime tanggal;
  final double? median;
  final double? minHarga;
  final double? maxHarga;
  final int jumlahLaporan;

  factory TrendPointModel.fromJson(Map<String, dynamic> json) {
    return TrendPointModel(
      tanggal: DateTime.tryParse(json['tanggal']?.toString() ?? '') ??
          DateTime.now(),
      median: (json['median'] as num?)?.toDouble(),
      minHarga: (json['min_harga'] as num?)?.toDouble(),
      maxHarga: (json['max_harga'] as num?)?.toDouble(),
      jumlahLaporan: (json['jumlah_laporan'] as num?)?.toInt() ?? 0,
    );
  }
}

/// Respons lengkap grafik tren harga harian 7 atau 14 hari.
class PriceTrendModel {
  const PriceTrendModel({
    required this.commodityId,
    required this.commodityNama,
    required this.satuanBaku,
    required this.wilayah,
    required this.days,
    required this.data,
  });

  final int commodityId;
  final String commodityNama;
  final String satuanBaku;
  final String wilayah;
  final int days;
  final List<TrendPointModel> data;

  bool get hasAnyPricePoint => data.any((point) => point.median != null);

  factory PriceTrendModel.fromJson(Map<String, dynamic> json) {
    final rawData = json['data'] as List<dynamic>? ?? const [];
    return PriceTrendModel(
      commodityId: (json['commodity_id'] as num).toInt(),
      commodityNama: (json['commodity_nama'] ?? '').toString(),
      satuanBaku: (json['satuan_baku'] ?? 'kg').toString(),
      wilayah: (json['wilayah'] ?? '').toString(),
      days: (json['days'] as num?)?.toInt() ?? 7,
      data: rawData
          .map((e) => TrendPointModel.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

/// Respons perbandingan median pasar tradisional aplikasi vs PIHPS (`GET /api/v1/prices/compare`).
class PihpsComparisonModel {
  const PihpsComparisonModel({
    required this.commodityId,
    required this.commodityNama,
    required this.satuanBaku,
    required this.wilayah,
    required this.tanggalDiminta,
    required this.jumlahLaporanPasarTradisional,
    required this.isFallback,
    this.medianAplikasi,
    this.hargaPihps,
    this.tanggalRujukanPihps,
    this.selisihNominal,
    this.selisihPersen,
    this.catatan,
  });

  final int commodityId;
  final String commodityNama;
  final String satuanBaku;
  final String wilayah;
  final DateTime tanggalDiminta;
  final double? medianAplikasi;
  final int jumlahLaporanPasarTradisional;
  final double? hargaPihps;
  final DateTime? tanggalRujukanPihps;
  final bool isFallback;
  final double? selisihNominal;
  final double? selisihPersen;
  final String? catatan;

  factory PihpsComparisonModel.fromJson(Map<String, dynamic> json) {
    return PihpsComparisonModel(
      commodityId: (json['commodity_id'] as num).toInt(),
      commodityNama: (json['commodity_nama'] ?? '').toString(),
      satuanBaku: (json['satuan_baku'] ?? 'kg').toString(),
      wilayah: (json['wilayah'] ?? '').toString(),
      tanggalDiminta:
          DateTime.tryParse(json['tanggal_diminta']?.toString() ?? '') ??
              DateTime.now(),
      medianAplikasi: (json['median_aplikasi'] as num?)?.toDouble(),
      jumlahLaporanPasarTradisional:
          (json['jumlah_laporan_pasar_tradisional'] as num?)?.toInt() ?? 0,
      hargaPihps: (json['harga_pihps'] as num?)?.toDouble(),
      tanggalRujukanPihps: json['tanggal_rujukan_pihps'] != null
          ? DateTime.tryParse(json['tanggal_rujukan_pihps'].toString())
          : null,
      isFallback: json['is_fallback'] == true,
      selisihNominal: (json['selisih_nominal'] as num?)?.toDouble(),
      selisihPersen: (json['selisih_persen'] as num?)?.toDouble(),
      catatan: json['catatan']?.toString(),
    );
  }
}
