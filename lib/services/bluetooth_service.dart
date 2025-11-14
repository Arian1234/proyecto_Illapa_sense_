// import 'dart:async';
// import 'package:flutter/material.dart';
// import 'package:flutter_blue_plus/flutter_blue_plus.dart';

// class BluetoothServiceManager {
//   static const String SERVICE_UUID = "6E400001-B5A3-F393-E0A9-E50E24DCCA9E";
//   static const String CHARACTERISTIC_UUID =
//       "6E400002-B5A3-F393-E0A9-E50E24DCCA9E";

//   BluetoothDevice? _connectedDevice;
//   BluetoothCharacteristic? _txCharacteristic;

//   bool get isConnected => _connectedDevice != null;
//   final StreamController<String> _statusController =
//       StreamController<String>.broadcast();
//   Stream<String> get statusStream => _statusController.stream;

//   // Stream para mensajes de debug
//   final StreamController<String> _debugController =
//       StreamController<String>.broadcast();
//   Stream<String> get debugStream => _debugController.stream;

//   /// Inicializa el adaptador Bluetooth
//   Future<void> initialize() async {
//     bool isAvailable = await FlutterBluePlus.isAvailable;
//     if (!isAvailable) {
//       throw Exception('Bluetooth no está disponible en este dispositivo');
//     }

//     bool isOn = await FlutterBluePlus.isOn;
//     if (!isOn) {
//       ScaffoldMessenger(
//         child: SnackBar(content: Text('Por favor, enciende el Bluetooth.')),
//       );
//       // throw Exception('Por favor, enciende el Bluetooth');
//     }
//   }

//   /// Escaneo de dispositivos BLE
//   Future<void> startScan({
//     required Function(BluetoothDevice) onDeviceFound,
//     Duration timeout = const Duration(seconds: 8),
//   }) async {
//     await FlutterBluePlus.stopScan();

//     FlutterBluePlus.scanResults.listen((results) {
//       for (ScanResult r in results) {
//         if (r.device.name.isNotEmpty) {
//           onDeviceFound(r.device);
//         }
//       }
//     });

//     await FlutterBluePlus.startScan(timeout: timeout);
//   }

//   // Future<void> sendConfigToDevice(
//   //   BluetoothDevice device,
//   //   Map<String, dynamic> config,
//   // ) async {
//   //   if (_txCharacteristic == null || _connectedDevice == null) {
//   //     throw Exception('No hay conexión activa con el dispositivo');
//   //   }

//   //   // Si el device pasado es distinto al conectado, ignoramos o marcamos error
//   //   if (device.remoteId != _connectedDevice!.remoteId) {
//   //     throw Exception(
//   //       'El dispositivo proporcionado no coincide con el conectado actualmente',
//   //     );
//   //   }

//   //   String configString = _formatConfig(config);

//   //   await _txCharacteristic!.write(
//   //     configString.codeUnits,
//   //     withoutResponse: false,
//   //   );
//   // }

//   Future<void> sendConfigToDevice(
//     BluetoothDevice device,
//     Map<String, dynamic> config,
//   ) async {
//     if (_txCharacteristic == null) {
//       throw Exception('No hay conexión activa con el dispositivo');
//     }

//     try {
//       _addDebug('📤 Preparando envío de configuración...');
//       _addStatus('Enviando configuración...');

//       // Validar configuración antes de enviar
//       if (config['wifiSSID']?.isEmpty ?? true) {
//         throw Exception('El SSID WiFi no puede estar vacío');
//       }

//       if (config['fbApiKey']?.isEmpty ?? true) {
//         throw Exception('La API Key de Firebase no puede estar vacía');
//       }

//       if (config['fbProjectID']?.isEmpty ?? true) {
//         throw Exception('El Project ID de Firebase no puede estar vacío');
//       }

//       String configString = _formatConfig(config);
//       _addDebug(
//         '📝 Configuración formateada: ${configString.substring(0, 50)}...',
//       );

//       List<int> bytes = configString.codeUnits;
//       _addDebug('📦 Enviando ${bytes.length} bytes...');

