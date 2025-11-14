import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:open_file/open_file.dart';
import 'dart:io';
import 'package:path_provider/path_provider.dart';

import '../services/firebase_service.dart';
import '../services/pdf_report_service.dart';

class ReportesScreen extends StatefulWidget {
  const ReportesScreen({super.key});

  @override
  _ReportesScreenState createState() => _ReportesScreenState();
}

class _ReportesScreenState extends State<ReportesScreen> {
  String? _selectedDevice;
  DateTime? _startDate;
  DateTime? _endDate;
  TimeOfDay? _startTime;
  TimeOfDay? _endTime;
  List<Map<String, dynamic>> _filteredData = [];
  bool _isLoading = false;
  bool _showTemperature = true;
  bool _showHumidity = true;
  bool _showDataList = false; // Control para mostrar/ocultar lista
  List<ShowingTooltipIndicators> _showingTooltipIndicators = [];

  // Filtros predefinidos
  String _selectedPredefinedFilter = 'none';
  final Map<String, String> _predefinedFilters = {
    'none': 'Personalizado',
    '1h': 'Última hora',
    '2h': 'Últimas 2 horas',
    '3h': 'Últimas 3 horas',
    '6h': 'Últimas 6 horas',
    '12h': 'Últimas 12 horas',
    '24h': 'Últimas 24 horas',
  };

  @override
  void initState() {
    super.initState();
    _startDate = DateTime.now();
    _endDate = DateTime.now();
    _startTime = TimeOfDay(hour: 0, minute: 0);
    _endTime = TimeOfDay.now();
  }

