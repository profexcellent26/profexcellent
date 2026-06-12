import 'package:flutter/foundation.dart';
import 'package:profexcellent/features/shared/library/data/models/book_category_model.dart';
import 'package:profexcellent/features/shared/library/data/models/book_issue_model.dart';
import 'package:profexcellent/features/shared/library/data/models/book_model.dart';
import 'package:profexcellent/features/shared/library/data/models/library_settings_model.dart';
import 'package:profexcellent/features/shared/library/data/repositories/library_repository.dart';

enum LibraryUiState { idle, loading, loaded, error, empty }

class LibraryProvider extends ChangeNotifier {
  LibraryProvider(this._repo);

  final LibraryRepository _repo;

  LibraryUiState _state = LibraryUiState.idle;
  LibraryUiState get state => _state;

  String? _errorKey;
  String? get errorKey => _errorKey;

  // ── Categories ────────────────────────────────────────────────────────────────

  List<BookCategoryModel> _categories = [];
  List<BookCategoryModel> get categories => List.unmodifiable(_categories);

  Future<void> loadCategories() async {
    try {
      _categories = await _repo.fetchCategories();
      notifyListeners();
    } on LibraryRepositoryException catch (e) {
      _errorKey = e.messageKey;
      notifyListeners();
    } catch (_) {
      _errorKey = 'app.error.generic';
      notifyListeners();
    }
  }

  Future<void> createCategory(Map<String, dynamic> data) async {
    _errorKey = null;
    try {
      await _repo.createCategory(data);
      await loadCategories();
    } on LibraryRepositoryException catch (e) {
      _errorKey = e.messageKey;
      notifyListeners();
    } catch (_) {
      _errorKey = 'app.error.generic';
      notifyListeners();
    }
  }

  Future<void> updateCategory(String id, Map<String, dynamic> data) async {
    _errorKey = null;
    try {
      await _repo.updateCategory(id, data);
      await loadCategories();
    } on LibraryRepositoryException catch (e) {
      _errorKey = e.messageKey;
      notifyListeners();
    } catch (_) {
      _errorKey = 'app.error.generic';
      notifyListeners();
    }
  }

  // ── Books ─────────────────────────────────────────────────────────────────────

  List<BookModel> _books = [];
  List<BookModel> get books => List.unmodifiable(_books);

  bool _loadingMore = false;
  bool get loadingMore => _loadingMore;
  int _page = 1;
  int? _lastPage;
  static const _perPage = 20;
  bool get hasMore =>
      _lastPage != null ? _page < _lastPage! : _books.length >= _perPage;

  String? _filterSearch;
  String? _filterCategory;
  String? _filterLanguage;
  String? _filterStatus;
  bool? _filterIsDigital;

  Future<void> loadBooks({
    String? search,
    String? categoryId,
    String? language,
    String? status,
    bool? isDigital,
    bool append = false,
  }) async {
    _filterSearch = search;
    _filterCategory = categoryId;
    _filterLanguage = language;
    _filterStatus = status;
    _filterIsDigital = isDigital;
    _errorKey = null;

    if (!append) {
      _state = LibraryUiState.loading;
      _page = 1;
      notifyListeners();
    } else {
      _loadingMore = true;
      notifyListeners();
    }
    try {
      final next = append ? _page + 1 : 1;
      final r = await _repo.fetchBooks(
        search: _filterSearch,
        categoryId: _filterCategory,
        language: _filterLanguage,
        status: _filterStatus,
        isDigital: _filterIsDigital,
        page: next,
        perPage: _perPage,
      );
      _lastPage = r.lastPage;
      _page = r.currentPage ?? next;
      _books = append ? [..._books, ...r.items] : r.items;
      _state = _books.isEmpty ? LibraryUiState.empty : LibraryUiState.loaded;
    } on LibraryRepositoryException catch (e) {
      _errorKey = e.messageKey;
      _state = LibraryUiState.error;
      if (!append) _books = [];
    } catch (_) {
      _errorKey = 'app.error.generic';
      _state = LibraryUiState.error;
      if (!append) _books = [];
    }
    _loadingMore = false;
    notifyListeners();
  }

  Future<void> loadMore() async {
    if (_loadingMore || _state == LibraryUiState.loading || !hasMore) return;
    await loadBooks(
      search: _filterSearch,
      categoryId: _filterCategory,
      language: _filterLanguage,
      status: _filterStatus,
      isDigital: _filterIsDigital,
      append: true,
    );
  }

  BookModel? _selectedBook;
  BookModel? get selectedBook => _selectedBook;

