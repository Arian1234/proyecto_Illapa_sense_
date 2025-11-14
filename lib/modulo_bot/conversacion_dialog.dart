// widgets/conversation_dialog.dart
import 'dart:developer';

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:termohigro_cloudv2/modulo_bot/model_bot.dart'
    show ConversationMessage, MessageTypeExtension;

class ConversationDialog extends StatefulWidget {
  final String sessionId;
  final String phoneNumber;

  const ConversationDialog({
    Key? key,
    required this.sessionId,
    required this.phoneNumber,
  }) : super(key: key);

  @override
  _ConversationDialogState createState() => _ConversationDialogState();
}

class _ConversationDialogState extends State<ConversationDialog> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final ScrollController _scrollController = ScrollController();

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: const EdgeInsets.all(20),
      child: Container(
        width: double.maxFinite,
        height: MediaQuery.of(context).size.height * 0.8,
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Header
            _buildHeader(),
            const SizedBox(height: 16),
            // Lista de mensajes
            Expanded(child: _buildMessagesList()),
            // Footer
            _buildFooter(),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      children: [
        Icon(Icons.chat, color: Colors.blue[700]),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Conversación Completa',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.blue[700],
                ),
              ),
              Text(
                'Teléfono: ${widget.phoneNumber}',
                style: const TextStyle(fontSize: 14, color: Colors.grey),
              ),
            ],
          ),
        ),
        IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }

  Widget _buildMessagesList() {
    return StreamBuilder<QuerySnapshot>(
      stream: _firestore
          .collection('conversation_messages')
          .where('sessionId', isEqualTo: widget.sessionId)
          .orderBy('timestamp', descending: false)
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
          return const Center(
            child: Text('No hay mensajes en esta conversación'),
          );
        }

        // Auto-scroll al final cuando se cargan los mensajes
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (_scrollController.hasClients) {
            _scrollController.animateTo(
              _scrollController.position.maxScrollExtent,
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOut,
            );
          }
        });

        return ListView.builder(
          controller: _scrollController,
          itemCount: messages.length,
          itemBuilder: (context, index) {
            final messageData = messages[index].data() as Map<String, dynamic>;
            return _buildMessageItem(messageData, index);
          },
        );
      },
    );
  }

  Widget _buildMessageItem(Map<String, dynamic> messageData, int index) {
    final message = ConversationMessage.fromJson(messageData);
    final isBot = message.type.isFromBot;

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isBot) ...[_buildBotAvatar(), const SizedBox(width: 8)],
          Expanded(
            child: Card(
              color: isBot ? Colors.blue[50] : Colors.grey[100],
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header del mensaje
                    Row(
                      children: [
                        Icon(
                          isBot ? Icons.smart_toy : Icons.person,
                          size: 16,
                          color: isBot ? Colors.blue : Colors.green,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          message.type.displayName,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: isBot ? Colors.blue[700] : Colors.green[700],
                          ),
                        ),
                        const Spacer(),
                        if (message.timestamp != null)
                          Text(
                            _formatTime(message.timestamp!),
                            style: const TextStyle(
                              fontSize: 11,
                              color: Colors.grey,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    // Contenido del mensaje
                    _buildMessageContent(message),
                    // Metadata si existe
                    if (message.options?.media != null) ...[
                      const SizedBox(height: 8),
                      _buildMediaIndicator(),
                    ],
                  ],
                ),
              ),
            ),
          ),
          if (!isBot) ...[const SizedBox(width: 8), _buildUserAvatar()],
        ],
      ),
    );
  }

  Widget _buildBotAvatar() {
    return const CircleAvatar(
      radius: 16,
      backgroundColor: Colors.blue,
      child: Icon(Icons.smart_toy, size: 16, color: Colors.white),
    );
  }

  Widget _buildUserAvatar() {
    return const CircleAvatar(
      radius: 16,
      backgroundColor: Colors.green,
      child: Icon(Icons.person, size: 16, color: Colors.white),
    );
  }

  Widget _buildMessageContent(ConversationMessage message) {
    String displayText = message.answer ?? '';

    // Limpiar texto de marcado
    displayText = displayText
        .replaceAll('*', '') // Remove bold markers
        .replaceAll('_', '') // Remove italic markers
        .replaceAll('__capture_only_intended__', '[Esperando respuesta]')
        .trim();

    if (displayText.isEmpty && message.keyword != null) {
      displayText = 'Input: ${message.keyword}';
    }

    return SelectableText(displayText, style: const TextStyle(fontSize: 14));
  }

  Widget _buildMediaIndicator() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.orange[100],
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.photo, size: 14, color: Colors.orange[700]),
          const SizedBox(width: 4),
          Text(
            'Multimedia',
            style: TextStyle(
              fontSize: 11,
              color: Colors.orange[700],
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFooter() {
    return Container(
      padding: const EdgeInsets.only(top: 16),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: Colors.grey[300]!)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            'Total de mensajes cargados',
            style: TextStyle(fontSize: 12, color: Colors.grey[600]),
          ),
          StreamBuilder<QuerySnapshot>(
            stream: _firestore
                .collection('conversation_messages')
                .where('sessionId', isEqualTo: widget.sessionId)
                .snapshots(),
            builder: (context, snapshot) {
              final count = snapshot.data?.docs.length ?? 0;
              return Chip(
                label: Text('$count mensajes'),
                backgroundColor: Colors.blue[100],
              );
            },
          ),
        ],
      ),
    );
  }

  String _formatTime(DateTime timestamp) {
    return '${timestamp.hour.toString().padLeft(2, '0')}:${timestamp.minute.toString().padLeft(2, '0')}';
  }
}
