import 'package:flutter/foundation.dart';

import '../core/api_client.dart';
import '../models/commodity_model.dart';
import '../models/market_model.dart';
import '../repositories/master_repository.dart';

/// Provider master data untuk komoditas & pasar (warga dan CRUD admin).
class MasterProvider extends ChangeNotifier {
  MasterProvider(this._repository);

  final MasterRepository _repository;

  List<CommodityModel> _commodities = const [];
  List<MarketModel> _markets = const [];

  // State khusus CRUD admin (menyertakan data nonaktif)
  List<CommodityModel> _adminCommodities = const [];
  List<MarketModel> _adminMarkets = const [];

  bool _isLoadingCommodities = false;
  bool _isLoadingMarkets = false;
  bool _isLoadingAdminCommodities = false;
  bool _isLoadingAdminMarkets = false;
  bool _isMutatingMaster = false;

  String? _commoditiesError;
  String? _marketsError;
  String? _adminCommoditiesError;
  String? _adminMarketsError;
  String? _mutationError;
  String? _loadedArea;
  String? _adminMarketsAreaFilter;

  List<CommodityModel> get commodities => _commodities;
  List<MarketModel> get markets => _markets;
  List<CommodityModel> get adminCommodities => _adminCommodities;
  List<MarketModel> get adminMarkets => _adminMarkets;

  bool get isLoadingCommodities => _isLoadingCommodities;
  bool get isLoadingMarkets => _isLoadingMarkets;
  bool get isLoadingAdminCommodities => _isLoadingAdminCommodities;
  bool get isLoadingAdminMarkets => _isLoadingAdminMarkets;
  bool get isMutatingMaster => _isMutatingMaster;

  String? get commoditiesError => _commoditiesError;
  String? get marketsError => _marketsError;
  String? get adminCommoditiesError => _adminCommoditiesError;
  String? get adminMarketsError => _adminMarketsError;
  String? get mutationError => _mutationError;
  String? get loadedArea => _loadedArea;
  String? get adminMarketsAreaFilter => _adminMarketsAreaFilter;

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

  // ---------------------------------------------------------------------------
  // Operasi Master Komoditas Admin (FR-50, FR-52)
  // ---------------------------------------------------------------------------

  Future<void> loadAdminCommodities() async {
    _isLoadingAdminCommodities = true;
    _adminCommoditiesError = null;
    notifyListeners();

    try {
      _adminCommodities =
          await _repository.fetchCommodities(includeInactive: true);
    } on ApiException catch (e) {
      _adminCommoditiesError = e.detailedMessage;
    } catch (_) {
      _adminCommoditiesError = 'Gagal memuat master komoditas.';
    } finally {
      _isLoadingAdminCommodities = false;
      notifyListeners();
    }
  }

  Future<bool> saveCommodity({
    int? id,
    required String nama,
    required String satuanBaku,
    bool isActive = true,
  }) async {
    _isMutatingMaster = true;
    _mutationError = null;
    notifyListeners();

    try {
      if (id == null) {
        await _repository.createCommodity(nama: nama, satuanBaku: satuanBaku);
      } else {
        await _repository.updateCommodity(
          id: id,
          nama: nama,
          satuanBaku: satuanBaku,
          isActive: isActive,
        );
      }
      await loadAdminCommodities();
      await loadCommodities(forceRefresh: true);
      return true;
    } on ApiException catch (e) {
      _mutationError = e.detailedMessage;
      return false;
    } catch (_) {
      _mutationError = 'Gagal menyimpan data komoditas.';
      return false;
    } finally {
      _isMutatingMaster = false;
      notifyListeners();
    }
  }

  Future<bool> deactivateCommodity(int id) async {
    _isMutatingMaster = true;
    _mutationError = null;
    notifyListeners();

    try {
      await _repository.deactivateCommodity(id);
      await loadAdminCommodities();
      await loadCommodities(forceRefresh: true);
      return true;
    } on ApiException catch (e) {
      _mutationError = e.detailedMessage;
      return false;
    } catch (_) {
      _mutationError = 'Gagal menonaktifkan komoditas.';
      return false;
    } finally {
      _isMutatingMaster = false;
      notifyListeners();
    }
  }

  // ---------------------------------------------------------------------------
  // Operasi Master Pasar & Warung Admin (FR-51, FR-52)
  // ---------------------------------------------------------------------------

  Future<void> loadAdminMarkets({String? area}) async {
    _adminMarketsAreaFilter = area;
    _isLoadingAdminMarkets = true;
    _adminMarketsError = null;
    notifyListeners();

    try {
      _adminMarkets = await _repository.fetchMarkets(
        area: area,
        includeInactive: true,
      );
    } on ApiException catch (e) {
      _adminMarketsError = e.detailedMessage;
    } catch (_) {
      _adminMarketsError = 'Gagal memuat master pasar dan lokasi.';
    } finally {
      _isLoadingAdminMarkets = false;
      notifyListeners();
    }
  }

  Future<bool> saveMarket({
    int? id,
    required String nama,
    required String wilayah,
    required String jenisTempat,
    bool isActive = true,
  }) async {
    _isMutatingMaster = true;
    _mutationError = null;
    notifyListeners();

    try {
      if (id == null) {
        await _repository.createMarket(
          nama: nama,
          wilayah: wilayah,
          jenisTempat: jenisTempat,
        );
      } else {
        await _repository.updateMarket(
          id: id,
          nama: nama,
          wilayah: wilayah,
          jenisTempat: jenisTempat,
          isActive: isActive,
        );
      }
      await loadAdminMarkets(area: _adminMarketsAreaFilter);
      if (_loadedArea != null) {
        await loadMarketsByArea(_loadedArea!, forceRefresh: true);
      }
      return true;
    } on ApiException catch (e) {
      _mutationError = e.detailedMessage;
      return false;
    } catch (_) {
      _mutationError = 'Gagal menyimpan data pasar/lokasi.';
      return false;
    } finally {
      _isMutatingMaster = false;
      notifyListeners();
    }
  }

  Future<bool> deactivateMarket(int id) async {
    _isMutatingMaster = true;
    _mutationError = null;
    notifyListeners();

    try {
      await _repository.deactivateMarket(id);
      await loadAdminMarkets(area: _adminMarketsAreaFilter);
      if (_loadedArea != null) {
        await loadMarketsByArea(_loadedArea!, forceRefresh: true);
      }
      return true;
    } on ApiException catch (e) {
      _mutationError = e.detailedMessage;
      return false;
    } catch (_) {
      _mutationError = 'Gagal menonaktifkan pasar/lokasi.';
      return false;
    } finally {
      _isMutatingMaster = false;
      notifyListeners();
    }
  }

  void clearMutationError() {
    _mutationError = null;
    notifyListeners();
  }

  void reset() {
    _commodities = const [];
    _markets = const [];
    _adminCommodities = const [];
    _adminMarkets = const [];
    _commoditiesError = null;
    _marketsError = null;
    _adminCommoditiesError = null;
    _adminMarketsError = null;
    _mutationError = null;
    _loadedArea = null;
    _adminMarketsAreaFilter = null;
    notifyListeners();
  }
}
