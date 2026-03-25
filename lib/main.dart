import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:logbook_010/features/onboarding/onboarding_view.dart';
import 'package:logbook_010/features/services/auth_service.dart';
import 'package:logbook_010/features/services/local_db_service.dart';
import 'package:logbook_010/features/services/mongo_services.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Hive.initFlutter();
  await dotenv.load(fileName: ".env");

  final localDb = LocalDatabaseService();
  await localDb.initHive();

  final authService = AuthService();
  await authService.initAuth();

  final mongoService = MongoService();
  await mongoService.connect();

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Logbook App',
      theme: ThemeData(primaryColor: Colors.blue, fontFamily: 'Lexend'),
      home: const OnboardingView(),
    );
  }
}