  Future<void> loadBookById(String id) async {
    _state = LibraryUiState.loading;
    _errorKey = null;
    notifyListeners();
    try {
      _selectedBook = await _repo.fetchBookById(id);
      _state = LibraryUiState.loaded;
    } on LibraryRepositoryException catch (e) {
      _errorKey = e.messageKey;
      _state = LibraryUiState.error;
      _selectedBook = null;
    } catch (_) {
      _errorKey = 'app.error.generic';
      _state = LibraryUiState.error;
      _selectedBook = null;
    }
    notifyListeners();
  }

  Future<BookModel?> loadBookByQr(String qrCode) async {
    _errorKey = null;
    try {
      _selectedBook = await _repo.fetchBookByQr(qrCode);
      notifyListeners();
      return _selectedBook;
    } on LibraryRepositoryException catch (e) {
      _errorKey = e.messageKey;
      notifyListeners();
      return null;
    } catch (_) {
      _errorKey = 'app.error.generic';
      notifyListeners();
      return null;
    }
  }

  Future<void> createBook(Map<String, dynamic> data) async {
    _state = LibraryUiState.loading;
    _errorKey = null;
    notifyListeners();
    try {
      final book = await _repo.createBook(data);
      _books = [book, ..._books];
      _state = LibraryUiState.loaded;
    } on LibraryRepositoryException catch (e) {
      _errorKey = e.messageKey;
      _state = LibraryUiState.error;
    } catch (_) {
      _errorKey = 'app.error.generic';
      _state = LibraryUiState.error;
    }
    notifyListeners();
  }

  Future<void> updateBook(String id, Map<String, dynamic> data) async {
    _state = LibraryUiState.loading;
    _errorKey = null;
    notifyListeners();
    try {
      final updated = await _repo.updateBook(id, data);
      _books = _books.map((b) => b.id == id ? updated : b).toList();
      if (_selectedBook?.id == id) _selectedBook = updated;
      _state = LibraryUiState.loaded;
    } on LibraryRepositoryException catch (e) {
      _errorKey = e.messageKey;
      _state = LibraryUiState.error;
    } catch (_) {
      _errorKey = 'app.error.generic';
      _state = LibraryUiState.error;
    }
    notifyListeners();
  }

  Future<void> deleteBook(String id) async {
    _errorKey = null;
    try {
      await _repo.deleteBook(id);
      _books = _books.where((b) => b.id != id).toList();
      notifyListeners();
    } on LibraryRepositoryException catch (e) {
      _errorKey = e.messageKey;
      notifyListeners();
    } catch (_) {
      _errorKey = 'app.error.generic';
      notifyListeners();
    }
  }

  // ── Issues ────────────────────────────────────────────────────────────────────

  List<BookIssueModel> _activeIssues = [];
  List<BookIssueModel> get activeIssues => List.unmodifiable(_activeIssues);

  List<BookIssueModel> _overdueIssues = [];
  List<BookIssueModel> get overdueIssues =>
      List.unmodifiable(_overdueIssues);

  List<BookIssueModel> _borrowerHistory = [];
  List<BookIssueModel> get borrowerHistory =>
      List.unmodifiable(_borrowerHistory);

  int get overdueCount => _overdueIssues.length;

  Future<void> loadActiveIssues({
    String? borrowerId,
    String? status,
  }) async {
    _state = LibraryUiState.loading;
    _errorKey = null;
    notifyListeners();
    try {
      final r = await _repo.fetchIssues(
        status: status,
        borrowerId: borrowerId,
      );
      _activeIssues = r.items;
      _state = _activeIssues.isEmpty
          ? LibraryUiState.empty
          : LibraryUiState.loaded;
    } on LibraryRepositoryException catch (e) {
      _errorKey = e.messageKey;
      _state = LibraryUiState.error;
    } catch (_) {
      _errorKey = 'app.error.generic';
      _state = LibraryUiState.error;
    }
    notifyListeners();
  }

  Future<void> loadOverdueIssues() async {
    _state = LibraryUiState.loading;
    _errorKey = null;
    notifyListeners();
    try {
      _overdueIssues = await _repo.fetchOverdueIssues();
      _state = _overdueIssues.isEmpty
          ? LibraryUiState.empty
          : LibraryUiState.loaded;
    } on LibraryRepositoryException catch (e) {
      _errorKey = e.messageKey;
      _state = LibraryUiState.error;
    } catch (_) {
      _errorKey = 'app.error.generic';
      _state = LibraryUiState.error;
    }
    notifyListeners();
  }

