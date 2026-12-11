import 'package:flutter/foundation.dart';

import '../core/api_client.dart';
import '../core/constants.dart';
import '../models/price_summary_model.dart';
import '../repositories/price_repository.dart';

/// Provider Dashboard harga acuan (median 7 hari) dan grafik tren 7/14 hari.
class PriceProvider extends ChangeNotifier {
  PriceProvider(this._repository);

  final PriceRepository _repository;

  int? _selectedCommodityId;
  String _selectedArea = AppConstants.wilayahBaku.first;
  int _selectedDays = 7;

  PriceSummaryModel? _summary;
  PriceTrendModel? _trend;
  bool _isLoading = false;
  String? _errorMessage;

  int? get selectedCommodityId => _selectedCommodityId;
  String get selectedArea => _selectedArea;
  int get selectedDays => _selectedDays;
  PriceSummaryModel? get summary => _summary;
  PriceTrendModel? get trend => _trend;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<void> loadDashboardData({
    int? commodityId,
    String? area,
    int? days,
  }) async {
    if (commodityId != null) _selectedCommodityId = commodityId;
    if (area != null) _selectedArea = area;
    if (days != null) _selectedDays = days;

    if (_selectedCommodityId == null) return;

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final results = await Future.wait([
        _repository.fetchPriceSummary(
          commodityId: _selectedCommodityId!,
          area: _selectedArea,
        ),
        _repository.fetchPriceTrend(
          commodityId: _selectedCommodityId!,
          area: _selectedArea,
          days: _selectedDays,
        ),
      ]);
      _summary = results[0] as PriceSummaryModel;
      _trend = results[1] as PriceTrendModel;
    } on ApiException catch (e) {
      _errorMessage = e.detailedMessage;
    } catch (_) {
      _errorMessage = 'Gagal memuat data harga acuan dan tren.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void reset() {
    _selectedCommodityId = null;
    _selectedArea = AppConstants.wilayahBaku.first;
    _selectedDays = 7;
    _summary = null;
    _trend = null;
    _errorMessage = null;
    notifyListeners();
  }
}
