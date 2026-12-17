import 'package:firebase_auth/firebase_auth.dart';
import 'package:pharmacy/viewmodels/base_view_model.dart';

class LoginViewModel extends BaseViewModel {
  LoginViewModel({FirebaseAuth? auth}) : _auth = auth ?? FirebaseAuth.instance;

  final FirebaseAuth _auth;
  bool _obscurePassword = true;

  bool get obscurePassword => _obscurePassword;

  void togglePasswordVisibility() {
    _obscurePassword = !_obscurePassword;
    notifyListeners();
  }

  Future<String?> login({required String email, required String password}) async {
    try {
      setLoading(true);
      setError(null);
      await _auth.signInWithEmailAndPassword(email: email.trim(), password: password);
      return null;
    } on FirebaseAuthException catch (e) {
      final message = _mapAuthError(e);
      setError(message);
      return message;
    } catch (_) {
      const message = 'حدث خطأ غير متوقع. حاول مرة أخرى.';
      setError(message);
      return message;
    } finally {
      setLoading(false);
    }
  }

  String _mapAuthError(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-credential':
      case 'wrong-password':
      case 'user-not-found':
      case 'invalid-email':
        return 'البريد الإلكتروني أو كلمة المرور غير صحيحة.';
      case 'user-disabled':
        return 'هذا الحساب معطّل. تواصل مع المسؤول.';
      case 'network-request-failed':
        return 'تعذر الاتصال بالإنترنت. تحقق من الشبكة وحاول مرة أخرى.';
      case 'too-many-requests':
        return 'تمت محاولات كثيرة. انتظر قليلًا ثم حاول مجددًا.';
      default:
        return 'تعذر تسجيل الدخول (${e.code}).';
    }
  }
}
