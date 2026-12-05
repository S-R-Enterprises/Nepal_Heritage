import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/admin/admin_audit_screen.dart';
import '../../features/admin/admin_bookings_screen.dart';
import '../../features/admin/admin_events_screen.dart';
import '../../features/admin/admin_gems_screen.dart';
import '../../features/admin/admin_hotels_screen.dart';
import '../../features/admin/admin_hub_screen.dart';
import '../../features/admin/admin_sites_screen.dart';
import '../../features/admin/admin_users_screen.dart';
import '../../features/auth/data/auth_controller.dart';
import '../../features/auth/login_screen.dart';
import '../../features/auth/register_screen.dart';
import '../../features/auth/models/app_user.dart';
import '../../features/bookings/booking_screen.dart';
import '../../features/bookings/payment_screen.dart';
import '../../features/bookings/ticket_qr_screen.dart';
import '../../features/bootstrap/dashboard_prefetch.dart';
import '../../features/events/event_detail_screen.dart';
import '../../features/events/events_screen.dart';
import '../../features/gems/application/capture_controller.dart';
import '../../features/gems/application/providers.dart';
import '../../features/gems/gem_detail_screen.dart';
import '../../features/gems/gems_screen.dart';
import '../../features/gems/presentation/capture_preview_screen.dart';
import '../../features/gems/presentation/capture_screen.dart';
import '../../features/gems/presentation/location_onboarding_screen.dart';
import '../../features/gems/presentation/my_submissions_screen.dart';
import '../../features/home/home_screen.dart';
import '../../features/notifications/notifications_screen.dart';
import '../../features/onboarding/onboarding_screen.dart';
import '../../features/onboarding/welcome_screen.dart';
import '../../features/operator/operator_scans_screen.dart';
import '../../features/operator/operator_sites_screen.dart';
import '../../features/profile/profile_screen.dart';
import '../../features/profile/settings_screen.dart';
import '../../features/progress/passport_screen.dart';
import '../../features/scanner/scanner_screen.dart';
import '../../features/search/search_screen.dart';
import '../../features/setup/setup_screen.dart';
import '../../features/shell/app_shell.dart';
import '../../features/social/chat_list_screen.dart';
import '../../features/social/conversation_screen.dart';
import '../../features/social/data/social_data.dart';
import '../../features/social/friends_screen.dart';
import '../../features/sites/site_detail_screen.dart';
import '../../features/sites/sites_screen.dart';
import '../../features/splash/intro_screen.dart';
import '../../features/tickets/tickets_screen.dart';
import '../../features/treks/trek_detail_screen.dart';
import '../../features/treks/treks_screen.dart';
import '../network/api_client.dart';
import '../storage/app_preferences.dart';

/// A failed profile sync is not a sign-out. Only redirect to login when
/// Firebase no longer holds a session, so a cold start with a sleeping API
/// cannot park an already signed-in user on the login screen.
bool shouldShowLogin({
  required AsyncValue<AppUser?> auth,
  required bool firebaseSignedIn,
}) {
  if (auth.value != null) return false;
  if (auth.hasError) return !firebaseSignedIn;
  return true;
}

