// screens/messages_view_screen.dart
import 'dart:convert' show utf8;
import 'dart:developer';
import 'dart:html' as html; // Agregar esta importación
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:termohigro_cloudv2/modulo_bot/model_bot.dart'
    show ConversationMessage, MessageTypeExtension, MessageType;

class MessagesViewScreen extends StatefulWidget {
  const MessagesViewScreen({Key? key}) : super(key: key);

  @override
  _MessagesViewScreenState createState() => _MessagesViewScreenState();
}

class _MessagesViewScreenState extends State<MessagesViewScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final List<ConversationMessage> _selectedMessages = [];
  bool _isLoading = false;
  String _searchQuery = '';
  String _selectedUser = 'Todos';
  List<String> _users = [];
  DateTime? _startDate;
  DateTime? _endDate;

  @override
  void initState() {
    super.initState();
    _loadUsers();
  }

  Future<void> _loadUsers() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final usersSnapshot = await _firestore
          .collection('conversation_sessions')
          .get();

      final users = usersSnapshot.docs
          .map((doc) => doc.id)
          .where((user) => user.isNotEmpty)
          .toList();

      setState(() {
        _users = users;
      });
    } catch (e) {
      _showError('Error cargando usuarios: $e');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mensajes en Firestore'),
        backgroundColor: Colors.blue[700],
        actions: [
          // if (_selectedMessages.isNotEmpty)
          //   IconButton(
          //     icon: const Icon(Icons.download),
          //     onPressed: _exportToExcel,
          //     tooltip: 'Exportar seleccionados',
          //   ),
          // IconButton(
          //   icon: const Icon(Icons.refresh),
          //   onPressed: _loadUsers,
          //   tooltip: 'Actualizar',
          // ),
          if (_selectedUser != 'Todos')
            IconButton(
              icon: const Icon(Icons.arrow_back),
              onPressed: _goBackToAllUsers,
              tooltip: 'Volver a todos los usuarios',
            ),
          if (_selectedMessages.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.download),
              onPressed: _exportToExcel,
              tooltip: 'Exportar seleccionados',
            ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadUsers,
            tooltip: 'Actualizar',
          ),
        ],
      ),
      body: Column(
        children: [
          // Filtros
          _buildFilters(),
          // Contadores y acciones
          _buildStatsAndActions(),
          // Lista de mensajes
          Expanded(child: _buildMessagesList()),
        ],
      ),
      floatingActionButton: _selectedMessages.isNotEmpty
          ? FloatingActionButton.extended(
              onPressed: _exportToExcel,
              icon: const Icon(Icons.upload_file),
              label: Text('Exportar (${_selectedMessages.length})'),
              backgroundColor: Colors.green,
            )
          : null,
    );
  }

  void _goBackToAllUsers() {
    setState(() {
      _selectedUser = 'Todos';
      _selectedMessages.clear();
    });
  }

  Widget _buildFilters() {
    return Card(
      margin: const EdgeInsets.all(8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            if (_selectedUser != 'Todos')
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  children: [
                    Icon(Icons.person, color: Colors.blue),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Viendo conversación de: $_selectedUser',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.blue[700],
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: _goBackToAllUsers,
                      tooltip: 'Ver todos los usuarios',
                    ),
                  ],
                ),
              ),
            // Búsqueda (solo cuando se ve "Todos")
            if (_selectedUser == 'Todos')
              TextField(
                decoration: const InputDecoration(
                  labelText: 'Buscar usuario',
                  prefixIcon: Icon(Icons.search),
                  border: OutlineInputBorder(),
                ),
                onChanged: (value) {
                  setState(() {
                    _searchQuery = value;
                  });
                },
              ),
            const SizedBox(height: 12),
            // Filtro por usuario (solo cuando se ve "Todos")
            if (_selectedUser == 'Todos')
              DropdownButtonFormField<String>(
                value: _selectedUser,
                decoration: const InputDecoration(
                  labelText: 'Usuario',
                  border: OutlineInputBorder(),
                ),
                items: [
                  const DropdownMenuItem(
                    value: 'Todos',
                    child: Text('Todos los usuarios'),
                  ),
                  ..._users.map(
                    (user) => DropdownMenuItem(
                      value: user,
                      child: Text('Usuario: $user'),
                    ),
                  ),
                ],
                onChanged: (value) {
                  setState(() {
                    _selectedUser = value!;
                  });
                },
              ),
            // Búsqueda
            // TextField(
            //   decoration: const InputDecoration(
            //     labelText: 'Buscar en mensajes',
            //     prefixIcon: Icon(Icons.search),
            //     border: OutlineInputBorder(),
            //   ),
            //   onChanged: (value) {
            //     setState(() {
            //       _searchQuery = value;
            //     });
            //   },
            // ),
            // const SizedBox(height: 12),
            // Row(
            //   children: [
            //     // Filtro por usuario
            //     Expanded(
            //       child: DropdownButtonFormField<String>(
            //         value: _selectedUser,
            //         decoration: const InputDecoration(
            //           labelText: 'Usuario',
            //           border: OutlineInputBorder(),
            //         ),
            //         items: [
            //           const DropdownMenuItem(
            //             value: 'Todos',
            //             child: Text('Todos los usuarios'),
            //           ),
            //           ..._users.map(
            //             (user) => DropdownMenuItem(
            //               value: user,
            //               child: Text('Usuario: $user'),
            //             ),
            //           ),
            //         ],
            //         onChanged: (value) {
            //           setState(() {
            //             _selectedUser = value!;
            //           });
            //         },
            //       ),
            //     ),
            //     const SizedBox(width: 12),
            //     // Botón para limpiar fechas
            //     IconButton(
            //       icon: const Icon(Icons.clear_all),
            //       onPressed: _clearFilters,
            //       tooltip: 'Limpiar filtros',
            //     ),
            //   ],
            // ),
            // const SizedBox(height: 8),
            // // Filtros de fecha
            // Row(
            //   children: [
            //     Expanded(
            //       child: InkWell(
            //         onTap: () => _selectStartDate(),
            //         child: Container(
            //           padding: const EdgeInsets.all(12),
            //           decoration: BoxDecoration(
            //             border: Border.all(color: Colors.grey),
            //             borderRadius: BorderRadius.circular(4),
            //           ),
            //           child: Text(
            //             _startDate != null
            //                 ? 'Desde: ${DateFormat('dd/MM/yyyy').format(_startDate!)}'
            //                 : 'Fecha inicial',
            //             style: TextStyle(
            //               color: _startDate != null
            //                   ? Colors.black
            //                   : Colors.grey,
            //             ),
            //           ),
            //         ),
            //       ),
            //     ),
            //     const SizedBox(width: 12),
            //     Expanded(
            //       child: InkWell(
            //         onTap: () => _selectEndDate(),
            //         child: Container(
            //           padding: const EdgeInsets.all(12),
            //           decoration: BoxDecoration(
            //             border: Border.all(color: Colors.grey),
            //             borderRadius: BorderRadius.circular(4),
            //           ),
            //           child: Text(
            //             _endDate != null
            //                 ? 'Hasta: ${DateFormat('dd/MM/yyyy').format(_endDate!)}'
            //                 : 'Fecha final',
            //             style: TextStyle(
            //               color: _endDate != null ? Colors.black : Colors.grey,
            //             ),
            //           ),
            //         ),
            //       ),
            //     ),
            //   ],
            // ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatsAndActions() {
    return StreamBuilder<QuerySnapshot>(
      stream: _selectedUser != 'Todos'
          ? _firestore
                .collection('conversation_messages')
                .where('sessionId', isEqualTo: _selectedUser)
                .snapshots()
          : _firestore.collection('conversation_sessions').snapshots(),
      builder: (context, snapshot) {
        final count = snapshot.data?.docs.length ?? 0;

        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          color: Colors.grey[100],
          child: Row(
            children: [
              Expanded(
                child: Text(
                  _selectedUser != 'Todos'
                      ? 'Conversación: $count mensajes'
                      : 'Total: $count conversaciones',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              if (count > 0) ...[
                IconButton(
                  icon: const Icon(Icons.file_download),
                  onPressed: _exportToExcel,
                  tooltip: _selectedUser != 'Todos'
                      ? 'Exportar esta conversación'
                      : 'Exportar todas las conversaciones',
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildMessagesList() {
    if (_selectedUser != 'Todos') {
      // Si hay un usuario específico seleccionado, mostrar conversación ordenada
      return _buildUserConversation(_selectedUser);
    } else {
      // Si es "Todos", mostrar lista de sesiones agrupadas
      return _buildAllSessionsList();
    }
  }

  Widget _buildUserConversation(String userId) {
    return StreamBuilder<QuerySnapshot>(
      stream: _firestore
          .collection('conversation_messages')
          .where('sessionId', isEqualTo: userId)
          .orderBy(
            'timestamp',
            descending: false,
          ) // ASCENDENTE para orden cronológico
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          log('Error ${snapshot.error}');
          return Center(child: Text('Error: ${snapshot.error}'));
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final messages = snapshot.data!.docs;

        if (messages.isEmpty) {
          return const Center(child: Text('No hay mensajes para este usuario'));
        }

        return ListView.builder(
          itemCount: messages.length,
          itemBuilder: (context, index) {
            final messageDoc = messages[index];
            final messageData = messageDoc.data() as Map<String, dynamic>;
            final message = ConversationMessage.fromJson(messageData);
            final isSelected = _selectedMessages.any(
              (m) =>
                  _createMessageUniqueKey(m) ==
                  _createMessageUniqueKey(message),
            );

            return _buildMessageItem(message, messageDoc.id, isSelected);
          },
        );
      },
    );
  }

  Widget _buildAllSessionsList() {
    return StreamBuilder<QuerySnapshot>(
      stream: _firestore
          .collection('conversation_sessions')
          .orderBy('lastUpdated', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final sessions = snapshot.data!.docs;

        if (sessions.isEmpty) {
          return const Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.chat, size: 64, color: Colors.grey),
                SizedBox(height: 16),
                Text(
                  'No hay conversaciones en Firestore',
                  style: TextStyle(fontSize: 16, color: Colors.grey),
                ),
              ],
            ),
          );
        }

        return ListView.builder(
          itemCount: sessions.length,
          itemBuilder: (context, index) {
            final sessionDoc = sessions[index];
            final sessionData = sessionDoc.data() as Map<String, dynamic>;
            final sessionId = sessionDoc.id;
            final lastUpdated = sessionData['lastUpdated'] != null
                ? (sessionData['lastUpdated'] as Timestamp).toDate()
                : DateTime.now();
            final messageCount = sessionData['messageCount'] ?? 0;

            return _buildSessionItem(
              sessionId,
              lastUpdated,
              messageCount,
              sessionData,
            );
          },
        );
      },
    );
  }

  Widget _buildSessionItem(
    String sessionId,
    DateTime lastUpdated,
    int messageCount,
    Map<String, dynamic> sessionData,
  ) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: Colors.blue,
          child: Text(sessionId.substring(0, 2)),
        ),
        title: Text(
          'Usuario: $sessionId',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('$messageCount mensajes'),
            Text(
              'Última actividad: ${DateFormat('dd/MM/yy HH:mm').format(lastUpdated)}',
              style: const TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ],
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (sessionData['hasMedia'] == true)
              const Icon(Icons.photo, color: Colors.orange, size: 16),
            const SizedBox(width: 8),
            const Icon(Icons.arrow_forward_ios, size: 16),
          ],
        ),
        onTap: () {
          setState(() {
            _selectedUser = sessionId;
          });
        },
      ),
    );
  }
  // Widget _buildMessagesList() {
  //   return StreamBuilder<QuerySnapshot>(
  //     stream: _getMessagesStream(),
  //     builder: (context, snapshot) {
  //       if (snapshot.hasError) {
  //         log('Error ${snapshot.error}');
  //         return Center(child: Text('Error: ${snapshot.error}'));
  //       }

  //       if (snapshot.connectionState == ConnectionState.waiting) {
  //         return const Center(child: CircularProgressIndicator());
  //       }

  //       final messages = snapshot.data!.docs;

  //       if (messages.isEmpty) {
  //         return const Center(
  //           child: Column(
  //             mainAxisAlignment: MainAxisAlignment.center,
  //             children: [
  //               Icon(Icons.chat, size: 64, color: Colors.grey),
  //               SizedBox(height: 16),
  //               Text(
  //                 'No hay mensajes en Firestore',
  //                 style: TextStyle(fontSize: 16, color: Colors.grey),
  //               ),
  //             ],
  //           ),
  //         );
  //       }

  //       return ListView.builder(
  //         itemCount: messages.length,
  //         itemBuilder: (context, index) {
  //           final messageDoc = messages[index];
  //           final messageData = messageDoc.data() as Map<String, dynamic>;
  //           final message = ConversationMessage.fromJson(messageData);
  //           final isSelected = _selectedMessages.any(
  //             (m) =>
  //                 _createMessageUniqueKey(m) ==
  //                 _createMessageUniqueKey(message),
  //           );

  //           return _buildMessageItem(message, messageDoc.id, isSelected);
  //         },
  //       );
  //     },
  //   );
  // }

  Widget _buildMessageItem(
    ConversationMessage message,
    String docId,
    bool isSelected,
  ) {
    final isUser = message.type.isFromUser;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      color: isSelected ? Colors.blue[50] : null,
      child: ListTile(
        leading: Checkbox(
          value: isSelected,
          onChanged: (value) => _toggleMessageSelection(message),
        ),
        title: Row(
          children: [
            Icon(
              isUser ? Icons.person : Icons.smart_toy,
              size: 16,
              color: isUser ? Colors.green : Colors.blue,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                message.type.displayName,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: isUser ? Colors.green[700] : Colors.blue[700],
                ),
              ),
            ),
          ],
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _getDisplayText(message),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Icon(Icons.phone, size: 12, color: Colors.grey),
                const SizedBox(width: 4),
                Text(
                  message.from ?? 'Sin teléfono',
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                ),
                const Spacer(),
                if (message.timestamp != null)
                  Text(
                    DateFormat('dd/MM/yy HH:mm').format(message.timestamp!),
                    style: const TextStyle(fontSize: 12, color: Colors.grey),
                  ),
              ],
            ),
          ],
        ),
        trailing: message.options?.media != null
            ? const Icon(Icons.photo, color: Colors.orange)
            : null,
        onTap: () => _showMessageDetails(message),
        onLongPress: () => _toggleMessageSelection(message),
      ),
    );
  }

  String _getDisplayText(ConversationMessage message) {
    String text = message.answer ?? '';

    // Limpiar texto pero mantener la esencia del mensaje
    text = text
        .replaceAll('*', '') // Quitar negritas pero mantener contenido
        .replaceAll('_', '') // Quitar itálicas pero mantener contenido
        .replaceAll('__capture_only_intended__', '⏳ Esperando respuesta...')
        .replaceAll('__call_action__', '⚡ Acción del sistema')
        .replaceAll('Hola soy *Denbot* 🤖', '🤖 Hola soy Denbot')
        .trim();

    // Si es un mensaje de opciones, formatearlo mejor
    if (text.contains('Para continuar') && text.contains('*1*') ||
        text.contains('*2*')) {
      text = text
          .replaceAll('*1*', '1.')
          .replaceAll('*2*', '2.')
          .replaceAll('*3*', '3.')
          .replaceAll('*4*', '4.')
          .replaceAll('*5*', '5.')
          .replaceAll('*6*', '6.');
    }

    if (text.isEmpty && message.keyword != null) {
      text = '🔘 Selección: ${message.keyword}';
    }

    return text;
  }

  Stream<QuerySnapshot> _getMessagesStream() {
    Query query = _firestore.collection('conversation_messages');

    // Aplicar filtros
    if (_selectedUser != 'Todos') {
      query = query.where('sessionId', isEqualTo: _selectedUser);
    }

    if (_searchQuery.isNotEmpty) {
      // Nota: Firestore no permite búsqueda de texto completo,
      // esto es un filtro básico
    }

    return query.orderBy('from', descending: true).snapshots();
  }

  void _toggleMessageSelection(ConversationMessage message) {
    setState(() {
      final uniqueKey = _createMessageUniqueKey(message);
      if (_selectedMessages.any(
        (m) => _createMessageUniqueKey(m) == uniqueKey,
      )) {
        _selectedMessages.removeWhere(
          (m) => _createMessageUniqueKey(m) == uniqueKey,
        );
      } else {
        _selectedMessages.add(message);
      }
    });
  }

  void _selectAllMessages() {
    // Esta función necesitaría cargar todos los mensajes actuales
    // Para simplificar, seleccionamos los que están en pantalla
    _showInfo('Usa "Exportar todos" para todos los mensajes filtrados');
  }

  void _clearSelection() {
    setState(() {
      _selectedMessages.clear();
    });
  }

  Future<void> _exportToExcel() async {
    if (_selectedUser != 'Todos') {
      // Exportar conversación específica
      await _exportSingleConversation(_selectedUser);
    } else {
      // Exportar todas las conversaciones
      await _exportAllConversations();
    }
  }

  Future<void> _exportSingleConversation(String userId) async {
    setState(() {
      _isLoading = true;
    });

    try {
      // Obtener todos los mensajes de este usuario ordenados
      final messagesSnapshot = await _firestore
          .collection('conversation_messages')
          .where('sessionId', isEqualTo: userId)
          .orderBy('timestamp', descending: false)
          .get();

      final messages = messagesSnapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        return ConversationMessage.fromJson(data);
      }).toList();

      final csvData = _convertSingleConversationToCSV(userId, messages);
      await _downloadCSV(csvData, 'conversacion_$userId');

      _showSuccess(
        'Conversación de $userId exportada (${messages.length} mensajes)',
      );
    } catch (e) {
      _showError('Error exportando conversación: $e');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  String _convertSingleConversationToCSV(
    String userId,
    List<ConversationMessage> messages,
  ) {
    final buffer = StringBuffer();

    // Encabezado principal con el número de celular (simulando la app)
    buffer.writeln('CONVERSACIÓN CON: $userId');
    buffer.writeln(''); // Línea en blanco para separar

    // Encabezados de columnas
    buffer.writeln('Fecha,Hora,Tipo,Remitente,Mensaje,Keyword,Multimedia');

    // Mensajes en orden cronológico
    for (final message in messages) {
      final date = message.timestamp != null
          ? DateFormat('dd/MM/yyyy').format(message.timestamp!)
          : 'N/A';
      final time = message.timestamp != null
          ? DateFormat('HH:mm:ss').format(message.timestamp!)
          : 'N/A';

      final messageText = _getDisplayText(
        message,
      ).replaceAll('"', '""').replaceAll('\n', ' ').replaceAll('\r', ' ');

      final remitente = message.type.isFromUser ? 'Usuario' : 'Bot Denbot';
      final hasMedia = message.options?.media != null ? 'Sí' : 'No';

      buffer.writeln(
        '"$date","$time","${message.type.displayName}","$remitente","$messageText","${message.keyword ?? ""}","$hasMedia"',
      );
    }

    // Pie de página con estadísticas
    buffer.writeln('');
    buffer.writeln('RESUMEN:');
    buffer.writeln('Total mensajes,${messages.length}');
    buffer.writeln(
      'Mensajes usuario,${messages.where((m) => m.type.isFromUser).length}',
    );
    buffer.writeln(
      'Mensajes bot,${messages.where((m) => m.type.isFromBot).length}',
    );
    buffer.writeln(
      'Con multimedia,${messages.where((m) => m.options?.media != null).length}',
    );

    return buffer.toString();
  }

  String _convertAllConversationsToCSV(
    List<Map<String, dynamic>> conversations,
  ) {
    final buffer = StringBuffer();

    // Encabezado general
    buffer.writeln('TODAS LAS CONVERSACIONES - DENBOT');
    buffer.writeln(
      'Fecha de exportación: ${DateFormat('dd/MM/yyyy HH:mm').format(DateTime.now())}',
    );
    buffer.writeln('');

    int totalMensajes = 0;

    for (final conversation in conversations) {
      final userId = conversation['userId'];
      final messages = conversation['messages'] as List<ConversationMessage>;
      final lastUpdated = conversation['lastUpdated'] != null
          ? (conversation['lastUpdated'] as Timestamp).toDate()
          : DateTime.now();

      totalMensajes += messages.length;

      // Encabezado de cada conversación (simulando la vista de la app)
      buffer.writeln('═'.padRight(80, '═')); // Línea separadora
      buffer.writeln('📱 CONVERSACIÓN: $userId');
      buffer.writeln(
        '📊 ${messages.length} mensajes • 🕐 Última actividad: ${DateFormat('dd/MM/yy HH:mm').format(lastUpdated)}',
      );
      buffer.writeln('─'.padRight(80, '─')); // Línea separadora más delgada

      // Encabezados de columnas para esta conversación
      buffer.writeln('Fecha,Hora,Remitente,Tipo,Mensaje,Keyword');

      // Mensajes de esta conversación
      for (final message in messages) {
        final date = message.timestamp != null
            ? DateFormat('dd/MM/yyyy').format(message.timestamp!)
            : 'N/A';
        final time = message.timestamp != null
            ? DateFormat('HH:mm').format(
                message.timestamp!,
              ) // Solo hora:minuto para mejor lectura
            : 'N/A';

        final messageText = _getDisplayText(
          message,
        ).replaceAll('"', '""').replaceAll('\n', ' ').replaceAll('\r', ' ');

        final remitente = message.type.isFromUser ? '👤 Usuario' : '🤖 Bot';
        final tipo = _getTipoCorto(message.type);

        buffer.writeln(
          '"$date","$time","$remitente","$tipo","$messageText","${message.keyword ?? ""}"',
        );
      }

      // Estadísticas de esta conversación
      final userMessages = messages.where((m) => m.type.isFromUser).length;
      final botMessages = messages.where((m) => m.type.isFromBot).length;
      final mediaMessages = messages
          .where((m) => m.options?.media != null)
          .length;

      buffer.writeln(
        '📈 Estadísticas: Usuario: $userMessages | Bot: $botMessages | Multimedia: $mediaMessages',
      );
      buffer.writeln(''); // Línea en blanco entre conversaciones
    }

    // Resumen general al final
    buffer.writeln('═'.padRight(80, '═'));
    buffer.writeln('📋 RESUMEN GENERAL');
    buffer.writeln('Conversaciones totales,${conversations.length}');
    buffer.writeln('Mensajes totales,$totalMensajes');
    buffer.writeln(
      'Fecha de exportación,${DateFormat('dd/MM/yyyy HH:mm').format(DateTime.now())}',
    );

    return buffer.toString();
  }

  String _getTipoCorto(MessageType type) {
    switch (type) {
      case MessageType.botWelcome:
        return 'Bienvenida';
      case MessageType.botResponse:
        return 'Respuesta';
      case MessageType.userMessage:
        return 'Mensaje';
      case MessageType.userInput:
        return 'Input';
      case MessageType.system:
        return 'Sistema';
      case MessageType.unknown:
        return 'Desconocido';
    }
  }

  Future<void> _exportAllConversations() async {
    setState(() {
      _isLoading = true;
    });

    try {
      // Obtener todas las sesiones
      final sessionsSnapshot = await _firestore
          .collection('conversation_sessions')
          .orderBy('lastUpdated', descending: true)
          .get();

      final allConversations = <Map<String, dynamic>>[];

      // Para cada sesión, obtener sus mensajes
      for (final sessionDoc in sessionsSnapshot.docs) {
        final sessionId = sessionDoc.id;

        final messagesSnapshot = await _firestore
            .collection('conversation_messages')
            .where('sessionId', isEqualTo: sessionId)
            .orderBy('timestamp', descending: false)
            .get();

        final messages = messagesSnapshot.docs.map((doc) {
          final data = doc.data() as Map<String, dynamic>;
          return ConversationMessage.fromJson(data);
        }).toList();

        allConversations.add({
          'userId': sessionId,
          'messages': messages,
          'lastUpdated': sessionDoc.data()['lastUpdated'],
        });
      }

      final csvData = _convertAllConversationsToCSV(allConversations);
      await _downloadCSV(csvData, 'todas_las_conversaciones');

      _showSuccess('${allConversations.length} conversaciones exportadas');
    } catch (e) {
      _showError('Error exportando todas las conversaciones: $e');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _exportAllToExcel(List<QueryDocumentSnapshot> allDocs) async {
    setState(() {
      _isLoading = true;
    });

    try {
      final messages = allDocs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        return ConversationMessage.fromJson(data);
      }).toList();

      final csvData = _convertToCSV(messages);
      await _downloadCSV(csvData, 'todos_los_mensajes');

      _showSuccess('${messages.length} mensajes exportados exitosamente');
    } catch (e) {
      _showError('Error exportando: $e');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  String _convertToCSV(List<ConversationMessage> messages) {
    final buffer = StringBuffer();

    // Encabezados
    buffer.writeln('Fecha,Hora,Usuario,Tipo,Mensaje,Keyword,Ref,Multimedia');

    // Datos
    for (final message in messages) {
      final date = message.timestamp != null
          ? DateFormat('dd/MM/yyyy').format(message.timestamp!)
          : 'N/A';
      final time = message.timestamp != null
          ? DateFormat('HH:mm:ss').format(message.timestamp!)
          : 'N/A';

      final messageText = _getDisplayText(message)
          .replaceAll('"', '""') // Escapar comillas para CSV
          .replaceAll('\n', ' ') // Reemplazar saltos de línea
          .replaceAll('\r', ' ');

      final hasMedia = message.options?.media != null ? 'Sí' : 'No';

      buffer.writeln(
        '"$date","$time","${message.from ?? "N/A"}","${message.type.displayName}","$messageText","${message.keyword ?? ""}","${message.ref ?? ""}","$hasMedia"',
      );
    }

    return buffer.toString();
  }

  Future<void> _downloadCSV(String csvData, String fileName) async {
    try {
      // Para Flutter Web
      final bytes = utf8.encode(csvData);
      final blob = html.Blob([bytes], 'text/csv;charset=utf-8');
      final url = html.Url.createObjectUrlFromBlob(blob);

      final anchor = html.AnchorElement(href: url)
        ..setAttribute(
          'download',
          '$fileName-${DateFormat('yyyyMMdd-HHmmss').format(DateTime.now())}.csv',
        )
        ..click();

      html.Url.revokeObjectUrl(url);
    } catch (e) {
      // Fallback alternativo
      _showError('Error en descarga: $e');
      _downloadCSVAlternative(csvData, fileName);
    }
  }

  void _downloadCSVAlternative(String csvData, String fileName) {
    final fullFileName =
        '$fileName-${DateFormat('yyyyMMdd-HHmmss').format(DateTime.now())}.csv';

    // Crear elemento temporal para descarga
    final encodedUri = Uri.dataFromString(
      csvData,
      mimeType: 'text/csv',
      encoding: utf8,
    ).toString();

    final html.AnchorElement anchor = html.AnchorElement(href: encodedUri)
      ..setAttribute('download', fullFileName)
      ..style.display = 'none';

    html.document.body?.children.add(anchor);
    anchor.click();
    html.document.body?.children.remove(anchor);
  }

  void _showMessageDetails(ConversationMessage message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Detalles del Mensaje'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildDetailItem('Usuario:', message.from ?? 'N/A'),
              _buildDetailItem('Tipo:', message.type.displayName),
              _buildDetailItem(
                'Fecha:',
                message.timestamp != null
                    ? DateFormat(
                        'dd/MM/yyyy HH:mm:ss',
                      ).format(message.timestamp!)
                    : 'N/A',
              ),
              _buildDetailItem('Keyword:', message.keyword ?? 'N/A'),
              _buildDetailItem('Ref:', message.ref ?? 'N/A'),
              _buildDetailItem('RefSerialize:', message.refSerialize ?? 'N/A'),
              _buildDetailItem(
                'Multimedia:',
                message.options?.media != null ? 'Sí' : 'No',
              ),
              const SizedBox(height: 16),
              const Text(
                'Contenido:',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(8),
                ),
                child: SelectableText(
                  _getDisplayText(message),
                  style: const TextStyle(fontSize: 14),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cerrar'),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailItem(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }

  Future<void> _selectStartDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _startDate ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );

    if (picked != null) {
      setState(() {
        _startDate = picked;
      });
    }
  }

  Future<void> _selectEndDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _endDate ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );

    if (picked != null) {
      setState(() {
        _endDate = picked;
      });
    }
  }

  void _clearFilters() {
    setState(() {
      _searchQuery = '';
      _selectedUser = 'Todos';
      _startDate = null;
      _endDate = null;
    });
  }

  String _createMessageUniqueKey(ConversationMessage message) {
    // Misma lógica que en el servicio
    if (message.type.isFromUser) {
      return 'USER_${message.from}_${message.ref}_${message.refSerialize}_${message.keyword}_${message.timestamp?.millisecondsSinceEpoch ?? 0}';
    } else {
      return 'BOT_${message.from}_${message.ref}_${message.answer?.hashCode ?? 0}';
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  void _showSuccess(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.green),
    );
  }

  void _showInfo(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.blue),
    );
  }
}
