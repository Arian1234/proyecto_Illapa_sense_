import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart' show ChangeNotifier;
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FirebaseService with ChangeNotifier {
  static bool _initialized = false;

  // En FirebaseService, modifica el método getDeviceDataWithSampling
  static Future<List<Map<String, dynamic>>> getDeviceDataWithSampling(
    String deviceId,
    DateTime startDate,
    DateTime endDate, {
    int samplingInterval = 1,
    bool returnAvailableData = true, // Nuevo parámetro
  }) async {
    try {
      // Primero, verificar si hay datos en el rango exacto
      var query = FirebaseFirestore.instance
          .collection('lecturas')
          .where('deviceID', isEqualTo: deviceId)
          .where(
            'fechaHora',
            isGreaterThanOrEqualTo: startDate.toIso8601String(),
          )
          .where('fechaHora', isLessThanOrEqualTo: endDate.toIso8601String())
          .orderBy('fechaHora');

      var snapshot = await query.get();

      // Si no hay datos en el rango exacto pero returnAvailableData es true,
      // buscar los datos más recientes disponibles
      if (snapshot.docs.isEmpty && returnAvailableData) {
        print('No hay datos en el rango exacto, buscando datos disponibles...');

        // Obtener los datos más recientes disponibles
        final availableSnapshot = await FirebaseFirestore.instance
            .collection('lecturas')
            .where('deviceID', isEqualTo: deviceId)
            .orderBy('fechaHora', descending: true)
            .limit(100) // Limitar para no sobrecargar
            .get();

        if (availableSnapshot.docs.isNotEmpty) {
          // Filtrar solo los datos que estén dentro del rango posible
          final allData = availableSnapshot.docs.map((doc) {
            final data = doc.data();
            final dateTime = _parseDateTime(data['fecha'], data['hora']);
            return {
              'fecha': data['fecha'],
              'hora': data['hora'],
              'timestamp': dateTime.millisecondsSinceEpoch,
              'temperatura': data['temperatura']?.toDouble() ?? 0.0,
              'humedad': data['humedad']?.toDouble() ?? 0.0,
              'alarma': data['alarma'],
              'docId': doc.id,
            };
          }).toList();

          // Ordenar por fecha (más antiguo primero)
          allData.sort((a, b) => a['timestamp'].compareTo(b['timestamp']));

          // Aplicar muestreo si es necesario
          if (samplingInterval > 1) {
            return _applySampling(allData, samplingInterval);
          }

          return allData;
        }
      }

      if (snapshot.docs.isEmpty) {
        return [];
      }

      final allData = snapshot.docs.map((doc) {
        final data = doc.data();
        final dateTime = _parseDateTime(data['fecha'], data['hora']);
        return {
          'fecha': data['fecha'],
          'hora': data['hora'],
          'timestamp': dateTime.millisecondsSinceEpoch,
          'temperatura': data['temperatura']?.toDouble() ?? 0.0,
          'humedad': data['humedad']?.toDouble() ?? 0.0,
          'alarma': data['alarma'],
          'docId': doc.id,
        };
      }).toList();

      // Aplicar muestreo si es necesario
      if (samplingInterval > 1) {
        return _applySampling(allData, samplingInterval);
      }

      return allData;
    } catch (e) {
      print('Error getting sampled data: $e');
      return [];
    }
  }
  // static Future<List<Map<String, dynamic>>> getDeviceDataWithSampling(
  //   String deviceId,
  //   DateTime startDate,
  //   DateTime endDate, {
  //   int samplingInterval = 1, // minutos entre muestras
  // }) async {
  //   try {
  //     // Obtener todos los datos del rango
  //     final snapshot = await FirebaseFirestore.instance
  //         .collection('lecturas')
  //         .where('deviceID', isEqualTo: deviceId)
  //         .where(
  //           'fechaHora',
  //           isGreaterThanOrEqualTo: startDate.toIso8601String(),
  //         )
  //         .where('fechaHora', isLessThanOrEqualTo: endDate.toIso8601String())
  //         .orderBy('fechaHora')
  //         .get();

  //     if (snapshot.docs.isEmpty) return [];

  //     final allData = snapshot.docs.map((doc) {
  //       final data = doc.data();
  //       final dateTime = _parseDateTime(data['fecha'], data['hora']);
  //       return {
  //         'fecha': data['fecha'],
  //         'hora': data['hora'],
  //         'timestamp': dateTime.millisecondsSinceEpoch,
  //         'temperatura': data['temperatura']?.toDouble() ?? 0.0,
  //         'humedad': data['humedad']?.toDouble() ?? 0.0,
  //         'alarma': data['alarma'],
  //         'docId': doc.id,
  //       };
  //     }).toList();

  //     // Aplicar muestreo si es necesario
  //     if (samplingInterval > 1) {
  //       return _applySampling(allData, samplingInterval);
  //     }

  //     return allData;
  //   } catch (e) {
  //     print('Error getting sampled data: $e');
  //     return [];
  //   }
  // }

  static List<Map<String, dynamic>> _applySampling(
    List<Map<String, dynamic>> data,
    int samplingIntervalMinutes,
  ) {
    if (data.length <= 120) return data; // No muestrear si son pocos datos

    List<Map<String, dynamic>> sampledData = [];
    final intervalMs =
        samplingIntervalMinutes * 60 * 1000; // minutos a milisegundos

    DateTime? lastSampledTime;

    for (final point in data) {
      final currentTime = DateTime.fromMillisecondsSinceEpoch(
        point['timestamp'],
      );

      if (lastSampledTime == null ||
          currentTime.difference(lastSampledTime).inMilliseconds >=
              intervalMs) {
        sampledData.add(point);
        lastSampledTime = currentTime;
      }
    }

    return sampledData;
  }

  static DateTime _parseDateTime(String date, String time) {
    try {
      return DateFormat('yyyy-MM-dd HH:mm:ss').parse('$date $time');
    } catch (e) {
      return DateTime.now();
    }
  }

  // Método para exportar CSV
  static Future<String> exportToCSV(List<Map<String, dynamic>> data) async {
    if (data.isEmpty) return '';

    final csvBuffer = StringBuffer();

    // Encabezados
    csvBuffer.writeln('Fecha,Hora,Temperatura (°C),Humedad (%),Estado,Alerta');

    // Datos
    for (final item in data) {
      csvBuffer.writeln(
        '${item['fecha']},${item['hora']},'
        '${item['temperatura']},${item['humedad']},'
        '${item['alarma']},${_getAlertDescription(item['alarma'])}',
      );
    }

    return csvBuffer.toString();
  }

  static String _getAlertDescription(String alarma) {
    switch (alarma) {
      case 'ALTA_TEMP':
        return 'Temperatura Alta';
      case 'BAJA_TEMP':
        return 'Temperatura Baja';
      case 'ALTA_HUM':
        return 'Humedad Alta';
      case 'BAJA_HUM':
        return 'Humedad Baja';
      default:
        return 'Normal';
    }
  }

  static Future<bool> initializeFirebase() async {
    try {
      if (_initialized) return true;

      final prefs = await SharedPreferences.getInstance();
      final apiKey = prefs.getString('fb_api_key');
      final projectId = prefs.getString('fb_project_id');
      final appId = prefs.getString('fb_app_id');

      if (apiKey == null || projectId == null || appId == null) {
        return false;
      }

      // await prefs.setString('fb_api_key', apiKey);
      // await prefs.setString('fb_project_id', projectId);
      // await prefs.setString('fb_app_id', appId);
      await Firebase.initializeApp(
        options: FirebaseOptions(
          apiKey: apiKey,
          appId: appId,
          messagingSenderId: projectId,
          projectId: projectId,
          authDomain: '$projectId.firebaseapp.com',
          storageBucket: '$projectId.appspot.com',
        ),
      );

      _initialized = true;
      return true;
    } catch (e) {
      print('Error inicializando Firebase: $e');
      return false;
    }
  }

  static Future<bool> validateCredentials({
    required String apiKey,
    required String projectId,
    required String appId,
    String? email,
    String? password,
  }) async {
    try {
      // Verificar Firestore
      final firestore = FirebaseFirestore.instance;
      await firestore.collection('test').limit(1).get();

      // Verificar Auth si se proporcionan credenciales
      if (email != null && password != null) {
        final auth = FirebaseAuth.instance;
        await auth.signInWithEmailAndPassword(email: email, password: password);

        // Cerrar sesión después de validar
        await auth.signOut();
      }

      return true;
    } catch (e) {
      print('Error validando credenciales: $e');
      return false;
    }
  }

  static Future<bool> createUser({
    required String email,
    required String password,
    required String name,
    required String role,
  }) async {
    try {
      final userCredential = await FirebaseAuth.instance
          .createUserWithEmailAndPassword(email: email, password: password);

      await FirebaseFirestore.instance
          .collection('users')
          .doc(userCredential.user!.uid)
          .set({
            'name': name,
            'email': email,
            'role': role,
            'createdAt': DateTime.now(),
            'active': true,
          });

      return true;
    } catch (e) {
      print('Error creando usuario: $e');
      return false;
    }
  }

  static Future<void> saveCredentials({
    required String alias,
    required String apiKey,
    required String projectId,
    required String appId,
    String? email,
    String? password,
    String? wifiSSID,
    String? wifiPassword,
    double? tempMin,
    double? tempMax,
    double? humMin,
    double? humMax,
    String? telegramToken,
    String? telegramChatId,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('config_alias', alias);
    await prefs.setString('fb_api_key', apiKey);
    await prefs.setString('fb_project_id', projectId);
    await prefs.setString('fb_app_id', appId);
    if (email != null) await prefs.setString('fb_email', email);
    if (password != null) await prefs.setString('fb_password', password);
    if (wifiSSID != null) await prefs.setString('wifi_ssid', wifiSSID);
    if (wifiPassword != null)
      await prefs.setString('wifi_password', wifiPassword);
    if (tempMin != null) await prefs.setDouble('temp_min', tempMin);
    if (tempMax != null) await prefs.setDouble('temp_max', tempMax);
    if (humMin != null) await prefs.setDouble('hum_min', humMin);
    if (humMax != null) await prefs.setDouble('hum_max', humMax);
    if (telegramToken != null)
      await prefs.setString('telegram_token', telegramToken);
    if (telegramChatId != null)
      await prefs.setString('telegram_chat_id', telegramChatId);

    _initialized = false;
    await initializeFirebase();
  }

  static Stream<QuerySnapshot> getDeviceData(
    String deviceId, {
    DateTime? startDate,
    DateTime? endDate,
  }) {
    var query = FirebaseFirestore.instance
        .collection('lecturas')
        .where('deviceID', isEqualTo: deviceId)
        .orderBy('fechaHora', descending: true);

    if (startDate != null && endDate != null) {
      query = query
          .where(
            'fechaHora',
            isGreaterThanOrEqualTo: startDate.toIso8601String(),
          )
          .where('fechaHora', isLessThanOrEqualTo: endDate.toIso8601String());
    }

    return query.snapshots();
  }

  static Stream<QuerySnapshot> getDevices() {
    return FirebaseFirestore.instance
        .collection('dispositivos')
        .where('activo', isEqualTo: true)
        .snapshots();
  }

  static Future<List<Map<String, dynamic>>> getDeviceDataForReport(
    String deviceId,
    DateTime startDate,
    DateTime endDate,
  ) async {
    final snapshot = await FirebaseFirestore.instance
        .collection('lecturas')
        .where('deviceID', isEqualTo: deviceId)
        .where('fechaHora', isGreaterThanOrEqualTo: startDate.toIso8601String())
        .where('fechaHora', isLessThanOrEqualTo: endDate.toIso8601String())
        .orderBy('fechaHora')
        .get();

    return snapshot.docs.map((doc) {
      final data = doc.data();
      return {
        'fecha': data['fecha'],
        'hora': data['hora'],
        'temperatura': data['temperatura'],
        'humedad': data['humedad'],
        'alarma': data['alarma'],
      };
    }).toList();
  }
}
