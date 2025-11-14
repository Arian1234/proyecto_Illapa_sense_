// import 'dart:async' show StreamSubscription;

// import 'package:flutter/material.dart';
// import 'package:flutter_blue_plus/flutter_blue_plus.dart' hide BluetoothService;
// import 'package:intl/intl.dart' show DateFormat;
// import 'package:shared_preferences/shared_preferences.dart';

// import '../services/bluetooth_service.dart';

// class DispositivosConfiguracionScreen extends StatefulWidget {
//   @override
//   _DispositivosConfiguracionScreenState createState() =>
//       _DispositivosConfiguracionScreenState();
// }

// class _DispositivosConfiguracionScreenState
//     extends State<DispositivosConfiguracionScreen> {
//   final BluetoothServiceManager _bluetoothService = BluetoothServiceManager();
//   List<BluetoothDevice> _devices = [];
//   bool _isScanning = false;
//   bool _isConnecting = false;
//   BluetoothDevice? _connectedDevice;
//   String _deviceStatus = 'Desconectado';

//   StreamSubscription<String>? _statusSubscription;
//   StreamSubscription<String>? _debugSubscription;
//   List<String> _debugLogs = [];
//   String _currentStatus = 'Desconectado';

//   @override
//   void initState() {
//     super.initState();
//     _initializeBluetooth();
//     _setupStreams();
//   }

//   void _setupStreams() {
//     _statusSubscription = _bluetoothService.statusStream.listen((status) {
//       setState(() {
//         _currentStatus = status;
//       });
//       _addDebugLog('📢 $status');
//     });

//     _debugSubscription = _bluetoothService.debugStream.listen((debug) {
//       _addDebugLog(debug);
//     });
//   }

//   void _addDebugLog(String message) {
//     setState(() {
//       _debugLogs.add(
//         '${DateFormat('HH:mm:ss').format(DateTime.now())} - $message',
//       );
//       if (_debugLogs.length > 50) {
//         _debugLogs.removeAt(0);
//       }
//     });
//   }

//   void _initializeBluetooth() async {
//     await _bluetoothService.initialize();
//   }

//   void _startScan() async {
//     setState(() {
//       _isScanning = true;
//       _devices.clear();
//     });

//     try {
//       await _bluetoothService.startScan(
//         onDeviceFound: (device) {
//           if (device.name.contains('Termohigro')) {
//             setState(() {
//               if (!_devices.any((d) => d.id == device.id)) {
//                 _devices.add(device);
//               }
//             });
//           }
//         },
//       );
//     } catch (e) {
//       ScaffoldMessenger.of(context).showSnackBar(
//         SnackBar(
//           content: Text(
//             'Bluetooth apagado',
//             style: TextStyle(color: Colors.white),
//           ),
//           backgroundColor: Colors.blue.shade900,
//         ),
//       );
//       print('Error scanning: $e');
//     }

//     setState(() {
//       _isScanning = false;
//     });
//   }

//   void _connectToDevice(BluetoothDevice device) async {
//     setState(() {
//       _isConnecting = true;
//       _deviceStatus = 'Conectando...';
//     });

//     try {
//       await _bluetoothService.connectToDevice(device);

//       setState(() {
//         _connectedDevice = device;
//         _isConnecting = false;
//         _deviceStatus = 'Conectado';
//       });

//       // Obtener configuración actual del dispositivo
//       _getDeviceConfig();
//     } catch (e) {
//       setState(() {
//         _isConnecting = false;
//         _deviceStatus = 'Error de conexión';
//       });
//     }
//   }

//   void _getDeviceConfig() async {
//     if (_connectedDevice == null) return;

//     try {
//       final config = await _bluetoothService.getDeviceConfig();
//       // Procesar la configuración recibida
//       print('Configuración recibida: $config');
//     } catch (e) {
//       print('Error obteniendo configuración: $e');
//     }
//   }

//   void _sendConfigToDevice() async {
//     if (_connectedDevice == null) return;

//     final prefs = await SharedPreferences.getInstance();

