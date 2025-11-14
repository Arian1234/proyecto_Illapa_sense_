import 'dart:developer';

import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:termohigro_cloudv2/modulo_bot/view_bot.dart'
    show JsonUploadScreen;
import 'package:termohigro_cloudv2/screens/colores/app_theme.dart'
    show appTheme;

import 'screens/splash_screen.dart';
import 'screens/firebase_config_screen.dart';
import 'screens/admin_register_screen.dart';
import 'screens/login_screen.dart';
import 'screens/dashboard_principal_screen.dart';
import 'services/firebase_service.dart';
import 'services/auth_service.dart';
import 'models/user_model.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Inicializar SharedPreferences primero
  final prefs = await SharedPreferences.getInstance();
  // Verificar si ya hay credenciales guardadas
  final savedApiKey = prefs.getString('fb_api_key');
  final savedProjectId = prefs.getString('fb_project_id');
  final savedAppId = prefs.getString('fb_app_id');
  log('api ${savedApiKey}');
  log('projectId ${savedProjectId}');
  log('appId ${savedAppId}');

  if (savedApiKey != null && savedProjectId != null && savedAppId != null) {
    // Inicializar Firebase con las credenciales guardadas
    await Firebase.initializeApp(
      options: FirebaseOptions(
        apiKey: savedApiKey,
        appId: savedAppId,
        messagingSenderId: savedProjectId,
        projectId: savedProjectId,
        authDomain: '$savedProjectId.firebaseapp.com',
        storageBucket: '$savedProjectId.appspot.com',
      ),
    );
  } else {
    // Inicializar Firebase con opciones por defecto o vacías
    // Esto puede fallar, así que lo manejamos con try-catch
    try {
      await Firebase.initializeApp();
    } catch (e) {
      print('Firebase no está configurado: $e');
      // Continuar sin Firebase inicializado
    }
  }

  // WidgetsFlutterBinding.ensureInitialized();

  // await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  // // await Firebase.initializeApp();

  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthService()),
        ChangeNotifierProvider(create: (_) => FirebaseService()),
      ],
      child: MaterialApp(
        // debugShowMaterialGrid: false,
        debugShowCheckedModeBanner: false,
        title: 'Illapa Sense',
        theme: ThemeData(
          fontFamily: 'Ubuntu', // ← aquí se aplica la fuente
          useMaterial3: true,
        ),
        home: JsonUploadScreen(),
        // home: SplashScreen(),
        routes: {
          '/firebase_config': (context) => FirebaseConfigScreen(),
          '/admin_register': (context) => AdminRegisterScreen(),
          '/login': (context) => LoginScreen(),
          '/dashboard': (context) => DashboardPrincipalScreen(),
        },
      ),
    );
  }
}
