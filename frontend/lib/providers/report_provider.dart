import 'package:flutter/foundation.dart';

import '../core/api_client.dart';
import '../models/report_model.dart';
import '../repositories/report_repository.dart';

/// Provider pelaporan harga warga, riwayat pribadi, dan moderasi antrean flagged (admin).
class ReportProvider extends ChangeNotifier {
  ReportProvider(this._repository);

  final ReportRepository _repository;

  List<ReportModel> _myReports = const [];
  bool _isLoadingHistory = false;
  bool _isSubmitting = false;
  String? _historyError;
  String? _submitError;
  ReportModel? _lastSubmittedReport;

  // State khusus moderasi admin (/admin/flagged)
  List<FlaggedReportModel> _flaggedReports = const [];
  bool _isLoadingFlagged = false;
  String? _flaggedError;
  bool _includeSyntheticFlagged = false;
  final Set<int> _moderatingIds = <int>{};
  String? _moderationError;

  List<ReportModel> get myReports => _myReports;
  bool get isLoadingHistory => _isLoadingHistory;
  bool get isSubmitting => _isSubmitting;
  String? get historyError => _historyError;
  String? get submitError => _submitError;
  ReportModel? get lastSubmittedReport => _lastSubmittedReport;

  List<FlaggedReportModel> get flaggedReports => _flaggedReports;
  bool get isLoadingFlagged => _isLoadingFlagged;
  String? get flaggedError => _flaggedError;
  bool get includeSyntheticFlagged => _includeSyntheticFlagged;
  String? get moderationError => _moderationError;

  bool isModerating(int reportId) => _moderatingIds.contains(reportId);

  Future<void> loadMyReports() async {
    _isLoadingHistory = true;
    _historyError = null;
    notifyListeners();

    try {
      _myReports = await _repository.fetchMyReports();
    } on ApiException catch (e) {
      _historyError = e.detailedMessage;
    } catch (_) {
      _historyError = 'Gagal memuat riwayat laporan Anda.';
    } finally {
      _isLoadingHistory = false;
      notifyListeners();
    }
  }

  Future<ReportModel?> submitReport({
    required int commodityId,
    required int marketId,
    required double hargaInput,
    required String satuanInput,
    required DateTime tanggalAmati,
  }) async {
    _isSubmitting = true;
    _submitError = null;
    _lastSubmittedReport = null;
    notifyListeners();

    try {
      final created = await _repository.submitReport(
        commodityId: commodityId,
        marketId: marketId,
        hargaInput: hargaInput,
        satuanInput: satuanInput,
        tanggalAmati: tanggalAmati,
      );
      _lastSubmittedReport = created;
      _myReports = [created, ..._myReports];
      return created;
    } on ApiException catch (e) {
      _submitError = e.detailedMessage;
      return null;
    } catch (_) {
      _submitError = 'Gagal mengirim laporan harga. Silakan coba lagi.';
      return null;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  Future<void> loadFlaggedReports({bool? includeSynthetic}) async {
    if (includeSynthetic != null) {
      _includeSyntheticFlagged = includeSynthetic;
    }

    _isLoadingFlagged = true;
    _flaggedError = null;
    _moderationError = null;
    notifyListeners();

    try {
      _flaggedReports = await _repository.fetchFlaggedReports(
        includeSynthetic: _includeSyntheticFlagged,
      );
    } on ApiException catch (e) {
      _flaggedError = e.detailedMessage;
    } catch (_) {
      _flaggedError = 'Gagal memuat antrean laporan flagged.';
    } finally {
      _isLoadingFlagged = false;
      notifyListeners();
    }
  }

  Future<bool> moderateReport({
    required int reportId,
    required String status,
  }) async {
    _moderatingIds.add(reportId);
    _moderationError = null;
    notifyListeners();

    try {
      await _repository.moderateReport(reportId: reportId, status: status);
      _flaggedReports =
          _flaggedReports.where((item) => item.id != reportId).toList();
      return true;
    } on ApiException catch (e) {
      _moderationError = e.detailedMessage;
      return false;
    } catch (_) {
      _moderationError = 'Gagal memperbarui status moderasi laporan.';
      return false;
    } finally {
      _moderatingIds.remove(reportId);
      notifyListeners();
    }
  }

  void clearSubmitState() {
    _submitError = null;
    _lastSubmittedReport = null;
    notifyListeners();
  }

  void reset() {
    _myReports = const [];
    _historyError = null;
    _submitError = null;
    _lastSubmittedReport = null;
    _flaggedReports = const [];
    _flaggedError = null;
    _moderationError = null;
    _includeSyntheticFlagged = false;
    _moderatingIds.clear();
    notifyListeners();
  }
}
