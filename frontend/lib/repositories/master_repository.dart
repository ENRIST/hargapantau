import '../core/api_client.dart';
import '../models/commodity_model.dart';
import '../models/market_model.dart';

/// Repository master data komoditas dan pasar/warung (baca + CRUD admin).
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

  Future<CommodityModel> createCommodity({
    required String nama,
    required String satuanBaku,
  }) async {
    final response = await _apiClient.post<Map<String, dynamic>>(
      '/commodities',
      data: {
        'nama': nama.trim(),
        'satuan_baku': satuanBaku,
      },
    );
    return CommodityModel.fromJson(response.data!);
  }

  Future<CommodityModel> updateCommodity({
    required int id,
    required String nama,
    required String satuanBaku,
    required bool isActive,
  }) async {
    final response = await _apiClient.put<Map<String, dynamic>>(
      '/commodities/$id',
      data: {
        'nama': nama.trim(),
        'satuan_baku': satuanBaku,
        'is_active': isActive,
      },
    );
    return CommodityModel.fromJson(response.data!);
  }

  Future<void> deactivateCommodity(int id) async {
    await _apiClient.delete<Map<String, dynamic>>('/commodities/$id');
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

  Future<MarketModel> createMarket({
    required String nama,
    required String wilayah,
    required String jenisTempat,
  }) async {
    final response = await _apiClient.post<Map<String, dynamic>>(
      '/markets',
      data: {
        'nama': nama.trim(),
        'wilayah': wilayah,
        'jenis_tempat': jenisTempat,
      },
    );
    return MarketModel.fromJson(response.data!);
  }

  Future<MarketModel> updateMarket({
    required int id,
    required String nama,
    required String wilayah,
    required String jenisTempat,
    required bool isActive,
  }) async {
    final response = await _apiClient.put<Map<String, dynamic>>(
      '/markets/$id',
      data: {
        'nama': nama.trim(),
        'wilayah': wilayah,
        'jenis_tempat': jenisTempat,
        'is_active': isActive,
      },
    );
    return MarketModel.fromJson(response.data!);
  }

  Future<void> deactivateMarket(int id) async {
    await _apiClient.delete<Map<String, dynamic>>('/markets/$id');
  }
}
