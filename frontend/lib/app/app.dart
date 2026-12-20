import 'package:frontend/l10n/app_localizations.dart';
import 'package:frontend/core/config/app_properties.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_tanstack_query/flutter_tanstack_query.dart';
import 'package:frontend/app/routers.dart';
import 'package:frontend/core/di/theme.dart';
import 'package:frontend/core/auth/session_bootstrap_page.dart';

class VitalinkApp extends StatelessWidget {
  const VitalinkApp({super.key, required this.queryClient});

  final QueryClient queryClient;

  @override
  Widget build(BuildContext context) {
    // Capture before Navigator pushes bootstrap and updates the browser URL.
    final requestedInitialRoute = kIsWeb
        ? Uri.base.fragment
        : WidgetsBinding.instance.platformDispatcher.defaultRouteName;
    return QueryClientProvider(
      client: queryClient,
      child: AppPropertyScope(
        child: AnimatedBuilder(
          animation: AppProperties.instance,
          builder: (context, _) => MaterialApp(
            locale: AppProperties.instance.locale,
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            navigatorKey: AppRouter.navigatorKey,
            navigatorObservers: [AppRouter.routeTracker],
            title: AppCopy.text('branding.appName'),
            theme: AppTheme.light.copyWith(
              colorScheme: AppTheme.light.colorScheme.copyWith(
                primary: AppProperties.instance.color('theme.primary'),
                secondary: AppProperties.instance.color('theme.secondary'),
                tertiary: AppProperties.instance.color('theme.accent'),
              ),
            ),
            // darkTheme: AppTheme.dark,
            initialRoute: AppRouter.initialRoute,
            // Start with one bootstrap route, rather than letting Flutter
            // generate '/' beneath a deep link and race two redirects.
            onGenerateInitialRoutes: (_) => [
              MaterialPageRoute<void>(
                settings: const RouteSettings(name: AppRouter.initialRoute),
                builder: (_) =>
                    SessionBootstrapPage(requestedRoute: requestedInitialRoute),
              ),
            ],
            routes: AppRouter.routes,
            debugShowCheckedModeBanner: false,
          ),
        ),
      ),
    );
  }
}
