// main_upload_screen.dart
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:termohigro_cloudv2/modulo_bot/conversacion_dialog.dart'
    show ConversationDialog;
import 'package:termohigro_cloudv2/modulo_bot/firestore_bot_service.dart'
    show FirestoreService;
import 'dart:convert';

import 'package:termohigro_cloudv2/modulo_bot/message_modulos.dart'
    show MessagesViewScreen;

class JsonUploadScreen extends StatefulWidget {
  const JsonUploadScreen({Key? key}) : super(key: key);

  @override
  _JsonUploadScreenState createState() => _JsonUploadScreenState();
}

class _JsonUploadScreenState extends State<JsonUploadScreen> {
  final FirestoreService _firestoreService = FirestoreService();
  final List<String> _processedFiles = [];
  bool _isLoading = false;
  String _currentProgress = '';
  final List<Map<String, dynamic>> _previewData = [];
  Map<String, dynamic> _duplicateAnalysis = {};

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Cargador de Conversaciones Denbot'),
        backgroundColor: Colors.blue[700],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Panel de controles
            _buildControlPanel(),
            const SizedBox(height: 20),

            // Análisis de duplicados
            if (_duplicateAnalysis.isNotEmpty) _buildDuplicateAnalysis(),

            // Progress indicator
            if (_isLoading) _buildProgressIndicator(),

            // Vista previa
            if (_previewData.isNotEmpty) _buildPreviewPanel(),

            // Lista de archivos procesados
            if (_processedFiles.isNotEmpty) _buildProcessedFilesList(),