  @override
  Widget build(BuildContext context) {
    final _width = MediaQuery.of(context).size.width;
    final _height = MediaQuery.of(context).size.height;
    return SingleChildScrollView(
      child: Container(
        width: _width,
        height: _showDataList ? _height * 1.6 : _height * .9,
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Column(
            children: [
              // Filtros
              _buildFilters(),
              SizedBox(height: 20),

              // Indicador de carga
              if (_isLoading) _buildLoadingIndicator(),

              // Datos filtrados
              Expanded(
                child: _selectedDevice == null
                    ? _buildNoDeviceSelected()
                    : _buildDataDisplay(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLoadingIndicator() {
    return Card(
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(),
            SizedBox(width: 16),
            Text('Cargando datos...'),
          ],
        ),
      ),
    );
  }

  Widget _buildFilters() {
    return Card(
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          children: [
            // Selector de dispositivo
            StreamBuilder<QuerySnapshot>(
              stream: FirebaseService.getDevices(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return DropdownButtonFormField<String>(
                    items: [],
                    onChanged: null,
                    decoration: InputDecoration(
                      labelText: 'Cargando dispositivos...',
                      border: OutlineInputBorder(),
                    ),
                  );
                }

                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return DropdownButtonFormField<String>(
                    items: [],
                    onChanged: null,
                    decoration: InputDecoration(
                      labelText: 'No hay dispositivos',
                      border: OutlineInputBorder(),
                    ),
                  );
                }

                final devices = snapshot.data!.docs;
                final deviceItems = devices.map((doc) {
                  final data = doc.data() as Map<String, dynamic>;
                  final deviceId =
                      data['deviceId'] ?? data['deviceID'] ?? 'Sin ID';
                  final alias = data['deviceID'] ?? 'Sin nombre';

                  return DropdownMenuItem<String>(
                    value: deviceId.toString(),
                    child: Text(alias.toString()),
                  );
                }).toList();

                return DropdownButtonFormField<String>(
                  value: _selectedDevice,
                  items: deviceItems,
                  onChanged: (value) {
                    setState(() {
                      _selectedDevice = value;
                    });
                  },
                  decoration: InputDecoration(
                    labelText: 'Dispositivo',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.devices),
                  ),
                );
              },
            ),
            SizedBox(height: 16),

            // Filtros predefinidos
            DropdownButtonFormField<String>(
              value: _selectedPredefinedFilter,
              items: _predefinedFilters.entries.map((entry) {
                return DropdownMenuItem<String>(
                  value: entry.key,
                  child: Text(entry.value),
                );
              }).toList(),
              onChanged: (value) {
                setState(() {
                  _selectedPredefinedFilter = value!;
                  _applyPredefinedFilter(value);
                });
              },
              decoration: InputDecoration(
                labelText: 'Filtro Rápido',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.access_time),
              ),
            ),
            SizedBox(height: 16),

            // Selectores de fecha y hora (solo para filtro personalizado)
            if (_selectedPredefinedFilter == 'none') ...[
              Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: () => _selectStartDate(context),
                      child: InputDecorator(
                        decoration: InputDecoration(
                          labelText: 'Fecha Inicio',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.calendar_today),
                        ),
                        child: Text(
                          _startDate != null
                              ? DateFormat('dd/MM/yyyy').format(_startDate!)
                              : 'Seleccionar',
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: InkWell(
                      onTap: () => _selectStartTime(context),
                      child: InputDecorator(
                        decoration: InputDecoration(
                          labelText: 'Hora Inicio',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.access_time),
                        ),
                        child: Text(
                          _startTime != null
                              ? _startTime!.format(context)
                              : 'Seleccionar',
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: () => _selectEndDate(context),
                      child: InputDecorator(
                        decoration: InputDecoration(
                          labelText: 'Fecha Fin',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.calendar_today),
                        ),
                        child: Text(
                          _endDate != null
                              ? DateFormat('dd/MM/yyyy').format(_endDate!)
                              : 'Seleccionar',
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: InkWell(
                      onTap: () => _selectEndTime(context),
                      child: InputDecorator(
                        decoration: InputDecoration(
                          labelText: 'Hora Fin',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.access_time),
                        ),
                        child: Text(
                          _endTime != null
                              ? _endTime!.format(context)
                              : 'Seleccionar',
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 16),
            ],

            // Botones de acción
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _applyFilters,
                    icon: Icon(Icons.filter_alt),
                    label: Text('Aplicar Filtros'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.indigo.shade800,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ),
                SizedBox(width: 8),
                IconButton(
                  onPressed: () {
                    setState(() {
                      _showDataList = !_showDataList;
                    });
                  },
                  icon: Icon(_showDataList ? Icons.list_alt : Icons.list),
                  tooltip: _showDataList ? 'Ocultar lista' : 'Mostrar lista',
                ),
                SizedBox(width: 8),
                PopupMenuButton<String>(
                  icon: Icon(Icons.file_download_rounded),
                  onSelected: (value) {
                    if (value == 'pdf') {
                      _generateReport();
                    } else if (value == 'csv') {
                      _exportToCSV();
                    }
                  },
                  itemBuilder: (context) => [
                    PopupMenuItem(
                      value: 'pdf',
                      child: Row(
                        children: [
                          Icon(Icons.picture_as_pdf, color: Colors.red),
                          SizedBox(width: 8),
                          Text('Exportar PDF'),
                        ],
                      ),
                    ),
                    PopupMenuItem(
                      value: 'csv',
                      child: Row(
                        children: [
                          Icon(Icons.table_chart, color: Colors.green),
                          SizedBox(width: 8),
                          Text('Exportar CSV'),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNoDeviceSelected() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.devices_other, size: 80, color: Colors.grey),
          SizedBox(height: 20),
          Text(
            'Selecciona un dispositivo',
            style: TextStyle(fontSize: 18, color: Colors.grey),
          ),
        ],
      ),
    );
  }

  Widget _buildDataDisplay() {
    if (_filteredData.isEmpty && !_isLoading) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.show_chart, size: 60, color: Colors.grey),
            SizedBox(height: 16),
            Text(
              'No hay datos para mostrar',
              style: TextStyle(fontSize: 16, color: Colors.grey),
            ),
            SizedBox(height: 8),
            Text(
              'Intenta con un rango de tiempo diferente\no verifica la conexión del dispositivo',
              style: TextStyle(color: Colors.grey),
            ),
          ],
        ),
      );
    }

    return Column(
      children: [
        // Información del filtro aplicado
        // _buildFilterInfo(),
        // SizedBox(height: 10),

        // Selector de series
        // _buildSeriesSelector(),
        // SizedBox(height: 10),

        // Gráficos
        Expanded(flex: 3, child: _buildCharts()),
        SizedBox(height: 16),

        // Lista de datos (colapsable)
        if (_showDataList) ...[
          _buildDataListHeader(),
          Expanded(flex: 4, child: _buildDataList()),
        ],
      ],
    );
  }

  Widget _buildFilterInfo() {
    return Card(
      child: Padding(
        padding: EdgeInsets.all(12),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Mostrando ${_filteredData.length} registros',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            if (_selectedPredefinedFilter != 'none')
              Chip(
                label: Text(_predefinedFilters[_selectedPredefinedFilter]!),
                backgroundColor: Colors.blue.withOpacity(0.1),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildDataListHeader() {
    return Card(
      child: Padding(
        padding: EdgeInsets.all(12),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Datos Detallados',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            IconButton(
              icon: Icon(Icons.close),
              onPressed: () {
                setState(() {
                  _showDataList = false;
                });
              },
            ),
          ],
        ),
      ),
    );
  }

  // ... (los métodos _buildSeriesSelector, _buildCharts, _buildDataList
  // se mantienen similares pero adaptados para usar _filteredData)

  Widget _buildSeriesSelector() {
    return Card(
      child: Padding(
        padding: EdgeInsets.all(12),
        child: Column(
          children: [
            Text(
              'Series a Mostrar',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.grey[700],
              ),
            ),
            SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Chip para Temperatura
                Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: _showTemperature ? Colors.red : Colors.grey[300]!,
                      width: 2,
                    ),
                  ),
                  child: FilterChip(
                    label: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.thermostat, size: 16, color: Colors.red),
                        SizedBox(width: 4),
                        Text('Temperatura'),
                      ],
                    ),
                    selected: _showTemperature,
                    onSelected: (bool value) {
                      setState(() {
                        _showTemperature = value;
                        // Si ambas están desactivadas, activar automáticamente una
                        if (!_showTemperature && !_showHumidity) {
                          _showHumidity = true;
                        }
                      });
                    },
                    selectedColor: Colors.red.withOpacity(0.2),
                    checkmarkColor: Colors.red,
                    backgroundColor: Colors.grey[100],
                    showCheckmark: true,
                  ),
                ),
                SizedBox(width: 16),
                // Chip para Humedad
                Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: _showHumidity ? Colors.blue : Colors.grey[300]!,
                      width: 2,
                    ),
                  ),
                  child: FilterChip(
                    label: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.water_drop, size: 16, color: Colors.blue),
                        SizedBox(width: 4),
                        Text('Humedad'),
                      ],
                    ),
                    selected: _showHumidity,
                    onSelected: (bool value) {
                      setState(() {
                        _showHumidity = value;
                        // Si ambas están desactivadas, activar automáticamente una
                        if (!_showTemperature && !_showHumidity) {
                          _showTemperature = true;
                        }
                      });
                    },
                    selectedColor: Colors.blue.withOpacity(0.2),
                    checkmarkColor: Colors.blue,
                    backgroundColor: Colors.grey[100],
                    showCheckmark: true,
                  ),
                ),
              ],
            ),
            SizedBox(height: 4),
            Text(
              '${_filteredData.length} puntos mostrados',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }

  DateTime _parseDateTime(String date, String time) {
    try {
      return DateFormat('yyyy-MM-dd HH:mm:ss').parse('$date $time');
    } catch (e) {
      return DateTime.now();
    }
  }

  Widget _buildCharts() {
    if (_filteredData.isEmpty) {
      return Card(
        child: Container(
          height: 300,
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.show_chart, size: 50, color: Colors.grey[300]),
                SizedBox(height: 16),
                Text(
                  'No hay datos para graficar',
                  style: TextStyle(fontSize: 16, color: Colors.grey),
                ),
                SizedBox(height: 8),
                Text(
                  'Aplica un filtro para ver el gráfico',
                  style: TextStyle(color: Colors.grey),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Card(
      elevation: 4,
      child: Padding(
        padding: EdgeInsets.all(10),
        child: Column(
          children: [
            // Header del gráfico
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Monitoreo en Tiempo Real',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.blue[50],
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '${_filteredData.length} puntos',
                    style: TextStyle(fontSize: 12, color: Colors.blue[700]),
                  ),
                ),
              ],
            ),
            SizedBox(height: 15),

            // Gráfico
            Expanded(
              child: LineChart(
                LineChartData(
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: true,
                    drawHorizontalLine: true,
                    getDrawingHorizontalLine: (value) {
                      return FlLine(color: Colors.grey[300], strokeWidth: 0.5);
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
                          final date = DateTime.fromMillisecondsSinceEpoch(
                            value.toInt(),
                          );
                          return Padding(
                            padding: const EdgeInsets.only(top: 8.0),
                            child: Text(
                              DateFormat('HH:mm').format(date),
                              style: TextStyle(
                                fontSize: 10,
                                color: Colors.grey[700],
                              ),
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
                            style: TextStyle(
                              fontSize: 10,
                              color: Colors.grey[700],
                            ),
                          );
                        },
                      ),
                    ),
                    rightTitles: AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    topTitles: AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                  ),
                  borderData: FlBorderData(
                    show: true,
                    border: Border.all(color: Colors.grey[400]!, width: 1),
                  ),
                  minX: _filteredData.isNotEmpty
                      ? _parseDateTime(
                          _filteredData.first['fecha'],
                          _filteredData.first['hora'],
                        ).millisecondsSinceEpoch.toDouble()
                      : 0,
                  maxX: _filteredData.isNotEmpty
                      ? _parseDateTime(
                          _filteredData.last['fecha'],
                          _filteredData.last['hora'],
                        ).millisecondsSinceEpoch.toDouble()
                      : 1,
                  minY: _getMinYValue(),
                  maxY: _getMaxYValue(),
                  lineBarsData: _buildLineBarsData(),
                  lineTouchData: LineTouchData(
                    enabled: true,
                    touchTooltipData: LineTouchTooltipData(
                      // tooltipBgColor: Colors.blueGrey.withOpacity(0.9),
                      getTooltipItems: (List<LineBarSpot> touchedSpots) {
                        return touchedSpots.map((spot) {
                          final data = _filteredData[spot.spotIndex];
                          final alarma = data['alarma'];
                          final isAlert = alarma != 'NORMAL';

                          Color color = spot.barIndex == 0
                              ? Colors.red
                              : Colors.blue;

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
                              final data = _filteredData[spot.spotIndex];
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
              ),
            ),
            SizedBox(height: 10),
            _buildLegend(),
          ],
        ),
      ),
    );
  }

  Widget _buildLegend() {
    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: Container(
        padding: EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Colors.grey[50],
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          children: [
            // Leyenda de series
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (_showTemperature) ...[
                  _buildLegendItem(Colors.red, 'Temperatura (°C)'),
                ],
                if (_showTemperature && _showHumidity) SizedBox(width: 20),
                if (_showHumidity) ...[
                  _buildLegendItem(Colors.blue, 'Humedad (%)'),
                ],
              ],
            ),
            SizedBox(height: 8),

            // Leyenda de alertas
            Wrap(
              spacing: 8,
              runSpacing: 4,
              alignment: WrapAlignment.center,
              children: [
                _buildAlertLegendItem('ALTA_TEMP', '🔥 Alta Temp', Colors.red),
                _buildAlertLegendItem('BAJA_TEMP', '❄️ Baja Temp', Colors.blue),
                _buildAlertLegendItem('ALTA_HUM', '💧 Alta Hum', Colors.blue),
                _buildAlertLegendItem(
                  'BAJA_HUM',
                  '🏜️ Baja Hum',
                  Colors.orange,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLegendItem(Color color, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 16, height: 3, color: color),
        SizedBox(width: 6),
        Text(text, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500)),
      ],
    );
  }

  Widget _buildAlertLegendItem(String alarma, String texto, Color color) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          SizedBox(width: 5),
          Text(
            texto,
            style: TextStyle(fontSize: 10, fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }

  // Métodos auxiliares para el gráfico
  double _getTimeInterval() {
    final dataLength = _filteredData.length;
    if (dataLength < 10) return 3600000; // 1 hora
    if (dataLength < 30) return 7200000; // 2 horas
    if (dataLength < 60) return 10800000; // 3 horas
    return 21600000; // 6 horas
  }

  double _getYAxisInterval() {
    final maxY = _getMaxYValue();
    final minY = _getMinYValue();
    final range = maxY - minY;

    if (range <= 10) return 2;
    if (range <= 20) return 5;
    return 10;
  }

  double _getMinYValue() {
    double min = double.infinity;

    if (_showTemperature) {
      final tempMin = _filteredData
          .map((d) => d['temperatura']?.toDouble() ?? 0.0)
          .reduce((a, b) => a < b ? a : b);
      min = tempMin < min ? tempMin : min;
    }

    if (_showHumidity) {
      final humMin = _filteredData
          .map((d) => d['humedad']?.toDouble() ?? 0.0)
          .reduce((a, b) => a < b ? a : b);
      min = humMin < min ? humMin : min;
    }

    // Añadir margen
    return min - 5;
  }

  double _getMaxYValue() {
    double max = double.negativeInfinity;

    if (_showTemperature) {
      final tempMax = _filteredData
          .map((d) => d['temperatura']?.toDouble() ?? 0.0)
          .reduce((a, b) => a > b ? a : b);
      max = tempMax > max ? tempMax : max;
    }

    if (_showHumidity) {
      final humMax = _filteredData
          .map((d) => d['humedad']?.toDouble() ?? 0.0)
          .reduce((a, b) => a > b ? a : b);
      max = humMax > max ? humMax : max;
    }

    // Añadir margen
    return max + 5;
  }

  List<LineChartBarData> _buildLineBarsData() {
    List<LineChartBarData> lineBars = [];

    if (_showTemperature) {
      lineBars.add(
        LineChartBarData(
          spots: _filteredData.asMap().entries.map((entry) {
            final index = entry.key;
            final data = entry.value;
            final dateTime = _parseDateTime(data['fecha'], data['hora']);
            return FlSpot(
              dateTime.millisecondsSinceEpoch.toDouble(),
              data['temperatura']?.toDouble() ?? 0.0,
            );
          }).toList(),
          isCurved: true,
          color: Colors.red,
          barWidth: 3,
          isStrokeCapRound: true,
          dotData: FlDotData(
            show: false, // Desactivamos puntos para mejor rendimiento
          ),
          belowBarData: BarAreaData(
            show: true,
            gradient: LinearGradient(
              colors: [
                Colors.red.withOpacity(0.3),
                Colors.red.withOpacity(0.1),
              ],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
          ),
          shadow: Shadow(blurRadius: 8, color: Colors.red.withOpacity(0.3)),
        ),
      );
    }

    if (_showHumidity) {
      lineBars.add(
        LineChartBarData(
          spots: _filteredData.asMap().entries.map((entry) {
            final data = entry.value;
            final dateTime = _parseDateTime(data['fecha'], data['hora']);
            return FlSpot(
              dateTime.millisecondsSinceEpoch.toDouble(),
              data['humedad']?.toDouble() ?? 0.0,
            );
          }).toList(),
          isCurved: true,
          color: Colors.blue,
          barWidth: 3,
          isStrokeCapRound: true,
          dotData: FlDotData(
            show: false, // Desactivamos puntos para mejor rendimiento
          ),
          belowBarData: BarAreaData(
            show: true,
            gradient: LinearGradient(
              colors: [
                Colors.blue.withOpacity(0.3),
                Colors.blue.withOpacity(0.1),
              ],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
          ),
          shadow: Shadow(blurRadius: 8, color: Colors.blue.withOpacity(0.3)),
        ),
      );
    }

    return lineBars;
  }

  Widget _buildDataList() {
    return Card(
      elevation: 2,
      child: Column(
        children: [
          // Header de la lista
          Container(
            padding: EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.grey[50],
              border: Border(bottom: BorderSide(color: Colors.grey[300]!)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Registros (${_filteredData.length})',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.grey[700],
                  ),
                ),
                Row(
                  children: [
                    Icon(Icons.info_outline, size: 16, color: Colors.grey),
                    SizedBox(width: 4),
                    Text(
                      'Scroll para ver más',
                      style: TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Lista con scroll optimizado
          Expanded(
            child: ListView.builder(
              itemCount: _filteredData.length,
              itemBuilder: (context, index) {
                final data = _filteredData[index];
                final isAlert = data['alarma'] != 'NORMAL';

                return Container(
                  margin: EdgeInsets.symmetric(vertical: 1, horizontal: 8),
                  decoration: BoxDecoration(
                    border: isAlert
                        ? Border(
                            left: BorderSide(
                              color: _getAlarmColor(data['alarma']),
                              width: 4,
                            ),
                          )
                        : null,
                  ),
                  child: Card(
                    elevation: 1,
                    margin: EdgeInsets.all(0),
                    color: isAlert
                        ? _getAlarmColor(data['alarma']).withOpacity(0.05)
                        : null,
                    child: ListTile(
                      tileColor: Colors.white,
                      dense: true,
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 4,
                      ),
                      leading: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: Colors.grey[100],
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              '${data['hora'].toString().substring(0, 5)}',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: Colors.grey[700],
                              ),
                            ),
                            Text(
                              '${data['fecha'].toString().substring(8, 10)}/${data['fecha'].toString().substring(5, 7)}',
                              style: TextStyle(
                                fontSize: 8,
                                color: Colors.grey[500],
                              ),
                            ),
                          ],
                        ),
                      ),
                      title: Row(
                        children: [
                          if (_showTemperature) ...[
                            Row(
                              children: [
                                Icon(
                                  Icons.thermostat,
                                  size: 14,
                                  color: Colors.red,
                                ),
                                SizedBox(width: 2),
                                Text(
                                  '${data['temperatura']?.toStringAsFixed(1)}°C',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Colors.red,
                                  ),
                                ),
                              ],
                            ),
                          ],
                          if (_showTemperature && _showHumidity)
                            SizedBox(width: 16),
                          if (_showHumidity) ...[
                            Row(
                              children: [
                                Icon(
                                  Icons.water_drop,
                                  size: 14,
                                  color: Colors.blue,
                                ),
                                SizedBox(width: 2),
                                Text(
                                  '${data['humedad']?.toStringAsFixed(1)}%',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Colors.blue,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                      subtitle: Text(
                        'Estado: ${_getAlarmText(data['alarma'])}',
                        style: TextStyle(fontSize: 11),
                      ),
                      trailing: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: _getAlarmColor(data['alarma']),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          data['alarma'].replaceAll('_', '\n'),
                          style: TextStyle(
                            fontSize: 9,
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            height: 1.2,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // Método auxiliar para texto de alerta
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

  // Métodos para filtros predefinidos
  void _applyPredefinedFilter(String filter) {
    final now = DateTime.now();
    DateTime startDate;
    int samplingInterval = 1;

    switch (filter) {
      case '1h':
        startDate = now.subtract(Duration(hours: 1));
        samplingInterval = 1; // 1 minuto
        break;
      case '2h':
        startDate = now.subtract(Duration(hours: 2));
        samplingInterval = 2; // 2 minutos
        break;
      case '3h':
        startDate = now.subtract(Duration(hours: 3));
        samplingInterval = 3; // 3 minutos
        break;
      case '6h':
        startDate = now.subtract(Duration(hours: 6));
        samplingInterval = 5; // 5 minutos
        break;
      case '12h':
        startDate = now.subtract(Duration(hours: 12));
        samplingInterval = 10; // 10 minutos
        break;
      case '24h':
        startDate = now.subtract(Duration(hours: 24));
        samplingInterval = 15; // 15 minutos
        break;
      default:
        return; // Personalizado - no hacer nada
    }

    setState(() {
      _startDate = startDate;
      _endDate = now;
      _startTime = TimeOfDay.fromDateTime(startDate);
      _endTime = TimeOfDay.fromDateTime(now);
    });

    // Aplicar el filtro automáticamente
    _applyFiltersWithSampling(samplingInterval);
  }

  Future<void> _applyFilters() async {
    if (_selectedDevice == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Selecciona un dispositivo primero')),
      );
      return;
    }

    // Para filtros personalizados, usar muestreo basado en el rango de tiempo
    int samplingInterval = _calculateSamplingInterval();
    await _applyFiltersWithSampling(samplingInterval);
  }

  Future<void> _applyFiltersWithSampling(int samplingInterval) async {
    if (_selectedDevice == null || _startDate == null || _endDate == null)
      return;

    setState(() {
      _isLoading = true;
    });

    try {
      // Combinar fecha y hora
      final startDateTime = DateTime(
        _startDate!.year,
        _startDate!.month,
        _startDate!.day,
        _startTime?.hour ?? 0,
        _startTime?.minute ?? 0,
      );

      final endDateTime = DateTime(
        _endDate!.year,
        _endDate!.month,
        _endDate!.day,
        _endTime?.hour ?? 23,
        _endTime?.minute ?? 59,
      );

      // Validar que el rango no sea mayor a 24 horas para el gráfico
      final duration = endDateTime.difference(startDateTime);
      if (duration.inHours > 24 && _selectedPredefinedFilter == 'none') {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Para el gráfico, el rango máximo es 24 horas. Use exportación para rangos mayores.',
            ),
            duration: Duration(seconds: 5),
          ),
        );
        setState(() {
          _isLoading = false;
        });
        return;
      }

      final data = await FirebaseService.getDeviceDataWithSampling(
        _selectedDevice!,
        startDateTime,
        endDateTime,
        samplingInterval: samplingInterval,
        returnAvailableData: true, // Siempre devolver datos disponibles
      );

      setState(() {
        _filteredData = data;
        _isLoading = false;
      });

      if (data.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'No se encontraron datos para el dispositivo seleccionado',
            ),
            duration: Duration(seconds: 3),
          ),
        );
      } else {
        // Mostrar información sobre los datos obtenidos
        final firstData = data.first;
        final lastData = data.last;
        final firstDate = _parseDateTime(firstData['fecha'], firstData['hora']);
        final lastDate = _parseDateTime(lastData['fecha'], lastData['hora']);

        final dataDuration = lastDate.difference(firstDate);

        // Si la duración de los datos es menor que la solicitada, informar al usuario
        if (dataDuration < duration) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Mostrando ${data.length} registros disponibles '
                '(${dataDuration.inMinutes} minutos de ${duration.inMinutes} solicitados)',
              ),
              duration: Duration(seconds: 4),
              backgroundColor: Colors.orange,
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Se encontraron ${data.length} registros'),
              duration: Duration(seconds: 2),
            ),
          );
        }
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error al cargar datos: $e')));
    }
  }
  // Future<void> _applyFiltersWithSampling(int samplingInterval) async {
  //   if (_selectedDevice == null || _startDate == null || _endDate == null)
  //     return;

  //   setState(() {
  //     _isLoading = true;
  //   });

  //   try {
  //     // Combinar fecha y hora
  //     final startDateTime = DateTime(
  //       _startDate!.year,
  //       _startDate!.month,
  //       _startDate!.day,
  //       _startTime?.hour ?? 0,
  //       _startTime?.minute ?? 0,
  //     );

  //     final endDateTime = DateTime(
  //       _endDate!.year,
  //       _endDate!.month,
  //       _endDate!.day,
  //       _endTime?.hour ?? 23,
  //       _endTime?.minute ?? 59,
  //     );

  //     // Validar que el rango no sea mayor a 24 horas para el gráfico
  //     if (endDateTime.difference(startDateTime).inHours > 24 &&
  //         _selectedPredefinedFilter == 'none') {
  //       ScaffoldMessenger.of(context).showSnackBar(
  //         SnackBar(
  //           content: Text(
  //             'Para el gráfico, el rango máximo es 24 horas. Use exportación para rangos mayores.',
  //           ),
  //           duration: Duration(seconds: 5),
  //         ),
  //       );
  //       setState(() {
  //         _isLoading = false;
  //       });
  //       return;
  //     }

  //     final data = await FirebaseService.getDeviceDataWithSampling(
  //       _selectedDevice!,
  //       startDateTime,
  //       endDateTime,
  //       samplingInterval: samplingInterval,
  //     );

  //     setState(() {
  //       _filteredData = data;
  //       _isLoading = false;
  //     });

  //     if (data.isEmpty) {
  //       ScaffoldMessenger.of(context).showSnackBar(
  //         SnackBar(
  //           content: Text('No se encontraron datos en el rango seleccionado'),
  //         ),
  //       );
  //     }
  //   } catch (e) {
  //     setState(() {
  //       _isLoading = false;
  //     });
  //     ScaffoldMessenger.of(
  //       context,
  //     ).showSnackBar(SnackBar(content: Text('Error al cargar datos: $e')));
  //   }
  // }

  int _calculateSamplingInterval() {
    if (_startDate == null || _endDate == null) return 1;

    final startDateTime = DateTime(
      _startDate!.year,
      _startDate!.month,
      _startDate!.day,
      _startTime?.hour ?? 0,
      _startTime?.minute ?? 0,
    );

    final endDateTime = DateTime(
      _endDate!.year,
      _endDate!.month,
      _endDate!.day,
      _endTime?.hour ?? 23,
      _endTime?.minute ?? 59,
    );

    final duration = endDateTime.difference(startDateTime);

    if (duration.inHours <= 1) return 1; // 1 minuto
    if (duration.inHours <= 2) return 2; // 2 minutos
    if (duration.inHours <= 3) return 3; // 3 minutos
    if (duration.inHours <= 6) return 5; // 5 minutos
    if (duration.inHours <= 12) return 10; // 10 minutos
    if (duration.inHours <= 24) return 15; // 15 minutos

    // Para más de 24 horas (solo exportación)
    return 30; // 30 minutos
  }

  // Métodos de selección de fecha y hora
  Future<void> _selectStartDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _startDate ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      setState(() {
        _startDate = picked;
        _selectedPredefinedFilter = 'none';
      });
    }
  }

  Future<void> _selectEndDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _endDate ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      setState(() {
        _endDate = picked;
        _selectedPredefinedFilter = 'none';
      });
    }
  }

  Future<void> _selectStartTime(BuildContext context) async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: _startTime ?? TimeOfDay.now(),
    );
    if (picked != null) {
      setState(() {
        _startTime = picked;
        _selectedPredefinedFilter = 'none';
      });
    }
  }

  Future<void> _selectEndTime(BuildContext context) async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: _endTime ?? TimeOfDay.now(),
    );
    if (picked != null) {
      setState(() {
        _endTime = picked;
        _selectedPredefinedFilter = 'none';
      });
    }
  }

  // Exportación
  Future<void> _generateReport() async {
    if (_selectedDevice == null || _filteredData.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('No hay datos para generar el reporte')),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final filePath = await PdfReportService.generateReport(
        deviceId: _selectedDevice!,
        data: _filteredData,
        startDate: _startDate,
        endDate: _endDate,
      );

      await OpenFile.open(filePath);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Reporte PDF generado exitosamente')),
      );
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error generando reporte: $e')));
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _exportToCSV() async {
    if (_selectedDevice == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Selecciona un dispositivo primero')),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      // Para CSV, podemos obtener todos los datos sin muestreo
      final startDateTime = DateTime(
        _startDate!.year,
        _startDate!.month,
        _startDate!.day,
        _startTime?.hour ?? 0,
        _startTime?.minute ?? 0,
      );

      final endDateTime = DateTime(
        _endDate!.year,
        _endDate!.month,
        _endDate!.day,
        _endTime?.hour ?? 23,
        _endTime?.minute ?? 59,
      );

      final allData = await FirebaseService.getDeviceDataWithSampling(
        _selectedDevice!,
        startDateTime,
        endDateTime,
        samplingInterval: 1, // Todos los datos para CSV
      );

      if (allData.isEmpty) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('No hay datos para exportar')));
        return;
      }

      final csvContent = await FirebaseService.exportToCSV(allData);

      // Guardar archivo
      final directory = await getTemporaryDirectory();
      final filePath =
          '${directory.path}/datos_${_selectedDevice}_${DateTime.now().millisecondsSinceEpoch}.csv';
      final file = File(filePath);
      await file.writeAsString(csvContent);

      await OpenFile.open(filePath);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Archivo CSV exportado exitosamente')),
      );
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error exportando CSV: $e')));
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  // Métodos auxiliares (se mantienen igual)
  Icon _getAlarmIcon(String alarma) {
    switch (alarma) {
      case 'ALTA_TEMP':
        return Icon(Icons.warning, color: Colors.red, size: 20);
      case 'BAJA_TEMP':
        return Icon(Icons.ac_unit, color: Colors.blue, size: 20);
      case 'ALTA_HUM':
        return Icon(Icons.water_drop, color: Colors.blue, size: 20);
      case 'BAJA_HUM':
        return Icon(Icons.water_drop_outlined, color: Colors.orange, size: 20);
      default:
        return Icon(Icons.check_circle, color: Colors.green, size: 20);
    }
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
}
