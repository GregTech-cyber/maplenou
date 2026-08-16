import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:maplenou/firebase_options.dart';
import 'core/theme/app_theme.dart';
import 'core/router/app_router.dart';
import 'features/notifications/services/notification_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialiser Firebase une seule fois
  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
      debugPrint('🔥 Firebase initialisé avec succès !');
    }
  } catch (e) {
    debugPrint('⚠️ Firebase déjà initialisé ou erreur : $e');
  }

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor:           Colors.transparent,
    statusBarIconBrightness:  Brightness.light,
    systemNavigationBarColor: Colors.transparent,
  ));

  runApp(const ProviderScope(child: MaPleNouApp()));
}

class MaPleNouApp extends ConsumerStatefulWidget {
  const MaPleNouApp({super.key});

  @override
  ConsumerState<MaPleNouApp> createState() => _MaPleNouAppState();
}

class _MaPleNouAppState extends ConsumerState<MaPleNouApp> {

  @override
  void initState() {
    super.initState();

    // Callback de navigation depuis une notification FCM
    // (assigné ici — avant tout, pas besoin d'être connecté)
    NotificationService.onNotificationTap = (route, extras) {
      Future.delayed(const Duration(milliseconds: 100), () {
        rootNavigatorKey.currentContext?.go(route); // ← go() au lieu de pushReplacementNamed
        debugPrint('🔔 Navigation demandée vers : $route');
      });
    };

    // ⚠️ notificationService.init() est intentionnellement absent ici.
    // Il est appelé depuis HomeScreen après confirmation AuthSuccess,
    // garantissant que le token JWT est présent pour l'upload FCM.
  }

  @override
  Widget build(BuildContext context) {
    final router    = ref.watch(appRouterProvider);
    final themeMode = ref.watch(themeModeProvider);
    final isDark    = themeMode == ThemeMode.dark;

    // Adapter la barre de statut au thème actif
    SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle(
      statusBarColor:           Colors.transparent,
      statusBarIconBrightness:  isDark ? Brightness.light : Brightness.dark,
      systemNavigationBarColor: Colors.transparent,
    ));

    return MaterialApp.router(
      title:                      'Maplénou',
      debugShowCheckedModeBanner: false,
      theme:                      AppTheme.light,
      darkTheme:                  AppTheme.dark,
      themeMode:                  themeMode,
      routerConfig:               router,
    );
  }
}

/// Provider du mode de thème
final themeModeProvider = StateProvider<ThemeMode>((ref) => ThemeMode.dark);