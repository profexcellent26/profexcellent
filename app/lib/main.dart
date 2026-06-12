import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb, kReleaseMode;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'package:profexcellent/core/router/app_router.dart';
import 'package:profexcellent/core/router/browser_route_uri.dart';
import 'package:profexcellent/core/router/configure_web_url_strategy.dart';
import 'package:profexcellent/core/providers/theme_provider.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:media_kit/media_kit.dart';
import 'package:profexcellent/legacy/app/pages/authentication_page/login_page.dart';
import 'package:profexcellent/legacy/app/pages/introduction_page/intro_page.dart';
import 'package:profexcellent/legacy/app/pages/introduction_page/ip_empty_state_page.dart';
import 'package:profexcellent/legacy/app/pages/introduction_page/maintenance_page.dart';
import 'package:profexcellent/legacy/app/pages/introduction_page/splash_page.dart';
import 'package:profexcellent/legacy/app/pages/main_page/home_page/dashboard_page/reward_point_page.dart';
import 'package:profexcellent/legacy/app/pages/main_page/home_page/meetings_page/meeting_details_page.dart';
import 'package:profexcellent/legacy/app/pages/main_page/home_page/payment_status_page/payment_status_page.dart';
import 'package:profexcellent/legacy/app/pages/main_page/home_page/single_course_page/single_content_page/pdf_viewer_page.dart';
import 'package:profexcellent/legacy/app/pages/main_page/home_page/single_course_page/single_content_page/web_view_page.dart';
import 'package:profexcellent/legacy/app/pages/offline_page/internet_connection_page.dart';
import 'package:profexcellent/legacy/app/pages/offline_page/offline_list_course_page.dart';
import 'package:profexcellent/legacy/app/pages/offline_page/offline_single_content_page.dart';
import 'package:profexcellent/legacy/app/pages/offline_page/offline_single_course_page.dart';
import 'package:profexcellent/legacy/app/providers/drawer_provider.dart';
import 'package:profexcellent/legacy/app/providers/home_provider.dart';
import 'package:profexcellent/common/data/app_language.dart';
import 'package:profexcellent/core/tenant/school_tenant_context.dart';
import 'package:profexcellent/common/database/model/course_model_db.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:profexcellent/generated/l10n/app_localizations.dart';
import 'package:profexcellent/common/utils/app_text.dart';
import 'package:profexcellent/common/utils/constants.dart';
import 'package:profexcellent/common/data/app_data.dart';
import 'package:profexcellent/config/notification.dart';
import 'package:profexcellent/features/notifications/notification_handler.dart';
import 'package:profexcellent/config/app_config.dart';
import 'package:profexcellent/core/theme/app_theme.dart';
import 'package:profexcellent/features/auth/data/repositories/auth_repository.dart';
import 'package:profexcellent/features/auth/providers/auth_provider.dart';
import 'package:profexcellent/features/shared/prof/prof_excellent_entry.dart';
import 'package:profexcellent/features/shared/students/data/student_local_cache.dart';
import 'legacy/app/pages/authentication_page/forget_password_page.dart';
import 'legacy/app/pages/authentication_page/register_page.dart';
import 'legacy/app/pages/authentication_page/verify_code_page.dart';
import 'legacy/app/pages/main_page/blog_page/details_blog_page.dart';
import 'legacy/app/pages/main_page/categories_page/filter_category_page/filter_category_page.dart';
import 'legacy/app/pages/main_page/home_page/certificates_page/certificates_details_page.dart';
import 'legacy/app/pages/main_page/home_page/certificates_page/certificates_page.dart';
import 'legacy/app/pages/main_page/home_page/certificates_page/certificates_student_page.dart';
import 'legacy/app/pages/main_page/classes_page/course_overview_page.dart';
import 'legacy/app/pages/main_page/home_page/comments_page/comment_details_page.dart';
import 'legacy/app/pages/main_page/home_page/comments_page/comments_page.dart';
import 'legacy/app/pages/main_page/home_page/dashboard_page/dashboard_page.dart';
import 'legacy/app/pages/main_page/home_page/favorites_page/favorites_page.dart';
import 'legacy/app/pages/main_page/home_page/assignments_page/assignment_history_page.dart';
import 'legacy/app/pages/main_page/home_page/assignments_page/assignment_overview_page.dart';
import 'legacy/app/pages/main_page/home_page/assignments_page/assignments_page.dart';
import 'legacy/app/pages/main_page/home_page/assignments_page/submissions_page.dart';
import 'legacy/app/pages/main_page/home_page/cart_page/bank_accounts_page.dart';
import 'legacy/app/pages/main_page/home_page/cart_page/cart_page.dart';
import 'legacy/app/pages/main_page/home_page/cart_page/checkout_page.dart';
import 'legacy/app/pages/main_page/home_page/financial_page/financial_page.dart';
import 'legacy/app/pages/main_page/home_page/meetings_page/meetings_page.dart';
import 'legacy/app/pages/main_page/home_page/notification_page.dart';
import 'legacy/app/pages/main_page/home_page/setting_page/setting_page.dart';
import 'legacy/app/pages/main_page/home_page/single_course_page/forum_page/forum_answer_page.dart';
import 'legacy/app/pages/main_page/home_page/single_course_page/forum_page/search_forum_page.dart';
import 'legacy/app/pages/main_page/home_page/single_course_page/learning_page.dart';
import 'legacy/app/pages/main_page/home_page/single_course_page/single_content_page/single_content_page.dart';
import 'legacy/app/pages/main_page/home_page/single_course_page/single_course_page.dart';
import 'legacy/app/pages/main_page/home_page/support_message_page/conversation_page.dart';
import 'legacy/app/pages/main_page/home_page/support_message_page/support_message_page.dart';
import 'legacy/app/pages/main_page/main_page.dart';
import 'legacy/app/pages/main_page/home_page/quizzes_page/quiz_info_page.dart';
import 'legacy/app/pages/main_page/home_page/quizzes_page/quiz_page.dart';
import 'legacy/app/pages/main_page/home_page/quizzes_page/quizzes_page.dart';
import 'legacy/app/pages/main_page/providers_page/user_profile_page/user_profile_page.dart';
import 'legacy/app/pages/main_page/home_page/search_page/result_search_page.dart';
import 'legacy/app/pages/main_page/home_page/search_page/suggested_search_page.dart';
import 'legacy/app/pages/main_page/home_page/subscription_page/subscription_page.dart';
import 'legacy/app/providers/app_language_provider.dart';
import 'legacy/app/providers/filter_course_provider.dart';
import 'legacy/app/providers/page_provider.dart';
import 'legacy/app/providers/providers_provider.dart';
import 'legacy/app/providers/user_provider.dart';
import 'common/common.dart';
import 'locator.dart';
import 'package:provider/provider.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  await setupFlutterNotifications();
  showFlutterNotification(message);
}