            // Espacio expandible
            Expanded(child: Container()),
          ],
        ),
      ),
    );
  }

  Widget _buildControlPanel() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            const Text(
              'Cargar Archivos JSON de Conversaciones',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    icon: const Icon(Icons.analytics),
                    label: const Text('Analizar Duplicados'),
                    onPressed: _isLoading ? null : _analyzeDuplicates,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.purple,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    icon: const Icon(Icons.visibility),
                    label: const Text('Vista Previa'),
                    onPressed: _isLoading ? null : _loadFilesForPreview,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.orange,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    icon: const Icon(Icons.cloud_upload),
                    label: const Text('Subir a Firestore'),
                    onPressed: _isLoading ? null : _uploadToFirestore,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    icon: const Icon(Icons.view_list),
                    label: const Text('Ver Mensajes'),
                    onPressed: _isLoading ? null : _viewMessages,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _viewMessages() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (context) => const MessagesViewScreen()));
  }

  Widget _buildDuplicateAnalysis() {
    if (_duplicateAnalysis.isEmpty) return Container();

    return Card(
      color: Colors.purple[50],
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '🔍 Análisis de Duplicados',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            _buildAnalysisItem(
              'Mensajes totales',
              '${_duplicateAnalysis['totalMessages']}',
            ),
            _buildAnalysisItem(
              'Usuarios únicos',
              '${_duplicateAnalysis['uniqueUsers']}',
            ),
            _buildAnalysisItem(
              'Mensajes del bot',
              '${_duplicateAnalysis['botMessageCount']}',
            ),
            _buildAnalysisItem(
              'Duplicados de usuarios',
              '${_duplicateAnalysis['userDuplicateCount']}',
              isWarning: _duplicateAnalysis['userDuplicateCount'] > 0,
            ),
            if (_duplicateAnalysis['duplicateDetails'] != null) ...[
              const SizedBox(height: 12),
              const Text(
                'Detalles por usuario:',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              ...(_duplicateAnalysis['duplicateDetails'] as List).map(
                (detail) => Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    '• $detail',
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildAnalysisItem(
    String label,
    String value, {
    bool isWarning = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(child: Text(label)),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: isWarning ? Colors.orange[100] : Colors.green[100],
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              value,
              style: TextStyle(
                color: isWarning ? Colors.orange[800] : Colors.green[800],
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _analyzeDuplicates() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['json', 'txt'],
      allowMultiple: true,
    );

    if (result != null && result.files.isNotEmpty) {
      setState(() {
        _isLoading = true;
        _currentProgress = 'Analizando duplicados...';
      });

      try {
        final allData = <Map<String, dynamic>>[];

        for (final file in result.files) {
          final content = utf8.decode(file.bytes!);
          final jsonData = jsonDecode(content) as List<dynamic>;
          allData.addAll(jsonData.cast<Map<String, dynamic>>());
        }

        final analysis = await _firestoreService.getDuplicateAnalysis(allData);

        setState(() {
          _duplicateAnalysis = analysis;
        });

        _showInfo(
          'Análisis completado. Se omitirán ${analysis['userDuplicateCount']} duplicados de usuarios.',
        );
      } catch (e) {
        _showError('Error en análisis: $e');
      } finally {
        setState(() {
          _isLoading = false;
          _currentProgress = '';
        });
      }
    }
  }

  void _showInfo(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.blue),
    );
  }

  Widget _buildProgressIndicator() {
    return Card(
      color: Colors.blue[50],
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 16),
            Text(
              _currentProgress,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 14),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPreviewPanel() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Vista Previa de Datos',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Text(
              'Se encontraron ${_previewData.length} sesiones de conversación',
              style: TextStyle(color: Colors.grey[600]),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 200,
              child: ListView.builder(
                itemCount: _previewData.length,
                itemBuilder: (context, index) {
                  final session = _previewData[index];
                  return ListTile(
                    leading: CircleAvatar(
                      backgroundColor: Colors.blue,
                      child: Text('${index + 1}'),
                    ),
                    title: Text('Sesión: ${session['sessionId']}'),
                    subtitle: Text(
                      '${session['messageCount']} mensajes • '
                      '${session['hasMedia'] ? 'Con multimedia' : 'Sin multimedia'}',
                    ),
                    trailing: const Icon(Icons.chat),
                    onTap: () => _showConversationDialog(
                      session['sessionId'],
                      session['sessionId'], // Usando sessionId como phoneNumber
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showConversationDialog(String sessionId, String phoneNumber) {
    showDialog(
      context: context,
      builder: (context) =>
          ConversationDialog(sessionId: sessionId, phoneNumber: phoneNumber),
    );
  }

  Widget _buildProcessedFilesList() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Archivos Procesados',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            ..._processedFiles.map(
              (file) => ListTile(
                leading: const Icon(Icons.check_circle, color: Colors.green),
                title: Text(file),
                dense: true,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _loadFilesForPreview() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['json', 'txt'],
      allowMultiple: true,
    );

    if (result != null && result.files.isNotEmpty) {
      setState(() {
        _isLoading = true;
        _currentProgress = 'Cargando archivos...';
      });

      try {
        final allData = <Map<String, dynamic>>[];

        for (final file in result.files) {
          final content = utf8.decode(file.bytes!);
          final jsonData = jsonDecode(content) as List<dynamic>;
          allData.addAll(jsonData.cast<Map<String, dynamic>>());
        }

        final preview = await _firestoreService.getPreviewData(allData);

        setState(() {
          _previewData.clear();
          _previewData.addAll(preview);
        });
      } catch (e) {
        _showError('Error cargando vista previa: $e');
      } finally {
        setState(() {
          _isLoading = false;
          _currentProgress = '';
        });
      }
    }
  }

  Future<void> _uploadToFirestore() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['json', 'txt'],
      allowMultiple: true,
    );

    if (result != null && result.files.isNotEmpty) {
      setState(() {
        _isLoading = true;
      });

      for (final file in result.files) {
        try {
          final content = utf8.decode(file.bytes!);
          final jsonData = jsonDecode(content) as List<dynamic>;
          final dataList = jsonData.cast<Map<String, dynamic>>();

          await _firestoreService.uploadConversationData(
            dataList,
            file.name,
            onProgress: (progress) {
              setState(() {
                _currentProgress = progress;
              });
            },
            onError: (error) {
              _showError(error);
            },
          );

          setState(() {
            _processedFiles.add(file.name);
          });
        } catch (e) {
          _showError('Error procesando ${file.name}: $e');
        }
      }

      setState(() {
        _isLoading = false;
        _currentProgress = '';
      });

      _showSuccess('¡Todos los archivos han sido procesados!');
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
}
