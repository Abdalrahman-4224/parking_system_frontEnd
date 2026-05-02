import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nahdat_aliraq/screens/parking_map_screen.dart';
import 'package:nahdat_aliraq/screens/splash_screen.dart';
import 'package:nahdat_aliraq/screens/login_screen.dart';
import 'package:nahdat_aliraq/screens/home_screen.dart';
import 'package:nahdat_aliraq/screens/otp_screen.dart';
import 'package:nahdat_aliraq/data/providers/auth_provider.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final authState = ref.watch(authProvider);
  print(authState);
  return GoRouter(
    initialLocation: '/splash',

    redirect: (context, routerState) {
      final isAuthenticated = authState.asData?.value.isAuthenticated ?? false;
      final loc = routerState.matchedLocation;

      if (loc == '/splash' || loc == '/login' || loc == '/otp') return null;
      if (!isAuthenticated) return '/login';
      return null;
    },

    routes: [
      GoRoute(
        path: '/splash',
        builder: (context, state) => SplashScreen(),
      ),
      GoRoute(
        path: '/login',
        builder: (context, state) => LoginScreen(),
      ),
      GoRoute(
        path: '/otp',
        builder: (context, state) =>
            OtpScreen(phoneNumber: state.extra as String? ?? ''),
      ),
      GoRoute(path: '/home', builder: (context, state) => HomeScreen()),
      GoRoute(
        path: '/parkingmap',
        builder: (context, state) => ParkingMapScreen(),
      ),
    ],
  );
});
