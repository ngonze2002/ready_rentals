import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../models/property_model.dart';
import '../../models/user_model.dart';
import 'auth_service.dart';

class AppProvider extends ChangeNotifier {
  final AuthService _authService = AuthService();

  UserModel? _currentUser;
  bool _isLoading = false;
  String? _error;

  PropertyFilter _activeFilter = const PropertyFilter();
  String _searchQuery = '';
  String _currentCounty = 'Nairobi';

  static const _countyPrefsKey = 'selected_county';

  AppProvider() {
    _loadSavedCounty();
  }

  Future<void> _loadSavedCounty() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_countyPrefsKey);
    if (saved != null && saved.isNotEmpty) {
      _currentCounty = saved;
      notifyListeners();
    }
  }

  //======================
  // Getters
  //======================

  AuthService get authService => _authService;

  UserModel? get currentUser => _currentUser;

  bool get isLoading => _isLoading;

  String? get error => _error;

  PropertyFilter get activeFilter => _activeFilter;

  String get searchQuery => _searchQuery;

  String get currentCounty => _currentCounty;

  bool get isLoggedIn => _currentUser != null;

  bool get isLandlord =>
      _currentUser?.role == UserRole.landlord;

  //======================
  // Loading & Errors
  //======================

  void setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  void setError(String? message) {
    _error = message;
    notifyListeners();
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }

  //======================
  // User
  //======================

  Future<void> loadUser(String uid) async {
    try {
      setLoading(true);
      clearError();

      _currentUser = await _authService.getUserProfile(uid);
    } catch (e) {
      setError(e.toString());
    } finally {
      setLoading(false);
    }
  }

  Future<void> refreshUser() async {
    final firebaseUser = _authService.currentUser;

    if (firebaseUser == null) return;

    await loadUser(firebaseUser.uid);
  }

  void setUser(UserModel user) {
    _currentUser = user;
    notifyListeners();
  }

  void updateCurrentUser(UserModel user) {
    _currentUser = user;
    notifyListeners();
  }

  void clearUser() {
    _currentUser = null;
    notifyListeners();
  }

  //======================
  // Search & Filters
  //======================

  void updateFilter(PropertyFilter filter) {
    _activeFilter = filter;
    notifyListeners();
  }

  void clearFilter() {
    _activeFilter = const PropertyFilter();
    notifyListeners();
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  void clearSearchQuery() {
    _searchQuery = '';
    notifyListeners();
  }

  void setCounty(String county) {
    _currentCounty = county;
    notifyListeners();
    SharedPreferences.getInstance().then((prefs) {
      prefs.setString(_countyPrefsKey, county);
    });
  }

  //======================
  // Authentication
  //======================

  Future<void> signOut() async {
    try {
      setLoading(true);

      await _authService.signOut();

      _currentUser = null;
      _activeFilter = const PropertyFilter();
      _searchQuery = '';
      _currentCounty = 'Nairobi';
      _error = null;
    } catch (e) {
      setError(e.toString());
    } finally {
      setLoading(false);
      notifyListeners();
    }
  }
}