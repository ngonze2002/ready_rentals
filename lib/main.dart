import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'firebase_options.dart';

import 'core/theme/app_theme.dart';
import 'core/constants/app_constants.dart';
import 'core/constants/kenya_locations.dart';
import 'core/services/app_provider.dart';
import 'core/services/theme_controller.dart';
import 'models/property_model.dart';

import 'features/auth/screens/splash_screen.dart';
import 'features/auth/screens/login_screen.dart';
import 'features/auth/screens/register_screen.dart';
import 'features/home/screens/home_screen.dart';
import 'features/property/screens/search_screen.dart';
import 'features/property/screens/property_detail_screen.dart';
import 'features/map/screens/map_view_screen.dart';
import 'features/chat/screens/chat_screen.dart';
import 'features/chat/screens/chat_list_screen.dart';
import 'features/favorites/screens/favorites_screen.dart';
import 'features/profile/screens/profile_screen.dart';
import 'features/profile/screens/edit_profile_screen.dart';
import 'features/profile/screens/notifications_screen.dart';
import 'features/profile/screens/notification_preferences_screen.dart';
import 'features/profile/screens/location_settings_screen.dart';
import 'features/profile/screens/appearance_screen.dart';
import 'features/profile/screens/help_centre_screen.dart';
import 'features/profile/screens/contact_us_screen.dart';
import 'features/profile/screens/report_fake_listing_screen.dart';
import 'features/profile/screens/rate_app_screen.dart';
import 'features/landlord/screens/landlord_dashboard_screen.dart';
import 'features/landlord/screens/add_listing_screen.dart';
import 'features/payments/screens/boost_listing_screen.dart';
import 'features/payments/screens/payment_history_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  await FirebaseAppCheck.instance.activate(
    androidProvider: AndroidProvider.debug,
    // androidProvider: AndroidProvider.playIntegrity,  // Use THIS for production
  );

  runApp(const ReadyRentalsApp());
}

class ReadyRentalsApp extends StatelessWidget {
  const ReadyRentalsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AppProvider()),
        ChangeNotifierProvider(create: (_) => ThemeController()),
      ],
      child: Consumer<ThemeController>(
        builder: (context, themeController, _) {
          return MaterialApp(
            title: AppStrings.appName,
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: themeController.mode,
            initialRoute: AppRoutes.splash,
            onGenerateRoute: _generateRoute,
          );
        },
      ),
    );
  }

  Route<dynamic>? _generateRoute(RouteSettings settings) {
    Widget page;

    switch (settings.name) {
      case AppRoutes.splash:
        page = const SplashScreen();
        break;

      case AppRoutes.login:
        page = const LoginScreen();
        break;

      case AppRoutes.register:
        page = const RegisterScreen();
        break;

      case AppRoutes.home:
        page = const HomeScreen();
        break;

      case AppRoutes.search:
        page = const SearchScreen();
        break;

      case AppRoutes.propertyDetail:
        page = const PropertyDetailScreen();
        break;

      case AppRoutes.mapView:
        page = const MapViewScreen();
        break;

      case AppRoutes.chat:
        page = const ChatScreen();
        break;

      case AppRoutes.chatList:
        page = const ChatListScreen();
        break;

      case AppRoutes.favorites:
        page = const FavoritesScreen();
        break;

      case AppRoutes.profile:
        page = const ProfileScreen();
        break;

      case AppRoutes.editProfile:
        page = const EditProfileScreen();
        break;

      case AppRoutes.notifications:
        page = const NotificationsScreen();
        break;

      case AppRoutes.notificationPreferences:
        page = const NotificationPreferencesScreen();
        break;

      case AppRoutes.locationSettings:
        page = const LocationSettingsScreen();
        break;

      case AppRoutes.appearance:
        page = const AppearanceScreen();
        break;

      case AppRoutes.landlordDashboard:
        page = const LandlordDashboardScreen();
        break;

      case AppRoutes.addListing:
        page = const AddListingScreen();
        break;

      case AppRoutes.editListing:
        page = const AddListingScreen();
        break;

      case AppRoutes.boostListing:
        page = const BoostListingScreen();
        break;

      case AppRoutes.paymentHistory:
        page = const PaymentHistoryScreen();
        break;

      case AppRoutes.helpCentre:
        page = HelpCentreScreen();
        break;

      case AppRoutes.contactUs:
        page = ContactUsScreen();
        break;

      case AppRoutes.reportAFakeListing:
        final args = settings.arguments;
        if (args is PropertyModel) {
          page = ReportFakeListingScreen(property: args);
        } else {
          // Fallback: show a simple error page or redirect
          page = const Scaffold(
            body: Center(child: Text('Open this from a property listing.')),
          );
        }
        break;

      case AppRoutes.rateReadyRentals:
        page = RateAppScreen();
        break;

      default:
        page = const SplashScreen();
    }

    return PageRouteBuilder(
      settings: settings,
      pageBuilder: (_, __, ___) => page,
      transitionsBuilder: (_, animation, __, child) {
        return FadeTransition(
          opacity: CurvedAnimation(
            parent: animation,
            curve: Curves.easeIn,
          ),
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0.03, 0),
              end: Offset.zero,
            ).animate(
              CurvedAnimation(
                parent: animation,
                curve: Curves.easeOut,
              ),
            ),
            child: child,
          ),
        );
      },
      transitionDuration: const Duration(milliseconds: 220),
    );
  }
}