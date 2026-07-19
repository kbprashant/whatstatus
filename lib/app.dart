import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/constants/app_constants.dart';
import 'core/permissions/android_version_helper.dart';
import 'core/permissions/status_access_service.dart';
import 'core/theme/app_theme.dart';
import 'data/datasources/legacy_status_datasource.dart';
import 'data/datasources/saf_status_datasource.dart';
import 'data/repositories/status_repository_impl.dart';
import 'domain/repositories/status_repository.dart';
import 'domain/usecases/get_saved_file_names.dart';
import 'domain/usecases/get_statuses.dart';
import 'domain/usecases/save_status.dart';
import 'presentation/screens/home/home_screen.dart';
import 'presentation/screens/onboarding/onboarding_screen.dart';
import 'presentation/screens/permission/permission_screen.dart';
import 'presentation/state/permission_provider.dart';
import 'presentation/state/status_list_provider.dart';

/// Composition root. Everything below is manual, constructor-based wiring -
/// deliberately no DI framework (get_it/injectable etc.), since a handful
/// of classes doesn't justify one. Each dependency is created once here and
/// handed down, which is enough to keep classes testable and swappable
/// (e.g. StatusRepository could be swapped for a fake in a widget test)
/// without adding indirection the app doesn't need yet.
class WhatStatusApp extends StatelessWidget {
  const WhatStatusApp({super.key});

  @override
  Widget build(BuildContext context) {
    final versionHelper = AndroidVersionHelper();
    final accessService = StatusAccessService(versionHelper: versionHelper);

    final StatusRepository repository = StatusRepositoryImpl(
      legacyDataSource: LegacyStatusDataSource(),
      safDataSource: SafStatusDataSource(accessService),
      accessService: accessService,
      versionHelper: versionHelper,
    );

    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => PermissionProvider(accessService)),
        ChangeNotifierProvider(
          create: (_) => StatusListProvider(
            GetStatuses(repository),
            SaveStatus(repository),
            GetSavedFileNames(repository),
          ),
        ),
      ],
      child: MaterialApp(
        title: AppConstants.appName,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        home: const _StartupRouter(),
      ),
    );
  }
}

/// Decides which screen to land on at cold start: onboarding (first ever
/// launch), permission screen (onboarding done but access not yet granted),
/// or straight to the grid.
class _StartupRouter extends StatefulWidget {
  const _StartupRouter();

  @override
  State<_StartupRouter> createState() => _StartupRouterState();
}

class _StartupRouterState extends State<_StartupRouter> {
  Widget? _resolved;

  @override
  void initState() {
    super.initState();
    _resolve();
  }

  Future<void> _resolve() async {
    final prefs = await SharedPreferences.getInstance();
    final onboardingDone = prefs.getBool(AppConstants.prefKeyOnboardingComplete) ?? false;

    if (!onboardingDone) {
      setState(() => _resolved = const OnboardingScreen());
      return;
    }

    final hasAccess = await context.read<PermissionProvider>().checkAccessAndReturn();
    setState(() => _resolved = hasAccess ? const HomeScreen() : const PermissionScreen());
  }

  @override
  Widget build(BuildContext context) {
    return _resolved ?? const Scaffold(body: Center(child: CircularProgressIndicator()));
  }
}
