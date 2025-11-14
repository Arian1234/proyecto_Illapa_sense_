import 'package:cloud_firestore/cloud_firestore.dart' show FirebaseFirestore;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/firebase_service.dart';
import '../services/auth_service.dart';
import 'firebase_config_screen.dart';
import 'admin_register_screen.dart';
import 'login_screen.dart';
import 'dashboard_principal_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  _SplashScreenState createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _initializeApp();
  }

  Future<void> _initializeApp() async {
    await Future.delayed(Duration(seconds: 4));

    final prefs = await SharedPreferences.getInstance();
    final hasFirebaseConfig = prefs.getString('fb_api_key') != null;

    if (!hasFirebaseConfig) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => FirebaseConfigScreen()),
      );
      return;
    }

    final firebaseReady = await FirebaseService.initializeFirebase();
    if (!firebaseReady) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => FirebaseConfigScreen()),
      );
      return;
    }

    final authService = Provider.of<AuthService>(context, listen: false);
    await authService.loadCurrentUser();

    if (authService.currentUser != null) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => DashboardPrincipalScreen()),
      );
    } else {
      final hasAdmin = await _checkIfAdminExists();
      if (hasAdmin) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => LoginScreen()),
        );
      } else {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => AdminRegisterScreen()),
        );
      }
    }
  }

  Future<bool> _checkIfAdminExists() async {
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('users')
          .where('role', isEqualTo: 'admin')
          .limit(1)
          .get();
      return snapshot.docs.isNotEmpty;
    } catch (e) {
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final _width = MediaQuery.of(context).size.width;
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Icon(Icons.thermostat, size: 80, color: Colors.white),
            Image(
              image: AssetImage('assets/images/logo.png'),
              width: _width * .7,
            ),
            SizedBox(height: 30),

            CircularProgressIndicator(color: Colors.amber.shade700),
            SizedBox(height: 20),
            Text(
              'Inicializando sistema...',
              style: TextStyle(
                color: Colors.black87,
                fontWeight: FontWeight.w400,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