//       // Enviar en chunks si es muy grande
//       const maxChunkSize = 20;
//       if (bytes.length > maxChunkSize) {
//         _addDebug('🔀 Enviando configuración en chunks...');
//         for (int i = 0; i < bytes.length; i += maxChunkSize) {
//           int end = (i + maxChunkSize < bytes.length)
//               ? i + maxChunkSize
//               : bytes.length;
//           List<int> chunk = bytes.sublist(i, end);
//           await _txCharacteristic!.write(chunk, withoutResponse: true);
//           _addDebug('📤 Chunk ${i ~/ maxChunkSize + 1} enviado');
//           await Future.delayed(Duration(milliseconds: 100));
//         }
//       } else {
//         await _txCharacteristic!.write(bytes, withoutResponse: false);
//       }

//       _addDebug('✅ Configuración enviada completamente');
//       _addStatus('Configuración enviada ✅');

//       // Esperar respuesta del dispositivo
//       _addDebug('⏳ Esperando confirmación del dispositivo...');
//       await Future.delayed(Duration(seconds: 3));
//     } catch (e) {
//       _addDebug('❌ Error enviando configuración: $e');
//       _addStatus('Error enviando configuración ❌');
//       rethrow;
//     }
//   }

//   Future<String> testDeviceConnection() async {
//     if (_txCharacteristic == null) {
//       throw Exception('No hay conexión activa');
//     }

//     try {
//       _addDebug('🧪 Probando comunicación con dispositivo...');
//       _addStatus('Probando comunicación...');

//       // Enviar comando de test
//       List<int> command = "GET_STATUS".codeUnits;
//       await _txCharacteristic!.write(command, withoutResponse: false);

//       await Future.delayed(Duration(seconds: 2));

//       return "Comunicación establecida correctamente";
//     } catch (e) {
//       _addDebug('❌ Error en prueba de comunicación: $e');
//       rethrow;
//     }
//   }

//   void _addDebug(String message) {
//     print('🔍 [BLE Debug] $message');
//     _debugController.add(message);
//   }

//   void _addStatus(String message) {
//     print('📢 [BLE Status] $message');
//     _statusController.add(message);
//   }

//   // Desconectar usando el dispositivo pasado como parámetro
//   Future<void> disconnectDevice(BluetoothDevice device) async {
//     if (_connectedDevice != null &&
//         device.remoteId == _connectedDevice!.remoteId) {
//       await _connectedDevice!.disconnect();
//     }
//     _connectedDevice = null;
//     _txCharacteristic = null;
//   }

//   /// Conexión al dispositivo
//   // Future<void> connectToDevice(BluetoothDevice device) async {
//   //   try {
//   //     await device.connect(autoConnect: false, license: License.free);
//   //     _connectedDevice = device;

//   //     List<BluetoothService> services = await device.discoverServices();

//   //     for (BluetoothService service in services) {
//   //       if (service.serviceUuid.toString().toLowerCase() ==
//   //           SERVICE_UUID.toLowerCase()) {
//   //         for (BluetoothCharacteristic c in service.characteristics) {
//   //           if (c.characteristicUuid.toString().toLowerCase() ==
//   //               CHARACTERISTIC_UUID.toLowerCase()) {
//   //             _txCharacteristic = c;
//   //             break;
//   //           }
//   //         }
//   //       }
//   //     }

//   //     if (_txCharacteristic == null) {
//   //       throw Exception('No se encontró la característica TX');
//   //     }
//   //   } catch (e) {
//   //     await device.disconnect();
//   //     _connectedDevice = null;
//   //     _txCharacteristic = null;
//   //     rethrow;
//   //   }
//   // }

//   Future<void> connectToDevice(BluetoothDevice device) async {
//     try {
//       _addDebug('🔗 Iniciando conexión con ${device.advName}');
//       _addStatus('Conectando...');

//       await device.connect(autoConnect: false, license: License.free);
//       _connectedDevice = device;
//       _addDebug('✅ Dispositivo conectado');

//       // Esperar a que la conexión esté establecida
//       await device.connectionState
//           .where((state) => state == BluetoothConnectionState.connected)
//           .first
//           .timeout(Duration(seconds: 10));

//       _addDebug('🔍 Buscando servicios...');
//       _addStatus('Buscando servicios...');

//       List<BluetoothService> services = await device.discoverServices();
//       _addDebug('📋 ${services.length} servicios encontrados');

//       bool serviceFound = false;
//       bool characteristicFound = false;

//       for (BluetoothService service in services) {
//         _addDebug('🔧 Servicio: ${service.serviceUuid}');

