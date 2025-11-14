import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart';

import '../services/firebase_service.dart';

class MisDispositivosHomeScreen extends StatefulWidget {
  const MisDispositivosHomeScreen({super.key});

  @override
  _MisDispositivosHomeScreenState createState() =>
      _MisDispositivosHomeScreenState();
}

class _MisDispositivosHomeScreenState extends State<MisDispositivosHomeScreen> {
  List<Map<String, dynamic>> _devicesData = [];
  List<ShowingTooltipIndicators> _showingTooltipIndicators = [];
  bool _isLoading = true;
  DateTime _lastUpdate = DateTime.now();

  @override
  void initState() {
    super.initState();
    _loadDevicesData();
  }

  Future<void> _loadDevicesData() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final devicesSnapshot = await FirebaseFirestore.instance
          .collection('dispositivos')
          .where('activo', isEqualTo: true)
          .get();

      List<Map<String, dynamic>> devicesData = [];

      for (final deviceDoc in devicesSnapshot.docs) {
        final deviceData = deviceDoc.data();
        final deviceId =
            deviceData['deviceId'] ?? deviceData['deviceID'] ?? deviceDoc.id;

        // Obtener la última lectura del dispositivo
        final lastReading = await _getLastDeviceReading(deviceId.toString());
        // Obtener la última alerta
        final lastAlert = await _getLastAlert(deviceId.toString());

        devicesData.add({
          'id': deviceId.toString(),
          'alias':
              deviceData['alias'] ?? deviceData['deviceID'] ?? 'Sin nombre',
          'lastReading': lastReading,
          'lastAlert': lastAlert,
          'isOnline': _isDeviceOnline(lastReading),
        });
      }

