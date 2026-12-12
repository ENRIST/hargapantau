import 'package:flutter/foundation.dart';

import '../core/api_client.dart';
import '../core/constants.dart';
import '../models/price_summary_model.dart';
import '../repositories/price_repository.dart';

/// Provider Dashboard harga acuan, tren 7/14 hari, dan perbandingan PIHPS.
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

  // State khusus layar Banding PIHPS (/banding)
  int? _compareCommodityId;
  String _compareArea = AppConstants.wilayahBaku.first;
  DateTime _compareDate = DateTime.now();
  PihpsComparisonModel? _comparison;
  bool _isLoadingCompare = false;
  String? _compareError;

  int? get selectedCommodityId => _selectedCommodityId;
  String get selectedArea => _selectedArea;
  int get selectedDays => _selectedDays;
  PriceSummaryModel? get summary => _summary;
  PriceTrendModel? get trend => _trend;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  int? get compareCommodityId => _compareCommodityId;
  String get compareArea => _compareArea;
  DateTime get compareDate => _compareDate;
  PihpsComparisonModel? get comparison => _comparison;
  bool get isLoadingCompare => _isLoadingCompare;
  String? get compareError => _compareError;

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

  Future<void> loadComparison({
    int? commodityId,
    String? area,
    DateTime? date,
  }) async {
    if (commodityId != null) _compareCommodityId = commodityId;
    if (area != null) _compareArea = area;
    if (date != null) _compareDate = date;

    if (_compareCommodityId == null) return;

    _isLoadingCompare = true;
    _compareError = null;
    notifyListeners();

    try {
      _comparison = await _repository.fetchPihpsComparison(
        commodityId: _compareCommodityId!,
        area: _compareArea,
        date: _compareDate,
      );
    } on ApiException catch (e) {
      _compareError = e.detailedMessage;
    } catch (_) {
      _compareError = 'Gagal memuat perbandingan harga PIHPS.';
    } finally {
      _isLoadingCompare = false;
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

    _compareCommodityId = null;
    _compareArea = AppConstants.wilayahBaku.first;
    _compareDate = DateTime.now();
    _comparison = null;
    _compareError = null;
    notifyListeners();
  }
}
