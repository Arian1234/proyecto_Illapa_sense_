import 'dart:developer';
import 'dart:io';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:path_provider/path_provider.dart';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class PdfReportService {
  static Future<String> generateReport({
    required String deviceId,
    required List<Map<String, dynamic>> data,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    final pdf = pw.Document();
    final dateFormat = DateFormat('dd/MM/yyyy HH:mm');

    // Obtener información del dispositivo
    final deviceInfo = await _getDeviceInfo(deviceId);
    final deviceName = deviceInfo['alias'] ?? deviceId;

    // Estadísticas
    final stats = _calculateStatistics(data);

    // Página 1: Resumen y alertas
    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (pw.Context context) {
          return pw.Column(
            children: [
              _buildHeader(deviceName),
              _buildTitle(deviceName, startDate, endDate),
              pw.SizedBox(height: 20),
              _buildSummary(stats),
              pw.SizedBox(height: 20),
              _buildAlertsSummary(data),
            ],
          );
        },
      ),
    );

    // Página 2: Tabla de datos (primeros 100 registros)
    final displayData = data.length > 100 ? data.sublist(0, 20) : data;
    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (pw.Context context) {
          return pw.Column(
            children: [
              _buildHeader(deviceName),
              _buildDataTable(displayData, data.length),
            ],
          );
        },
      ),
    );

    // Página 4: Estadísticas adicionales y notas
    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (pw.Context context) {
          return pw.Column(
            children: [
              _buildHeader(deviceName),
              _buildAdditionalStats(data),
              pw.SizedBox(height: 20),
              _buildNotes(),
            ],
          );
        },
      ),
    );

    // Guardar archivo
    final directory = await getTemporaryDirectory();
    final filePath =
        '${directory.path}/reporte_${deviceId}_${DateTime.now().millisecondsSinceEpoch}.pdf';
    final file = File(filePath);
    await file.writeAsBytes(await pdf.save());

    return filePath;
  }

  static pw.Widget _buildHeader(String deviceName) {
    return pw.Container(
      alignment: pw.Alignment.centerRight,
      margin: const pw.EdgeInsets.only(bottom: 20),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.end,
        children: [
          pw.Text(
            'Reporte de Monitoreo',
            style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold),
          ),
          pw.Text(
            'Dispositivo: $deviceName',
            style: pw.TextStyle(fontSize: 12),
          ),
          pw.Text(
            'Generado: ${DateFormat('dd/MM/yyyy HH:mm').format(DateTime.now())}',
            style: pw.TextStyle(fontSize: 10),
          ),
          pw.Divider(),
        ],
      ),
    );
  }

  static pw.Widget _buildTitle(
    String deviceName,
    DateTime? startDate,
    DateTime? endDate,
  ) {
    return pw.Container(
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            'Reporte de Monitoreo Ambiental',
            style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 5),
          pw.Text(
            'Dispositivo: $deviceName',
            style: pw.TextStyle(fontSize: 14),
          ),
          pw.Text(
            'Período: ${startDate != null ? DateFormat('dd/MM/yyyy').format(startDate) : "Inicio"} - ${endDate != null ? DateFormat('dd/MM/yyyy').format(endDate) : "Fin"}',
            style: pw.TextStyle(fontSize: 12),
          ),
        ],
      ),
    );
  }

  static pw.Widget _buildSummary(Map<String, dynamic> stats) {
    return pw.Container(
      width: double.infinity,
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            'Resumen Estadístico',
            style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 10),
          pw.Table(
            border: pw.TableBorder.all(),
            columnWidths: {
              0: const pw.FlexColumnWidth(1.5),
              1: const pw.FlexColumnWidth(1),
              2: const pw.FlexColumnWidth(1),
            },
            children: [
              pw.TableRow(
                decoration: pw.BoxDecoration(color: PdfColors.grey300),
                children: [
                  _buildTableCell('Métrica', isHeader: true),
                  _buildTableCell('Temperatura (°C)', isHeader: true),
                  _buildTableCell('Humedad (%)', isHeader: true),
                ],
              ),
              pw.TableRow(
                children: [
                  _buildTableCell('Promedio'),
                  _buildTableCell(stats['avgTemp'].toStringAsFixed(1)),
                  _buildTableCell(stats['avgHum'].toStringAsFixed(1)),
                ],
              ),
              pw.TableRow(
                children: [
                  _buildTableCell('Máximo'),
                  _buildTableCell(stats['maxTemp'].toStringAsFixed(1)),
                  _buildTableCell(stats['maxHum'].toStringAsFixed(1)),
                ],
              ),
              pw.TableRow(
                children: [
                  _buildTableCell('Mínimo'),
                  _buildTableCell(stats['minTemp'].toStringAsFixed(1)),
                  _buildTableCell(stats['minHum'].toStringAsFixed(1)),
                ],
              ),
              pw.TableRow(
                children: [
                  _buildTableCell('Total Alertas'),
                  _buildTableCell(stats['tempAlerts'].toString()),
                  _buildTableCell(stats['humAlerts'].toString()),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  static pw.Widget _buildAlertsSummary(List<Map<String, dynamic>> data) {
    final alerts = data.where((item) => item['alarma'] != 'NORMAL').toList();
    final alertTypes = _countAlertTypes(alerts);

    return pw.Container(
      width: double.infinity,
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            'Resumen de Alertas',
            style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 10),
          pw.Table(
            border: pw.TableBorder.all(),
            columnWidths: {
              0: const pw.FlexColumnWidth(2),
              1: const pw.FlexColumnWidth(1),
            },
            children: [
              pw.TableRow(
                decoration: pw.BoxDecoration(color: PdfColors.grey300),
                children: [
                  _buildTableCell('Tipo de Alerta', isHeader: true),
                  _buildTableCell('Cantidad', isHeader: true),
                ],
              ),
              ...alertTypes.entries
                  .map(
                    (entry) => pw.TableRow(
                      children: [
                        _buildTableCell(_getAlertDescription(entry.key)),
                        _buildTableCell(entry.value.toString()),
                      ],
                    ),
                  )
                  .toList(),
              pw.TableRow(
                decoration: pw.BoxDecoration(color: PdfColors.grey100),
                children: [
                  _buildTableCell('TOTAL', isHeader: true),
                  _buildTableCell(alerts.length.toString(), isHeader: true),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  static pw.Widget _buildDataTable(
    List<Map<String, dynamic>> displayData,
    int totalRecords,
  ) {
    final chunks = _splitList(displayData, 20); // 25 filas por página

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          'Datos de Monitoreo',
          style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold),
        ),
        pw.SizedBox(height: 10),
        pw.Text(
          'Mostrando ${displayData.length} de $totalRecords registros totales',
          style: pw.TextStyle(fontSize: 12),
        ),
        pw.SizedBox(height: 10),
        ...chunks.asMap().entries.map((entry) {
          final index = entry.key;
          final chunk = entry.value;

          return pw.Column(
            children: [
              if (index > 0)
                pw.Text(
                  'Continuación... (${index + 1}/${chunks.length})',
                  style: pw.TextStyle(
                    fontSize: 10,
                    fontStyle: pw.FontStyle.italic,
                  ),
                ),
              pw.Table(
                border: pw.TableBorder.all(),
                columnWidths: {
                  0: const pw.FlexColumnWidth(1.8),
                  1: const pw.FlexColumnWidth(0.8),
                  2: const pw.FlexColumnWidth(0.8),
                  3: const pw.FlexColumnWidth(1.2),
                },
                children: [
                  if (index == 0)
                    pw.TableRow(
                      decoration: pw.BoxDecoration(color: PdfColors.grey300),
                      children: [
                        _buildTableCell('Fecha y Hora', isHeader: true),
                        _buildTableCell('Temp. (°C)', isHeader: true),
                        _buildTableCell('Hum. (%)', isHeader: true),
                        _buildTableCell('Estado', isHeader: true),
                      ],
                    ),
                  ...chunk
                      .map(
                        (item) => pw.TableRow(
                          children: [
                            _buildTableCell('${item['fecha']} ${item['hora']}'),
                            _buildTableCell(
                              item['temperatura'].toStringAsFixed(1),
                            ),
                            _buildTableCell(item['humedad'].toStringAsFixed(1)),
                            _buildTableCell(
                              item['alarma'],
                              textColor: _getAlertColor(item['alarma']),
                            ),
                          ],
                        ),
                      )
                      .toList(),
                ],
              ),
              if (index < chunks.length - 1) pw.SizedBox(height: 20),
            ],
          );
        }).toList(),
        if (totalRecords > displayData.length)
          pw.Padding(
            padding: const pw.EdgeInsets.only(top: 10),
            child: pw.Text(
              '* Nota: Solo se muestran los primeros ${displayData.length} registros por limitaciones de espacio,para un detalle completo puede generar un reporte de tipo hoja de datos (.xlsx).',
              style: pw.TextStyle(fontSize: 10, fontStyle: pw.FontStyle.italic),
            ),
          ),
      ],
    );
  }

  // Helper para dividir listas
  static List<List<T>> _splitList<T>(List<T> list, int chunkSize) {
    List<List<T>> chunks = [];
    for (var i = 0; i < list.length; i += chunkSize) {
      chunks.add(
        list.sublist(
          i,
          i + chunkSize > list.length ? list.length : i + chunkSize,
        ),
      );
    }
    return chunks;
  }

  static pw.Widget _buildAdditionalStats(List<Map<String, dynamic>> data) {
    final stats = _calculateAdditionalStats(data);

    return pw.Container(
      width: double.infinity,
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            'Estadísticas Adicionales',
            style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 10),
          pw.Table(
            border: pw.TableBorder.all(),
            columnWidths: {
              0: const pw.FlexColumnWidth(2),
              1: const pw.FlexColumnWidth(1),
            },
            children: [
              pw.TableRow(
                decoration: pw.BoxDecoration(color: PdfColors.grey300),
                children: [
                  _buildTableCell('Métrica', isHeader: true),
                  _buildTableCell('Valor', isHeader: true),
                ],
              ),
              pw.TableRow(
                children: [
                  _buildTableCell('Total de Registros'),
                  _buildTableCell(data.length.toString()),
                ],
              ),
              pw.TableRow(
                children: [
                  _buildTableCell('Período Cubierto'),
                  _buildTableCell('${stats['days']} días'),
                ],
              ),
              pw.TableRow(
                children: [
                  _buildTableCell('Frecuencia Promedio'),
                  _buildTableCell('${stats['avgFrequency']}'),
                ],
              ),
              pw.TableRow(
                children: [
                  _buildTableCell('Primer Registro'),
                  _buildTableCell(stats['firstRecord']),
                ],
              ),
              pw.TableRow(
                children: [
                  _buildTableCell('Último Registro'),
                  _buildTableCell(stats['lastRecord']),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  static pw.Widget _buildNotes() {
    return pw.Container(
      width: double.infinity,
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            'Notas del Reporte',
            style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 10),
          pw.Bullet(
            text:
                'Este reporte fue generado automáticamente por el sistema de monitoreo.',
          ),
          pw.Bullet(
            text:
                'Los datos mostrados son en tiempo real capturados por el dispositivo ESP32.',
          ),
          pw.Bullet(
            text:
                'Las alertas se generan cuando los valores superan los umbrales configurados.',
          ),
          pw.Bullet(
            text:
                'Para más información o soporte técnico, contacte al administrador del sistema.',
          ),
          pw.SizedBox(height: 20),
          pw.Text(
            'Sistema de Monitoreo Ambiental - Termohigrómetro IoT',
            style: pw.TextStyle(
              fontSize: 12,
              fontStyle: pw.FontStyle.italic,
              color: PdfColors.grey600,
            ),
          ),
        ],
      ),
    );
  }

  static pw.Widget _buildTableCell(
    String text, {
    PdfColor? textColor,
    bool isHeader = false,
  }) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(6),
      child: pw.Text(
        text,
        style: pw.TextStyle(
          fontSize: isHeader ? 10 : 9,
          fontWeight: isHeader ? pw.FontWeight.bold : pw.FontWeight.normal,
          color: textColor,
        ),
      ),
    );
  }

  static Future<Map<String, dynamic>> _getDeviceInfo(String deviceId) async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('dispositivos')
          .doc(deviceId)
          .get();

      return doc.data() ?? {};
    } catch (e) {
      return {};
    }
  }

  static Map<String, dynamic> _calculateStatistics(
    List<Map<String, dynamic>> data,
  ) {
    if (data.isEmpty) {
      return {
        'avgTemp': 0,
        'avgHum': 0,
        'maxTemp': 0,
        'maxHum': 0,
        'minTemp': 0,
        'minHum': 0,
        'tempAlerts': 0,
        'humAlerts': 0,
      };
    }

    final temps = data.map((d) => d['temperatura']?.toDouble() ?? 0.0).toList();
    final hums = data.map((d) => d['humedad']?.toDouble() ?? 0.0).toList();

    final tempAlerts = data
        .where((d) => d['alarma'] == 'ALTA_TEMP' || d['alarma'] == 'BAJA_TEMP')
        .length;
    final humAlerts = data
        .where((d) => d['alarma'] == 'ALTA_HUM' || d['alarma'] == 'BAJA_HUM')
        .length;

    return {
      'avgTemp': temps.reduce((a, b) => a + b) / temps.length,
      'avgHum': hums.reduce((a, b) => a + b) / hums.length,
      'maxTemp': temps.reduce((a, b) => a > b ? a : b),
      'maxHum': hums.reduce((a, b) => a > b ? a : b),
      'minTemp': temps.reduce((a, b) => a < b ? a : b),
      'minHum': hums.reduce((a, b) => a < b ? a : b),
      'tempAlerts': tempAlerts,
      'humAlerts': humAlerts,
    };
  }

  static Map<String, int> _countAlertTypes(List<Map<String, dynamic>> alerts) {
    final Map<String, int> counts = {};

    for (final alert in alerts) {
      final type = alert['alarma'];
      counts[type] = (counts[type] ?? 0) + 1;
    }

    return counts;
  }

  static Map<String, dynamic> _calculateAdditionalStats(
    List<Map<String, dynamic>> data,
  ) {
    if (data.isEmpty) {
      return {
        'days': 0,
        'avgFrequency': 'N/A',
        'firstRecord': 'N/A',
        'lastRecord': 'N/A',
      };
    }

    try {
      final firstDate = _parseDateTime(data.first['fecha'], data.first['hora']);
      final lastDate = _parseDateTime(data.last['fecha'], data.last['hora']);
      final days = lastDate.difference(firstDate).inDays + 1;

      final avgFrequency = data.length > 1
          ? '${(data.length / days).toStringAsFixed(1)}/día'
          : 'Único registro';

      return {
        'days': days,
        'avgFrequency': avgFrequency,
        'firstRecord': '${data.first['fecha']} ${data.first['hora']}',
        'lastRecord': '${data.last['fecha']} ${data.last['hora']}',
      };
    } catch (e) {
      return {
        'days': 0,
        'avgFrequency': 'Error',
        'firstRecord': 'Error',
        'lastRecord': 'Error',
      };
    }
  }

  static DateTime _parseDateTime(String date, String time) {
    try {
      return DateFormat('yyyy-MM-dd HH:mm:ss').parse('$date $time');
    } catch (e) {
      return DateTime.now();
    }
  }

  static String _getAlertDescription(String alarma) {
    switch (alarma) {
      case 'ALTA_TEMP':
        return 'Temperatura por encima del límite máximo';
      case 'BAJA_TEMP':
        return 'Temperatura por debajo del límite mínimo';
      case 'ALTA_HUM':
        return 'Humedad por encima del límite máximo';
      case 'BAJA_HUM':
        return 'Humedad por debajo del límite mínimo';
      default:
        return 'Sin alerta';
    }
  }

  static PdfColor _getAlertColor(String alarma) {
    switch (alarma) {
      case 'ALTA_TEMP':
        return PdfColors.red;
      case 'BAJA_TEMP':
        return PdfColors.blue;
      case 'ALTA_HUM':
        return PdfColors.blue;
      case 'BAJA_HUM':
        return PdfColors.orange;
      default:
        return PdfColors.green;
    }
  }
}