//         if (service.serviceUuid.toString().toLowerCase() ==
//             SERVICE_UUID.toLowerCase()) {
//           serviceFound = true;
//           _addDebug('✅ Servicio BLE encontrado');

//           for (BluetoothCharacteristic characteristic
//               in service.characteristics) {
//             _addDebug(
//               '📊 Característica: ${characteristic.characteristicUuid}',
//             );

//             if (characteristic.characteristicUuid.toString().toLowerCase() ==
//                 CHARACTERISTIC_UUID.toLowerCase()) {
//               characteristicFound = true;
//               _txCharacteristic = characteristic;
//               _addDebug('✅ Característica TX encontrada');

//               // Configurar notificaciones si está disponible
//               if (characteristic.properties.notify) {
//                 await characteristic.setNotifyValue(true);
//                 characteristic.onValueReceived.listen((value) {
//                   String message = String.fromCharCodes(value);
//                   _addDebug('📱 Mensaje BLE: $message');
//                   _addStatus(message);
//                 });
//                 _addDebug('🔔 Notificaciones activadas');
//               }
//               break;
//             }
//           }
//         }
//       }

//       if (!serviceFound) {
//         throw Exception('Servicio BLE no encontrado. UUID: $SERVICE_UUID');
//       }

//       if (!characteristicFound) {
//         throw Exception(
//           'Característica TX no encontrada. UUID: $CHARACTERISTIC_UUID',
//         );
//       }

//       _addStatus('Conectado ✅');
//       _addDebug('🎉 Conexión BLE establecida exitosamente');
//     } catch (e) {
//       _addDebug('❌ Error en conexión: $e');
//       _addStatus('Error de conexión ❌');
//       await device.disconnect();
//       _connectedDevice = null;
//       _txCharacteristic = null;
//       rethrow;
//     }
//   }

//   /// Enviar configuración al dispositivo BLE
//   Future<void> sendConfig(Map<String, dynamic> config) async {
//     if (_txCharacteristic == null) {
//       throw Exception('No hay conexión activa con el dispositivo');
//     }

//     String configString = _formatConfig(config);
//     await _txCharacteristic!.write(
//       configString.codeUnits,
//       withoutResponse: false,
//     );
//   }

//   /// Solicitar configuración desde el dispositivo
//   // Future<String> getDeviceConfig() async {
//   //   if (_txCharacteristic == null) {
//   //     throw Exception('No hay conexión activa');
//   //   }

//   //   await _txCharacteristic!.write(
//   //     "GET_CONFIG".codeUnits,
//   //     withoutResponse: false,
//   //   );

//   //   // ⚠️ Si tu ESP32 responde por notifications, se debe escuchar aquí.
//   //   await Future.delayed(const Duration(seconds: 2));

//   //   return "Configuración recibida (Pendiente implementar recepción)";
//   // }
//   Future<String> getDeviceConfig() async {
//     if (_txCharacteristic == null) {
//       throw Exception('No hay conexión activa');
//     }

//     try {
//       _addDebug('📨 Solicitando configuración del dispositivo...');
//       _addStatus('Solicitando configuración...');

//       List<int> command = "GET_CONFIG".codeUnits;
//       await _txCharacteristic!.write(command, withoutResponse: false);

//       _addDebug('⏳ Esperando respuesta...');
//       await Future.delayed(Duration(seconds: 2));

//       return "Configuración solicitada - revisa los logs BLE";
//     } catch (e) {
//       _addDebug('❌ Error obteniendo configuración: $e');
//       rethrow;
//     }
//   }

//   /// Desconectar
//   Future<void> disconnect() async {
//     if (_connectedDevice != null) {
//       await _connectedDevice!.disconnect();
//     }
//     _connectedDevice = null;
//     _txCharacteristic = null;
//   }

//   /// Formato de envío
//   String _formatConfig(Map<String, dynamic> config) {
//     return "CONFIG:"
//         "${config['alias']}|"
//         "${config['wifiSSID']}|"
//         "${config['wifiPassword']}|"
//         "${config['fbApiKey']}|"
//         "${config['fbAppId']}|"
//         "${config['fbEmail']}|"
//         "${config['fbPassword']}|"
//         "${config['fbProjectID']}|"
//         "${config['tempMin']}|"
//         "${config['tempMax']}|"
//         "${config['humMin']}|"
//         "${config['humMax']}|"
//         "${config['telegramToken']}|"
//         "${config['telegramChatId']}";
//   }

