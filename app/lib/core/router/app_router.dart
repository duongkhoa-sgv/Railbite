import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/admin/screens/admin_screen.dart';
import '../../features/auth/screens/login_screen.dart';
import '../../features/auth/screens/passenger_login_screen.dart';
import '../../features/auth/screens/staff_login_screen.dart';
import '../../features/auth/state/auth_provider.dart';
import '../../features/cart/screens/cart_screen.dart';
import '../../features/delivery/screens/delivery_screen.dart';
import '../../features/home/screens/passenger_shell.dart';
import '../../features/home/screens/station_picker_screen.dart';
import '../../features/food/screens/food_screen.dart';
import '../../features/food/screens/food_detail_screen.dart';
import '../../features/restaurant/screens/delivery_persons_screen.dart';
import '../../features/restaurant/screens/restaurant_orders_screen.dart';
import '../../features/restaurant/screens/restaurant_foods_screen.dart';
import '../../features/restaurant/screens/restaurant_shell.dart';
import '../../features/settings/screens/settings_screen.dart';
import '../../features/wallet/screens/topup_screen.dart';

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
      if (location == '/restaurant') {
        return '/restaurant/food';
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
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) => PassengerShell(
          navigationShell: navigationShell,
        ),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/home',
                builder: (context, state) => const FoodScreen(),
                routes: [
                  GoRoute(
                    path: 'foods/:id',
                    builder: (context, state) => FoodDetailScreen(
                      id: state.pathParameters['id']!,
                    ),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/home/cart',
                builder: (context, state) => const CartScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/home/settings',
                builder: (context, state) => const SettingsScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/home/station',
        builder: (context, state) => const StationPickerScreen(),
      ),
      GoRoute(
        path: '/home/settings/topup',
        builder: (context, state) => const TopUpScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) => RestaurantShell(
          navigationShell: navigationShell,
        ),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/restaurant/food',
                builder: (context, state) => const RestaurantFoodsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/restaurant/orders',
                builder: (context, state) => const RestaurantOrdersScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/restaurant/deliveries',
                builder: (context, state) =>
                    const DeliveryScreen(role: 'Restaurant'),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/restaurant/trains',
                builder: (context, state) => const AdminScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/restaurant/delivery-persons',
        builder: (context, state) => const RestaurantDeliveryPersonsScreen(),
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
      return '/restaurant/food';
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