      setState(() {
        _devicesData = devicesData;
        _isLoading = false;
        _lastUpdate = DateTime.now();
      });
    } catch (e) {
      print('Error loading devices data: $e');
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<Map<String, dynamic>?> _getLastDeviceReading(String deviceId) async {
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('lecturas')
          .where('deviceID', isEqualTo: deviceId)
          .orderBy('fechaHora', descending: true)
          .limit(1)
          .get();

      if (snapshot.docs.isNotEmpty) {
        final data = snapshot.docs.first.data();
        final dateTime = _parseDateTime(data['fecha'], data['hora']);
        return {
          'temperatura': data['temperatura']?.toDouble() ?? 0.0,
          'humedad': data['humedad']?.toDouble() ?? 0.0,
          'alarma': data['alarma'],
          'fecha': data['fecha'],
          'hora': data['hora'],
          'timestamp': dateTime,
        };
      }
    } catch (e) {
      print('Error getting last reading for device $deviceId: $e');
    }
    return null;
  }

  Future<Map<String, dynamic>?> _getLastAlert(String deviceId) async {
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('lecturas')
          .where('deviceID', isEqualTo: deviceId)
          .where('alarma', isNotEqualTo: 'NORMAL')
          .orderBy('fechaHora', descending: true)
          .limit(1)
          .get();

      if (snapshot.docs.isNotEmpty) {
        final data = snapshot.docs.first.data();
        final dateTime = _parseDateTime(data['fecha'], data['hora']);
        return {
          'temperatura': data['temperatura']?.toDouble() ?? 0.0,
          'humedad': data['humedad']?.toDouble() ?? 0.0,
          'alarma': data['alarma'],
          'fecha': data['fecha'],
          'hora': data['hora'],
          'timestamp': dateTime,
        };
      }
    } catch (e) {
      print('Error getting last alert for device $deviceId: $e');
    }
    return null;
  }

  bool _isDeviceOnline(Map<String, dynamic>? lastReading) {
    if (lastReading == null) return false;
    final lastUpdate = lastReading['timestamp'] as DateTime;
    return DateTime.now().difference(lastUpdate).inMinutes <
        10; // Considerar online si actualizó en últimos 10 min
  }

  DateTime _parseDateTime(String date, String time) {
    try {
      return DateFormat('yyyy-MM-dd HH:mm:ss').parse('$date $time');
    } catch (e) {
      return DateTime.now();
    }
  }

  String _getTimeAgo(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inMinutes < 1) return 'Ahora mismo';
    if (difference.inMinutes < 60) return 'Hace ${difference.inMinutes} min';
    if (difference.inHours < 24) return 'Hace ${difference.inHours} h';
    return 'Hace ${difference.inDays} días';
  }

  Color _getStatusColor(Map<String, dynamic>? lastReading) {
    if (lastReading == null) return Colors.grey;

    final alarma = lastReading['alarma'];
    if (alarma != 'NORMAL') {
      return _getAlarmColor(alarma);
    }

    return Colors.green;
  }

  Color _getAlarmColor(String alarma) {
    switch (alarma) {
      case 'ALTA_TEMP':
        return Colors.red;
      case 'BAJA_TEMP':
        return Colors.blue.shade900;
      case 'ALTA_HUM':
        return Colors.blue.shade900;
      case 'BAJA_HUM':
        return Colors.orange;
      default:
        return Colors.green;
    }
  }

  String _getAlarmText(String alarma) {
    switch (alarma) {
      case 'ALTA_TEMP':
        return 'Alta Temperatura';
      case 'BAJA_TEMP':
        return 'Baja Temperatura';
      case 'ALTA_HUM':
        return 'Alta Humedad';
      case 'BAJA_HUM':
        return 'Baja Humedad';
      default:
        return 'Normal';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // appBar: AppBar(
      //   title: Text('Dashboard de Dispositivos'),
      //   backgroundColor: Colors.blue[700],
      //   foregroundColor: Colors.white,
      //   actions: [
      //     IconButton(
      //       icon: Icon(Icons.refresh),
      //       onPressed: _loadDevicesData,
      //       tooltip: 'Actualizar datos',
      //     ),
      //   ],
      // ),
      body: _isLoading
          ? _buildLoading()
          : _devicesData.isEmpty
          ? _buildEmptyState()
          : _buildDashboard(),
      floatingActionButton: FloatingActionButton(
        backgroundColor: Colors.red,
        foregroundColor: Colors.white,
        onPressed: _loadDevicesData,
        child: Icon(Icons.refresh),
        tooltip: 'Actualizar',
      ),
    );
  }

  Widget _buildLoading() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(),
          SizedBox(height: 16),
          Text('Cargando dispositivos...'),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.devices_other, size: 80, color: Colors.grey[300]),
          SizedBox(height: 16),
          Text(
            'No hay dispositivos',
            style: TextStyle(fontSize: 18, color: Colors.grey),
          ),
          SizedBox(height: 8),
          Text(
            'No se encontraron dispositivos activos',
            style: TextStyle(color: Colors.grey),
          ),
          SizedBox(height: 20),
          ElevatedButton.icon(
            onPressed: _loadDevicesData,
            icon: Icon(Icons.refresh),
            label: Text('Reintentar'),
          ),
        ],
      ),
    );
  }

  Widget _buildDashboard() {
    return Column(
      children: [
        // Header con última actualización
        _buildLastUpdateHeader(),

        // Lista de dispositivos
        Expanded(
          child: ListView.builder(
            padding: EdgeInsets.all(16),
            itemCount: _devicesData.length,
            itemBuilder: (context, index) {
              final device = _devicesData[index];
              return _buildDeviceCard(device);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildLastUpdateHeader() {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.indigo,
        border: Border(bottom: BorderSide(color: Colors.blue[100]!)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            'Dispositivos Monitoreados: ${_devicesData.length}',
            style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
          ),
          Text(
            'Actualizado: ${DateFormat('HH:mm').format(_lastUpdate)}',
            style: TextStyle(fontSize: 12, color: Colors.white),
          ),
        ],
      ),
    );
  }

  Widget _buildDeviceCard(Map<String, dynamic> device) {
    final lastReading = device['lastReading'] as Map<String, dynamic>?;
    final lastAlert = device['lastAlert'] as Map<String, dynamic>?;
    final isOnline = device['isOnline'] as bool;

    return Card(
      // color: Colors.grey.shade200,
      elevation: 2,
      margin: EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: () => _showDeviceDetails(device),
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header con nombre y estado
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      device['alias'],
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  _buildStatusIndicator(isOnline, lastReading),
                ],
              ),
              SizedBox(height: 12),

              // Datos actuales
              if (lastReading != null) ...[
                _buildCurrentData(lastReading),
                SizedBox(height: 12),
              ],

              // Última alerta
              if (lastAlert != null) _buildLastAlertSection(lastAlert),

              // Sin datos
              if (lastReading == null) _buildNoDataSection(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatusIndicator(
    bool isOnline,
    Map<String, dynamic>? lastReading,
  ) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: isOnline ? Colors.green.shade600 : Colors.grey,
            shape: BoxShape.circle,
          ),
        ),
        SizedBox(width: 6),
        Text(
          isOnline ? 'Online' : 'Offline',
          style: TextStyle(
            fontSize: 13,
            color: isOnline ? Colors.green.shade600 : Colors.grey,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _buildCurrentData(Map<String, dynamic> lastReading) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Datos Actuales',
          style: TextStyle(
            fontWeight: FontWeight.w600,
            color: Colors.grey[700],
          ),
        ),
        SizedBox(height: 8),
        Row(
          children: [
            // Temperatura
            Expanded(
              child: _buildDataItem(
                '🌡️ Temperatura',
                '${lastReading['temperatura']?.toStringAsFixed(1)}°C',
                Colors.red.shade600,
              ),
            ),
            // Humedad
            Expanded(
              child: _buildDataItem(
                '💧 Humedad',
                '${lastReading['humedad']?.toStringAsFixed(1)}%',
                Colors.blue,
              ),
            ),
          ],
        ),
        SizedBox(height: 4),
        Text(
          'Actualizado: ${_getTimeAgo(lastReading['timestamp'])}',
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey,
            fontStyle: FontStyle.italic,
          ),
        ),
      ],
    );
  }

  Widget _buildDataItem(String label, String value, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(fontSize: 12, color: Colors.grey[600])),
        SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ],
    );
  }

  Widget _buildLastAlertSection(Map<String, dynamic> lastAlert) {
    return Container(
      padding: EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _getAlarmColor(lastAlert['alarma']).withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: _getAlarmColor(lastAlert['alarma']).withOpacity(0.3),
        ),
      ),
      child: Row(
        children: [
          Icon(
            Icons.warning,
            color: _getAlarmColor(lastAlert['alarma']),
            size: 20,
          ),
          SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Última Alerta: ${_getAlarmText(lastAlert['alarma'])}',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: _getAlarmColor(lastAlert['alarma']),
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  '${lastAlert['fecha']} ${lastAlert['hora']}',
                  style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNoDataSection() {
    return Container(
      padding: EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey[100],
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Icon(Icons.info_outline, color: Colors.grey, size: 20),
          SizedBox(width: 8),
          Text(
            'No hay datos disponibles',
            style: TextStyle(color: Colors.grey),
          ),
        ],
      ),
    );
  }

  // Future<void> _showDeviceDetails(Map<String, dynamic> device) async {
  //   // Cargar datos de las últimas 2 horas para el gráfico
  //   final twoHoursAgo = DateTime.now().subtract(Duration(hours: 2));
  //   final deviceData = await FirebaseService.getDeviceDataWithSampling(
  //     device['id'],
  //     twoHoursAgo,
  //     DateTime.now(),
  //     samplingInterval: 2, // Muestreo cada 2 minutos
  //   );

  //   showDialog(
  //     context: context,
  //     builder: (context) =>
  //         DeviceDetailsDialog(device: device, deviceData: deviceData),
  //   );
  // }
  Future<void> _showDeviceDetails(Map<String, dynamic> device) async {
    // Cargar datos de las últimas 2 horas para el gráfico
    final twoHoursAgo = DateTime.now().subtract(Duration(hours: 2));

    setState(() {
      _isLoading = true;
    });

    try {
      final deviceData = await FirebaseService.getDeviceDataWithSampling(
        device['id'],
        twoHoursAgo,
        DateTime.now(),
        samplingInterval: 2, // Muestreo cada 2 minutos
        returnAvailableData: true, // Aceptar datos disponibles
      );

      // Mostrar el dialog incluso si hay pocos datos
      showDialog(
        context: context,
        builder: (context) =>
            DeviceDetailsDialog(device: device, deviceData: deviceData),
      );
    } catch (e) {
      print('Error loading device details: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error al cargar detalles del dispositivo'),
          duration: Duration(seconds: 2),
        ),
      );
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }
}