//     final configData = {
//       'alias': prefs.getString('config_alias') ?? 'Termohigro-01',
//       'wifiSSID': prefs.getString('wifi_ssid') ?? '',
//       'wifiPassword': prefs.getString('wifi_password') ?? '',
//       'fbApiKey': prefs.getString('fb_api_key') ?? '',
//       'fbAppId': prefs.getString('fb_app_id') ?? '',
//       'fbEmail': prefs.getString('fb_email') ?? '',
//       'fbPassword': prefs.getString('fb_password') ?? '',
//       'fbProjectID': prefs.getString('fb_project_id') ?? '',
//       'tempMin': prefs.getDouble('temp_min') ?? 18.0,
//       'tempMax': prefs.getDouble('temp_max') ?? 30.0,
//       'humMin': prefs.getDouble('hum_min') ?? 40.0,
//       'humMax': prefs.getDouble('hum_max') ?? 80.0,
//       'telegramToken': prefs.getString('telegram_token') ?? '',
//       'telegramChatId': prefs.getString('telegram_chat_id') ?? '',
//     };

//     // LOGGING DE LOS DATOS QUE SE ENVIARÁN
//     _logConfigData(configData);

//     try {
//       // Usar el método robusto
//       await _bluetoothService.sendConfigToDeviceRobust(
//         _connectedDevice!,
//         configData,
//       );

//       ScaffoldMessenger.of(context).showSnackBar(
//         SnackBar(content: Text('✅ Configuración enviada al dispositivo')),
//       );
//     } catch (e) {
//       ScaffoldMessenger.of(context).showSnackBar(
//         SnackBar(content: Text('❌ Error enviando configuración: $e')),
//       );
//     }
//   }

//   // ===== MÉTODO DE LOGGING =====
//   // void _logConfigData(Map<String, dynamic> configData) {
//   //   print('=== DATOS DE CONFIGURACIÓN A ENVIAR ===');
//   //   print('📅 ${DateTime.now().toString()}');
//   //   print('');

//   //   print('📛 ALIAS: ${configData['alias']}');
//   //   print('📶 WiFi SSID: ${configData['wifiSSID']}');
//   //   print(
//   //     '🔑 WiFi PASSWORD: ${configData['wifiPassword'].isEmpty ? 'No configurado' : '***'}',
//   //   );
//   //   print('🔐 Firebase API KEY: ${_maskApiKey(configData['fbApiKey'])}');
//   //   print('📱 Firebase APP ID: ${configData['fbAppId']}');
//   //   print('📧 Firebase EMAIL: ${configData['fbEmail']}');
//   //   print(
//   //     '🔒 Firebase PASSWORD: ${configData['fbPassword'].isEmpty ? 'No configurado' : '***'}',
//   //   );
//   //   print('🏢 Firebase PROJECT ID: ${configData['fbProjectID']}');
//   //   print('🌡️  TEMP MÍN: ${configData['tempMin']}°C');
//   //   print('🌡️  TEMP MÁX: ${configData['tempMax']}°C');
//   //   print('💧 HUM MÍN: ${configData['humMin']}%');
//   //   print('💧 HUM MÁX: ${configData['humMax']}%');
//   //   print(
//   //     '🤖 TELEGRAM TOKEN: ${configData['telegramToken'].isEmpty ? 'No configurado' : '***'}',
//   //   );
//   //   print('💬 TELEGRAM CHAT ID: ${configData['telegramChatId']}');

//   //   print('=== FIN DATOS CONFIGURACIÓN ===');
//   //   print('');
//   // }

//   void _logConfigData(Map<String, dynamic> configData) {
//     print('=== DATOS DE CONFIGURACIÓN A ENVIAR ===');
//     print('🔤 FORMATO: CLAVE:VALOR separados por comas');
//     print('');

//     // Mostrar exactamente cómo se formateará
//     String formatted = _formatConfigForLogging(configData);
//     print('📋 CONFIGURACIÓN FORMATEADA:');
//     print(formatted);
//     print('');
//     print('=== FIN DATOS CONFIGURACIÓN ===');
//   }

//   String _formatConfigForLogging(Map<String, dynamic> config) {
//     return "START_CONFIG|" +
//         "ALIAS:${config['alias']}," +
//         "WIFI_SSID:${config['wifiSSID']}," +
//         "WIFI_PASS:${config['wifiPassword']?.isEmpty ?? true ? 'NO_CONFIG' : '***'}," +
//         "FB_API_KEY:${_maskApiKey(config['fbApiKey'])}," +
//         // ... resto de campos
//         "|END_CONFIG";
//   }

//   String _maskApiKey(String apiKey) {
//     if (apiKey.isEmpty) return 'No configurado';
//     if (apiKey.length <= 8) return '***';
//     return '${apiKey.substring(0, 4)}...${apiKey.substring(apiKey.length - 4)}';
//   }

