import 'package:material_ui/material_ui.dart';
import '../../../core/widgets/state_views.dart';
import '../data/cart_wallet_api.dart';
import '../models/cart_wallet.dart';

class WalletScreen extends StatefulWidget {
  const WalletScreen({super.key});
  @override
  State<WalletScreen> createState() => _WalletScreenState();
}
class _WalletScreenState extends State<WalletScreen> {
  final _api = CartWalletApi();
  final _amount = TextEditingController();
  late Future<(num, List<WalletTransaction>)> _future;
  bool _busy = false;
  Future<(num, List<WalletTransaction>)> _load() async => (await _api.balance(), await _api.transactions());
  @override
  void initState() { super.initState(); _future = _load(); }
  void _reload() => setState(() => _future = _load());
  @override
  void dispose() { _amount.dispose(); super.dispose(); }
  Future<void> _topUp() async {
    final amount = int.tryParse(_amount.text.trim());
    if (amount == null || amount <= 0 || amount > 10000000) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Nhập số tiền nguyên từ 1 đến 10.000.000 đ.'))); return;
    }
    setState(() => _busy = true);
    try {
      await _api.topUp(amount);
      if (!mounted) return;
      _amount.clear(); _reload();
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Nạp tiền mô phỏng thành công.')));
    } catch (_) {
      if (mounted) { _reload(); ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Chưa xác nhận được kết quả. Kiểm tra lịch sử trước khi nạp lại.'))); }
    } finally { if (mounted) setState(() => _busy = false); }
  }
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('Ví điện tử'), actions: [IconButton(onPressed: _busy ? null : _reload, icon: const Icon(Icons.refresh))]),
    body: FutureBuilder<(num, List<WalletTransaction>)>(future: _future, builder: (context, snapshot) {
      if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
      if (snapshot.hasError || !snapshot.hasData) return ErrorState(message: 'Không tải được ví.', onRetry: _reload);
      final (balance, transactions) = snapshot.data!;
      return ListView(padding: const EdgeInsets.all(16), children: [
        Card(child: ListTile(title: const Text('Số dư'), subtitle: Text(money(balance), style: Theme.of(context).textTheme.headlineSmall))),
        const SizedBox(height: 16),
        TextField(controller: _amount, enabled: !_busy, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Số tiền nạp (đ)')),
        FilledButton(onPressed: _busy ? null : _topUp, child: const Text('Nạp tiền mô phỏng')),
        const SizedBox(height: 16), Text('Lịch sử giao dịch', style: Theme.of(context).textTheme.titleLarge),
        if (transactions.isEmpty) const Text('Chưa có giao dịch.'),
        for (final t in transactions) ListTile(title: Text(t.description ?? t.type), subtitle: Text(t.createdAt.toLocal().toString()), trailing: Text(money(t.amount))),
      ]);
    }),
  );
}
