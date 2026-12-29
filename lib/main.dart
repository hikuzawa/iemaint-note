import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import 'l10n/app_l10n.dart';
import 'screens/main_shell.dart';
import 'services/ad_service.dart';
import 'services/maintenance_store.dart';
import 'services/notification_service.dart';
import 'services/pro_controller.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = MaintenanceStore();
  final pro = ProController();
  await Future.wait([
    store.init(),
    pro.init(),
    NotificationService.init(),
  ]);
  unawaited(AdService.init());

  runApp(IeMaintNoteApp(store: store, pro: pro));
}

class IeMaintNoteApp extends StatelessWidget {
  const IeMaintNoteApp({
    super.key,
    required this.store,
    required this.pro,
    this.enableAds = true,
    this.locale,
  });

  final MaintenanceStore store;
  final ProController pro;
  final bool enableAds;
  final Locale? locale;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<MaintenanceStore>.value(value: store),
        ChangeNotifierProvider<ProController>.value(value: pro),
      ],
      child: Consumer<MaintenanceStore>(
        builder: (context, currentStore, _) {
          final effectiveLocale =
              locale ?? AppL10n.localeOverrideFor(currentStore.settings.language);
          return MaterialApp(
            onGenerateTitle: (context) => AppL10n.of(context).appName,
            debugShowCheckedModeBanner: false,
            theme: AppTheme.buildLight(),
            locale: effectiveLocale,
            supportedLocales: AppL10n.supportedLocales,
            localeResolutionCallback: AppL10n.resolveLocale,
            localizationsDelegates: const [
              AppL10n.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            home: MainShell(enableAds: enableAds),
          );
        },
      ),
    );
  }
}