// Dialog para mostrar detalles del dispositivo
class DeviceDetailsDialog extends StatefulWidget {
  final Map<String, dynamic> device;
  final List<Map<String, dynamic>> deviceData;

  const DeviceDetailsDialog({
    Key? key,
    required this.device,
    required this.deviceData,
  }) : super(key: key);

  @override
  _DeviceDetailsDialogState createState() => _DeviceDetailsDialogState();
}

class _DeviceDetailsDialogState extends State<DeviceDetailsDialog> {
  bool _showTemperature = true;
  bool _showHumidity = true;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: EdgeInsets.all(20),
      child: Container(
        width: double.infinity,
        constraints: BoxConstraints(maxWidth: 600),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header
            Container(
              padding: EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.blue[700],
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(12),
                  topRight: Radius.circular(12),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      widget.device['alias'],
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: Icon(Icons.close, color: Colors.white),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),

            // Contenido
            Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // // Selector de series
                  // _buildSeriesSelector(),
                  // SizedBox(height: 16),

                  // Gráfico
                  if (widget.deviceData.isNotEmpty) ...[
                    Container(height: 250, child: _buildChart()),
                    SizedBox(height: 16),
                    _buildChartLegend(),
                  ] else
                    _buildNoDataChart(),

                  // Resumen
                  SizedBox(height: 16),
                  _buildSummary(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSeriesSelector() {
    return Card(
      child: Padding(
        padding: EdgeInsets.all(12),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            FilterChip(
              label: Text('Temperatura'),
              selected: _showTemperature,
              onSelected: (value) {
                setState(() {
                  _showTemperature = value;
                  if (!_showTemperature && !_showHumidity) {
                    _showHumidity = true;
                  }
                });
              },
              selectedColor: Colors.red.withOpacity(0.3),
              checkmarkColor: Colors.red,
            ),
            SizedBox(width: 12),
            FilterChip(
              label: Text('Humedad'),
              selected: _showHumidity,
              onSelected: (value) {
                setState(() {
                  _showHumidity = value;
                  if (!_showTemperature && !_showHumidity) {
                    _showTemperature = true;
                  }
                });
              },
              selectedColor: Colors.blue.withOpacity(0.3),
              checkmarkColor: Colors.blue,
            ),
          ],
        ),
      ),
    );
  }