Future<void> _initHiveStorage() async {
  await Hive.initFlutter();
  if (!Hive.isAdapterRegistered(1)) {
    Hive.registerAdapter(CourseModelDBAdapter());
  }
  await AuthRepository.openHiveBox();
  if (!Hive.isBoxOpen(StudentLocalCache.boxName)) {
    await Hive.openBox<String>(StudentLocalCache.boxName);
  }
}

void _configureGlobalErrorHandling() {
  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    debugPrint('FlutterError: ${details.exceptionAsString()}');
  };
  ErrorWidget.builder = (details) {
    return Material(
      child: ColoredBox(
        color: Colors.white,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              kReleaseMode
                  ? 'Une erreur est survenue au démarrage.'
                  : details.exceptionAsString(),
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ),
    );
  };
}

Future<void> _initFirebaseMobile() async {
  await Firebase.initializeApp();
  try {
    FirebaseDatabase.instance.setPersistenceEnabled(true);
  } catch (_) {}

  await initLocalNotifications();

  FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

  await FirebaseMessaging.instance.requestPermission();

  final token = await FirebaseMessaging.instance.getToken();
  if (token != null && token.isNotEmpty) {
    await AppData.saveFcmDeviceToken(token);
  }

  FirebaseMessaging.onMessage.listen((RemoteMessage message) {
    showFlutterNotification(message);
    handleProfFcmForegroundMessage(message);
  });
  FirebaseMessaging.onMessageOpenedApp.listen(handleProfFcmOpenedApp);

  final initialMessage = await FirebaseMessaging.instance.getInitialMessage();
  if (initialMessage != null) {
    pendingProfFcmInitialMessage = initialMessage;
  }
}

