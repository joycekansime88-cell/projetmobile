import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'app/app.dart';
import 'app/routes.dart';
import 'core/database/database_helper.dart';
import 'features/auth/data/auth_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await DatabaseHelper.initPlatform();
  await initializeDateFormatting('fr_FR', null);
  // Initialise la DB (création + seed si première ouverture)
  await DatabaseHelper.instance.database;
  await AuthRepository().restoreSession();
  final router = createRouter();
  runApp(PizzeriaApp(router: router));
}
