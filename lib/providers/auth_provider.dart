import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/user_model.dart';

class AuthProvider extends ChangeNotifier {
  final _supabase = Supabase.instance.client;
  UserModel? _user;
  bool _isLoading = false;
  String? _error;

  UserModel? get user => _user;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get isAuthenticated => _user != null;
  String? get currentUserId => _supabase.auth.currentUser?.id;

  AuthProvider() {
    _init();
  }

  void _init() {
    _supabase.auth.onAuthStateChange.listen((event) {
      if (event.event == AuthChangeEvent.signedIn) {
        _fetchProfile();
      } else if (event.event == AuthChangeEvent.signedOut) {
        _user = null;
        notifyListeners();
      }
    });

    if (_supabase.auth.currentUser != null) {
      _fetchProfile();
    }
  }

  Future<void> _fetchProfile() async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) return;

      final response = await _supabase
          .from('profiles')
          .select()
          .eq('id', userId)
          .single();

      _user = UserModel.fromMap({
        ...response,
        'email': _supabase.auth.currentUser?.email ?? '',
      });
      notifyListeners();
    } catch (e) {
      debugPrint('Profile fetch error: $e');
    }
  }

  Future<String?> signUp({
    required String email,
    required String password,
    required String fullName,
    required String phone,
    required String role,
    Map<String, dynamic>? additionalData,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final response = await _supabase.auth.signUp(
        email: email,
        password: password,
        data: {'full_name': fullName, 'role': role, 'phone': phone},
      );

      if (response.user != null) {
        await _supabase.from('profiles').insert({
          'id': response.user!.id,
          'role': role,
          'full_name': fullName,
          'phone': phone,
        });

        if (role == 'customer' && additionalData != null) {
          await _supabase.from('customers').insert({
            'id': response.user!.id,
            ...additionalData,
          });
        } else if (role == 'seller' && additionalData != null) {
          await _supabase.from('shops').insert({
            'seller_id': response.user!.id,
            ...additionalData,
          });
        } else if (role == 'delivery_partner' && additionalData != null) {
          await _supabase.from('delivery_partners').insert({
            'id': response.user!.id,
            ...additionalData,
          });
        }

        await _fetchProfile();
        _isLoading = false;
        notifyListeners();
        return null;
      }
    } on AuthException catch (e) {
      _error = e.message;
    } catch (e) {
      _error = 'Registration failed. Please try again.';
    }

    _isLoading = false;
    notifyListeners();
    return _error;
  }

  Future<String?> signIn({
    required String email,
    required String password,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await _supabase.auth.signInWithPassword(email: email, password: password);
      await _fetchProfile();
      _isLoading = false;
      notifyListeners();
      return null;
    } on AuthException catch (e) {
      _error = e.message;
    } catch (e) {
      _error = 'Login failed. Please try again.';
    }

    _isLoading = false;
    notifyListeners();
    return _error;
  }

  Future<void> signOut() async {
    await _supabase.auth.signOut();
    _user = null;
    notifyListeners();
  }
}