  // En el método build del DeviceDetailsDialog, modifica la parte del gráfico:
  Widget _buildChart() {
    if (widget.deviceData.isEmpty) {
      return _buildNoDataChart();
    }

    // Si hay pocos datos, ajustar el gráfico
    final bool hasEnoughData = widget.deviceData.length > 1;

    return LineChart(
      LineChartData(
        gridData: FlGridData(
          show: true,
          drawVerticalLine: true,
          drawHorizontalLine: true,
          getDrawingHorizontalLine: (value) {
            return FlLine(color: Colors.grey[500], strokeWidth: 0.5);
          },
          getDrawingVerticalLine: (value) {
            return FlLine(color: Colors.grey[300], strokeWidth: 0.5);
          },
        ),
        titlesData: FlTitlesData(
          show: true,
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 30,
              interval: _getTimeInterval(),
              getTitlesWidget: (value, meta) {
                final date = DateTime.fromMillisecondsSinceEpoch(value.toInt());
                return Padding(
                  padding: const EdgeInsets.only(top: 8.0),
                  child: Text(
                    DateFormat('HH:mm').format(date),
                    style: TextStyle(fontSize: 10, color: Colors.grey[700]),
                  ),
                );
              },
            ),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 40,
              interval: _getYAxisInterval(),
              getTitlesWidget: (value, meta) {
                return Text(
                  '${value.toInt()}',
                  style: TextStyle(fontSize: 10, color: Colors.grey[700]),
                );
              },
            ),
          ),
          rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
        ),
        borderData: FlBorderData(
          show: true,
          border: Border.all(color: Colors.grey[400]!, width: 1),
        ),
        minX: widget.deviceData.isNotEmpty
            ? _parseDateTime(
                widget.deviceData.first['fecha'],
                widget.deviceData.first['hora'],
              ).millisecondsSinceEpoch.toDouble()
            : 0,
        maxX: widget.deviceData.isNotEmpty
            ? _parseDateTime(
                widget.deviceData.last['fecha'],
                widget.deviceData.last['hora'],
              ).millisecondsSinceEpoch.toDouble()
            : 1,
        minY: _getMinYValue(),
        maxY: _getMaxYValue(),
        lineBarsData: _buildLineBarsData(),
        lineTouchData: LineTouchData(
          enabled: true,
          touchTooltipData: LineTouchTooltipData(
            getTooltipItems: (List<LineBarSpot> touchedSpots) {
              return touchedSpots.map((spot) {
                final data = widget.deviceData[spot.spotIndex];
                final alarma = data['alarma'];
                final isAlert = alarma != 'NORMAL';

                Color color = spot.barIndex == 0 ? Colors.red : Colors.blue;

                return LineTooltipItem(
                  '${spot.barIndex == 0 ? '🌡️ Temperatura' : '💧 Humedad'}\n'
                  '${spot.y.toStringAsFixed(1)}${spot.barIndex == 0 ? '°C' : '%'}\n'
                  '${data['fecha']} ${data['hora']}\n'
                  '${_getAlarmText(alarma)}',
                  TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                  textAlign: TextAlign.center,
                  children: isAlert
                      ? [
                          TextSpan(
                            text: '\n⚠️ ALERTA ACTIVA',
                            style: TextStyle(
                              color: Colors.yellow,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ]
                      : [],
                );
              }).toList();
            },
          ),
          touchCallback:
              (FlTouchEvent event, LineTouchResponse? touchResponse) {
                if (event is FlTapUpEvent && touchResponse != null) {
                  final spots = touchResponse.lineBarSpots;
                  if (spots != null && spots.isNotEmpty) {
                    final spot = spots.first;
                    final data = widget.deviceData[spot.spotIndex];
                    if (data['alarma'] != 'NORMAL') {
                      setState(() {
                        _showingTooltipIndicators = [
                          ShowingTooltipIndicators(spots),
                        ];
                      });
                    } else {
                      setState(() {
                        _showingTooltipIndicators = [];
                      });
                    }
                  }
                }
              },
        ),
        showingTooltipIndicators: _showingTooltipIndicators,
      ),
    );
  }

  double _getYAxisInterval() {
    double range = _getMaxYValue() - _getMinYValue();
    if (range <= 10) return 2;
    if (range <= 20) return 5;
    if (range <= 50) return 10;
    return 20;
  }

  double _getTimeInterval() {
    if (widget.deviceData.length < 2) return 3600000; // 1 hora por defecto

    final first = _parseDateTime(
      widget.deviceData.first['fecha'],
      widget.deviceData.first['hora'],
    );
    final last = _parseDateTime(
      widget.deviceData.last['fecha'],
      widget.deviceData.last['hora'],
    );

    final diff = last.difference(first).inMilliseconds.toDouble();

    if (diff <= 3600000) return 600000; // 10 minutos para 1 hora
    if (diff <= 10800000) return 1800000; // 30 minutos para 3 horas
    return 3600000; // 1 hora por defecto
  }

  // Método para obtener el valor mínimo del eje Y
  double _getMinYValue() {
    if (widget.deviceData.isEmpty) return 0;

    double minTemp = widget.deviceData
        .map((d) => d['temperatura']?.toDouble() ?? 0.0)
        .reduce((a, b) => a < b ? a : b);

    double minHum = widget.deviceData
        .map((d) => d['humedad']?.toDouble() ?? 0.0)
        .reduce((a, b) => a < b ? a : b);

    // Dejar un margen del 10% por debajo del valor mínimo
    double minValue = (minTemp < minHum ? minTemp : minHum) - 5;
    return minValue > 0 ? minValue : 0;
  }

  // Método para obtener el valor máximo del eje Y
  double _getMaxYValue() {
    if (widget.deviceData.isEmpty) return 100;

    double maxTemp = widget.deviceData
        .map((d) => d['temperatura']?.toDouble() ?? 0.0)
        .reduce((a, b) => a > b ? a : b);

    double maxHum = widget.deviceData
        .map((d) => d['humedad']?.toDouble() ?? 0.0)
        .reduce((a, b) => a > b ? a : b);

    // Dejar un margen del 10% por encima del valor máximo
    double maxValue = (maxTemp > maxHum ? maxTemp : maxHum) + 5;
    return maxValue < 100 ? maxValue : 100;
  }

  // Métodos auxiliares para calcular rangos Y

  // Mejorar el mensaje cuando no hay datos
  Widget _buildNoDataChart() {
    return Container(
      height: 200,
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey[300]!),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.show_chart, size: 40, color: Colors.grey[300]),
            SizedBox(height: 8),
            Text(
              'No hay datos históricos',
              style: TextStyle(color: Colors.grey),
            ),
            Text(
              'Últimas 2 horas',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
            SizedBox(height: 8),
            Text(
              'El dispositivo puede ser nuevo o no tener\nregistros recientes',
              style: TextStyle(fontSize: 11, color: Colors.grey),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
  // Widget _buildChart() {
  //   return LineChart(
  //     LineChartData(
  //       gridData: FlGridData(show: true),
  //       titlesData: FlTitlesData(
  //         show: true,
  //         bottomTitles: AxisTitles(
  //           sideTitles: SideTitles(
  //             showTitles: true,
  //             reservedSize: 30,
  //             getTitlesWidget: (value, meta) {
  //               final date = DateTime.fromMillisecondsSinceEpoch(value.toInt());
  //               return Padding(
  //                 padding: const EdgeInsets.only(top: 8.0),
  //                 child: Text(
  //                   DateFormat('HH:mm').format(date),
  //                   style: TextStyle(fontSize: 10),
  //                 ),
  //               );
  //             },
  //           ),
  //         ),
  //         leftTitles: AxisTitles(
  //           sideTitles: SideTitles(
  //             showTitles: true,
  //             reservedSize: 40,
  //             getTitlesWidget: (value, meta) {
  //               return Text('${value.toInt()}', style: TextStyle(fontSize: 10));
  //             },
  //           ),
  //         ),
  //       ),
  //       borderData: FlBorderData(show: true),
  //       minX: widget.deviceData.isNotEmpty
  //           ? _parseDateTime(
  //               widget.deviceData.first['fecha'],
  //               widget.deviceData.first['hora'],
  //             ).millisecondsSinceEpoch.toDouble()
  //           : 0,
  //       maxX: widget.deviceData.isNotEmpty
  //           ? _parseDateTime(
  //               widget.deviceData.last['fecha'],
  //               widget.deviceData.last['hora'],
  //             ).millisecondsSinceEpoch.toDouble()
  //           : 1,
  //       lineBarsData: _buildLineBarsData(),
  //     ),
  //   );
  // }

  // Variable para controlar los tooltips de alertas
  List<ShowingTooltipIndicators> _showingTooltipIndicators = [];

  // Método para construir las líneas del gráfico (actualizado)
  List<LineChartBarData> _buildLineBarsData() {
    if (widget.deviceData.isEmpty) return [];

    final tempSpots = widget.deviceData.asMap().entries.map((entry) {
      final index = entry.key;
      final data = entry.value;
      final dateTime = _parseDateTime(data['fecha'], data['hora']);

      return FlSpot(
        dateTime.millisecondsSinceEpoch.toDouble(),
        (data['temperatura']?.toDouble() ?? 0.0),
      );
    }).toList();

    final humSpots = widget.deviceData.asMap().entries.map((entry) {
      final index = entry.key;
      final data = entry.value;
      final dateTime = _parseDateTime(data['fecha'], data['hora']);

      return FlSpot(
        dateTime.millisecondsSinceEpoch.toDouble(),
        (data['humedad']?.toDouble() ?? 0.0),
      );
    }).toList();

    return [
      LineChartBarData(
        spots: tempSpots,
        isCurved: true,
        color: Colors.red,
        barWidth: 3,
        isStrokeCapRound: true,
        dotData: FlDotData(show: false),
        belowBarData: BarAreaData(show: false),
        gradient: LinearGradient(
          colors: [Colors.red.shade300, Colors.red.shade600],
        ),
      ),
      LineChartBarData(
        spots: humSpots,
        isCurved: true,
        color: Colors.blue,
        barWidth: 3,
        isStrokeCapRound: true,
        dotData: FlDotData(show: false),
        belowBarData: BarAreaData(show: false),
        gradient: LinearGradient(
          colors: [Colors.blue.shade300, Colors.blue.shade600],
        ),
      ),
    ];
  }

  Widget _buildChartLegend() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (_showTemperature) ...[
          Row(
            children: [
              Container(width: 12, height: 2, color: Colors.red),
              SizedBox(width: 4),
              Text('Temperatura (°C)', style: TextStyle(fontSize: 12)),
            ],
          ),
        ],
        if (_showTemperature && _showHumidity) SizedBox(width: 16),
        if (_showHumidity) ...[
          Row(
            children: [
              Container(width: 12, height: 2, color: Colors.blue),
              SizedBox(width: 4),
              Text('Humedad (%)', style: TextStyle(fontSize: 12)),
            ],
          ),
        ],
      ],
    );
  }

  // Widget _buildNoDataChart() {
  //   return Container(
  //     height: 200,
  //     decoration: BoxDecoration(
  //       border: Border.all(color: Colors.grey[300]!),
  //       borderRadius: BorderRadius.circular(8),
  //     ),
  //     child: Center(
  //       child: Column(
  //         mainAxisAlignment: MainAxisAlignment.center,
  //         children: [
  //           Icon(Icons.show_chart, size: 40, color: Colors.grey[300]),
  //           SizedBox(height: 8),
  //           Text(
  //             'No hay datos para mostrar',
  //             style: TextStyle(color: Colors.grey),
  //           ),
  //           Text(
  //             'Últimas 2 horas',
  //             style: TextStyle(fontSize: 12, color: Colors.grey),
  //           ),
  //         ],
  //       ),
  //     ),
  //   );
  // }

  Widget _buildSummary() {
    final lastReading = widget.device['lastReading'] as Map<String, dynamic>?;

    if (lastReading == null) {
      return Text('No hay datos disponibles');
    }

    return Card(
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Resumen Actual',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 12),
            Row(
              children: [
                _buildSummaryItem(
                  '🌡️ Temperatura',
                  '${lastReading['temperatura']?.toStringAsFixed(1)}°C',
                ),
                SizedBox(width: 20),
                _buildSummaryItem(
                  '💧 Humedad',
                  '${lastReading['humedad']?.toStringAsFixed(1)}%',
                ),
              ],
            ),
            SizedBox(height: 8),
            Text(
              'Estado: ${_getAlarmText(lastReading['alarma'])}',
              style: TextStyle(
                color: _getAlarmColor(lastReading['alarma']),
                fontWeight: FontWeight.w500,
              ),
            ),
            SizedBox(height: 4),
            Text(
              'Última actualización: ${_getTimeAgo(lastReading['timestamp'])}',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryItem(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(fontSize: 12, color: Colors.grey)),
        SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
      ],
    );
  }

  DateTime _parseDateTime(String date, String time) {
    try {
      return DateFormat('yyyy-MM-dd HH:mm:ss').parse('$date $time');
    } catch (e) {
      return DateTime.now();
    }
  }

  String _getTimeAgo(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inMinutes < 1) return 'Ahora mismo';
    if (difference.inMinutes < 60) return 'Hace ${difference.inMinutes} min';
    if (difference.inHours < 24) return 'Hace ${difference.inHours} h';
    return 'Hace ${difference.inDays} días';
  }

  Color _getAlarmColor(String alarma) {
    switch (alarma) {
      case 'ALTA_TEMP':
        return Colors.red;
      case 'BAJA_TEMP':
        return Colors.blue;
      case 'ALTA_HUM':
        return Colors.blue;
      case 'BAJA_HUM':
        return Colors.orange;
      default:
        return Colors.green;
    }
  }

  // Método para obtener el texto de la alarma
  String _getAlarmText(String alarma) {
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
}
