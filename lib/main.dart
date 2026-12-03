import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'core/location/location_provider.dart';
import 'core/notifications/notification_models.dart';
import 'core/notifications/notification_provider.dart';
import 'core/security/secure_prefs.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_provider.dart';
import 'features/navigation/main_shell.dart';
import 'features/onboarding/onboarding_controller.dart';
import 'features/onboarding/onboarding_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final KeyValueSecureStore secureStore = FlutterKeyValueSecureStore();
  final SecurePrefs securePrefs = SecurePrefs(secureStore);
  final BootstrapPrefs bootstrap = await securePrefs.loadBootstrap();
  final PrayerNotificationPreferences notificationPrefs =
      await securePrefs.getPrayerNotificationPreferences();

  runApp(
    ProviderScope(
      overrides: [
        secureStoreProvider.overrideWithValue(secureStore),
        initialThemeModeProvider.overrideWithValue(bootstrap.themeMode),
        initialTextScaleProvider.overrideWithValue(
          AppTextScale.fromStorageKey(bootstrap.fontScaleKey),
        ),
        initialOnboardingCompletedProvider.overrideWithValue(
          bootstrap.onboardingCompleted,
        ),
        initialSelectedCityProvider.overrideWithValue(
          resolveTurkeyCity(
            cityName: bootstrap.selectedCity,
            plateCode: bootstrap.selectedCityPlate,
          ),
        ),
        initialNotificationPreferencesProvider.overrideWithValue(
          notificationPrefs,
        ),
      ],
      child: const KissadanOgrenApp(),
    ),
  );
}

/// Kıssadan Öğren kök uygulama widget'ı.
/// ThemeMode değişikliklerine anında tepki verir ve ilk açılış bayrağına göre
/// 3 adımlı ilk açılış ekranını veya doğrudan 4 sekmeli ana kabuğu açar.
class KissadanOgrenApp extends ConsumerWidget {
  const KissadanOgrenApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeMode themeMode = ref.watch(themeModeProvider);
    final AppTextScale textScale = ref.watch(textScaleProvider);
    final bool onboardingCompleted = ref.watch(onboardingCompletedProvider);

    return MaterialApp(
      title: 'Kıssadan Öğren',
      debugShowCheckedModeBanner: false,
      locale: const Locale('tr', 'TR'),
      supportedLocales: const <Locale>[
        Locale('tr', 'TR'),
      ],
      localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: themeMode,
      builder: (BuildContext context, Widget? child) {
        final MediaQueryData mediaQuery = MediaQuery.of(context);
        return MediaQuery(
          data: mediaQuery.copyWith(
            textScaler: TextScaler.linear(textScale.factor),
          ),
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: onboardingCompleted
          ? const MainShell()
          : const OnboardingScreen(),
    );
  }
}
