import '../core/api_client.dart';
import '../core/constants.dart';
import '../models/report_model.dart';

/// Repository pelaporan harga warga dan moderasi admin (`/api/v1/reports/*`).
class ReportRepository {
  ReportRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<ReportModel> submitReport({
    required int commodityId,
    required int marketId,
    required double hargaInput,
    required String satuanInput,
    required DateTime tanggalAmati,
  }) async {
    final response = await _apiClient.post<Map<String, dynamic>>(
      '/reports',
      data: {
        'commodity_id': commodityId,
        'market_id': marketId,
        'harga_input': hargaInput,
        'satuan_input': satuanInput,
        'tanggal_amati': AppFormatters.apiDate(tanggalAmati),
      },
    );
    return ReportModel.fromJson(response.data!);
  }

  Future<List<ReportModel>> fetchMyReports() async {
    final response = await _apiClient.get<List<dynamic>>('/reports/mine');
    final list = response.data ?? const [];
    return list
        .map((e) => ReportModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<FlaggedReportModel>> fetchFlaggedReports({
    bool includeSynthetic = false,
  }) async {
    final response = await _apiClient.get<List<dynamic>>(
      '/reports/flagged',
      queryParameters: includeSynthetic ? {'include_synthetic': true} : null,
    );
    final list = response.data ?? const [];
    return list
        .map((e) => FlaggedReportModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<ReportModel> moderateReport({
    required int reportId,
    required String status,
  }) async {
    final response = await _apiClient.patch<Map<String, dynamic>>(
      '/reports/$reportId',
      data: {'status': status},
    );
    return ReportModel.fromJson(response.data!);
  }
}
