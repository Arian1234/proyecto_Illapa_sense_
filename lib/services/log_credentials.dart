class ConfigLogger {
  static void logCredentialSave({
    required String alias,
    required String apiKey,
    required String projectId,
    required String appId,
    String? email,
    String? password,
    String? wifiSSID,
    String? wifiPassword,
    double? tempMin,
    double? tempMax,
    double? humMin,
    double? humMax,
    String? telegramToken,
    String? telegramChatId,
  }) {
    print('=== CONFIGURACIÓN GUARDADA ===');
    print('📅 ${DateTime.now().toString()}');
    print('');

    // Información básica
    print('📛 ALIAS: $alias');
    print('🔑 PROJECT ID: $projectId');
    print('📱 APP ID: $appId');

    // API Key (parcial por seguridad)
    final maskedApiKey = apiKey.length > 8
        ? '${apiKey.substring(0, 4)}...${apiKey.substring(apiKey.length - 4)}'
        : '***';
    print('🔐 API KEY: $maskedApiKey');

    // Credenciales Firebase
    if (email != null && email.isNotEmpty) {
      print('📧 EMAIL: $email');
    }
    if (password != null && password.isNotEmpty) {
      print('🔒 PASSWORD: ***');
    }

    // Configuración WiFi
    if (wifiSSID != null && wifiSSID.isNotEmpty) {
      print('📶 WiFi SSID: $wifiSSID');
    }
    if (wifiPassword != null && wifiPassword.isNotEmpty) {
      print('🔑 WiFi PASSWORD: ***');
    }

    // Umbrales
    print(
      '🌡️  TEMPERATURA: ${tempMin?.toStringAsFixed(1) ?? 'N/A'}°C - ${tempMax?.toStringAsFixed(1) ?? 'N/A'}°C',
    );
    print(
      '💧 HUMEDAD: ${humMin?.toStringAsFixed(1) ?? 'N/A'}% - ${humMax?.toStringAsFixed(1) ?? 'N/A'}%',
    );

    // Telegram
    if (telegramToken != null && telegramToken.isNotEmpty) {
      print('🤖 TELEGRAM TOKEN: ***');
    }
    if (telegramChatId != null && telegramChatId.isNotEmpty) {
      print('💬 TELEGRAM CHAT ID: $telegramChatId');
    }

    print('=== FIN CONFIGURACIÓN ===');
    print('');
  }
}
