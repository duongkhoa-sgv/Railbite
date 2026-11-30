import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/state_views.dart';
import '../data/delivery_persons_api.dart';
import '../models/delivery_person.dart';

class RestaurantDeliveryPersonsScreen extends StatefulWidget {
  const RestaurantDeliveryPersonsScreen({super.key});

  @override
  State<RestaurantDeliveryPersonsScreen> createState() =>
      _RestaurantDeliveryPersonsScreenState();
}

enum _DeliveryAction { edit, resetPassword, deactivate, activate }

class _RestaurantDeliveryPersonsScreenState
    extends State<RestaurantDeliveryPersonsScreen> {
  final _api = DeliveryPersonsApi();
  late Future<List<DeliveryPerson>> _future;

  @override
  void initState() {
    super.initState();
    _future = _api.getAll();
  }

  void _reload() {
    setState(() {
      _future = _api.getAll();
    });
  }

  Future<void> _refresh() async {
    _reload();
    await _future;
  }

  void _showMessage(String message) {
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _create() async {
    final created = await showDialog<bool>(
      context: context,
      builder: (_) => DeliveryPersonFormDialog(api: _api),
    );
    if (created == true) {
      _reload();
      _showMessage('Đã tạo tài khoản giao hàng.');
    }
  }

  Future<void> _edit(DeliveryPerson deliveryPerson) async {
    final updated = await showDialog<bool>(
      context: context,
      builder: (_) => DeliveryPersonFormDialog(
        api: _api,
        initial: deliveryPerson,
      ),
    );
    if (updated == true) {
      _reload();
      _showMessage('Đã cập nhật tài khoản giao hàng.');
    }
  }

  Future<void> _resetPassword(DeliveryPerson deliveryPerson) async {
    final reset = await showDialog<bool>(
      context: context,
      builder: (_) => ResetDeliveryPasswordDialog(
        api: _api,
        deliveryPerson: deliveryPerson,
      ),
    );
    if (reset == true) {
      _showMessage('Đã đặt lại mật khẩu giao hàng.');
    }
  }

  Future<void> _toggleActive(DeliveryPerson deliveryPerson) async {
    if (deliveryPerson.isActive) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Khóa tài khoản?'),
          content: Text(
            '${deliveryPerson.name} sẽ không thể đăng nhập cho đến khi được mở lại.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Hủy'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Khóa'),
            ),
          ],
        ),
      );
      if (confirmed != true) {
        return;
      }
    }

    try {
      await _api.setActive(
        id: deliveryPerson.id,
        isActive: !deliveryPerson.isActive,
      );
      _reload();
      _showMessage(
        deliveryPerson.isActive
            ? 'Đã khóa tài khoản giao hàng.'
            : 'Đã mở khóa tài khoản giao hàng.',
      );
    } catch (error) {
      _showMessage(deliveryApiError(error));
    }
  }

  Future<void> _handleAction(
    _DeliveryAction action,
    DeliveryPerson deliveryPerson,
  ) async {
    switch (action) {
      case _DeliveryAction.edit:
        await _edit(deliveryPerson);
        return;
      case _DeliveryAction.resetPassword:
        await _resetPassword(deliveryPerson);
        return;
      case _DeliveryAction.deactivate:
        await _toggleActive(deliveryPerson);
        return;
      case _DeliveryAction.activate:
        await _toggleActive(deliveryPerson);
        return;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tài khoản giao hàng'),
        actions: [
          IconButton(
            tooltip: 'Tải lại',
            onPressed: _reload,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: 'Thêm tài khoản',
        onPressed: _create,
        child: const Icon(Icons.add),
      ),
      body: FutureBuilder<List<DeliveryPerson>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return ErrorState(
              icon: Icons.error_outline,
              message: deliveryApiError(snapshot.error!),
              onRetry: _reload,
            );
          }

          final deliveryPersons = snapshot.data ?? const <DeliveryPerson>[];
          if (deliveryPersons.isEmpty) {
            return EmptyState(
              icon: Icons.delivery_dining,
              message: 'Chưa có tài khoản giao hàng.',
              actionLabel: 'Tạo tài khoản',
              onAction: _create,
            );
          }

          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
              physics: const AlwaysScrollableScrollPhysics(),
              itemCount: deliveryPersons.length,
              itemBuilder: (context, index) {
                final deliveryPerson = deliveryPersons[index];
                final colors = Theme.of(context).colorScheme;
                final text = Theme.of(context).textTheme;
                final active = deliveryPerson.isActive;

                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    child: Row(
                      children: [
                        CircleAvatar(
                          backgroundColor: active
                              ? colors.primaryContainer
                              : colors.surfaceContainerHighest,
                          foregroundColor: active
                              ? colors.onPrimaryContainer
                              : colors.onSurfaceVariant,
                          child: Icon(
                            active
                                ? Icons.delivery_dining
                                : Icons.person_off,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      deliveryPerson.name,
                                      overflow: TextOverflow.ellipsis,
                                      style: text.titleMedium?.copyWith(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Chip(
                                    label: Text(
                                      active ? 'Hoạt động' : 'Đã khóa',
                                    ),
                                    backgroundColor: active
                                        ? colors.secondaryContainer
                                        : colors.surfaceContainerHighest,
                                    side: BorderSide.none,
                                    visualDensity: VisualDensity.compact,
                                    labelStyle: text.labelSmall?.copyWith(
                                      color: active
                                          ? colors.onSecondaryContainer
                                          : colors.onSurfaceVariant,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${deliveryPerson.email} · '
                                '${deliveryPerson.phone}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: text.bodySmall?.copyWith(
                                  color: colors.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        PopupMenuButton<_DeliveryAction>(
                      onSelected: (action) =>
                          _handleAction(action, deliveryPerson),
                      itemBuilder: (context) => [
                        const PopupMenuItem(
                          value: _DeliveryAction.edit,
                          child: Text('Sửa thông tin'),
                        ),
                        const PopupMenuItem(
                          value: _DeliveryAction.resetPassword,
                          child: Text('Đặt lại mật khẩu'),
                        ),
                        PopupMenuItem(
                          value: deliveryPerson.isActive
                              ? _DeliveryAction.deactivate
                              : _DeliveryAction.activate,
                          child: Text(
                            deliveryPerson.isActive ? 'Khóa' : 'Mở khóa',
                          ),
                        ),
                      ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}

class DeliveryPersonFormDialog extends StatefulWidget {
  const DeliveryPersonFormDialog({super.key, required this.api, this.initial});

  final DeliveryPersonsApi api;
  final DeliveryPerson? initial;

  @override
  State<DeliveryPersonFormDialog> createState() =>
      _DeliveryPersonFormDialogState();
}

class _DeliveryPersonFormDialogState extends State<DeliveryPersonFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _emailController;
  late final TextEditingController _phoneController;
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  bool _busy = false;
  String? _error;

  bool get _isCreate => widget.initial == null;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.initial?.name ?? '');
    _emailController = TextEditingController(text: widget.initial?.email ?? '');
    _phoneController = TextEditingController(text: widget.initial?.phone ?? '');
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      if (_isCreate) {
        await widget.api.create(
          name: _nameController.text.trim(),
          email: _emailController.text.trim(),
          phone: _phoneController.text.trim(),
          password: _passwordController.text,
        );
      } else {
        await widget.api.update(
          id: widget.initial!.id,
          name: _nameController.text.trim(),
          email: _emailController.text.trim(),
          phone: _phoneController.text.trim(),
        );
      }

      if (!mounted) {
        return;
      }
      Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() => _error = deliveryApiError(error));
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(_isCreate ? 'Tạo tài khoản giao hàng' : 'Sửa tài khoản'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Họ tên',
                ),
                validator: (value) =>
                    (value?.trim().isEmpty ?? true) ? 'Nhập họ tên' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'Email',
                ),
                validator: (value) => (value ?? '').contains('@')
                    ? null
                    : 'Email không hợp lệ',
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'Số điện thoại',
                ),
                validator: (value) =>
                    (value?.trim().isEmpty ?? true) ? 'Nhập số điện thoại' : null,
              ),
              if (_isCreate) ...[
                const SizedBox(height: 12),
                TextFormField(
                  controller: _passwordController,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Mật khẩu',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) => (value ?? '').length < 6
                      ? 'Tối thiểu 6 ký tự'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _confirmPasswordController,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Nhập lại mật khẩu',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) => value != _passwordController.text
                      ? 'Mật khẩu nhập lại không khớp'
                      : null,
                ),
              ],
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.pop(context, false),
          child: const Text('Hủy'),
        ),
        FilledButton(
          onPressed: _busy ? null : _submit,
          child: Text(_busy ? 'Đang lưu...' : 'Lưu'),
        ),
      ],
    );
  }
}

class ResetDeliveryPasswordDialog extends StatefulWidget {
  const ResetDeliveryPasswordDialog({
    super.key,
    required this.api,
    required this.deliveryPerson,
  });

  final DeliveryPersonsApi api;
  final DeliveryPerson deliveryPerson;

  @override
  State<ResetDeliveryPasswordDialog> createState() =>
      _ResetDeliveryPasswordDialogState();
}

class _ResetDeliveryPasswordDialogState
    extends State<ResetDeliveryPasswordDialog> {
  final _formKey = GlobalKey<FormState>();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      await widget.api.resetPassword(
        id: widget.deliveryPerson.id,
        newPassword: _passwordController.text,
      );

      if (!mounted) {
        return;
      }
      Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() => _error = deliveryApiError(error));
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Đặt lại mật khẩu'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(widget.deliveryPerson.email),
              const SizedBox(height: 12),
              TextFormField(
                controller: _passwordController,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Mật khẩu mới',
                ),
                validator: (value) =>
                    (value ?? '').length < 6 ? 'Tối thiểu 6 ký tự' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _confirmPasswordController,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Nhập lại mật khẩu mới',
                ),
                validator: (value) => value != _passwordController.text
                    ? 'Mật khẩu nhập lại không khớp'
                    : null,
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.pop(context, false),
          child: const Text('Hủy'),
        ),
        FilledButton(
          onPressed: _busy ? null : _submit,
          child: Text(_busy ? 'Đang lưu...' : 'Đặt lại'),
        ),
      ],
    );
  }
}
