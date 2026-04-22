// lib/services/todo_provider.dart

import 'package:flutter/foundation.dart';
import '../models/todo_model.dart';
import 'firestore_service.dart';

enum FilterType { all, pending, completed }

class TodoProvider extends ChangeNotifier {
  final FirestoreService _firestoreService = FirestoreService();

  List<Todo> _todos = [];
  FilterType _currentFilter = FilterType.all;
  TodoCategory? _selectedCategory;
  String _searchQuery = '';
  bool _isLoading = false;
  String? _error;

  // Getters
  List<Todo> get todos => _filterTodos();
  FilterType get currentFilter => _currentFilter;
  TodoCategory? get selectedCategory => _selectedCategory;
  String get searchQuery => _searchQuery;
  bool get isLoading => _isLoading;
  String? get error => _error;

  int get totalCount => _todos.length;
  int get completedCount => _todos.where((t) => t.isCompleted).length;
  int get pendingCount => _todos.where((t) => !t.isCompleted).length;

  // Stream subscription setup
  Stream<List<Todo>> getTodosStream() {
    return _firestoreService.getTodosStream();
  }

  void setTodos(List<Todo> todos) {
    _todos = todos;
    notifyListeners();
  }

  List<Todo> _filterTodos() {
    List<Todo> filtered = List.from(_todos);

    // Filter by status
    switch (_currentFilter) {
      case FilterType.pending:
        filtered = filtered.where((t) => !t.isCompleted).toList();
        break;
      case FilterType.completed:
        filtered = filtered.where((t) => t.isCompleted).toList();
        break;
      case FilterType.all:
        break;
    }

    // Filter by category
    if (_selectedCategory != null) {
      filtered =
          filtered.where((t) => t.category == _selectedCategory).toList();
    }

    // Filter by search query
    if (_searchQuery.isNotEmpty) {
      filtered = filtered
          .where((t) =>
              t.title.toLowerCase().contains(_searchQuery.toLowerCase()) ||
              t.description.toLowerCase().contains(_searchQuery.toLowerCase()))
          .toList();
    }

    return filtered;
  }

  void setFilter(FilterType filter) {
    _currentFilter = filter;
    notifyListeners();
  }

  void setCategory(TodoCategory? category) {
    _selectedCategory = category;
    notifyListeners();
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  // CRUD operations
  Future<void> addTodo(Todo todo) async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();
      await _firestoreService.addTodo(todo);
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> updateTodo(Todo todo) async {
    try {
      _error = null;
      await _firestoreService.updateTodo(todo);
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
  }

  Future<void> toggleTodo(String id, bool currentStatus) async {
    try {
      _error = null;
      await _firestoreService.toggleTodoStatus(id, !currentStatus);
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
  }

  Future<void> deleteTodo(String id) async {
    try {
      _error = null;
      await _firestoreService.deleteTodo(id);
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
  }

  Future<void> deleteCompletedTodos() async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();
      await _firestoreService.deleteCompletedTodos();
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }

 void clearData() {
    _todos = [];
    _error = null;
    notifyListeners();
  }
}