  Future<void> loadBorrowerHistory(String id, String type) async {
    _state = LibraryUiState.loading;
    _errorKey = null;
    notifyListeners();
    try {
      _borrowerHistory = await _repo.fetchBorrowerHistory(id, type);
      _state = _borrowerHistory.isEmpty
          ? LibraryUiState.empty
          : LibraryUiState.loaded;
    } on LibraryRepositoryException catch (e) {
      _errorKey = e.messageKey;
      _state = LibraryUiState.error;
    } catch (_) {
      _errorKey = 'app.error.generic';
      _state = LibraryUiState.error;
    }
    notifyListeners();
  }

  Future<BookIssueModel?> issueBook(Map<String, dynamic> data) async {
    _state = LibraryUiState.loading;
    _errorKey = null;
    notifyListeners();
    try {
      final issue = await _repo.issueBook(data);
      _activeIssues = [issue, ..._activeIssues];
      _state = LibraryUiState.loaded;
      notifyListeners();
      return issue;
    } on LibraryRepositoryException catch (e) {
      _errorKey = e.messageKey;
      _state = LibraryUiState.error;
      notifyListeners();
      return null;
    } catch (_) {
      _errorKey = 'app.error.generic';
      _state = LibraryUiState.error;
      notifyListeners();
      return null;
    }
  }

  Future<BookIssueModel?> returnBook(
    String issueId,
    String condition,
    String? notes,
  ) async {
    _state = LibraryUiState.loading;
    _errorKey = null;
    notifyListeners();
    try {
      final updated = await _repo.returnBook(issueId, condition, notes);
      _activeIssues = _activeIssues
          .map((i) => i.id == issueId ? updated : i)
          .toList();
      _overdueIssues = _overdueIssues
          .where((i) => i.id != issueId)
          .toList();
      _state = LibraryUiState.loaded;
      notifyListeners();
      return updated;
    } on LibraryRepositoryException catch (e) {
      _errorKey = e.messageKey;
      _state = LibraryUiState.error;
      notifyListeners();
      return null;
    } catch (_) {
      _errorKey = 'app.error.generic';
      _state = LibraryUiState.error;
      notifyListeners();
      return null;
    }
  }

  Future<void> payFine(String issueId, double amount) async {
    _errorKey = null;
    try {
      await _repo.payFine(issueId, amount);
      _activeIssues = _activeIssues
          .map((i) => i.id == issueId
              ? BookIssueModel.fromJson({
                  'id': i.id,
                  'school_id': i.schoolId,
                  'book_id': i.bookId,
                  'borrower_id': i.borrowerId,
                  'borrower_type': i.borrowerType,
                  'issue_date': i.issueDate.toIso8601String(),
                  'due_date': i.dueDate.toIso8601String(),
                  'status': i.status,
                  'fine_amount': i.fineAmount,
                  'fine_paid': true,
                })
              : i)
          .toList();
      notifyListeners();
    } on LibraryRepositoryException catch (e) {
      _errorKey = e.messageKey;
      notifyListeners();
    } catch (_) {
      _errorKey = 'app.error.generic';
      notifyListeners();
    }
  }

  // ── Settings ──────────────────────────────────────────────────────────────────

  LibrarySettingsModel? _settings;
  LibrarySettingsModel? get settings => _settings;

  Future<void> loadSettings() async {
    try {
      _settings = await _repo.fetchSettings();
      notifyListeners();
    } on LibraryRepositoryException catch (e) {
      _errorKey = e.messageKey;
      notifyListeners();
    } catch (_) {
      _errorKey = 'app.error.generic';
      notifyListeners();
    }
  }

  Future<void> saveSettings(String schoolId, Map<String, dynamic> data) async {
    _state = LibraryUiState.loading;
    _errorKey = null;
    notifyListeners();
    try {
      await _repo.saveSettings(schoolId, data);
      await loadSettings();
      _state = LibraryUiState.loaded;
    } on LibraryRepositoryException catch (e) {
      _errorKey = e.messageKey;
      _state = LibraryUiState.error;
    } catch (_) {
      _errorKey = 'app.error.generic';
      _state = LibraryUiState.error;
    }
    notifyListeners();
  }

  // ── Report ────────────────────────────────────────────────────────────────────

  LibraryReport? _report;
  LibraryReport? get report => _report;

  Future<void> loadReport(int month, int year) async {
    _errorKey = null;
    try {
      _report = await _repo.fetchReport(month, year);
      notifyListeners();
    } catch (_) {
      notifyListeners();
    }
  }

  void resetState() {
    _state = LibraryUiState.idle;
    notifyListeners();
  }
}
