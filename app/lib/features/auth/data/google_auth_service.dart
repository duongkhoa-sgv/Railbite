import 'package:google_sign_in/google_sign_in.dart';

import '../../../core/config/app_config.dart';

class GoogleAuthException implements Exception {
  GoogleAuthException(this.message);

  final String message;

  @override
  String toString() => message;
}

class GoogleAuthService {
  static bool _initialized = false;

  Future<String?> signIn() async {
    if (AppConfig.googleWebClientId.isEmpty) {
      throw GoogleAuthException('Chưa cấu hình Google Web Client ID.');
    }

    try {
      if (!_initialized) {
        await GoogleSignIn.instance.initialize(
          serverClientId: AppConfig.googleWebClientId,
        );
        _initialized = true;
      }

      final account = await GoogleSignIn.instance.authenticate();
      final idToken = account.authentication.idToken;
      if (idToken == null || idToken.isEmpty) {
        throw GoogleAuthException('Không lấy được Google ID token.');
      }
      return idToken;
    } on GoogleSignInException catch (error) {
      if (error.code == GoogleSignInExceptionCode.canceled) {
        return null;
      }
      throw GoogleAuthException(_message(error));
    }
  }

  Future<void> signOut() async {
    if (!_initialized) {
      return;
    }

    try {
      await GoogleSignIn.instance.signOut();
    } catch (_) {
      return;
    }
  }

  String _message(GoogleSignInException error) {
    switch (error.code) {
      case GoogleSignInExceptionCode.clientConfigurationError:
        return 'Cấu hình Google Sign-In chưa đúng (package/SHA-1/Client ID).';
      case GoogleSignInExceptionCode.providerConfigurationError:
        return 'Google Play Services chưa sẵn sàng hoặc bị cấu hình sai.';
      case GoogleSignInExceptionCode.uiUnavailable:
        return 'Không mở được giao diện đăng nhập Google.';
      case GoogleSignInExceptionCode.interrupted:
        return 'Đăng nhập Google bị gián đoạn. Thử lại.';
      case GoogleSignInExceptionCode.userMismatch:
        return 'Tài khoản Google không khớp. Thử đăng xuất và đăng nhập lại.';
      case GoogleSignInExceptionCode.canceled:
        return 'Đã hủy đăng nhập Google.';
      case GoogleSignInExceptionCode.unknownError:
        return error.description ?? 'Đăng nhập Google thất bại.';
    }
  }
}
