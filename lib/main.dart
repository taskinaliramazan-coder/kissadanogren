import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'core/l10n/app_l10n.dart';
import 'core/location/location_provider.dart';
import 'core/notifications/notification_models.dart';
import 'core/notifications/notification_provider.dart';
import 'core/security/secure_prefs.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/appearance_provider.dart';
import 'core/theme/theme_provider.dart';
import 'core/widgets/app_ui_components.dart';
import 'features/navigation/main_shell.dart';
import 'features/onboarding/onboarding_controller.dart';
import 'features/onboarding/onboarding_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await ensureIntlDateFormattingInitialized();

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
        initialAppLanguageProvider.overrideWithValue(
          AppLanguage.fromCode(bootstrap.languageCode),
        ),
        initialUserDisplayNameProvider.overrideWithValue(
          bootstrap.userDisplayName,
        ),
        initialHijriOffsetDaysProvider.overrideWithValue(
          bootstrap.hijriOffsetDays,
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
        initialAppearanceProvider.overrideWithValue(
          AppAppearanceState(
            clockSize: VakitClockSize.fromStorageKey(bootstrap.clockSizeKey),
            clockBold: bootstrap.clockBold,
            clockStyle: VakitClockStyle.fromStorageKey(bootstrap.clockStyleKey),
            cardSurface: VakitCardSurface.fromStorageKey(
              bootstrap.cardSurfaceKey,
            ),
            backgroundPattern: AppBackgroundPattern.fromStorageKey(
              bootstrap.backgroundPatternKey,
            ),
            themePalette: AppThemePalette.fromStorageKey(
              bootstrap.themePaletteKey,
            ),
          ),
        ),
      ],
      child: const KissadanOgrenApp(),
    ),
  );
}

/// Kıssadan Öğren kök uygulama widget'ı.
/// 4 dilli anlık dil/RTL, Açık/Koyu/Sistem tema, rota geçişinde SnackBar temizliği
/// ve 3 adımlı kişiselleştirilmiş girişi yönetir.
class KissadanOgrenApp extends ConsumerStatefulWidget {
  const KissadanOgrenApp({super.key});

  @override
  ConsumerState<KissadanOgrenApp> createState() => _KissadanOgrenAppState();
}

class _KissadanOgrenAppState extends ConsumerState<KissadanOgrenApp> {
  final GlobalKey<ScaffoldMessengerState> _messengerKey =
      GlobalKey<ScaffoldMessengerState>();
  late final SnackBarClearingNavigatorObserver _navObserver =
      SnackBarClearingNavigatorObserver(_messengerKey);

  @override
  Widget build(BuildContext context) {
    final ThemeMode themeMode = ref.watch(themeModeProvider);
    final AppTextScale textScale = ref.watch(textScaleProvider);
    final AppLanguage appLanguage = ref.watch(appLanguageProvider);
    final bool onboardingCompleted = ref.watch(onboardingCompletedProvider);
    final AppThemePalette palette = ref.watch(
      appAppearanceProvider.select((AppAppearanceState s) => s.themePalette),
    );

    return MaterialApp(
      title: 'Kıssadan Öğren',
      debugShowCheckedModeBanner: false,
      scaffoldMessengerKey: _messengerKey,
      navigatorObservers: <NavigatorObserver>[_navObserver],
      locale: appLanguage.locale,
      supportedLocales: const <Locale>[
        Locale('tr', 'TR'),
        Locale('en', 'US'),
        Locale('de', 'DE'),
        Locale('ar', 'SA'),
      ],
      localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: AppTheme.buildLightTheme(
        isArabicUi: appLanguage.isRtl,
        palette: palette,
      ),
      darkTheme: AppTheme.buildDarkTheme(
        isArabicUi: appLanguage.isRtl,
        palette: palette,
      ),
      themeMode: themeMode,
      builder: (BuildContext context, Widget? child) {
        final MediaQueryData mediaQuery = MediaQuery.of(context);
        final bool isDarkEffective =
            Theme.of(context).brightness == Brightness.dark;
        final SystemUiOverlayStyle overlayStyle = isDarkEffective
            ? SystemUiOverlayStyle.light.copyWith(
                statusBarColor: Colors.transparent,
                statusBarIconBrightness: Brightness.light,
                statusBarBrightness: Brightness.dark,
                systemNavigationBarColor: Colors.transparent,
                systemNavigationBarIconBrightness: Brightness.light,
              )
            : SystemUiOverlayStyle.dark.copyWith(
                statusBarColor: Colors.transparent,
                statusBarIconBrightness: Brightness.dark,
                statusBarBrightness: Brightness.light,
                systemNavigationBarColor: Colors.transparent,
                systemNavigationBarIconBrightness: Brightness.dark,
              );
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: overlayStyle,
          child: Directionality(
            textDirection: appLanguage.textDirection,
            child: MediaQuery(
              data: mediaQuery.copyWith(
                textScaler: TextScaler.linear(textScale.factor),
              ),
              child: child ?? const SizedBox.shrink(),
            ),
          ),
        );
      },
      home: AnimatedSwitcher(
        duration: const Duration(milliseconds: 340),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        transitionBuilder: (Widget child, Animation<double> animation) {
          return FadeTransition(
            opacity: animation,
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.985, end: 1.0).animate(animation),
              child: child,
            ),
          );
        },
        child: onboardingCompleted
            ? const MainShell(key: ValueKey<String>('root_main_shell'))
            : const OnboardingScreen(
                key: ValueKey<String>('root_onboarding_screen'),
              ),
      ),
    );
  }
}