//   void _disconnectDevice() async {
//     if (_connectedDevice != null) {
//       await _bluetoothService.disconnectDevice(_connectedDevice!);
//       setState(() {
//         _connectedDevice = null;
//         _deviceStatus = 'Desconectado';
//       });
//     }
//   }

//   @override
//   Widget build(BuildContext context) {
//     final _width = MediaQuery.of(context).size.width;
//     final _height = MediaQuery.of(context).size.height;
//     return Padding(
//       padding: EdgeInsets.all(16),
//       child: Container(
//         width: _width,
//         height: _height * 1.5,
//         child: Column(
//           children: [
//             // Estado de conexión
//             _buildConnectionStatus(),
//             SizedBox(height: 20),

//             // Botones de control
//             _buildControlButtons(),
//             SizedBox(height: 20),

//             // Panel de debug
//             _buildDebugPanel(),
//             SizedBox(height: 20),
//             // Container(height: 300, child: Text('data')),
//             // Lista de dispositivos
//             Expanded(child: _buildDevicesList()),
//           ],
//         ),
//       ),
//     );
//   }

//   Widget _buildConnectionStatus() {
//     return Card(
//       child: Padding(
//         padding: EdgeInsets.all(16),
//         child: Column(
//           children: [
//             Row(
//               children: [
//                 Icon(
//                   _connectedDevice != null
//                       ? Icons.bluetooth_connected
//                       : Icons.bluetooth_disabled,
//                   color: _connectedDevice != null ? Colors.green : Colors.grey,
//                   size: 40,
//                 ),
//                 SizedBox(width: 16),
//                 Expanded(
//                   child: Column(
//                     crossAxisAlignment: CrossAxisAlignment.start,
//                     children: [
//                       Text(
//                         _connectedDevice?.advName ?? 'No conectado',
//                         style: TextStyle(
//                           fontSize: 18,
//                           fontWeight: FontWeight.bold,
//                         ),
//                       ),
//                       SizedBox(height: 4),
//                       Text(
//                         _currentStatus,
//                         style: TextStyle(
//                           color: _getStatusColor(_currentStatus),
//                           fontWeight: FontWeight.w500,
//                         ),
//                       ),
//                       if (_connectedDevice != null) ...[
//                         SizedBox(height: 4),
//                         Text(
//                           'ID: ${_connectedDevice!.remoteId.str.substring(0, 8)}...',
//                           style: TextStyle(fontSize: 12, color: Colors.grey),
//                         ),
//                       ],
//                     ],
//                   ),
//                 ),
//                 if (_connectedDevice != null)
//                   IconButton(
//                     icon: Icon(Icons.refresh, color: Colors.blue),
//                     onPressed: _testConnection,
//                     tooltip: 'Probar conexión',
//                   ),
//               ],
//             ),
//             SizedBox(height: 8),
//             // Barra de progreso para operaciones en curso
//             if (_isConnecting || _currentStatus.contains('...'))
//               LinearProgressIndicator(
//                 backgroundColor: Colors.grey[200],
//                 valueColor: AlwaysStoppedAnimation<Color>(Colors.blue),
//               ),
//           ],
//         ),
//       ),
//     );
//   }

//   Color _getStatusColor(String status) {
//     if (status.contains('✅') || status.contains('Conectado'))
//       return Colors.green;
//     if (status.contains('❌') || status.contains('Error')) return Colors.red;
//     if (status.contains('...') || status.contains('Conectando'))
//       return Colors.orange;
//     return Colors.grey;
//   }

//   void _testConnection() async {
//     if (_connectedDevice == null) return;

//     try {
//       final result = await _bluetoothService.testDeviceConnection();
//       ScaffoldMessenger.of(context).showSnackBar(
//         SnackBar(content: Text('✅ $result'), backgroundColor: Colors.green),
//       );
//     } catch (e) {
//       ScaffoldMessenger.of(context).showSnackBar(
//         SnackBar(content: Text('❌ Error: $e'), backgroundColor: Colors.red),
//       );
//     }
//   }

