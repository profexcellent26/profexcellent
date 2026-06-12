import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:profexcellent/features/shared/analytics/data/models/ai_chat_message_model.dart';
import 'package:profexcellent/features/shared/analytics/data/models/analytics_overview_model.dart';
import 'package:profexcellent/features/shared/analytics/data/models/analytics_report_model.dart';
import 'package:profexcellent/features/shared/analytics/data/repositories/analytics_repository.dart';

enum AnalyticsUiState { initial, loading, loaded, error }

class AnalyticsProvider extends ChangeNotifier {
  AnalyticsProvider(this._repository);

  final AnalyticsRepository _repository;

  AnalyticsUiState _state = AnalyticsUiState.initial;
  AnalyticsUiState get state => _state;

  String? _error;
  String? get error => _error;

  AnalyticsOverviewModel? _overview;
  AnalyticsOverviewModel? get overview => _overview;

  List<AnalyticsReportModel> _reports = [];
  List<AnalyticsReportModel> get reports => _reports;

  AnalyticsReportModel? _selectedReport;
  AnalyticsReportModel? get selectedReport => _selectedReport;

  List<AiChatMessageModel> _chatMessages = [];
  List<AiChatMessageModel> get chatMessages => _chatMessages;

  List<String> _promptSuggestions = [];
  List<String> get promptSuggestions => _promptSuggestions;

  bool _isGeneratingReport = false;
  bool get isGeneratingReport => _isGeneratingReport;

  bool _isSendingChat = false;
  bool get isSendingChat => _isSendingChat;

  bool _hasMoreReports = true;
  bool get hasMoreReports => _hasMoreReports;
  int _reportsPage = 1;
  String? _reportsStatusFilter;

  Timer? _generationPollingTimer;
  String? _activeGeneratingReportId;
  int _generationProgress = 0;
  int get generationProgress => _generationProgress;

  void reset() {
    _state = AnalyticsUiState.initial;
    _error = null;
    _overview = null;
    _reports = [];
    _selectedReport = null;
    _chatMessages = [];
    _promptSuggestions = [];
    _isGeneratingReport = false;
    _isSendingChat = false;
    _hasMoreReports = true;
    _reportsPage = 1;
    _reportsStatusFilter = null;
    _activeGeneratingReportId = null;
    _generationProgress = 0;
    _generationPollingTimer?.cancel();
    notifyListeners();
  }

  Future<void> loadOverview(String schoolId) async {
    _state = AnalyticsUiState.loading;
    _error = null;
    notifyListeners();
    try {
      _overview = await _repository.loadOverview(schoolId);
      _state = AnalyticsUiState.loaded;
    } on AnalyticsRepositoryException catch (e) {
      _error = e.messageKey;
      _state = AnalyticsUiState.error;
    } catch (_) {
      _error = 'app.error.generic';
      _state = AnalyticsUiState.error;
    }
    notifyListeners();
  }

  Future<void> loadReports(
    String schoolId, {
    bool refresh = false,
    String? status,
  }) async {
    if (refresh || status != _reportsStatusFilter) {
      _reportsPage = 1;
      _hasMoreReports = true;
      _reports = [];
      _reportsStatusFilter = status;
      notifyListeners();
    }
    if (!_hasMoreReports) return;

    try {
      final page = await _repository.loadReports(
        schoolId,
        page: _reportsPage,
        status: _reportsStatusFilter,
      );
      if (_reportsPage == 1) {
        _reports = page.items;
      } else {
        _reports = [..._reports, ...page.items];
      }
      _hasMoreReports = page.currentPage < page.lastPage;
      if (_hasMoreReports) _reportsPage++;
      notifyListeners();
    } on AnalyticsRepositoryException catch (e) {
      _error = e.messageKey;
      _state = AnalyticsUiState.error;
      notifyListeners();
    } catch (_) {
      _error = 'app.error.generic';
      _state = AnalyticsUiState.error;
      notifyListeners();
    }
  }