class _RouterRefresh extends ChangeNotifier {
  _RouterRefresh(Ref ref) {
    ref.listen(authControllerProvider, (_, _) => notifyListeners());
    ref.listen(onboardingControllerProvider, (_, _) => notifyListeners());
    ref.listen(locationPromptedProvider, (_, _) => notifyListeners());
    ref.listen(dashboardPrefetchReadyProvider, (_, _) => notifyListeners());
  }
}

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = _RouterRefresh(ref);
  ref.onDispose(refresh.dispose);

  return GoRouter(
    initialLocation: '/intro',
    refreshListenable: refresh,
    redirect: (context, state) {
      final location = state.uri.path;

      if (!ref.read(firebaseReadyProvider)) {
        return location == '/setup' ? null : '/setup';
      }

      // Keep the branded intro on screen until it finishes; it navigates to
      // /home itself, where the redirects below pick the right destination.
      if (location == '/intro') return null;

      final auth = ref.read(authControllerProvider);
      if (auth.isLoading && !auth.hasValue) {
        return location == '/intro' ? null : '/intro';
      }

      final user = auth.value;
      final seenOnboarding = ref.read(onboardingControllerProvider);
      final onWelcome = location == '/welcome' || location == '/onboarding';
      final onAuth = location == '/login' || location == '/register';

      if (user == null) {
        if (!seenOnboarding) return onWelcome ? null : '/welcome';
        if (!shouldShowLogin(
          auth: auth,
          firebaseSignedIn: FirebaseAuth.instance.currentUser != null,
        )) {
          return onWelcome || onAuth ? '/intro' : null;
        }
        return onWelcome || onAuth ? null : '/login';
      }

      if (onWelcome || onAuth) return '/intro';

      // First launch after login: explain location once, then let the user
      // continue either way. The camera re-checks the live permission later.
      final onLocationOnboarding = location == '/gems/location-onboarding';
      final locationPrompted = ref.read(locationPromptedProvider);
      if (!locationPrompted && !onLocationOnboarding) {
        return '/gems/location-onboarding';
      }
      if (onLocationOnboarding && locationPrompted) return '/intro';

      final inOperatorArea =
          location == '/operator' || location.startsWith('/operator/');
      final inAdminArea =
          location == '/admin' || location.startsWith('/admin/');
      if (inAdminArea && user.role != 'admin') return '/intro';
      if (inOperatorArea && user.role != 'operator' && user.role != 'admin') {
        return '/intro';
      }
      return null;
    },
    routes: [
      GoRoute(path: '/intro', builder: (context, state) => const IntroScreen()),
      GoRoute(path: '/setup', builder: (context, state) => const SetupScreen()),
      GoRoute(
        path: '/welcome',
        builder: (context, state) => const WelcomeScreen(),
      ),
      GoRoute(
        path: '/onboarding',
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
      GoRoute(
        path: '/register',
        builder: (context, state) => const RegisterScreen(),
      ),
      GoRoute(
        path: '/search',
        builder: (context, state) => const SearchScreen(),
      ),
      GoRoute(path: '/sites', builder: (context, state) => const SitesScreen()),
      GoRoute(
        path: '/sites/:id',
        builder: (context, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '');
          if (id == null) return const _MissingScreen();
          return SiteDetailScreen(siteId: id);
        },
      ),
      GoRoute(
        path: '/sites/:id/book',
        builder: (context, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '');
          if (id == null) return const _MissingScreen();
          return BookingScreen(
            siteId: id,
            ticketTypeId: int.tryParse(
              state.uri.queryParameters['ticketTypeId'] ?? '',
            ),
          );
        },
      ),
      GoRoute(
        path: '/bookings/:id/pay',
        builder: (context, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '');
          if (id == null) return const _MissingScreen();
          return PaymentScreen(bookingId: id);
        },
      ),
      GoRoute(
        path: '/tickets/:id',
        builder: (context, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '');
          if (id == null) return const _MissingScreen();
          return TicketQrScreen(ticketId: id);
        },
      ),
      GoRoute(path: '/treks', builder: (context, state) => const TreksScreen()),
      GoRoute(
        path: '/treks/:id',
        builder: (context, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '');
          if (id == null) return const _MissingScreen();
          return TrekDetailScreen(trekId: id);
        },
      ),
      GoRoute(
        path: '/events/:id',
        builder: (context, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '');
          if (id == null) return const _MissingScreen();
          return EventDetailScreen(eventId: id);
        },
      ),
      GoRoute(
        path: '/gems/mine',
        builder: (context, state) => const MySubmissionsScreen(),
      ),
      GoRoute(
        path: '/gems/location-onboarding',
        builder: (context, state) => const LocationOnboardingScreen(),
      ),
      GoRoute(
        path: '/gems/capture',
        builder: (context, state) => const CaptureScreen(),
      ),
      // Kept as an alias so existing dashboard links keep working.
      GoRoute(
        path: '/gems/new',
        builder: (context, state) => const CaptureScreen(),
      ),
      GoRoute(
        path: '/gems/preview',
        builder: (context, state) =>
            CapturePreviewScreen(shot: state.extra! as CapturedShot),
      ),
      GoRoute(
        path: '/gems/:id',
        builder: (context, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '');
          if (id == null) return const _MissingScreen();
          return GemDetailScreen(gemId: id);
        },
      ),
      GoRoute(
        path: '/progress',
        builder: (context, state) => const PassportScreen(),
      ),
      GoRoute(
        path: '/scan',
        builder: (context, state) => const ScannerScreen(),
      ),
      GoRoute(
        path: '/settings',
        builder: (context, state) => const SettingsScreen(),
      ),
      GoRoute(
        path: '/friends',
        builder: (context, state) => const FriendsScreen(),
      ),
      GoRoute(
        path: '/notifications',
        builder: (context, state) => const NotificationsScreen(),
      ),
      GoRoute(
        path: '/chat',
        builder: (context, state) => const ChatListScreen(),
      ),
      GoRoute(
        path: '/chat/:id',
        builder: (context, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '');
          if (id == null) return const _MissingScreen();
          final extra = state.extra;
          return ConversationScreen(
            conversationId: id,
            friend: extra is SocialUser ? extra : null,
          );
        },
      ),
      GoRoute(
        path: '/operator',
        builder: (context, state) => const OperatorSitesScreen(),
      ),
      GoRoute(
        path: '/operator/sites/:id',
        builder: (context, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '');
          if (id == null) return const _MissingScreen();
          return OperatorSiteScreen(siteId: id);
        },
      ),
      GoRoute(
        path: '/operator/scans',
        builder: (context, state) => OperatorScansScreen(
          siteId: int.tryParse(state.uri.queryParameters['siteId'] ?? ''),
        ),
      ),
      GoRoute(
        path: '/admin',
        builder: (context, state) => const AdminHubScreen(),
      ),
      GoRoute(
        path: '/admin/gems',
        builder: (context, state) => const AdminGemsScreen(),
      ),
      GoRoute(
        path: '/admin/bookings',
        builder: (context, state) => const AdminBookingsScreen(),
      ),
      GoRoute(
        path: '/admin/users',
        builder: (context, state) => const AdminUsersScreen(),
      ),
      GoRoute(
        path: '/admin/events',
        builder: (context, state) => const AdminEventsScreen(),
      ),
      GoRoute(
        path: '/admin/hotels',
        builder: (context, state) => const AdminHotelsScreen(),
      ),
      GoRoute(
        path: '/admin/sites',
        builder: (context, state) => const AdminSitesScreen(),
      ),
      GoRoute(
        path: '/admin/audit',
        builder: (context, state) => const AdminAuditScreen(),
      ),
      ShellRoute(
        builder: (context, state, child) =>
            AppShell(currentPath: state.uri.path, child: child),
        routes: [
          GoRoute(
            path: '/home',
            builder: (context, state) => const HomeScreen(),
          ),
          GoRoute(
            path: '/gems',
            builder: (context, state) => const GemsScreen(),
          ),
          GoRoute(
            path: '/festivals',
            builder: (context, state) => const EventsScreen(),
          ),
          GoRoute(
            path: '/tickets',
            builder: (context, state) => const TicketsScreen(),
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

class _MissingScreen extends StatelessWidget {
  const _MissingScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: const Center(child: Text('Not found')),
    );
  }
}
