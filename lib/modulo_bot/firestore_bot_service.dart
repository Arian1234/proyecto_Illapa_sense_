// services/firestore_service.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:termohigro_cloudv2/modulo_bot/model_bot.dart'
    show ConversationMessage, MessageTypeExtension;

class FirestoreService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Colecciones en Firestore
  static const String messagesCollection = 'conversation_messages';
  static const String sessionsCollection = 'conversation_sessions';
  static const String processedFilesCollection = 'processed_files';

  Future<Map<String, dynamic>> getDuplicateAnalysis(
    List<Map<String, dynamic>> jsonData,
  ) async {
    final Map<String, List<ConversationMessage>> messagesByUser = {};
    int totalUserDuplicates = 0;
    int totalBotMessages = 0;
    final duplicateDetails = <String>[];

    // Agrupar mensajes por usuario
    for (final item in jsonData) {
      try {
        final message = ConversationMessage.fromJson(item);
        final user = message.from ?? 'unknown';

        if (!messagesByUser.containsKey(user)) {
          messagesByUser[user] = [];
        }
        messagesByUser[user]!.add(message);
      } catch (e) {
        debugPrint('Error analizando mensaje: $e');
      }
    }

    // Analizar duplicados por usuario
    for (final user in messagesByUser.keys) {
      final userMessages = messagesByUser[user]!;
      final userUniqueKeys = <String>{};
      final userDuplicates = <String>[];

      for (final message in userMessages) {
        final uniqueKey = _createMessageUniqueKey(message);

        if (message.type.isFromUser) {
          if (userUniqueKeys.contains(uniqueKey)) {
            userDuplicates.add(uniqueKey);
            totalUserDuplicates++;
          } else {
            userUniqueKeys.add(uniqueKey);
          }
        } else {
          totalBotMessages++;
        }
      }

      if (userDuplicates.isNotEmpty) {
        duplicateDetails.add(
          'Usuario $user: ${userDuplicates.length} duplicados',
        );
      }
    }

    return {
      'totalMessages': jsonData.length,
      'uniqueUsers': messagesByUser.length,
      'userDuplicateCount': totalUserDuplicates,
      'botMessageCount': totalBotMessages,
      'duplicateDetails': duplicateDetails,
    };
  }

  Future<List<ConversationMessage>> _cleanAndDeduplicateData(
    List<Map<String, dynamic>> jsonData,
  ) async {
    final uniqueMessages = <String, ConversationMessage>{};

    for (final item in jsonData) {
      try {
        final message = ConversationMessage.fromJson(item);

        // Crear clave única que considere usuario + contexto único
        final uniqueKey = _createMessageUniqueKey(message);

        // Solo verificar duplicados para mensajes de USUARIOS
        // Permitir que el bot tenga respuestas repetidas
        final shouldCheckDuplicates = message.type.isFromUser;
        final isDuplicate =
            shouldCheckDuplicates &&
            (uniqueMessages.containsKey(uniqueKey) ||
                await _messageExistsInFirestore(uniqueKey));

        if (!isDuplicate) {
          uniqueMessages[uniqueKey] = message;
        } else {
          debugPrint('Mensaje duplicado omitido (Usuario): $uniqueKey');
        }
      } catch (e) {
        debugPrint('Error parseando mensaje: $e');
      }
    }

    return uniqueMessages.values.toList();
  }

  String _createMessageUniqueKey(ConversationMessage message) {
    // Para mensajes de USUARIO: clave muy específica que evite duplicados entre backups
    if (message.type.isFromUser) {
      final fromPart = message.from ?? 'no-from';
      final refPart = message.ref ?? 'no-ref';
      final refSerializePart = message.refSerialize ?? 'no-serialize';
      final keywordPart = message.keyword ?? 'no-keyword';
      final timestampPart = message.timestamp?.millisecondsSinceEpoch ?? 0;

      // Clave muy específica para usuarios que considera timestamp
      return 'USER_${fromPart}_${refPart}_${refSerializePart}_${keywordPart}_${timestampPart}';
    }
    // Para mensajes del BOT: clave más permisiva que permita repeticiones entre usuarios
    else {
      final fromPart =
          message.from ?? 'no-from'; // Incluir usuario para contexto
      final refPart = message.ref ?? 'no-ref';
      final answerPart = message.answer?.hashCode ?? 0;

      // Clave que permite respuestas idénticas del bot a diferentes usuarios
      return 'BOT_${fromPart}_${refPart}_${answerPart}';
    }
  }

  Future<bool> _messageExistsInFirestore(String uniqueKey) async {
    try {
      // Solo verificar para mensajes de usuario (empiezan con USER_)
      if (!uniqueKey.startsWith('USER_')) {
        return false;
      }

      final query = await _firestore
          .collection(messagesCollection)
          .where('uniqueKey', isEqualTo: uniqueKey)
          .limit(1)
          .get();

      return query.docs.isNotEmpty;
    } catch (e) {
      debugPrint('Error verificando mensaje en Firestore: $e');
      return false;
    }
  }

  Future<void> _uploadMessage(
    ConversationMessage message,
    String sessionId,
  ) async {
    final uniqueKey = _createMessageUniqueKey(message);
    final messageDoc = _firestore
        .collection(messagesCollection)
        .doc(uniqueKey); // Usar uniqueKey como ID del documento

    await messageDoc.set({
      ...message.toJson(),
      'sessionId': sessionId,
      'uniqueKey': uniqueKey, // Guardar la clave única
      'uploadedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> uploadConversationData(
    List<Map<String, dynamic>> jsonData,
    String fileName, {
    required Function(String) onProgress,
    required Function(String) onError,
  }) async {
    try {
      // Verificar si el archivo ya fue procesado
      final alreadyProcessed = await _isFileProcessed(fileName);
      if (alreadyProcessed) {
        onError('El archivo $fileName ya fue procesado anteriormente');
        return;
      }

      onProgress('Procesando archivo: $fileName');

      // Filtrar y limpiar datos duplicados
      final cleanedData = await _cleanAndDeduplicateData(jsonData);

      onProgress('Datos limpios: ${cleanedData.length} mensajes');

      // Agrupar mensajes por sesión (por número de teléfono)
      final sessions = _groupMessagesBySession(cleanedData);

      int totalUploaded = 0;

      for (final session in sessions.entries) {
        final sessionId = session.key;
        final messages = session.value;

        onProgress(
          'Procesando sesión: $sessionId (${messages.length} mensajes)',
        );

        // Subir mensajes individuales
        for (final message in messages) {
          try {
            await _uploadMessage(message, sessionId);
            totalUploaded++;

            if (totalUploaded % 10 == 0) {
              onProgress('Subidos $totalUploaded mensajes...');
            }
          } catch (e) {
            onError('Error subiendo mensaje: $e');
          }
        }

        // Crear/actualizar sesión
        await _updateSession(sessionId, messages);
      }

      // Marcar archivo como procesado
      await _markFileAsProcessed(fileName, totalUploaded);

      onProgress(
        '✅ Proceso completado: $totalUploaded mensajes subidos de $fileName',
      );
    } catch (e) {
      onError('Error procesando archivo: $e');
    }
  }

  Future<bool> _isFileProcessed(String fileName) async {
    final doc = await _firestore
        .collection(processedFilesCollection)
        .doc(fileName)
        .get();
    return doc.exists;
  }

  Future<void> _markFileAsProcessed(String fileName, int messageCount) async {
    await _firestore.collection(processedFilesCollection).doc(fileName).set({
      'fileName': fileName,
      'processedAt': FieldValue.serverTimestamp(),
      'messageCount': messageCount,
      'processed': true,
    });
  }

  Map<String, List<ConversationMessage>> _groupMessagesBySession(
    List<ConversationMessage> messages,
  ) {
    final sessions = <String, List<ConversationMessage>>{};

    for (final message in messages) {
      if (message.from != null) {
        final sessionId = message.from!;
        if (!sessions.containsKey(sessionId)) {
          sessions[sessionId] = [];
        }
        sessions[sessionId]!.add(message);
      }
    }

    // Ordenar mensajes por timestamp si está disponible
    for (final session in sessions.values) {
      session.sort((a, b) {
        final timeA = a.timestamp ?? DateTime(1970);
        final timeB = b.timestamp ?? DateTime(1970);
        return timeA.compareTo(timeB);
      });
    }

    return sessions;
  }

  Future<void> _updateSession(
    String sessionId,
    List<ConversationMessage> messages,
  ) async {
    final sessionDoc = _firestore.collection(sessionsCollection).doc(sessionId);

    final messageIds = messages
        .where((m) => m.refSerialize != null)
        .map((m) => '${sessionId}_${m.refSerialize}')
        .toList();

    final firstMessage = messages.first;
    final lastMessage = messages.last;

    await sessionDoc.set({
      'sessionId': sessionId,
      'from': sessionId,
      'startTime':
          firstMessage.timestamp?.toIso8601String() ??
          DateTime.now().toIso8601String(),
      'endTime': lastMessage.timestamp?.toIso8601String(),
      'messageIds': messageIds,
      'messageCount': messages.length,
      'lastUpdated': FieldValue.serverTimestamp(),
      'metadata': {
        'hasMedia': messages.any((m) => m.options?.media != null),
        'hasNestedOptions': messages.any(
          (m) => m.options?.nested != null && m.options!.nested!.isNotEmpty,
        ),
      },
    }, SetOptions(merge: true));
  }

  // Métodos para consultar datos
  Stream<QuerySnapshot> getMessagesBySession(String sessionId) {
    return _firestore
        .collection(messagesCollection)
        .where('sessionId', isEqualTo: sessionId)
        .orderBy('timestamp', descending: false)
        .snapshots();
  }

  Stream<QuerySnapshot> getAllSessions() {
    return _firestore
        .collection(sessionsCollection)
        .orderBy('lastUpdated', descending: true)
        .snapshots();
  }

  Future<List<Map<String, dynamic>>> getPreviewData(
    List<Map<String, dynamic>> jsonData,
  ) async {
    final cleanedData = await _cleanAndDeduplicateData(jsonData);
    final sessions = _groupMessagesBySession(cleanedData);

    return sessions.entries.map((entry) {
      return {
        'sessionId': entry.key,
        'messageCount': entry.value.length,
        'firstMessage': entry.value.first.answer,
        'lastMessage': entry.value.last.answer,
        'hasMedia': entry.value.any((m) => m.options?.media != null),
      };
    }).toList();
  }
}
