import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'core/network/api_client.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'features/admin/data/admin_api.dart';
import 'features/admin/state/admin_provider.dart';
import 'features/auth/state/auth_provider.dart';
import 'features/cart/data/cart_api.dart';
import 'features/cart/state/cart_provider.dart';
import 'features/delivery/state/delivery_provider.dart';
import 'features/restaurant/data/orders_api.dart';
import 'features/restaurant/state/orders_provider.dart';
import 'features/wallet/data/wallet_api.dart';
import 'features/wallet/state/wallet_provider.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const RailbiteApp());
}

class RailbiteApp extends StatefulWidget {
  const RailbiteApp({super.key});

  @override
  State<RailbiteApp> createState() => _RailbiteAppState();
}

class _RailbiteAppState extends State<RailbiteApp> {
  late final AuthProvider _auth;
  late final DeliveryProvider _delivery;
  late final AdminProvider _admin;
  late final OrdersProvider _orders;
  late final CartProvider _cart;
  late final WalletProvider _wallet;
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    _auth = AuthProvider();
    _delivery = DeliveryProvider();
    _admin = AdminProvider(AdminApi(ApiClient.dio));
    _orders = OrdersProvider(OrdersApi());
    _cart = CartProvider(CartApi());
    _cart.loadStation();
    _wallet = WalletProvider(WalletApi());
    _router = createRouter(_auth);
    _auth.addListener(_onAuthChanged);
    _auth.bootstrap();
  }

  void _onAuthChanged() {
    if (!_auth.isAuthenticated) {
      _delivery.clear();
      _orders.clear();
    }
  }

  @override
  void dispose() {
    _auth.removeListener(_onAuthChanged);
    _delivery.dispose();
    _orders.dispose();
    _cart.dispose();
    _wallet.dispose();
    _admin.dispose();
    _auth.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<AuthProvider>.value(
      value: _auth,
      child: ChangeNotifierProvider<DeliveryProvider>.value(
        value: _delivery,
        child: ChangeNotifierProvider<AdminProvider>.value(
          value: _admin,
          child: ChangeNotifierProvider<OrdersProvider>.value(
            value: _orders,
            child: ChangeNotifierProvider<CartProvider>.value(
              value: _cart,
              child: ChangeNotifierProvider<WalletProvider>.value(
                value: _wallet,
                child: MaterialApp.router(
                  title: 'Railbite',
                  debugShowCheckedModeBanner: false,
                  theme: AppTheme.light,
                  routerConfig: _router,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}