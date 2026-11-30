import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../auth/state/auth_provider.dart';

class RoleHomePage extends StatelessWidget {
  const RoleHomePage({super.key, required this.role});

  final String role;

  String get _roleLabel {
    switch (role) {
      case 'Restaurant':
        return 'Nhà hàng';
      case 'DeliveryPerson':
        return 'Nhân viên giao hàng';
      default:
        return role;
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final name = auth.user?.name ?? '';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Railbite'),
        actions: [
          IconButton(
            tooltip: 'Đăng xuất',
            onPressed: () async {
              await auth.logout();
            },
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: SizedBox(
              width: double.infinity,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Row(
                        children: [
                          Container(
                            width: 56,
                            height: 56,
                            decoration: BoxDecoration(
                              color: colors.primaryContainer,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Icon(
                              role == 'Restaurant'
                                  ? Icons.storefront
                                  : Icons.delivery_dining,
                              color: colors.onPrimaryContainer,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  name.isEmpty
                                      ? 'Xin chào'
                                      : 'Xin chào, $name',
                                  style: text.titleLarge?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  _roleLabel,
                                  style: text.bodyMedium?.copyWith(
                                    color: colors.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  if (role == 'Restaurant') ...[
                    FilledButton.icon(
                      onPressed: () =>
                          context.push('/restaurant/delivery-persons'),
                      icon: const Icon(Icons.delivery_dining),
                      label: const Text('Quản lý tài khoản giao hàng'),
                    ),
                  ] else ...[
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          children: [
                            Icon(
                              Icons.assignment_outlined,
                              size: 48,
                              color: colors.primary,
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'Nhiệm vụ giao hàng',
                              style: text.titleMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Nhiệm vụ sẽ hiển thị tại đây khi nhà hàng '
                              'giao việc cho bạn.',
                              textAlign: TextAlign.center,
                              style: text.bodyMedium?.copyWith(
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
