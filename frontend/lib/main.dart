import 'package:frontend/core/config/app_properties.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_tanstack_query/flutter_tanstack_query.dart';
import 'package:frontend/app/app.dart';
import 'package:frontend/core/di/app_dependencies.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await AppProperties.instance.initialize();
  // The package's persistent initializer calls native path_provider APIs.
  // Web uses its existing in-memory cache deliberately; no clinical data is
  // newly persisted in browser storage.
  if (!kIsWeb) await QueryCache.instance.initialize();
  await NetworkPolicy.instance.initialize();
  await AppDependencies.pushNotifications.initialize();

  final queryClient = AppDependencies.createQueryClient(
    onError: (error) => debugPrint('Query error: $error'),
  );

  runApp(VitalinkApp(queryClient: queryClient));
}
