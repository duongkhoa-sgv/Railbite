import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/auth/screens/login_screen.dart';
import '../../features/auth/screens/passenger_login_screen.dart';
import '../../features/auth/screens/staff_login_screen.dart';
import '../../features/auth/state/auth_provider.dart';
import '../../features/delivery/screens/delivery_screen.dart';
import '../../features/home/screens/home_screen.dart';
import '../../features/food/screens/food_screen.dart';
import '../../features/food/screens/food_detail_screen.dart';
import '../../features/home/screens/role_home_page.dart';
import '../../features/restaurant/screens/delivery_persons_screen.dart';
import '../../features/ticket/screens/create_ticket_screen.dart';
import '../../features/ticket/screens/tickets_screen.dart';
import '../../features/order/screens/my_orders_screen.dart';
import '../../features/order/screens/restaurant_orders_screen.dart';

GoRouter createRouter(AuthProvider auth) {
  return GoRouter(
    initialLocation: '/',
    refreshListenable: auth,
    redirect: (context, state) {
      if (auth.isInitializing) {
        return null;
      }

      final location = state.matchedLocation;
      final isAuthRoute = location.startsWith('/login');

      if (!auth.isAuthenticated) {
        return isAuthRoute ? null : '/login';
      }

      if (isAuthRoute || location == '/') {
        return _homeForRole(auth.user?.role);
      }

      final role = auth.user?.role;
      if (role != null &&
          location.startsWith('/restaurant') &&
          role != 'Restaurant') {
        return _homeForRole(role);
      }
      if (role != null && location == '/delivery' && role != 'DeliveryPerson') {
        return _homeForRole(role);
      }
      if (role != null && (location == '/home' || location.startsWith('/home/')) && role != 'Passenger') {
        return _homeForRole(role);
      }

      return null;
    },
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => const SplashPage(),
      ),
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginScreen(),
        routes: [
          GoRoute(
            path: 'passenger',
            builder: (context, state) => const PassengerLoginScreen(),
          ),
          GoRoute(
            path: 'staff',
            builder: (context, state) => const StaffLoginScreen(),
          ),
        ],
      ),
      GoRoute(
        path: '/home',
        builder: (context, state) => const HomeScreen(),
      ),
      GoRoute(
        path: '/home/foods',
        builder: (context, state) => FoodScreen(stationName: state.uri.queryParameters['station']),
      ),
      GoRoute(
        path: '/home/orders',
        builder: (context, state) => const MyOrdersScreen(),
      ),
       GoRoute(
        path: '/home/tickets',
        builder: (context, state) => const TicketsScreen(),
      ),
      GoRoute(
        path: '/home/tickets/new',
        builder: (context, state) => const CreateTicketScreen(),
      ),
      GoRoute(
        path: '/home/foods/:id',
        builder: (context, state) => FoodDetailScreen(id: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/restaurant',
        builder: (context, state) => const RoleHomePage(role: 'Restaurant'),
      ),
      GoRoute(
        path: '/restaurant/orders',
        builder: (context, state) => const RestaurantOrdersScreen(),
      ),
      GoRoute(
        path: '/restaurant/delivery-persons',
        builder: (context, state) => const RestaurantDeliveryPersonsScreen(),
      ),
      GoRoute(
        path: '/restaurant/deliveries',
        builder: (context, state) => const DeliveryScreen(role: 'Restaurant'),
      ),
      GoRoute(
        path: '/delivery',
        builder: (context, state) => const DeliveryScreen(role: 'DeliveryPerson'),
      ),
    ],
  );
}

String _homeForRole(String? role) {
  switch (role) {
    case 'Restaurant':
      return '/restaurant';
    case 'DeliveryPerson':
      return '/delivery';
    default:
      return '/home';
  }
}

class SplashPage extends StatelessWidget {
  const SplashPage({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(
                color: colors.primaryContainer,
                borderRadius: BorderRadius.circular(24),
              ),
              child: Icon(
                Icons.train,
                size: 48,
                color: colors.onPrimaryContainer,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Railbite',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 24),
            const SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(strokeWidth: 2.5),
            ),
          ],
        ),
      ),
    );
  }
}