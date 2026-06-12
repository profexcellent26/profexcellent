import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:profexcellent_teacher/l10n/app_localizations.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_quill/flutter_quill.dart' as quill;
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'config/di.dart';
import 'config/router.dart';
import 'core/keys.dart';
import 'core/state/app_shell_controller.dart';
import 'core/state/locale_prefs_controller.dart';
import 'core/state/teacher_profile_controller.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/auth_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await dotenv.load(fileName: 'assets/.env');
  } catch (_) {
    // .env is optional — fall back to --dart-define values.
  }

  await configureDependencies();
  await sl<AuthController>().restoreSession();

  final auth = sl<AuthController>();
  final router = createRouter(auth);
  final locale = LocalePrefsController();
  await locale.load();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthController>.value(value: auth),
        ChangeNotifierProvider(create: (_) => AppShellController()),
        ChangeNotifierProvider<LocalePrefsController>.value(value: locale),
        ChangeNotifierProvider<TeacherProfileController>.value(
          value: sl<TeacherProfileController>(),
        ),
      ],
      child: ProfExcellentTeacherApp(router: router),
    ),
  );
}

class ProfExcellentTeacherApp extends StatelessWidget {
  const ProfExcellentTeacherApp({super.key, required this.router});

  final GoRouter router;

  @override
  Widget build(BuildContext context) {
    final loc = context.watch<LocalePrefsController>();
    final rtl = loc.locale.languageCode == 'ar';

    return MaterialApp.router(
      title: 'ProfExcellent — Teacher panel',
      debugShowCheckedModeBanner: false,
      scaffoldMessengerKey: rootScaffoldMessengerKey,
      theme: buildTeacherTheme(),
      routerConfig: router,
      locale: loc.locale,
      builder: (context, child) {
        return Directionality(
          textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
          child: child ?? const SizedBox.shrink(),
        );
      },
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        quill.FlutterQuillLocalizations.delegate,
      ],
      supportedLocales: const [
        Locale('en'),
        Locale('fr'),
        Locale('ar'),
      ],
    );
  }
}
