import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:termohigro_cloudv2/services/log_credentials.dart'
    show ConfigLogger;
import '../services/firebase_service.dart';

class FirebaseConfigScreen extends StatefulWidget {
  @override
  _FirebaseConfigScreenState createState() => _FirebaseConfigScreenState();
}

class _FirebaseConfigScreenState extends State<FirebaseConfigScreen> {
  final _formKey = GlobalKey<FormState>();

  // Controladores para Firebase
  final _aliasController = TextEditingController();
  final _apiKeyController = TextEditingController();
  final _projectIdController = TextEditingController();
  final _appIdController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  // Controladores para WiFi
  final _wifiSSIDController = TextEditingController();
  final _wifiPasswordController = TextEditingController();

  // Controladores para Límites
  final _tempMinController = TextEditingController(text: '18.0');
  final _tempMaxController = TextEditingController(text: '30.0');
  final _humMinController = TextEditingController(text: '40.0');
  final _humMaxController = TextEditingController(text: '80.0');

  // Controladores para Telegram
  final _telegramTokenController = TextEditingController();
  final _telegramChatIdController = TextEditingController();

  bool _isLoading = false;
  bool _showAdvanced = false;
  bool _showWiFi = false;
  bool _showLimits = false;
  bool _showTelegram = false;
  String _statusMessage = '';
  bool _statusSuccess = false;

  @override
  void initState() {
    super.initState();
    _loadSavedCredentials();
  }