//   void dispose() {
//     _statusController.close();
//     _debugController.close();
//     disconnect();
//   }
// }
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';

class BluetoothServiceManager {
  static const String SERVICE_UUID = "12345678-1234-1234-1234-123456789ABC";
  static const String CONFIG_CHARACTERISTIC_UUID =
      "12345678-1234-1234-1234-123456789ABD";
  static const String STATUS_CHARACTERISTIC_UUID =
      "12345678-1234-1234-1234-123456789ABE";

  BluetoothDevice? _connectedDevice;
  BluetoothCharacteristic? _txCharacteristic;
  BluetoothCharacteristic? _rxCharacteristic;

  bool get isConnected => _connectedDevice != null;
  final StreamController<String> _statusController =
      StreamController<String>.broadcast();
  Stream<String> get statusStream => _statusController.stream;

  final StreamController<String> _debugController =
      StreamController<String>.broadcast();
  Stream<String> get debugStream => _debugController.stream;

  /// Inicializa el adaptador Bluetooth
  Future<void> initialize() async {
    bool isAvailable = await FlutterBluePlus.isAvailable;
    if (!isAvailable) {
      throw Exception('Bluetooth no está disponible en este dispositivo');
    }

    bool isOn = await FlutterBluePlus.isOn;
    if (!isOn) {
      _addDebug('⚠️ Bluetooth apagado, solicitando encender...');
    }
  }

  /// Escaneo de dispositivos BLE
  Future<void> startScan({
    required Function(BluetoothDevice) onDeviceFound,
    Duration timeout = const Duration(seconds: 8),
  }) async {
    await FlutterBluePlus.stopScan();

    FlutterBluePlus.scanResults.listen((results) {
      for (ScanResult r in results) {
        if (r.device.advName.isNotEmpty &&
            r.device.advName.contains('Termohigro')) {
          onDeviceFound(r.device);
        }
      }
    });

    await FlutterBluePlus.startScan(timeout: timeout);
  }

  Future<void> sendConfigToDevice(
    BluetoothDevice device,
    Map<String, dynamic> config,
  ) async {
    if (_txCharacteristic == null) {
      throw Exception('No hay conexión activa con el dispositivo');
    }

    try {
      _addDebug('📤 Preparando envío de configuración...');
      _addStatus('Enviando configuración...');

      // Validar configuración antes de enviar
      if (config['wifiSSID']?.isEmpty ?? true) {
        throw Exception('El SSID WiFi no puede estar vacío');
      }

      if (config['fbApiKey']?.isEmpty ?? true) {
        throw Exception('La API Key de Firebase no puede estar vacía');
      }

      if (config['fbProjectID']?.isEmpty ?? true) {
        throw Exception('El Project ID de Firebase no puede estar vacío');
      }

      String configString = _formatConfig(config);
      _addDebug(
        '📝 Configuración formateada: ${configString.substring(0, 50)}...',
      );

      List<int> bytes = configString.codeUnits;
      _addDebug('📦 Enviando ${bytes.length} bytes...');

      // ===== CORREGIDO: Usar withoutResponse: false (WRITE normal) =====
      const maxChunkSize = 20;
      if (bytes.length > maxChunkSize) {
        _addDebug('🔀 Enviando configuración en chunks...');
        for (int i = 0; i < bytes.length; i += maxChunkSize) {
          int end = (i + maxChunkSize < bytes.length)
              ? i + maxChunkSize
              : bytes.length;
          List<int> chunk = bytes.sublist(i, end);

          // ===== USAR WRITE NORMAL =====
          await _txCharacteristic!.write(chunk, withoutResponse: false);
          _addDebug(
            '📤 Chunk ${i ~/ maxChunkSize + 1} enviado (${chunk.length} bytes)',
          );

          // Pequeña pausa entre chunks
          await Future.delayed(Duration(milliseconds: 200));
        }
      } else {
        // ===== USAR WRITE NORMAL =====
        await _txCharacteristic!.write(bytes, withoutResponse: false);
        _addDebug('✅ Configuración enviada en un solo chunk');
      }

      _addDebug('✅ Configuración enviada completamente');
      _addStatus('Configuración enviada ✅');

      // Esperar respuesta del dispositivo
      _addDebug('⏳ Esperando confirmación del dispositivo...');
      await Future.delayed(Duration(seconds: 3));
    } catch (e) {
      _addDebug('❌ Error enviando configuración: $e');
      _addStatus('Error enviando configuración ❌');
      rethrow;
    }
  }

