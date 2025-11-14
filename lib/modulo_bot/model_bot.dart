// models/conversation_model.dart
import 'package:cloud_firestore/cloud_firestore.dart' show FieldValue;

class ConversationMessage {
  final String? ref;
  final String? keyword;
  final String? answer;
  final MessageOptions? options;
  final String? from;
  final String? refSerialize;
  final DateTime? timestamp;
  final MessageType type; // Nuevo campo para identificar tipo

  ConversationMessage({
    this.ref,
    this.keyword,
    this.answer,
    this.options,
    this.from,
    this.refSerialize,
    this.timestamp,
    this.type = MessageType.unknown,
  });

  factory ConversationMessage.fromJson(Map<String, dynamic> json) {
    return ConversationMessage(
      ref: json['ref'],
      keyword: json['keyword'],
      answer: json['answer'],
      options: json['options'] != null
          ? MessageOptions.fromJson(json['options'])
          : null,
      from: json['from'],
      refSerialize: json['refSerialize'],
      timestamp: _parseTimestamp(json),
      type: _determineMessageType(json),
    );
  }
  static MessageType _determineMessageType(Map<String, dynamic> json) {
    final answer = json['answer']?.toString() ?? '';
    final keyword = json['keyword']?.toString() ?? '';
    final ref = json['ref']?.toString() ?? '';
    final from = json['from']?.toString() ?? '';

    // Mensajes del BOT
    if (answer.contains('Hola soy *Denbot*') ||
        answer.contains('Te felicito') ||
        answer.contains('CICLO DE VIDA') ||
        answer.contains('El dengue es una enfermedad') ||
        answer.contains('Para continuar') ||
        answer.contains('¿Conoces el ciclo') ||
        answer.contains('SÍNTOMAS DEL DENGUE') ||
        answer.contains('TRANSMISIÓN DEL VIRUS') ||
        answer.contains('FACTORES DE RIESGO') ||
        answer.contains('COMPLICACIONES') ||
        ref.contains('ans_')) {
      return MessageType.botResponse;
    }

    // Mensajes del USUARIO
    if (keyword == '1' ||
        keyword == '2' ||
        keyword == '3' ||
        keyword == '4' ||
        keyword == '5' ||
        keyword == '6' ||
        keyword.toString().toLowerCase() == 'si' ||
        keyword.toString().toLowerCase() == 'no' ||
        keyword.toString().toLowerCase() == 'a' ||
        keyword.toString().toLowerCase() == 'b' ||
        keyword.toString().toLowerCase() == 'c' ||
        (from.isNotEmpty && !ref.contains('ans_'))) {
      return MessageType.userMessage;
    }

    // Mensajes del sistema
    if (answer.contains('__capture_only_intended__') ||
        answer.contains('__call_action__')) {
      return MessageType.system;
    }

    return MessageType.unknown;
  }

  static DateTime? _parseTimestamp(Map<String, dynamic> json) {
    // Puedes extraer el timestamp del nombre del archivo o agregar lógica adicional
    return DateTime.now(); // Placeholder - ajusta según tu necesidad
  }

  Map<String, dynamic> toJson() {
    return {
      'ref': ref,
      'keyword': keyword,
      'answer': answer,
      'options': options?.toJson(),
      'from': from,
      'refSerialize': refSerialize,
      'timestamp': timestamp?.toIso8601String(),
      'createdAt': FieldValue.serverTimestamp(),
    };
  }
}

enum MessageType {
  botWelcome,
  botResponse,
  userMessage,
  userInput,
  system,
  unknown,
}

extension MessageTypeExtension on MessageType {
  String get displayName {
    switch (this) {
      case MessageType.botWelcome:
        return 'Bot - Mensaje Bienvenida';
      case MessageType.botResponse:
        return 'Bot - Respuesta';
      case MessageType.userMessage:
        return 'Usuario - Mensaje';
      case MessageType.userInput:
        return 'Usuario - Input';
      case MessageType.system:
        return 'Sistema';
      case MessageType.unknown:
        return 'Desconocido';
    }
  }

  bool get isFromBot =>
      this == MessageType.botWelcome || this == MessageType.botResponse;
  bool get isFromUser =>
      this == MessageType.userMessage || this == MessageType.userInput;
}

class MessageOptions {
  final List<dynamic>? buttons;
  final bool? capture;
  final int? delay;
  final List<dynamic>? nested;
  final Map<String, dynamic>? keyword;
  final bool? callback;
  final String? media;

  MessageOptions({
    this.buttons,
    this.capture,
    this.delay,
    this.nested,
    this.keyword,
    this.callback,
    this.media,
  });

  factory MessageOptions.fromJson(Map<String, dynamic> json) {
    return MessageOptions(
      buttons: json['buttons'],
      capture: json['capture'],
      delay: json['delay'],
      nested: json['nested'],
      keyword: json['keyword'] != null
          ? Map<String, dynamic>.from(json['keyword'])
          : null,
      callback: json['callback'],
      media: json['media'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'buttons': buttons,
      'capture': capture,
      'delay': delay,
      'nested': nested,
      'keyword': keyword,
      'callback': callback,
      'media': media,
    };
  }
}

class ConversationSession {
  final String sessionId;
  final String from;
  final DateTime startTime;
  final DateTime? endTime;
  final List<String> messageIds;
  final Map<String, dynamic> metadata;

  ConversationSession({
    required this.sessionId,
    required this.from,
    required this.startTime,
    this.endTime,
    required this.messageIds,
    this.metadata = const {},
  });

  Map<String, dynamic> toJson() {
    return {
      'sessionId': sessionId,
      'from': from,
      'startTime': startTime.toIso8601String(),
      'endTime': endTime?.toIso8601String(),
      'messageIds': messageIds,
      'metadata': metadata,
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }
}