//   // ===== BOTONES DE CONTROL MEJORADOS =====
//   Widget _buildControlButtons() {
//     return Column(
//       children: [
//         Row(
//           children: [
//             Expanded(
//               child: ElevatedButton.icon(
//                 onPressed: _isScanning ? null : _startScan,
//                 icon: Icon(_isScanning ? Icons.search_off : Icons.search),
//                 label: Text(
//                   _isScanning ? 'Escaneando...' : 'Buscar Dispositivos',
//                 ),
//                 style: ElevatedButton.styleFrom(
//                   padding: EdgeInsets.symmetric(vertical: 15),
//                   backgroundColor: Colors.amber.shade700,
//                   foregroundColor: Colors.white,
//                 ),
//               ),
//             ),
//             SizedBox(width: 16),
//             if (_connectedDevice != null)
//               Expanded(
//                 child: ElevatedButton.icon(
//                   onPressed: _disconnectDevice,
//                   icon: Icon(Icons.link_off),
//                   label: Text('Desconectar'),
//                   style: ElevatedButton.styleFrom(
//                     backgroundColor: Colors.red,
//                     foregroundColor: Colors.white,
//                     padding: EdgeInsets.symmetric(vertical: 15),
//                   ),
//                 ),
//               ),
//           ],
//         ),
//         SizedBox(height: 10),
//         // ===== BOTÓN PARA ENVIAR CONFIGURACIÓN =====
//         if (_connectedDevice != null)
//           ElevatedButton.icon(
//             onPressed: _sendConfigToDevice,
//             icon: Icon(Icons.send, color: Colors.white),
//             label: Text('Enviar Configuración al Dispositivo'),
//             style: ElevatedButton.styleFrom(
//               backgroundColor: Colors.green,
//               foregroundColor: Colors.white,
//               padding: EdgeInsets.symmetric(vertical: 15, horizontal: 20),
//               minimumSize: Size(double.infinity, 50),
//             ),
//           ),
//       ],
//     );
//   }

//   Widget _buildDebugPanel() {
//     return ExpansionTile(
//       title: Text('Registro de Debug (${_debugLogs.length})'),
//       initiallyExpanded: false,
//       children: [
//         Container(
//           height: 200,
//           padding: EdgeInsets.all(8),
//           decoration: BoxDecoration(
//             color: Colors.black87,
//             borderRadius: BorderRadius.circular(8),
//           ),
//           child: ListView.builder(
//             reverse: true,
//             itemCount: _debugLogs.length,
//             itemBuilder: (context, index) {
//               final log = _debugLogs.reversed.toList()[index];
//               return Text(
//                 log,
//                 style: TextStyle(
//                   color: Colors.white,
//                   fontSize: 12,
//                   fontFamily: 'Monospace',
//                 ),
//               );
//             },
//           ),
//         ),
//         SizedBox(height: 8),
//         Column(
//           children: [
//             Row(
//               children: [
//                 ElevatedButton.icon(
//                   onPressed: () {
//                     setState(() {
//                       _debugLogs.clear();
//                     });
//                   },
//                   icon: Icon(Icons.clear_all, size: 16),
//                   label: Text('Limpiar'),
//                   style: ElevatedButton.styleFrom(
//                     backgroundColor: Colors.grey,
//                     foregroundColor: Colors.white,
//                   ),
//                 ),
//               ],
//             ),
//             Row(
//               children: [
//                 // SizedBox(width: 8),
//                 ElevatedButton.icon(
//                   style: ButtonStyle(
//                     backgroundColor: WidgetStatePropertyAll(Colors.green),
//                     foregroundColor: WidgetStatePropertyAll(Colors.white),
//                   ),
//                   onPressed: _getDeviceConfig,
//                   icon: Icon(Icons.settings, size: 16),
//                   label: Text('Obtener Config'),
//                 ),
//                 SizedBox(width: 8),
//                 // ===== BOTÓN PARA VER CONFIGURACIÓN ACTUAL =====
//                 ElevatedButton.icon(
//                   style: ButtonStyle(
//                     backgroundColor: WidgetStatePropertyAll(Colors.red),
//                     foregroundColor: WidgetStatePropertyAll(Colors.white),
//                   ),
//                   onPressed: _showCurrentConfig,
//                   icon: Icon(Icons.info, size: 16),
//                   label: Text('Ver Config'),
//                 ),
//               ],
//             ),
//           ],
//         ),
//       ],
//     );
//   }

//   // ===== MÉTODO PARA MOSTRAR CONFIGURACIÓN ACTUAL =====
//   void _showCurrentConfig() async {
//     final prefs = await SharedPreferences.getInstance();

//     final configData = {
//       'alias': prefs.getString('config_alias') ?? 'No configurado',
//       'wifiSSID': prefs.getString('wifi_ssid') ?? 'No configurado',
//       'fbApiKey': prefs.getString('fb_api_key') ?? 'No configurado',
//       'fbProjectID': prefs.getString('fb_project_id') ?? 'No configurado',
//       'tempMin': prefs.getDouble('temp_min') ?? 0.0,
//       'tempMax': prefs.getDouble('temp_max') ?? 0.0,
//     };

