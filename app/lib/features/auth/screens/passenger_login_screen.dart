import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../state/auth_provider.dart';

class PassengerLoginScreen extends StatelessWidget {
  const PassengerLoginScreen({super.key});

  Future<void> _googleSubmit(BuildContext context) async {
    final auth = context.read<AuthProvider>();
    final success = await auth.loginWithGoogle();

    if (!context.mounted || success) {
      return;
    }

    final error = auth.error;
    if (error != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Hành khách')),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Icon(Icons.account_circle, size: 72),
                const SizedBox(height: 16),
                Text(
                  'Đăng nhập hành khách',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 8),
                const Text(
                  'Sử dụng tài khoản Google để đăng nhập Railbite.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                FilledButton.icon(
                  onPressed: auth.isBusy ? null : () => _googleSubmit(context),
                  icon: auth.isBusy
                      ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.account_circle),
                  label: Text(
                    auth.isBusy
                        ? 'Đang đăng nhập...'
                        : 'Đăng nhập với Google',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