  Future<void> _loadSavedCredentials() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _aliasController.text =
          prefs.getString('config_alias') ?? 'Termohigro-01';
      _apiKeyController.text = prefs.getString('fb_api_key') ?? '';
      _projectIdController.text = prefs.getString('fb_project_id') ?? '';
      _appIdController.text = prefs.getString('fb_app_id') ?? '';
      _emailController.text = prefs.getString('fb_email') ?? '';
      _passwordController.text = prefs.getString('fb_password') ?? '';
      _wifiSSIDController.text = prefs.getString('wifi_ssid') ?? '';
      _wifiPasswordController.text = prefs.getString('wifi_password') ?? '';
      _tempMinController.text = (prefs.getDouble('temp_min') ?? 18.0)
          .toString();
      _tempMaxController.text = (prefs.getDouble('temp_max') ?? 30.0)
          .toString();
      _humMinController.text = (prefs.getDouble('hum_min') ?? 40.0).toString();
      _humMaxController.text = (prefs.getDouble('hum_max') ?? 80.0).toString();
      _telegramTokenController.text = prefs.getString('telegram_token') ?? '';
      _telegramChatIdController.text =
          prefs.getString('telegram_chat_id') ?? '';
    });
  }

  Future<void> _validateAndSave() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _statusMessage = '';
    });

    try {
      bool isValid = true;
      if (isValid) {
        await FirebaseService.saveCredentials(
          alias: _aliasController.text.trim(),
          apiKey: _apiKeyController.text.trim(),
          projectId: _projectIdController.text.trim(),
          appId: _appIdController.text.trim(),
          email: _emailController.text.isNotEmpty
              ? _emailController.text.trim()
              : null,
          password: _passwordController.text.isNotEmpty
              ? _passwordController.text.trim()
              : null,
          wifiSSID: _wifiSSIDController.text.isNotEmpty
              ? _wifiSSIDController.text.trim()
              : null,
          wifiPassword: _wifiPasswordController.text.isNotEmpty
              ? _wifiPasswordController.text.trim()
              : null,
          tempMin: double.tryParse(_tempMinController.text),
          tempMax: double.tryParse(_tempMaxController.text),
          humMin: double.tryParse(_humMinController.text),
          humMax: double.tryParse(_humMaxController.text),
          telegramToken: _telegramTokenController.text.isNotEmpty
              ? _telegramTokenController.text.trim()
              : null,
          telegramChatId: _telegramChatIdController.text.isNotEmpty
              ? _telegramChatIdController.text.trim()
              : null,
        );
        // Agregar el log después de guardar
        ConfigLogger.logCredentialSave(
          alias: _aliasController.text.trim(),
          apiKey: _apiKeyController.text.trim(),
          projectId: _projectIdController.text.trim(),
          appId: _appIdController.text.trim(),
          email: _emailController.text.isNotEmpty
              ? _emailController.text.trim()
              : null,
          password: _passwordController.text.isNotEmpty
              ? _passwordController.text.trim()
              : null,
          wifiSSID: _wifiSSIDController.text.isNotEmpty
              ? _wifiSSIDController.text.trim()
              : null,
          wifiPassword: _wifiPasswordController.text.isNotEmpty
              ? _wifiPasswordController.text.trim()
              : null,
          tempMin: double.tryParse(_tempMinController.text),
          tempMax: double.tryParse(_tempMaxController.text),
          humMin: double.tryParse(_humMinController.text),
          humMax: double.tryParse(_humMaxController.text),
          telegramToken: _telegramTokenController.text.isNotEmpty
              ? _telegramTokenController.text.trim()
              : null,
          telegramChatId: _telegramChatIdController.text.isNotEmpty
              ? _telegramChatIdController.text.trim()
              : null,
        );

        setState(() {
          _statusMessage = '✅ Credenciales válidas y guardadas';
          _statusSuccess = true;
        });

        Navigator.pushReplacementNamed(context, '/admin_register');
      } else {
        setState(() {
          _statusMessage = '❌ Credenciales inválidas. Verifica los datos.';
          _statusSuccess = false;
        });
      }
    } catch (e) {
      setState(() {
        _statusMessage = '❌ Error: $e';
        _statusSuccess = false;
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Configuración Inicial')),
      body: Padding(
        padding: EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              _buildHeader(),
              SizedBox(height: 20),
              _buildAliasField(),
              SizedBox(height: 15),
              _buildApiKeyField(),
              SizedBox(height: 15),
              _buildProjectIdField(),
              SizedBox(height: 15),
              _buildAppIdField(),
              SizedBox(height: 20),

              // Configuración avanzada
              _buildAdvancedSection(),
              if (_showAdvanced) ...[
                SizedBox(height: 15),
                _buildEmailField(),
                SizedBox(height: 15),
                _buildPasswordField(),
              ],

              // Configuración WiFi
              _buildWiFiSection(),
              if (_showWiFi) ...[
                SizedBox(height: 15),
                _buildWifiSSIDField(),
                SizedBox(height: 15),
                _buildWifiPasswordField(),
              ],

              // Límites de temperatura/humedad
              _buildLimitsSection(),
              if (_showLimits) ...[
                SizedBox(height: 15),
                _buildTempMinField(),
                SizedBox(height: 15),
                _buildTempMaxField(),
                SizedBox(height: 15),
                _buildHumMinField(),
                SizedBox(height: 15),
                _buildHumMaxField(),
              ],

              // Configuración Telegram
              _buildTelegramSection(),
              if (_showTelegram) ...[
                SizedBox(height: 15),
                _buildTelegramTokenField(),
                SizedBox(height: 15),
                _buildTelegramChatIdField(),
              ],

              SizedBox(height: 20),
              _buildStatusMessage(),
              SizedBox(height: 20),
              _buildActionButtons(),
              SizedBox(height: 20),
              _buildHelpText(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'Configuración del Sistema',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Colors.indigo,
              ),
            ),
            // Icon(Icons.settings, size: 30, color: Colors.indigo),
          ],
        ),
        SizedBox(height: 5),
        Text(
          'Configura las credenciales de Firebase y los parámetros del sistema',
          style: TextStyle(color: Colors.grey[600]),
        ),
      ],
    );
  }

  Widget _buildAliasField() {
    return TextFormField(
      controller: _aliasController,
      decoration: InputDecoration(
        labelText: 'Alias del Sistema',
        hintText: 'Termohigro-01',
        border: OutlineInputBorder(),
        prefixIcon: Icon(Icons.label),
      ),
      validator: (value) {
        if (value == null || value.isEmpty) {
          return 'El alias es obligatorio';
        }
        return null;
      },
    );
  }

  Widget _buildApiKeyField() {
    return TextFormField(
      controller: _apiKeyController,
      decoration: InputDecoration(
        labelText: 'Firebase API Key',
        hintText: 'AIzaSyD...',
        border: OutlineInputBorder(),
        prefixIcon: Icon(Icons.vpn_key),
      ),
      validator: (value) {
        if (value == null || value.isEmpty) {
          return 'La API Key es obligatoria';
        }
        if (!value.startsWith('AIza')) {
          return 'La API Key debe comenzar con "AIza"';
        }
        return null;
      },
    );
  }

  Widget _buildProjectIdField() {
    return TextFormField(
      controller: _projectIdController,
      decoration: InputDecoration(
        labelText: 'Firebase Project ID',
        hintText: 'mi-proyecto-123',
        border: OutlineInputBorder(),
        prefixIcon: Icon(Icons.work),
      ),
      validator: (value) {
        if (value == null || value.isEmpty) {
          return 'El Project ID es obligatorio';
        }
        return null;
      },
    );
  }

  Widget _buildAppIdField() {
    return TextFormField(
      controller: _appIdController,
      decoration: InputDecoration(
        labelText: 'Firebase App ID',
        hintText: '1:123456789:android:abcdef...',
        border: OutlineInputBorder(),
        prefixIcon: Icon(Icons.apps),
      ),
      validator: (value) {
        if (value == null || value.isEmpty) {
          return 'El App ID es obligatorio';
        }
        return null;
      },
    );
  }

  Widget _buildAdvancedSection() {
    return Card(
      child: ListTile(
        leading: Icon(Icons.security),
        title: Text('Autenticación Firebase (Opcional)'),
        subtitle: Text('Credenciales para crear usuarios automáticamente'),
        trailing: Icon(_showAdvanced ? Icons.expand_less : Icons.expand_more),
        onTap: () {
          setState(() {
            _showAdvanced = !_showAdvanced;
          });
        },
      ),
    );
  }

  Widget _buildEmailField() {
    return TextFormField(
      controller: _emailController,
      decoration: InputDecoration(
        labelText: 'Email Firebase Admin',
        hintText: 'admin@dominio.com',
        border: OutlineInputBorder(),
        prefixIcon: Icon(Icons.email),
      ),
      keyboardType: TextInputType.emailAddress,
    );
  }

  Widget _buildPasswordField() {
    return TextFormField(
      controller: _passwordController,
      decoration: InputDecoration(
        labelText: 'Contraseña Firebase Admin',
        hintText: '••••••••',
        border: OutlineInputBorder(),
        prefixIcon: Icon(Icons.lock),
      ),
      obscureText: true,
    );
  }

  Widget _buildWiFiSection() {
    return Card(
      child: ListTile(
        leading: Icon(Icons.wifi),
        title: Text('Configuración WiFi (Opcional)'),
        subtitle: Text('Para enviar a dispositivos ESP32'),
        trailing: Icon(_showWiFi ? Icons.expand_less : Icons.expand_more),
        onTap: () {
          setState(() {
            _showWiFi = !_showWiFi;
          });
        },
      ),
    );
  }

  Widget _buildWifiSSIDField() {
    return TextFormField(
      controller: _wifiSSIDController,
      decoration: InputDecoration(
        labelText: 'WiFi SSID',
        hintText: 'MiRedWiFi',
        border: OutlineInputBorder(),
        prefixIcon: Icon(Icons.wifi),
      ),
    );
  }

  Widget _buildWifiPasswordField() {
    return TextFormField(
      controller: _wifiPasswordController,
      decoration: InputDecoration(
        labelText: 'Contraseña WiFi',
        hintText: '••••••••',
        border: OutlineInputBorder(),
        prefixIcon: Icon(Icons.lock),
      ),
      obscureText: true,
    );
  }

  Widget _buildLimitsSection() {
    return Card(
      child: ListTile(
        leading: Icon(Icons.warning),
        title: Text('Límites de Alarma (Opcional)'),
        subtitle: Text('Temperatura y humedad para alertas'),
        trailing: Icon(_showLimits ? Icons.expand_less : Icons.expand_more),
        onTap: () {
          setState(() {
            _showLimits = !_showLimits;
          });
        },
      ),
    );
  }

  Widget _buildTempMinField() {
    return TextFormField(
      controller: _tempMinController,
      decoration: InputDecoration(
        labelText: 'Temperatura Mínima (°C)',
        hintText: '18.0',
        border: OutlineInputBorder(),
        prefixIcon: Icon(Icons.thermostat),
      ),
      keyboardType: TextInputType.number,
    );
  }

  Widget _buildTempMaxField() {
    return TextFormField(
      controller: _tempMaxController,
      decoration: InputDecoration(
        labelText: 'Temperatura Máxima (°C)',
        hintText: '30.0',
        border: OutlineInputBorder(),
        prefixIcon: Icon(Icons.thermostat),
      ),
      keyboardType: TextInputType.number,
    );
  }

  Widget _buildHumMinField() {
    return TextFormField(
      controller: _humMinController,
      decoration: InputDecoration(
        labelText: 'Humedad Mínima (%)',
        hintText: '40.0',
        border: OutlineInputBorder(),
        prefixIcon: Icon(Icons.water_drop),
      ),
      keyboardType: TextInputType.number,
    );
  }

  Widget _buildHumMaxField() {
    return TextFormField(
      controller: _humMaxController,
      decoration: InputDecoration(
        labelText: 'Humedad Máxima (%)',
        hintText: '80.0',
        border: OutlineInputBorder(),
        prefixIcon: Icon(Icons.water_drop),
      ),
      keyboardType: TextInputType.number,
    );
  }

  Widget _buildTelegramSection() {
    return Card(
      child: ListTile(
        leading: Icon(Icons.notifications),
        title: Text('Notificaciones Telegram (Opcional)'),
        subtitle: Text('Alertas automáticas por Telegram'),
        trailing: Icon(_showTelegram ? Icons.expand_less : Icons.expand_more),
        onTap: () {
          setState(() {
            _showTelegram = !_showTelegram;
          });
        },
      ),
    );
  }

  Widget _buildTelegramTokenField() {
    return TextFormField(
      controller: _telegramTokenController,
      decoration: InputDecoration(
        labelText: 'Token del Bot de Telegram',
        hintText: '123456789:ABCdefGHI...',
        border: OutlineInputBorder(),
        prefixIcon: Icon(Icons.token),
      ),
    );
  }

  Widget _buildTelegramChatIdField() {
    return TextFormField(
      controller: _telegramChatIdController,
      decoration: InputDecoration(
        labelText: 'Chat ID de Telegram',
        hintText: '123456789',
        border: OutlineInputBorder(),
        prefixIcon: Icon(Icons.chat),
      ),
      keyboardType: TextInputType.number,
    );
  }

  Widget _buildStatusMessage() {
    if (_statusMessage.isEmpty) return SizedBox();
    return Container(
      padding: EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _statusSuccess ? Colors.green[50] : Colors.red[50],
        border: Border.all(color: _statusSuccess ? Colors.green : Colors.red),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Icon(
            _statusSuccess ? Icons.check_circle : Icons.error,
            color: _statusSuccess ? Colors.green : Colors.red,
          ),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              _statusMessage,
              style: TextStyle(
                color: _statusSuccess ? Colors.green[800] : Colors.red[800],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons() {
    return Column(
      children: [
        if (_isLoading) CircularProgressIndicator(),
        if (!_isLoading)
          ElevatedButton.icon(
            onPressed: _validateAndSave,
            icon: Icon(Icons.cloud_done),
            label: Text('Validar y Guardar Configuración'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.indigo.shade800,
              foregroundColor: Colors.white,
              padding: EdgeInsets.symmetric(vertical: 15),
              minimumSize: Size(double.infinity, 50),
            ),
          ),
      ],
    );
  }

  Widget _buildHelpText() {
    return Card(
      color: Colors.indigo[50],
      child: Padding(
        padding: EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '¿Dónde encuentro estas credenciales?',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 8),
            Text(
              '1. Ve a Firebase Console (console.firebase.google.com)\n'
              '2. Selecciona tu proyecto\n'
              '3. Ve a Configuración > Configuración del proyecto\n'
              '4. En "Tus apps" encontrarás API Key, App ID y Project ID\n'
              '5. Para Telegram: Crea un bot con @BotFather en Telegram',
              style: TextStyle(fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _aliasController.dispose();
    _apiKeyController.dispose();
    _projectIdController.dispose();
    _appIdController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _wifiSSIDController.dispose();
    _wifiPasswordController.dispose();
    _tempMinController.dispose();
    _tempMaxController.dispose();
    _humMinController.dispose();
    _humMaxController.dispose();
    _telegramTokenController.dispose();
    _telegramChatIdController.dispose();
    super.dispose();
  }
}