Future<void> _bootstrap() async {
  final widgetsBinding = WidgetsFlutterBinding.ensureInitialized();
  _configureGlobalErrorHandling();

  // Hard-disable rendering debug overlays (baselines/repaint/paint bounds).
  debugPaintBaselinesEnabled = false;
  debugPaintSizeEnabled = false;
  debugPaintLayerBordersEnabled = false;
  debugRepaintRainbowEnabled = false;
  debugPaintPointersEnabled = false;

  if (kIsWeb) {
    configureWebUrlStrategyIfWeb();
  } else {
    FlutterNativeSplash.preserve(widgetsBinding: widgetsBinding);
    await SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
    ]);
  }

  String? startupLanguage = 'fr';

  try {
    await EasyLocalization.ensureInitialized();
  } catch (e, st) {
    debugPrint('EasyLocalization init failed: $e\n$st');
  }

  if (!kIsWeb) {
    try {
      MediaKit.ensureInitialized();
    } catch (e, st) {
      debugPrint('MediaKit init failed: $e\n$st');
    }
  }

  var hiveReady = false;
  try {
    await _initHiveStorage();
    hiveReady = Hive.isBoxOpen(AuthRepository.hiveBoxName);
  } catch (e, st) {
    debugPrint('Hive init failed: $e\n$st');
    try {
      await Hive.initFlutter();
      if (!Hive.isAdapterRegistered(1)) {
        Hive.registerAdapter(CourseModelDBAdapter());
      }
      await AuthRepository.openHiveBox();
      await Hive.openBox<String>(StudentLocalCache.boxName);
      hiveReady = Hive.isBoxOpen(AuthRepository.hiveBoxName);
    } catch (e2, st2) {
      debugPrint('Hive recovery failed: $e2\n$st2');
    }
  }

  if (!hiveReady) {
    runApp(const _StartupFailureApp(
      message: 'Stockage local indisponible. Réinstallez l’application.',
    ));
    return;
  }

  try {
    await locatorSetup();
    await locator<AdminThemeProvider>().init();
    await locator<SchoolTenantContext>().restoreFromPrefs();
    await locator<AppLanguage>().getLanguage();
    startupLanguage = locator<AppLanguage>().currentLanguage;
  } catch (e, st) {
    debugPrint('Locator init failed: $e\n$st');
  }

  try {
    await initializeDateFormatting();
    tz.initializeTimeZones();
  } catch (e, st) {
    debugPrint('Date/time init failed: $e\n$st');
  }

  if (!kIsWeb) {
    try {
      await _initFirebaseMobile();
    } catch (e, st) {
      // Missing or mismatched google-services.json must not block runApp.
      debugPrint('Firebase init failed (push disabled): $e\n$st');
    }
  }

  runApp(
    EasyLocalization(
      supportedLocales: const [
        Locale('fr'),
        Locale('en'),
        Locale('ar'),
      ],
      path: 'translations',
      fallbackLocale: const Locale('fr'),
      startLocale: Locale(startupLanguage ?? 'fr'),
      child: const MyApp(),
    ),
  );
}

void main() {
  runZonedGuarded(
    () async {
      await _bootstrap();
    },
    (error, stack) {
      debugPrint('Uncaught zone error: $error\n$stack');
      runApp(_StartupFailureApp(message: error.toString()));
    },
  );
}

class _StartupFailureApp extends StatelessWidget {
  const _StartupFailureApp({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    if (!kIsWeb) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        FlutterNativeSplash.remove();
      });
    }
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: SelectableText(
              message,
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ),
    );
  }
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    if (!locator.isRegistered<AppLanguageProvider>()) {
      return const _StartupFailureApp(
        message: 'Initialisation incomplète. Redémarrez l’application.',
      );
    }

    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
            create: (context) => locator<AppLanguageProvider>()),
        ChangeNotifierProvider(create: (context) => locator<PageProvider>()),
        ChangeNotifierProvider(
            create: (context) => locator<FilterCourseProvider>()),
        ChangeNotifierProvider(
            create: (context) => locator<ProvidersProvider>()),
        ChangeNotifierProvider(create: (context) => locator<UserProvider>()),
        ChangeNotifierProvider(create: (context) => locator<DrawerProvider>()),
        ChangeNotifierProvider(create: (context) => locator<HomeProvider>()),
        ChangeNotifierProvider(create: (context) => locator<ThemeProvider>()),
      ],
      child: const _RootEntryGate(),
    );
  }
}

