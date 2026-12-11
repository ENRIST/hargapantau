import '../core/api_client.dart';
import '../models/price_summary_model.dart';

/// Repository harga acuan (median 7 hari) dan grafik tren harian (7/14 hari).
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
}
