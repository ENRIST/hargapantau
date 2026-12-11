import 'package:intl/intl.dart';

/// Konstanta domain HargaPantau (wilayah baku, faktor konversi satuan, label tempat).
class AppConstants {
  AppConstants._();

  static const String appName = 'HargaPantau';
  static const String defaultBaseUrl = 'http://127.0.0.1:8000/api/v1';

  static const List<String> wilayahBaku = [
    'Surabaya Pusat',
    'Surabaya Timur',
    'Surabaya Barat',
    'Surabaya Utara',
    'Surabaya Selatan',
    'Sidoarjo',
  ];

  static const Map<String, Map<String, double>> conversionFactors = {
    'kg': {
      '100g': 10.0,
      '250g': 4.0,
      '500g': 2.0,
      '1kg': 1.0,
    },
    'liter': {
      '250ml': 4.0,
      '500ml': 2.0,
      '1L': 1.0,
      '2L': 0.5,
    },
  };

  static const Map<String, String> jenisTempatLabels = {
    'pasar_tradisional': 'Pasar Tradisional',
    'warung': 'Warung',
    'swalayan': 'Swalayan',
  };

  /// Menghitung preview harga per satuan baku (kg/liter) secara real-time.
  static double? previewConvertedPrice({
    required double hargaInput,
    required String satuanInput,
    required String satuanBaku,
  }) {
    if (hargaInput <= 0) return null;
    final factors = conversionFactors[satuanBaku];
    if (factors == null) return null;
    final factor = factors[satuanInput];
    if (factor == null) return null;
    return double.parse((hargaInput * factor).toStringAsFixed(2));
  }

  static String labelJenisTempat(String jenis) {
    return jenisTempatLabels[jenis] ?? jenis;
  }
}

/// Utilitas pemformatan mata uang Rupiah dan tanggal dalam Bahasa Indonesia.
class AppFormatters {
  AppFormatters._();

  static final NumberFormat _rupiahFormatter = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp',
    decimalDigits: 0,
  );

  static String rupiah(num? value) {
    if (value == null) return '-';
    return _rupiahFormatter.format(value.round());
  }

  static String compactRupiah(num value) {
    if (value >= 1000000) {
      return '${(value / 1000000).toStringAsFixed(1)}jt';
    }
    if (value >= 1000) {
      final thousands = value / 1000;
      return thousands == thousands.roundToDouble()
          ? '${thousands.round()}rb'
          : '${thousands.toStringAsFixed(1)}rb';
    }
    return value.round().toString();
  }

  static String apiDate(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  static String shortDate(DateTime date) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    return '${date.day} ${months[date.month - 1]}';
  }

  static String fullDate(DateTime date) {
    return '${shortDate(date)} ${date.year}';
  }

  static String fullDateTime(DateTime? dateTime) {
    if (dateTime == null) return '-';
    final local = dateTime.toLocal();
    final hh = local.hour.toString().padLeft(2, '0');
    final mm = local.minute.toString().padLeft(2, '0');
    return '${fullDate(local)}, $hh:$mm';
  }
}