enum _AppEntryTarget { lms, profAdmin }

class _RootEntryGate extends StatefulWidget {
  const _RootEntryGate();

  @override
  State<_RootEntryGate> createState() => _RootEntryGateState();
}

class _RootEntryGateState extends State<_RootEntryGate> {
  late final Future<_AppEntryTarget> _targetFuture = _resolveEntryTarget();

  @override
  void initState() {
    super.initState();
    _targetFuture.whenComplete(() {
      if (!kIsWeb) {
        FlutterNativeSplash.remove();
      }
    });
  }

  String _browserRoutePath() {
    return normalizeBrowserRoutePath(browserUriForRouting());
  }

  Future<_AppEntryTarget> _resolveEntryTarget() async {
    // Mobile Play Store app = legacy LMS (splash, cours, marketplace).
    // ProfExcellent admin/pro login is for web (admin.profexcellent.net) only.
    if (!kIsWeb) {
      return _AppEntryTarget.lms;
    }

    final path = _browserRoutePath();
    // Centre admin V2 is the default home (`/admin/dashboard`). Legacy
    // `/admin/platform` and `/admin/platform/dashboard` are redirected there in
    // [ProfGoRouter]; LMS tools stay under `/admin/lms/*`.
    final deepLinkToProf = path.startsWith('/admin/platform') ||
        path.startsWith('/admin/lms') ||
        path.startsWith('/school-admin') ||
        path.startsWith('/admin') ||
        path.startsWith('/prof/') ||
        path.startsWith('/etudiant/') ||
        path.startsWith('/super-admin');
    debugPrint('[_RootEntryGate] route=$path deepLinkToProf=$deepLinkToProf');

    if (AppConfig.forceAdminEntry || deepLinkToProf) {
      debugPrint(
          '[_RootEntryGate] forceAdminEntry=${AppConfig.forceAdminEntry}');
      return _AppEntryTarget.profAdmin;
    }

    final auth = locator<AuthProvider>();
    await auth.checkAuthStatus();
    final role = auth.user?.role;
    final isAdmin = auth.status == AuthStatus.authenticated &&
        (role == 'super_admin' || role == 'school_admin');
    debugPrint(
      '[_RootEntryGate] authStatus=${auth.status} role=$role isAdmin=$isAdmin',
    );
    return isAdmin ? _AppEntryTarget.profAdmin : _AppEntryTarget.lms;
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<_AppEntryTarget>(
      future: _targetFuture,
      builder: (context, snapshot) {
        final theme = context.watch<ThemeProvider>();

        if (snapshot.hasError) {
          return MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: AppTheme.lightTheme(),
            home: Scaffold(
              body: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: SelectableText(
                    'Startup error: ${snapshot.error}',
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ),
          );
        }

        if (!snapshot.hasData) {
          return MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: AppTheme.lightTheme(),
            darkTheme: AppTheme.darkTheme(),
            themeMode: theme.isLightMode ? ThemeMode.light : ThemeMode.dark,
            home: const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            ),
          );
        }

        if (snapshot.data == _AppEntryTarget.profAdmin) {
          return const ProfExcellentEntry();
        }

        return MaterialApp(
          title: appText.webinar,
          navigatorKey: navigatorKey,
          navigatorObservers: <NavigatorObserver>[
            Constants.singleCourseRouteObserver,
            Constants.contentRouteObserver,
          ],
          locale: context.locale,
          supportedLocales: context.supportedLocales,
          localizationsDelegates: [
            ...context.localizationDelegates,
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          scrollBehavior: ScrollConfiguration.of(context).copyWith(
            dragDevices: {
              PointerDeviceKind.touch,
              PointerDeviceKind.mouse,
            },
          ),
          theme: AppTheme.lightTheme(),
          darkTheme: AppTheme.darkTheme(),
          themeMode: theme.isLightMode ? ThemeMode.light : ThemeMode.dark,
          debugShowCheckedModeBanner: false,
          initialRoute: SplashPage.pageName,
          routes: {
            MainPage.pageName: (context) => const MainPage(),
            SplashPage.pageName: (context) => const SplashPage(),
            IntroPage.pageName: (context) => const IntroPage(),
            LoginPage.pageName: (context) => const LoginPage(),
            RegisterPage.pageName: (context) => const RegisterPage(),
            VerifyCodePage.pageName: (context) => const VerifyCodePage(),
            ForgetPasswordPage.pageName: (context) =>
                const ForgetPasswordPage(),
            FilterCategoryPage.pageName: (context) =>
                const FilterCategoryPage(),
            SuggestedSearchPage.pageName: (context) =>
                const SuggestedSearchPage(),
            ResultSearchPage.pageName: (context) => const ResultSearchPage(),
            DetailsBlogPage.pageName: (context) => const DetailsBlogPage(),
            SingleCoursePage.pageName: (context) => const SingleCoursePage(),
            LearningPage.pageName: (context) => const LearningPage(),
            SearchForumPage.pageName: (context) => const SearchForumPage(),
            ForumAnswerPage.pageName: (context) => const ForumAnswerPage(),
            NotificationPage.pageName: (context) => const NotificationPage(),
            CartPage.pageName: (context) => const CartPage(),
            CheckoutPage.pageName: (context) => const CheckoutPage(),
            SingleContentPage.pageName: (context) => const SingleContentPage(),
            WebViewPage.pageName: (context) => const WebViewPage(),
            BankAccountsPage.pageName: (context) => const BankAccountsPage(),
            UserProfilePage.pageName: (context) => const UserProfilePage(),
            AssignmentsPage.pageName: (context) => const AssignmentsPage(),
            AssignmentOverviewPage.pageName: (context) =>
                const AssignmentOverviewPage(),
            SubmissionsPage.pageName: (context) => const SubmissionsPage(),
            AssignmentHistoryPage.pageName: (context) =>
                const AssignmentHistoryPage(),
            FinancialPage.pageName: (context) => const FinancialPage(),
            CourseOverviewPage.pageName: (context) =>
                const CourseOverviewPage(),
            MeetingsPage.pageName: (context) => const MeetingsPage(),
            MeetingDetailsPage.pageName: (context) =>
                const MeetingDetailsPage(),
            CommentsPage.pageName: (context) => const CommentsPage(),
            CommentDetailsPage.pageName: (context) =>
                const CommentDetailsPage(),
            SettingPage.pageName: (context) => const SettingPage(),
            QuizzesPage.pageName: (context) => const QuizzesPage(),
            QuizInfoPage.pageName: (context) => const QuizInfoPage(),
            QuizPage.pageName: (context) => const QuizPage(),
            CertificatesPage.pageName: (context) => const CertificatesPage(),
            CertificatesDetailsPage.pageName: (context) =>
                const CertificatesDetailsPage(),
            CertificatesStudentPage.pageName: (context) =>
                const CertificatesStudentPage(),
            SubscriptionPage.pageName: (context) => const SubscriptionPage(),
            FavoritesPage.pageName: (context) => const FavoritesPage(),
            DashboardPage.pageName: (context) => const DashboardPage(),
            SupportMessagePage.pageName: (context) =>
                const SupportMessagePage(),
            ConversationPage.pageName: (context) => const ConversationPage(),
            PdfViewerPage.pageName: (context) => const PdfViewerPage(),
            RewardPointPage.pageName: (context) => const RewardPointPage(),
            MaintenancePage.pageName: (context) => const MaintenancePage(),
            PaymentStatusPage.pageName: (context) => const PaymentStatusPage(),
            IpEmptyStatePage.pageName: (context) => const IpEmptyStatePage(),
            InternetConnectionPage.pageName: (context) =>
                const InternetConnectionPage(),
            OfflineListCoursePage.pageName: (context) =>
                const OfflineListCoursePage(),
            OfflineSingleCoursePage.pageName: (context) =>
                const OfflineSingleCoursePage(),
            OfflineSingleContentPage.pageName: (context) =>
                const OfflineSingleContentPage(),
          },
        );
      },
    );
  }
}