  Future<void> connectToDevice(BluetoothDevice device) async {
    try {
      _addDebug('🔗 Iniciando conexión con ${device.advName}');
      _addStatus('Conectando...');

      await device.connect(autoConnect: false, license: License.free);
      _connectedDevice = device;
      _addDebug('✅ Dispositivo conectado');

      // Esperar a que la conexión esté establecida
      await device.connectionState
          .where((state) => state == BluetoothConnectionState.connected)
          .first
          .timeout(Duration(seconds: 10));

      _addDebug('🔍 Buscando servicios...');
      _addStatus('Buscando servicios...');

      List<BluetoothService> services = await device.discoverServices();
      _addDebug('📋 ${services.length} servicios encontrados');

      bool serviceFound = false;
      bool configCharacteristicFound = false;
      bool statusCharacteristicFound = false;

      for (BluetoothService service in services) {
        _addDebug('🔧 Servicio: ${service.serviceUuid}');

        if (service.serviceUuid.toString().toUpperCase() ==
            SERVICE_UUID.toUpperCase()) {
          serviceFound = true;
          _addDebug('✅ Servicio BLE encontrado: $SERVICE_UUID');

          for (BluetoothCharacteristic characteristic
              in service.characteristics) {
            _addDebug(
              '📊 Característica: ${characteristic.characteristicUuid} - Propiedades: ${characteristic.properties}',
            );

            // Buscar característica de configuración (ESCRITURA)
            if (characteristic.characteristicUuid.toString().toUpperCase() ==
                CONFIG_CHARACTERISTIC_UUID.toUpperCase()) {
              configCharacteristicFound = true;
              _txCharacteristic = characteristic;
              _addDebug(
                '✅ Característica de CONFIGURACIÓN encontrada: $CONFIG_CHARACTERISTIC_UUID',
              );
              _addDebug('📋 Propiedades: ${characteristic.properties}');
            }

            // Buscar característica de estado (LECTURA/NOTIFICACIÓN)
            if (characteristic.characteristicUuid.toString().toUpperCase() ==
                STATUS_CHARACTERISTIC_UUID.toUpperCase()) {
              statusCharacteristicFound = true;
              _rxCharacteristic = characteristic;
              _addDebug(
                '✅ Característica de ESTADO encontrada: $STATUS_CHARACTERISTIC_UUID',
              );

              // Configurar notificaciones si está disponible
              if (_rxCharacteristic!.properties.notify ||
                  _rxCharacteristic!.properties.indicate) {
                await _rxCharacteristic!.setNotifyValue(true);
                _rxCharacteristic!.onValueReceived.listen((value) {
                  String message = String.fromCharCodes(value);
                  _addDebug('📱 Mensaje BLE recibido: $message');
                  _addStatus(message);
                });
                _addDebug(
                  '🔔 Notificaciones activadas para característica de estado',
                );
              }
            }
          }
        }
      }

      if (!serviceFound) {
        throw Exception('Servicio BLE no encontrado. UUID: $SERVICE_UUID');
      }

      if (!configCharacteristicFound) {
        throw Exception(
          'Característica de CONFIGURACIÓN no encontrada. UUID: $CONFIG_CHARACTERISTIC_UUID',
        );
      }

      if (!statusCharacteristicFound) {
        _addDebug(
          '⚠️ Característica de ESTADO no encontrada. UUID: $STATUS_CHARACTERISTIC_UUID',
        );
      }

      _addStatus('Conectado ✅');
      _addDebug('🎉 Conexión BLE establecida exitosamente');
    } catch (e) {
      _addDebug('❌ Error en conexión: $e');
      _addStatus('Error de conexión ❌');
      await device.disconnect();
      _connectedDevice = null;
      _txCharacteristic = null;
      _rxCharacteristic = null;
      rethrow;
    }
  }

