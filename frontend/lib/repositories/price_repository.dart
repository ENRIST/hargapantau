import '../core/api_client.dart';
import '../core/constants.dart';
import '../models/price_summary_model.dart';

/// Repository harga acuan (median 7 hari), grafik tren harian (7/14 hari), & banding PIHPS.
class PriceRepository {
  PriceRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<PriceSummaryModel> fetchPriceSummary({
    required int commodityId,
    required String area,
  }) async {
    final response = await _apiClient.get<Map<String, dynamic>>(
      '/prices',
      queryParameters: {
        'commodity': commodityId,
        'area': area,
      },
    );
    return PriceSummaryModel.fromJson(response.data!);
  }

  Future<PriceTrendModel> fetchPriceTrend({
    required int commodityId,
    required String area,
    required int days,
  }) async {
    final response = await _apiClient.get<Map<String, dynamic>>(
      '/prices/trend',
      queryParameters: {
        'commodity': commodityId,
        'area': area,
        'days': days,
      },
    );
    return PriceTrendModel.fromJson(response.data!);
  }

  Future<PihpsComparisonModel> fetchPihpsComparison({
    required int commodityId,
    required String area,
    DateTime? date,
  }) async {
    final query = <String, dynamic>{
      'commodity': commodityId,
      'area': area,
    };
    if (date != null) {
      query['date'] = AppFormatters.apiDate(date);
    }

    final response = await _apiClient.get<Map<String, dynamic>>(
      '/prices/compare',
      queryParameters: query,
    );
    return PihpsComparisonModel.fromJson(response.data!);
  }
}
