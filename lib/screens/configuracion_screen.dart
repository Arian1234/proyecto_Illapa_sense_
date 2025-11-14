import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/auth_service.dart';
import 'firebase_config_screen.dart';

class ConfiguracionScreen extends StatefulWidget {
  const ConfiguracionScreen({super.key});

  @override
  _ConfiguracionScreenState createState() => _ConfiguracionScreenState();
}

class _ConfiguracionScreenState extends State<ConfiguracionScreen> {
  Map<String, dynamic> _currentConfig = {};
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadCurrentConfig();
  }

  Future<void> _loadCurrentConfig() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _currentConfig = {
        'alias': prefs.getString('config_alias') ?? 'No configurado',
        'api_key': prefs.getString('fb_api_key') ?? 'No configurado',
        'project_id': prefs.getString('fb_project_id') ?? 'No configurado',
        'app_id': prefs.getString('fb_app_id') ?? 'No configurado',
        'email': prefs.getString('fb_email') ?? 'No configurado',
        'wifi_ssid': prefs.getString('wifi_ssid') ?? 'No configurado',
        'temp_min': prefs.getDouble('temp_min') ?? 18.0,
        'temp_max': prefs.getDouble('temp_max') ?? 30.0,
        'hum_min': prefs.getDouble('hum_min') ?? 40.0,
        'hum_max': prefs.getDouble('hum_max') ?? 80.0,
      };
      _isLoading = false;
    });
  }

  void _showResetConfigDialog() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text('Reiniciar Configuración'),
          content: Text(
            '¿Estás seguro de que quieres eliminar toda la configuración actual? '
            'Esto cerrará tu sesión y volverás a la pantalla de configuración inicial.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text('Cancelar'),
            ),
            TextButton(
              onPressed: _resetConfig,
              child: Text('Reiniciar', style: TextStyle(color: Colors.red)),
            ),
          ],
        );
      },
    );
  }

  Future<void> _resetConfig() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();

    final authService = Provider.of<AuthService>(context, listen: false);
    await authService.logout();

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (context) => FirebaseConfigScreen()),
      (route) => false,
    );
  }

  void _showEditFirebaseConfig() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => FirebaseConfigScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authService = Provider.of<AuthService>(context);

    return _isLoading
        ? Center(child: CircularProgressIndicator())
        : ListView(
            padding: EdgeInsets.all(16),
            children: [
              // Información del usuario
              _buildUserCard(authService),
              SizedBox(height: 20),

              // Configuración Firebase
              _buildFirebaseConfigCard(),
              SizedBox(height: 20),

              // Configuración de límites
              _buildLimitsConfigCard(),
              SizedBox(height: 20),

              // Configuración WiFi
              _buildWifiConfigCard(),
              SizedBox(height: 20),

              // Acciones peligrosas
              _buildDangerZoneCard(),
            ],
          );
  }

  Widget _buildUserCard(AuthService authService) {
    return Card(
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Información del Usuario',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 16),
            ListTile(
              leading: Icon(Icons.person, color: Colors.indigo),
              title: Text('Nombre'),
              subtitle: Text(authService.currentUser?.name ?? 'No disponible'),
            ),
            ListTile(
              leading: Icon(Icons.email, color: Colors.indigo),
              title: Text('Email'),
              subtitle: Text(authService.currentUser?.email ?? 'No disponible'),
            ),
            ListTile(
              leading: Icon(Icons.assignment_ind, color: Colors.indigo),
              title: Text('Rol'),
              subtitle: Text(
                authService.currentUser?.isAdmin ?? false
                    ? 'Administrador'
                    : 'Usuario',
                style: TextStyle(
                  color: authService.currentUser?.isAdmin ?? false
                      ? Colors.indigo
                      : Colors.green,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFirebaseConfigCard() {
    return Card(
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Configuración Firebase',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                IconButton(
                  icon: Icon(Icons.edit, color: Colors.indigo),
                  onPressed: _showEditFirebaseConfig,
                  tooltip: 'Editar configuración',
                ),
              ],
            ),
            SizedBox(height: 16),
            _buildConfigItem('Alias del Sistema', _currentConfig['alias']),
            _buildConfigItem(
              'Project ID',
              _obscureText(_currentConfig['project_id']),
            ),
            _buildConfigItem('App ID', _obscureText(_currentConfig['app_id'])),
            _buildConfigItem('Email', _currentConfig['email']),
          ],
        ),
      ),
    );
  }

  Widget _buildLimitsConfigCard() {
    return Card(
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Límites de Alarma',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _buildLimitItem(
                    'Temp. Mínima',
                    '${_currentConfig['temp_min']}°C',
                    Icons.thermostat,
                  ),
                ),
                Expanded(
                  child: _buildLimitItem(
                    'Temp. Máxima',
                    '${_currentConfig['temp_max']}°C',
                    Icons.thermostat,
                  ),
                ),
              ],
            ),
            SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _buildLimitItem(
                    'Hum. Mínima',
                    '${_currentConfig['hum_min']}%',
                    Icons.water_drop,
                  ),
                ),
                Expanded(
                  child: _buildLimitItem(
                    'Hum. Máxima',
                    '${_currentConfig['hum_max']}%',
                    Icons.water_drop,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWifiConfigCard() {
    return Card(
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Configuración WiFi',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 16),
            _buildConfigItem('SSID WiFi', _currentConfig['wifi_ssid']),
          ],
        ),
      ),
    );
  }

  Widget _buildDangerZoneCard() {
    return Card(
      color: Colors.red[50],
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.warning, color: Colors.red),
                SizedBox(width: 8),
                Text(
                  'Zona de Peligro',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.red,
                  ),
                ),
              ],
            ),
            SizedBox(height: 16),
            Text(
              'Estas acciones no se pueden deshacer. Ten cuidado.',
              style: TextStyle(color: Colors.red[700]),
            ),
            SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: _showResetConfigDialog,
              icon: Icon(Icons.restart_alt),
              label: Text('Reiniciar Toda la Configuración'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
                minimumSize: Size(double.infinity, 50),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildConfigItem(String title, String value) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 2,
            child: Text(title, style: TextStyle(fontWeight: FontWeight.w500)),
          ),
          Expanded(
            flex: 3,
            child: Text(value, style: TextStyle(color: Colors.grey[700])),
          ),
        ],
      ),
    );
  }

  Widget _buildLimitItem(String title, String value, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: Colors.indigo, size: 30),
        SizedBox(height: 8),
        Text(title, style: TextStyle(fontSize: 12, color: Colors.grey)),
        SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
      ],
    );
  }

  String _obscureText(String text) {
    if (text == 'No configurado') return text;
    if (text.length <= 8) return '••••••••';
    return '${text.substring(0, 4)}••••${text.substring(text.length - 4)}';
  }
}
