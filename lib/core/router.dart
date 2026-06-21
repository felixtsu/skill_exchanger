import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../presentation/auth/login_screen.dart';
import '../presentation/home/home_shell.dart';
import '../presentation/browse/browse_screen.dart';
import '../presentation/browse/listing_detail_screen.dart';
import '../presentation/publish/publish_screen.dart';
import '../presentation/orders/my_orders_screen.dart';
import '../presentation/orders/incoming_orders_screen.dart';
import '../presentation/orders/order_detail_screen.dart';
import '../presentation/my_listings/my_listings_screen.dart';
import '../presentation/payouts/payouts_screen.dart';
import '../presentation/profile/profile_screen.dart';
import 'providers.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final profile = ref.watch(authNotifierProvider);

  return GoRouter(
    initialLocation: '/login',
    redirect: (context, state) {
      final isLoggedIn = profile != null;
      final isLoginPage = state.matchedLocation == '/login';

      if (!isLoggedIn && !isLoginPage) return '/login';
      if (isLoggedIn && isLoginPage) {
        return profile.isHost ? '/incoming-orders' : '/';
      }

      if (isLoggedIn) {
        final path = state.matchedLocation;
        if (profile.isHost && (path == '/' || path == '/orders')) {
          return '/incoming-orders';
        }
        if (!profile.isHost &&
            (path == '/publish' ||
                path == '/my-listings' ||
                path == '/incoming-orders' ||
                path == '/payouts')) {
          return '/';
        }
      }
      return null;
    },
    routes: [
      GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
      ShellRoute(
        builder: (context, state, child) => HomeShell(child: child),
        routes: [
          GoRoute(path: '/', builder: (context, state) => const BrowseScreen()),
          GoRoute(
            path: '/listing/:id',
            builder: (context, state) {
              final id = state.pathParameters['id']!;
              return ListingDetailScreen(listingId: id);
            },
          ),
          GoRoute(
            path: '/publish',
            builder: (context, state) => const PublishScreen(),
          ),
          GoRoute(
            path: '/orders',
            builder: (context, state) => const MyOrdersScreen(),
          ),
          GoRoute(
            path: '/incoming-orders',
            builder: (context, state) => const IncomingOrdersScreen(),
          ),
          GoRoute(
            path: '/orders/:id',
            builder: (context, state) {
              final id = state.pathParameters['id']!;
              return OrderDetailScreen(orderId: id);
            },
          ),
          GoRoute(
            path: '/my-listings',
            builder: (context, state) => const MyListingsScreen(),
          ),
          GoRoute(
            path: '/payouts',
            builder: (context, state) => const PayoutsScreen(),
          ),
          GoRoute(
            path: '/profile',
            builder: (context, state) => const ProfileScreen(),
          ),
        ],
      ),
    ],
  );
});