  Future<void> loadReportDetail(String reportId) async {
    _state = AnalyticsUiState.loading;
    _error = null;
    notifyListeners();
    try {
      _selectedReport = await _repository.loadReportDetail(reportId);
      _state = AnalyticsUiState.loaded;
    } on AnalyticsRepositoryException catch (e) {
      _error = e.messageKey;
      _state = AnalyticsUiState.error;
    } catch (_) {
      _error = 'app.error.generic';
      _state = AnalyticsUiState.error;
    }
    notifyListeners();
  }

  Future<void> generateReport({
    required String schoolId,
    required String periodType,
    String? customStartDate,
    String? customEndDate,
    List<String> focusAreas = const [],
  }) async {
    _error = null;
    _isGeneratingReport = true;
    _generationProgress = 4;
    notifyListeners();

    try {
      final reportId = await _repository.createReport(
        schoolId: schoolId,
        periodType: periodType,
        customStartDate: customStartDate,
        customEndDate: customEndDate,
        focusAreas: focusAreas,
      );
      _activeGeneratingReportId = reportId;
      _startGenerationPolling();
      await loadReports(schoolId, refresh: true, status: _reportsStatusFilter);
    } on AnalyticsRepositoryException catch (e) {
      _error = e.messageKey;
      _isGeneratingReport = false;
      _generationProgress = 0;
      notifyListeners();
    } catch (_) {
      _error = 'app.error.generic';
      _isGeneratingReport = false;
      _generationProgress = 0;
      notifyListeners();
    }
  }

  void _startGenerationPolling() {
    _generationPollingTimer?.cancel();
    _generationPollingTimer = Timer.periodic(const Duration(seconds: 2), (t) {
      if (!_isGeneratingReport) {
        t.cancel();
        return;
      }
      _generationProgress = (_generationProgress + 7).clamp(0, 96);
      final report =
          _reports.where((e) => e.id == _activeGeneratingReportId).firstOrNull;
      if (report != null && report.isReady) {
        _generationProgress = 100;
        _isGeneratingReport = false;
        t.cancel();
      } else if (report != null && report.isFailed) {
        _isGeneratingReport = false;
        _error = 'analytics.generation.failed';
        _generationProgress = 0;
        t.cancel();
      }
      notifyListeners();
    });
  }

  Future<void> markGenerationCompleted() async {
    _isGeneratingReport = false;
    _generationProgress = 0;
    _activeGeneratingReportId = null;
    _generationPollingTimer?.cancel();
    notifyListeners();
  }

  Future<void> loadChatMessages(String schoolId) async {
    try {
      _chatMessages = await _repository.loadChatMessages(schoolId);
      notifyListeners();
    } catch (_) {}
  }

  Future<void> loadPromptSuggestions(String schoolId) async {
    try {
      _promptSuggestions = await _repository.loadPromptSuggestions(schoolId);
      notifyListeners();
    } catch (_) {}
  }

  Future<void> sendChatMessage({
    required String schoolId,
    required String message,
    String? reportId,
  }) async {
    _isSendingChat = true;
    notifyListeners();
    try {
      _chatMessages = [
        ..._chatMessages,
        AiChatMessageModel(
          id: 'temp-${DateTime.now().millisecondsSinceEpoch}',
          role: 'user',
          contentMarkdown: message,
          createdAt: DateTime.now(),
        ),
      ];
      notifyListeners();
      final ai = await _repository.sendMessage(
        schoolId: schoolId,
        message: message,
        reportId: reportId,
      );
      _chatMessages = [..._chatMessages, ai];
    } on AnalyticsRepositoryException catch (e) {
      _error = e.messageKey;
    } catch (_) {
      _error = 'app.error.generic';
    }
    _isSendingChat = false;
    notifyListeners();
  }

  @override
  void dispose() {
    _generationPollingTimer?.cancel();
    super.dispose();
  }
}