//     showDialog(
//       context: context,
//       builder: (context) => AlertDialog(
//         title: Text('Configuración Actual'),
//         content: Column(
//           mainAxisSize: MainAxisSize.min,
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: [
//             Text('Alias: ${configData['alias']}'),
//             Text('WiFi: ${configData['wifiSSID']}'),
//             Text('Project ID: ${configData['fbProjectID']}'),
//             Text(
//               'Temp: ${configData['tempMin']}°C - ${configData['tempMax']}°C',
//             ),
//           ],
//         ),
//         actions: [
//           TextButton(
//             onPressed: () => Navigator.pop(context),
//             child: Text('Cerrar'),
//           ),
//         ],
//       ),
//     );
//   }

//   Widget _buildDevicesList() {
//     if (_isScanning && _devices.isEmpty) {
//       return Center(
//         child: Column(
//           mainAxisAlignment: MainAxisAlignment.center,
//           children: [
//             CircularProgressIndicator(),
//             SizedBox(height: 16),
//             Text('Buscando dispositivos Termohigro...'),
//           ],
//         ),
//       );
//     }

//     if (_devices.isEmpty && !_isScanning) {
//       return Center(
//         child: Column(
//           mainAxisAlignment: MainAxisAlignment.center,
//           children: [
//             Icon(Icons.bluetooth_searching, size: 80, color: Colors.indigo),
//             SizedBox(height: 16),
//             Text(
//               'No se encontraron dispositivos',
//               style: TextStyle(fontSize: 16, color: Colors.grey),
//             ),
//             SizedBox(height: 8),
//             Text(
//               'Asegúrate de que los dispositivos ESP32 estén encendidos y en modo Bluetooth',
//               textAlign: TextAlign.center,
//               style: TextStyle(color: Colors.grey),
//             ),
//           ],
//         ),
//       );
//     }

//     return ListView.builder(
//       itemCount: _devices.length,
//       itemBuilder: (context, index) {
//         final device = _devices[index];
//         final isConnected = _connectedDevice?.id == device.id;

//         return Card(
//           margin: EdgeInsets.symmetric(vertical: 4),
//           child: ListTile(
//             leading: Icon(
//               Icons.devices,
//               color: isConnected ? Colors.blue : Colors.grey,
//             ),
//             title: Text(device.advName),
//             subtitle: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [Text('ID: ${device.remoteId.str.substring(0, 8)}...')],
//             ),
//             trailing: _isConnecting && isConnected
//                 ? CircularProgressIndicator()
//                 : ElevatedButton(
//                     onPressed: isConnected
//                         ? null
//                         : () => _connectToDevice(device),
//                     child: Text(isConnected ? 'Conectado' : 'Conectar'),
//                     style: ElevatedButton.styleFrom(
//                       backgroundColor: isConnected ? Colors.green : Colors.blue,
//                       foregroundColor: Colors.white,
//                     ),
//                   ),
//           ),
//         );
//       },
//     );
//   }

//   @override
//   void dispose() {
//     _bluetoothService.dispose();
//     _statusSubscription?.cancel();
//     _debugSubscription?.cancel();
//     super.dispose();
//   }
// }

import 'dart:async' show StreamSubscription;

import 'package:flutter/material.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart' hide BluetoothService;
import 'package:intl/intl.dart' show DateFormat;
import 'package:shared_preferences/shared_preferences.dart';

import '../services/bluetooth_service.dart';

class DispositivosConfiguracionScreen extends StatefulWidget {
  @override
  _DispositivosConfiguracionScreenState createState() =>
      _DispositivosConfiguracionScreenState();
}

class _DispositivosConfiguracionScreenState
    extends State<DispositivosConfiguracionScreen> {
  final BluetoothServiceManager _bluetoothService = BluetoothServiceManager();
  List<BluetoothDevice> _devices = [];
  bool _isScanning = false;
  bool _isConnecting = false;
  BluetoothDevice? _connectedDevice;
  String _deviceStatus = 'Desconectado';

  StreamSubscription<String>? _statusSubscription;
  StreamSubscription<String>? _debugSubscription;
  List<String> _debugLogs = [];
  String _currentStatus = 'Desconectado';

  // Controlador de scroll para el panel principal
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _initializeBluetooth();
    _setupStreams();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _bluetoothService.dispose();
    _statusSubscription?.cancel();
    _debugSubscription?.cancel();
    super.dispose();
  }

  void _setupStreams() {
    _statusSubscription = _bluetoothService.statusStream.listen((status) {
      setState(() {
        _currentStatus = status;
      });
      _addDebugLog('📢 $status');
    });

    _debugSubscription = _bluetoothService.debugStream.listen((debug) {
      _addDebugLog(debug);
    });
  }

  void _addDebugLog(String message) {
    setState(() {
      _debugLogs.add(
        '${DateFormat('HH:mm:ss').format(DateTime.now())} - $message',
      );
      if (_debugLogs.length > 50) {
        _debugLogs.removeAt(0);
      }
    });
  }

  void _initializeBluetooth() async {
    await _bluetoothService.initialize();
  }

  void _startScan() async {
    setState(() {
      _isScanning = true;
      _devices.clear();
    });

    try {
      await _bluetoothService.startScan(
        onDeviceFound: (device) {
          if (device.name.contains('Termohigro')) {
            setState(() {
              if (!_devices.any((d) => d.id == device.id)) {
                _devices.add(device);
              }
            });
          }
        },
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Bluetooth apagado',
            style: TextStyle(color: Colors.white),
          ),
          backgroundColor: Colors.blue.shade900,
        ),
      );
      print('Error scanning: $e');
    }

    setState(() {
      _isScanning = false;
    });
  }

  void _connectToDevice(BluetoothDevice device) async {
    setState(() {
      _isConnecting = true;
      _deviceStatus = 'Conectando...';
    });

    try {
      await _bluetoothService.connectToDevice(device);

      setState(() {
        _connectedDevice = device;
        _isConnecting = false;
        _deviceStatus = 'Conectado';
      });

      _getDeviceConfig();
    } catch (e) {
      setState(() {
        _isConnecting = false;
        _deviceStatus = 'Error de conexión';
      });
    }
  }

  void _getDeviceConfig() async {
    if (_connectedDevice == null) return;

    try {
      final config = await _bluetoothService.getDeviceConfig();
      print('Configuración recibida: $config');
    } catch (e) {
      print('Error obteniendo configuración: $e');
    }
  }

  void _sendConfigToDevice() async {
    if (_connectedDevice == null) return;

    final prefs = await SharedPreferences.getInstance();

    final configData = {
      'alias': prefs.getString('config_alias') ?? 'Termohigro-01',
      'wifiSSID': prefs.getString('wifi_ssid') ?? '',
      'wifiPassword': prefs.getString('wifi_password') ?? '',
      'fbApiKey': prefs.getString('fb_api_key') ?? '',
      'fbAppId': prefs.getString('fb_app_id') ?? '',
      'fbEmail': prefs.getString('fb_email') ?? '',
      'fbPassword': prefs.getString('fb_password') ?? '',
      'fbProjectID': prefs.getString('fb_project_id') ?? '',
      'tempMin': prefs.getDouble('temp_min') ?? 18.0,
      'tempMax': prefs.getDouble('temp_max') ?? 30.0,
      'humMin': prefs.getDouble('hum_min') ?? 40.0,
      'humMax': prefs.getDouble('hum_max') ?? 80.0,
      'telegramToken': prefs.getString('telegram_token') ?? '',
      'telegramChatId': prefs.getString('telegram_chat_id') ?? '',
    };

    _logConfigData(configData);

    try {
      await _bluetoothService.sendConfigToDeviceRobust(
        _connectedDevice!,
        configData,
      );

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('✅ Configuración enviada al dispositivo')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('❌ Error enviando configuración: $e')),
      );
    }
  }

  void _logConfigData(Map<String, dynamic> configData) {
    print('=== DATOS DE CONFIGURACIÓN A ENVIAR ===');
    print('🔤 FORMATO: CLAVE:VALOR separados por comas');
    print('');

    String formatted = _formatConfigForLogging(configData);
    print('📋 CONFIGURACIÓN FORMATEADA:');
    print(formatted);
    print('');
    print('=== FIN DATOS CONFIGURACIÓN ===');
  }

  String _formatConfigForLogging(Map<String, dynamic> config) {
    return "START_CONFIG|" +
        "ALIAS:${config['alias']}," +
        "WIFI_SSID:${config['wifiSSID']}," +
        "WIFI_PASS:${config['wifiPassword']?.isEmpty ?? true ? 'NO_CONFIG' : '***'}," +
        "FB_API_KEY:${_maskApiKey(config['fbApiKey'])}," +
        "|END_CONFIG";
  }

  String _maskApiKey(String apiKey) {
    if (apiKey.isEmpty) return 'No configurado';
    if (apiKey.length <= 8) return '***';
    return '${apiKey.substring(0, 4)}...${apiKey.substring(apiKey.length - 4)}';
  }

  void _disconnectDevice() async {
    if (_connectedDevice != null) {
      await _bluetoothService.disconnectDevice(_connectedDevice!);
      setState(() {
        _connectedDevice = null;
        _deviceStatus = 'Desconectado';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Padding(
        padding: EdgeInsets.all(16),
        child: CustomScrollView(
          controller: _scrollController,
          slivers: [
            // Sección superior fija (estado y controles)
            SliverList(
              delegate: SliverChildListDelegate([
                _buildConnectionStatus(),
                SizedBox(height: 20),
                _buildControlButtons(),
                SizedBox(height: 20),
                _buildDebugPanel(),
                SizedBox(height: 20),
              ]),
            ),

            // Lista de dispositivos (scrollable)
            _buildDevicesListSliver(),
          ],
        ),
      ),
    );
  }

  Widget _buildConnectionStatus() {
    return Card(
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                Icon(
                  _connectedDevice != null
                      ? Icons.bluetooth_connected
                      : Icons.bluetooth_disabled,
                  color: _connectedDevice != null ? Colors.green : Colors.grey,
                  size: 40,
                ),
                SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _connectedDevice?.advName ?? 'No conectado',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        _currentStatus,
                        style: TextStyle(
                          color: _getStatusColor(_currentStatus),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      if (_connectedDevice != null) ...[
                        SizedBox(height: 4),
                        Text(
                          'ID: ${_connectedDevice!.remoteId.str.substring(0, 8)}...',
                          style: TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                      ],
                    ],
                  ),
                ),
                if (_connectedDevice != null)
                  IconButton(
                    icon: Icon(Icons.refresh, color: Colors.blue),
                    onPressed: _testConnection,
                    tooltip: 'Probar conexión',
                  ),
              ],
            ),
            SizedBox(height: 8),
            if (_isConnecting || _currentStatus.contains('...'))
              LinearProgressIndicator(
                backgroundColor: Colors.grey[200],
                valueColor: AlwaysStoppedAnimation<Color>(Colors.blue),
              ),
          ],
        ),
      ),
    );
  }

  Color _getStatusColor(String status) {
    if (status.contains('✅') || status.contains('Conectado'))
      return Colors.green;
    if (status.contains('❌') || status.contains('Error')) return Colors.red;
    if (status.contains('...') || status.contains('Conectando'))
      return Colors.orange;
    return Colors.grey;
  }

  void _testConnection() async {
    if (_connectedDevice == null) return;

    try {
      final result = await _bluetoothService.testDeviceConnection();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('✅ $result'), backgroundColor: Colors.green),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('❌ Error: $e'), backgroundColor: Colors.red),
      );
    }
  }

  Widget _buildControlButtons() {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                onPressed: _isScanning ? null : _startScan,
                icon: Icon(_isScanning ? Icons.search_off : Icons.search),
                label: Text(
                  _isScanning ? 'Escaneando...' : 'Buscar Dispositivos',
                ),
                style: ElevatedButton.styleFrom(
                  padding: EdgeInsets.symmetric(vertical: 15),
                  backgroundColor: Colors.amber.shade700,
                  foregroundColor: Colors.white,
                ),
              ),
            ),
            SizedBox(width: 16),
            if (_connectedDevice != null)
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _disconnectDevice,
                  icon: Icon(Icons.link_off),
                  label: Text('Desconectar'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red,
                    foregroundColor: Colors.white,
                    padding: EdgeInsets.symmetric(vertical: 15),
                  ),
                ),
              ),
          ],
        ),
        SizedBox(height: 10),
        if (_connectedDevice != null)
          ElevatedButton.icon(
            onPressed: _sendConfigToDevice,
            icon: Icon(Icons.send, color: Colors.white),
            label: Text('Enviar Configuración al Dispositivo'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              foregroundColor: Colors.white,
              padding: EdgeInsets.symmetric(vertical: 15, horizontal: 20),
              minimumSize: Size(double.infinity, 50),
            ),
          ),
      ],
    );
  }

  Widget _buildDebugPanel() {
    return Card(
      child: ExpansionTile(
        title: Text('Registro de Debug (${_debugLogs.length})'),
        initiallyExpanded: false,
        children: [
          Container(
            height: 200, // Altura fija para el panel de debug
            padding: EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.black87,
              borderRadius: BorderRadius.circular(8),
            ),
            child: ListView.builder(
              reverse: true,
              itemCount: _debugLogs.length,
              itemBuilder: (context, index) {
                final log = _debugLogs.reversed.toList()[index];
                return Text(
                  log,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontFamily: 'Monospace',
                  ),
                );
              },
            ),
          ),
          Padding(
            padding: EdgeInsets.all(8),
            child: Column(
              children: [
                Row(
                  children: [
                    ElevatedButton.icon(
                      onPressed: () {
                        setState(() {
                          _debugLogs.clear();
                        });
                      },
                      icon: Icon(Icons.clear_all, size: 16),
                      label: Text('Limpiar'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.grey,
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ],
                ),
                Row(
                  children: [
                    // SizedBox(width: 8),
                    ElevatedButton.icon(
                      style: ButtonStyle(
                        backgroundColor: WidgetStatePropertyAll(Colors.green),
                        foregroundColor: WidgetStatePropertyAll(Colors.white),
                      ),
                      onPressed: _getDeviceConfig,
                      icon: Icon(Icons.settings, size: 16),
                      label: Text('Obtener Config'),
                    ),
                    SizedBox(width: 8),
                    ElevatedButton.icon(
                      style: ButtonStyle(
                        backgroundColor: WidgetStatePropertyAll(Colors.red),
                        foregroundColor: WidgetStatePropertyAll(Colors.white),
                      ),
                      onPressed: _showCurrentConfig,
                      icon: Icon(Icons.info, size: 16),
                      label: Text('Ver Config'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showCurrentConfig() async {
    final prefs = await SharedPreferences.getInstance();

    final configData = {
      'alias': prefs.getString('config_alias') ?? 'No configurado',
      'wifiSSID': prefs.getString('wifi_ssid') ?? 'No configurado',
      'fbApiKey': prefs.getString('fb_api_key') ?? 'No configurado',
      'fbProjectID': prefs.getString('fb_project_id') ?? 'No configurado',
      'tempMin': prefs.getDouble('temp_min') ?? 0.0,
      'tempMax': prefs.getDouble('temp_max') ?? 0.0,
    };

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Configuración Actual'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Alias: ${configData['alias']}'),
            Text('WiFi: ${configData['wifiSSID']}'),
            Text('Project ID: ${configData['fbProjectID']}'),
            Text(
              'Temp: ${configData['tempMin']}°C - ${configData['tempMax']}°C',
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cerrar'),
          ),
        ],
      ),
    );
  }

  // NUEVO: Widget para lista de dispositivos usando Sliver
  Widget _buildDevicesListSliver() {
    if (_isScanning && _devices.isEmpty) {
      return SliverFillRemaining(
        hasScrollBody: false,
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 16),
              Text('Buscando dispositivos Termohigro...'),
            ],
          ),
        ),
      );
    }

    if (_devices.isEmpty && !_isScanning) {
      return SliverFillRemaining(
        hasScrollBody: false,
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.bluetooth_searching, size: 80, color: Colors.indigo),
              SizedBox(height: 16),
              Text(
                'No se encontraron dispositivos',
                style: TextStyle(fontSize: 16, color: Colors.grey),
              ),
              SizedBox(height: 8),
              Text(
                'Asegúrate de que los dispositivos ESP32 estén encendidos y en modo Bluetooth',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey),
              ),
            ],
          ),
        ),
      );
    }

    return SliverList(
      delegate: SliverChildBuilderDelegate((context, index) {
        final device = _devices[index];
        final isConnected = _connectedDevice?.id == device.id;

        return Card(
          margin: EdgeInsets.symmetric(vertical: 4),
          child: ListTile(
            leading: Icon(
              Icons.devices,
              color: isConnected ? Colors.blue : Colors.grey,
            ),
            title: Text(device.advName),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [Text('ID: ${device.remoteId.str.substring(0, 8)}...')],
            ),
            trailing: _isConnecting && isConnected
                ? CircularProgressIndicator()
                : ElevatedButton(
                    onPressed: isConnected
                        ? null
                        : () => _connectToDevice(device),
                    child: Text(isConnected ? 'Conectado' : 'Conectar'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isConnected ? Colors.green : Colors.blue,
                      foregroundColor: Colors.white,
                    ),
                  ),
          ),
        );
      }, childCount: _devices.length),
    );
  }
}
