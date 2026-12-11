import 'package:flutter/foundation.dart';

import '../core/api_client.dart';
import '../models/commodity_model.dart';
import '../models/market_model.dart';
import '../repositories/master_repository.dart';

/// Provider master data untuk daftar komoditas dan daftar pasar/warung per wilayah.
class MasterProvider extends ChangeNotifier {
  MasterProvider(this._repository);

  final MasterRepository _repository;

  List<CommodityModel> _commodities = const [];
  List<MarketModel> _markets = const [];

  bool _isLoadingCommodities = false;
  bool _isLoadingMarkets = false;
  String? _commoditiesError;
  String? _marketsError;
  String? _loadedArea;

  List<CommodityModel> get commodities => _commodities;
  List<MarketModel> get markets => _markets;
  bool get isLoadingCommodities => _isLoadingCommodities;
  bool get isLoadingMarkets => _isLoadingMarkets;
  String? get commoditiesError => _commoditiesError;
  String? get marketsError => _marketsError;
  String? get loadedArea => _loadedArea;

  Future<void> loadCommodities({bool forceRefresh = false}) async {
    if (!forceRefresh && _commodities.isNotEmpty) return;

    _isLoadingCommodities = true;
    _commoditiesError = null;
    notifyListeners();

    try {
      _commodities = await _repository.fetchCommodities();
    } on ApiException catch (e) {
      _commoditiesError = e.detailedMessage;
    } catch (_) {
      _commoditiesError = 'Gagal memuat daftar komoditas.';
    } finally {
      _isLoadingCommodities = false;
      notifyListeners();
    }
  }

  Future<void> loadMarketsByArea(String area, {bool forceRefresh = false}) async {
    if (!forceRefresh && _loadedArea == area && _markets.isNotEmpty) return;

    _isLoadingMarkets = true;
    _marketsError = null;
    _loadedArea = area;
    _markets = const [];
    notifyListeners();

    try {
      _markets = await _repository.fetchMarkets(area: area);
    } on ApiException catch (e) {
      _marketsError = e.detailedMessage;
    } catch (_) {
      _marketsError = 'Gagal memuat daftar pasar untuk wilayah $area.';
    } finally {
      _isLoadingMarkets = false;
      notifyListeners();
    }
  }

  void reset() {
    _commodities = const [];
    _markets = const [];
    _commoditiesError = null;
    _marketsError = null;
    _loadedArea = null;
    notifyListeners();
  }
}
