import 'package:flutter/foundation.dart';
import '../models/user_model.dart';
import '../services/auth_services.dart';

class AppState extends ChangeNotifier {
  UserModel? _currentUser;
  UserModel? get currentUser => _currentUser;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  Future<void> login(String email, String password) async {
    _isLoading = true;
    notifyListeners();

    try {
      _currentUser = await AuthService().loginUser(email, password);
    } catch (e) {
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> logout() async {
    await AuthService().logout();
    _currentUser = null;
    notifyListeners();
  }
}
