import 'package:flutter/foundation.dart';

import '../core/api_client.dart';
import '../models/report_model.dart';
import '../repositories/report_repository.dart';

/// Provider pelaporan harga warga dan riwayat laporan pribadi.
class ReportProvider extends ChangeNotifier {
  ReportProvider(this._repository);

  final ReportRepository _repository;

  List<ReportModel> _myReports = const [];
  bool _isLoadingHistory = false;
  bool _isSubmitting = false;
  String? _historyError;
  String? _submitError;
  ReportModel? _lastSubmittedReport;

  List<ReportModel> get myReports => _myReports;
  bool get isLoadingHistory => _isLoadingHistory;
  bool get isSubmitting => _isSubmitting;
  String? get historyError => _historyError;
  String? get submitError => _submitError;
  ReportModel? get lastSubmittedReport => _lastSubmittedReport;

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
    notifyListeners();
  }
}
