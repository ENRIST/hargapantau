import '../core/api_client.dart';
import '../models/commodity_model.dart';
import '../models/market_model.dart';

/// Repository master data komoditas dan pasar/warung per wilayah baku.
class MasterRepository {
  MasterRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<List<CommodityModel>> fetchCommodities({
    bool includeInactive = false,
  }) async {
    final response = await _apiClient.get<List<dynamic>>(
      '/commodities',
      queryParameters: includeInactive ? {'include_inactive': true} : null,
    );
    final list = response.data ?? const [];
    return list
        .map((e) => CommodityModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<MarketModel>> fetchMarkets({
    String? area,
    bool includeInactive = false,
  }) async {
    final query = <String, dynamic>{};
    if (area != null && area.trim().isNotEmpty) {
      query['area'] = area.trim();
    }
    if (includeInactive) {
      query['include_inactive'] = true;
    }

    final response = await _apiClient.get<List<dynamic>>(
      '/markets',
      queryParameters: query.isEmpty ? null : query,
    );
    final list = response.data ?? const [];
    return list
        .map((e) => MarketModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}