  Future<void> sendConfigToDeviceRobust(
    BluetoothDevice device,
    Map<String, dynamic> config,
  ) async {
    if (_txCharacteristic == null) {
      throw Exception('No hay conexión activa con el dispositivo');
    }

    try {
      _addDebug(
        '🚀 Iniciando envío de configuración con protocolo mejorado...',
      );
      _addStatus('Preparando configuración...');

      // 1. Formatear configuración
      String configString = _formatConfig(config);
      _addDebug('📝 Configuración formateada (${configString.length} chars)');

      // 2. AGREGAR DELIMITADORES DE INICIO Y FIN
      String fullMessage = "START_CONFIG|" + configString + "|END_CONFIG";
      List<int> bytes = fullMessage.codeUnits;

      _addDebug('📦 Mensaje completo: ${bytes.length} bytes');
      _addDebug('🔤 Inicio: START_CONFIG|');
      _addDebug('🔚 Fin: |END_CONFIG');

      // 3. ENVIAR MARCADOR DE INICIO PRIMERO
      _addDebug('📤 Enviando marcador de inicio...');
      List<int> startMarker = "START_CONFIG|".codeUnits;
      await _txCharacteristic!.write(startMarker, withoutResponse: false);
      await Future.delayed(Duration(milliseconds: 500));

      // 4. ENVIAR DATOS EN CHUNKS
      const maxChunkSize = 18; // Aumentado ligeramente
      int chunkCount = (bytes.length / maxChunkSize).ceil();

      _addDebug('🔀 Enviando $chunkCount chunks...');

      for (int i = 0; i < bytes.length; i += maxChunkSize) {
        int end = (i + maxChunkSize < bytes.length)
            ? i + maxChunkSize
            : bytes.length;
        List<int> chunk = bytes.sublist(i, end);

        String chunkDebug = String.fromCharCodes(chunk);
        _addDebug(
          '📤 Chunk ${(i ~/ maxChunkSize) + 1}/$chunkCount: "$chunkDebug"',
        );

        await _txCharacteristic!.write(chunk, withoutResponse: false);
        await Future.delayed(Duration(milliseconds: 400)); // Pausa más larga
      }

      // 5. ENVIAR MARCADOR DE FIN
      _addDebug('📤 Enviando marcador de fin...');
      List<int> endMarker = "|END_CONFIG".codeUnits;
      await _txCharacteristic!.write(endMarker, withoutResponse: false);

      _addDebug('🎉 Configuración enviada completamente');
      _addStatus('Configuración enviada ✅');

      // Esperar procesamiento
      _addDebug('⏳ Esperando confirmación del ESP32...');
      await Future.delayed(Duration(seconds: 5));
    } catch (e) {
      _addDebug('❌ Error en envío: $e');
      _addStatus('Error enviando configuración ❌');
      rethrow;
    }
  }
  // ===== MÉTODO ALTERNATIVO PARA ENVÍO MÁS ROBUSTO =====
  // Future<void> sendConfigToDeviceRobust(
  //   BluetoothDevice device,
  //   Map<String, dynamic> config,
  // ) async {
  //   if (_txCharacteristic == null) {
  //     throw Exception('No hay conexión activa con el dispositivo');
  //   }

  //   try {
  //     _addDebug('🚀 Envío robusto de configuración...');
  //     _addStatus('Enviando configuración...');

  //     String configString = _formatConfig(config);
  //     List<int> bytes = configString.codeUnits;

  //     _addDebug('📦 Total de bytes a enviar: ${bytes.length}');

  //     // Verificar propiedades de la característica
  //     _addDebug(
  //       '🔍 Propiedades de la característica: ${_txCharacteristic!.properties}',
  //     );

  //     // Enviar en chunks más pequeños para mayor confiabilidad
  //     const maxChunkSize = 15; // Reducido para mayor confiabilidad
  //     int chunkCount = (bytes.length / maxChunkSize).ceil();

  //     _addDebug(
  //       '🔀 Enviando en $chunkCount chunks de máximo $maxChunkSize bytes...',
  //     );

  //     for (int i = 0; i < bytes.length; i += maxChunkSize) {
  //       int end = (i + maxChunkSize < bytes.length)
  //           ? i + maxChunkSize
  //           : bytes.length;
  //       List<int> chunk = bytes.sublist(i, end);

  //       _addDebug(
  //         '📤 Enviando chunk ${(i ~/ maxChunkSize) + 1}/$chunkCount (${chunk.length} bytes)...',
  //       );

