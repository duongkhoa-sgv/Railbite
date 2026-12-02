import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/state/auth_provider.dart';
import 'features/delivery/state/delivery_provider.dart';
import 'features/ticket/state/ticket_provider.dart';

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
  late final TicketProvider _ticket;
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    _auth = AuthProvider();
    _delivery = DeliveryProvider();
    _ticket = TicketProvider();
    _router = createRouter(_auth);
    _auth.bootstrap();
  }

  @override
  void dispose() {
    _ticket.dispose();
    _delivery.dispose();
    _auth.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<AuthProvider>.value(
      value: _auth,
      child: ChangeNotifierProvider<DeliveryProvider>.value(
        value: _delivery,
        child: ChangeNotifierProvider<TicketProvider>.value(
          value: _ticket,
          child: MaterialApp.router(
            title: 'Railbite',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light,
            routerConfig: _router,
          ),
        ),
      ),
    );
  }
}