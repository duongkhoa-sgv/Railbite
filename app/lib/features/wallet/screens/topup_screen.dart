import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../core/utils/currency.dart';
import '../../../core/widgets/state_views.dart';
import '../../auth/state/auth_provider.dart';
import '../models/wallet.dart';
import '../state/wallet_provider.dart';

class TopUpScreen extends StatefulWidget {
  const TopUpScreen({super.key});

  @override
  State<TopUpScreen> createState() => _TopUpScreenState();
}

class _TopUpScreenState extends State<TopUpScreen> {
  static const _presets = [50000, 100000, 200000, 500000];

  final _amountController = TextEditingController();

  TopUpChallenge? _challenge;
  bool _busy = false;
  String? _localError;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<WalletProvider>().load();
    });
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  int? get _amountValue {
    final raw = _amountController.text.trim();
    if (raw.isEmpty) return null;
    final value = int.tryParse(raw);
    if (value == null || value < 10000 || value > 10000000) return null;
    return value;
  }

  void _resetChallenge() {
    _challenge = null;
    _localError = null;
  }

  void _selectPreset(int value) {
    setState(() {
      _amountController.text = '$value';
      _resetChallenge();
    });
  }

  void _requireAmount() {
    setState(() => _localError = 'Số tiền nạp phải từ 10.000 đến 10.000.000.');
  }

  Future<void> _createQr() async {
    final amount = _amountValue;
    if (amount == null) {
      _requireAmount();
      return;
    }
    setState(() {
      _busy = true;
      _localError = null;
    });
    try {
      final challenge = await context.read<WalletProvider>().startQr(amount);
      if (!mounted) return;
      setState(() => _challenge = challenge);
    } catch (e) {
      if (!mounted) return;
      setState(() => _localError = _message(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _confirmQr() async {
    final challenge = _challenge;
    if (challenge == null) return;
    setState(() {
      _busy = true;
      _localError = null;
    });
    final provider = context.read<WalletProvider>();
    final ok = await provider.confirmQr(challenge.challengeId);
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok) {
      await _onSuccess(challenge.amount);
    } else {
      setState(() => _localError = provider.error ?? 'Không xác nhận được thanh toán.');
    }
  }

  Future<void> _onSuccess(num amount) async {
    await context.read<AuthProvider>().refreshProfile();
    if (!mounted) return;
    setState(() {
      _resetChallenge();
      _amountController.clear();
    });
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Nạp tiền thành công'),
        content: Text('Đã nạp ${formatVnd(amount)} vào ví qua QR.'),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  String _message(Object error) {
    if (error is DioException) {
      final data = error.response?.data;
      if (data is Map && data['detail'] is String) {
        return data['detail'] as String;
      }
    }
    return '$error';
  }

  @override
  Widget build(BuildContext context) {
    final wallet = context.watch<WalletProvider>();
    final auth = context.watch<AuthProvider>();
    final colors = Theme.of(context).colorScheme;
    final balance = wallet.wallet?.balance ?? auth.user?.walletBalance ?? 0;
    final error = _localError ?? wallet.error;

    return Scaffold(
      appBar: AppBar(title: const Text('Nạp tiền')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (_busy) const LinearProgressIndicator(),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: colors.primaryContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.account_balance_wallet_outlined,
                      color: colors.onPrimaryContainer,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Số dư hiện tại',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        formatVnd(balance),
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              color: colors.primary,
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Số tiền nạp',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final preset in _presets)
                ChoiceChip(
                  label: Text(formatVnd(preset)),
                  selected: _amountController.text == '$preset',
                  onSelected: (_) => _selectPreset(preset),
                ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _amountController,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: const InputDecoration(
              labelText: 'Hoặc nhập số tiền',
              suffixText: 'VNĐ',
              border: OutlineInputBorder(),
            ),
            onChanged: (_) {
              setState(() {
                if (_challenge != null) _resetChallenge();
              });
            },
          ),
          const SizedBox(height: 20),
          Text(
            'Thanh toán bằng QR',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 12),
          if (error != null) ...[
            InlineError(message: error),
            const SizedBox(height: 12),
          ],
          _buildQrSection(context),
          const SizedBox(height: 24),
          Divider(color: colors.outlineVariant.withValues(alpha: 0.5)),
          const SizedBox(height: 8),
          Text(
            'Lịch sử giao dịch',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 8),
          if (wallet.isLoading && wallet.transactions.isEmpty)
            const Padding(
              padding: EdgeInsets.all(16),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (wallet.transactions.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Text(
                'Chưa có giao dịch.',
                style: TextStyle(color: colors.onSurfaceVariant),
              ),
            )
          else
            for (final transaction in wallet.transactions)
              _TransactionTile(transaction: transaction),
        ],
      ),
    );
  }

  Widget _buildQrSection(BuildContext context) {
    final challenge = _challenge;
    if (challenge == null) {
      return FilledButton.icon(
        onPressed: _busy ? null : _createQr,
        icon: const Icon(Icons.qr_code_2),
        label: const Text('Tạo mã QR'),
      );
    }
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            QrImageView(
              data: challenge.qrPayload ?? '',
              version: QrVersions.auto,
              size: 220,
            ),
            const SizedBox(height: 12),
            Text(
              'Quét mã để thanh toán',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 4),
            Text(
              formatVnd(challenge.amount),
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: Theme.of(context).colorScheme.primary,
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 4),
            Text(
              'Mã GD: ${challenge.challengeId.substring(0, 8)}',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _busy
                        ? null
                        : () => setState(() => _resetChallenge()),
                    child: const Text('Hủy'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: _busy ? null : _confirmQr,
                    child: const Text('Tôi đã thanh toán'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _TransactionTile extends StatelessWidget {
  const _TransactionTile({required this.transaction});

  final WalletTransaction transaction;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final credit = transaction.isCredit;
    final color = credit ? const Color(0xFF2E7D32) : colors.error;

    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: CircleAvatar(
        backgroundColor: color.withValues(alpha: 0.12),
        child: Icon(
          credit ? Icons.arrow_downward : Icons.arrow_upward,
          color: color,
          size: 20,
        ),
      ),
      title: Text(
        transaction.description?.isNotEmpty == true
            ? transaction.description!
            : (credit ? 'Nhận tiền' : 'Thanh toán'),
      ),
      subtitle: Text(transaction.createdLabel),
      trailing: Text(
        transaction.amountLabel,
        style: TextStyle(color: color, fontWeight: FontWeight.w700),
      ),
    );
  }
}