  //       try {
  //         // Intentar con WRITE normal primero
  //         await _txCharacteristic!.write(chunk, withoutResponse: false);
  //         _addDebug('✅ Chunk ${(i ~/ maxChunkSize) + 1} enviado exitosamente');
  //       } catch (e) {
  //         _addDebug('⚠️ Error con WRITE normal, intentando alternativas...');
  //         rethrow;
  //       }

  //       // Pausa más larga entre chunks para dar tiempo al ESP32
  //       await Future.delayed(Duration(milliseconds: 300));
  //     }

  //     _addDebug('🎉 Configuración enviada completamente ($chunkCount chunks)');
  //     _addStatus('Configuración enviada ✅');

  //     // Esperar respuesta
  //     _addDebug('⏳ Esperando procesamiento...');
  //     await Future.delayed(Duration(seconds: 4));
  //   } catch (e) {
  //     _addDebug('❌ Error en envío robusto: $e');
  //     _addStatus('Error enviando configuración ❌');
  //     rethrow;
  //   }
  // }

  Future<String> testDeviceConnection() async {
    if (_txCharacteristic == null) {
      throw Exception('No hay conexión activa');
    }

    try {
      _addDebug('🧪 Probando comunicación con dispositivo...');
      _addStatus('Probando comunicación...');

      // Enviar comando de test simple
      List<int> command = "TEST".codeUnits;
      await _txCharacteristic!.write(command, withoutResponse: false);

      await Future.delayed(Duration(seconds: 2));

      return "Comunicación establecida correctamente";
    } catch (e) {
      _addDebug('❌ Error en prueba de comunicación: $e');
      rethrow;
    }
  }

  Future<String> getDeviceConfig() async {
    if (_txCharacteristic == null) {
      throw Exception('No hay conexión activa');
    }

    try {
      _addDebug('📨 Solicitando configuración del dispositivo...');
      _addStatus('Solicitando configuración...');

      List<int> command = "GET_CONFIG".codeUnits;
      await _txCharacteristic!.write(command, withoutResponse: false);

      _addDebug('⏳ Esperando respuesta...');
      await Future.delayed(Duration(seconds: 3));

      return "Configuración solicitada - revisa los logs BLE";
    } catch (e) {
      _addDebug('❌ Error obteniendo configuración: $e');
      rethrow;
    }
  }

  // Desconectar usando el dispositivo pasado como parámetro
  Future<void> disconnectDevice(BluetoothDevice device) async {
    if (_connectedDevice != null &&
        device.remoteId == _connectedDevice!.remoteId) {
      await _connectedDevice!.disconnect();
      _addDebug('🔌 Dispositivo desconectado');
    }
    _connectedDevice = null;
    _txCharacteristic = null;
    _rxCharacteristic = null;
  }

  /// Formato de envío
  String _formatConfig(Map<String, dynamic> config) {
    // Usar JSON-like format para mejor parsing en ESP32
    return "ALIAS:${config['alias']},"
        "WIFI_SSID:${config['wifiSSID']},"
        "WIFI_PASS:${config['wifiPassword']},"
        "FB_API_KEY:${config['fbApiKey']},"
        "FB_APP_ID:${config['fbAppId']},"
        "FB_EMAIL:${config['fbEmail']},"
        "FB_PASS:${config['fbPassword']},"
        "FB_PROJECT:${config['fbProjectID']},"
        "TEMP_MIN:${config['tempMin']},"
        "TEMP_MAX:${config['tempMax']},"
        "HUM_MIN:${config['humMin']},"
        "HUM_MAX:${config['humMax']},"
        "TG_TOKEN:${config['telegramToken']},"
        "TG_CHAT:${config['telegramChatId']}";
  }

  void _addDebug(String message) {
    print('🔍 [BLE Debug] $message');
    _debugController.add(message);
  }

  void _addStatus(String message) {
    print('📢 [BLE Status] $message');
    _statusController.add(message);
  }

  void dispose() {
    _statusController.close();
    _debugController.close();
    disconnect();
  }

  /// Desconectar
  Future<void> disconnect() async {
    if (_connectedDevice != null) {
      await _connectedDevice!.disconnect();
      _addDebug('🔌 Desconectado');
    }
    _connectedDevice = null;
    _txCharacteristic = null;
    _rxCharacteristic = null;
  }
}
