import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:termohigro_cloudv2/screens/mis_dispositivos_home_screen.dart'
    show MisDispositivosHomeScreen;
import '../services/auth_service.dart';
import 'reportes_screen.dart';
import 'usuarios_screen.dart';
import 'dispositivos_configuracion_screen.dart';
import 'configuracion_screen.dart';

class DashboardPrincipalScreen extends StatefulWidget {
  const DashboardPrincipalScreen({super.key});

  @override
  _DashboardPrincipalScreenState createState() =>
      _DashboardPrincipalScreenState();
}

class _DashboardPrincipalScreenState extends State<DashboardPrincipalScreen> {
  int _currentIndex = 0;

  final List<Widget> _screens = [
    MisDispositivosHomeScreen(),
    ReportesScreen(),
    UsuariosScreen(),
    DispositivosConfiguracionScreen(),
    ConfiguracionScreen(),
  ];

  final List<String> _screenTitles = [
    'Inicio',
    'Monitoreo',
    'Usuarios',
    'Dispositivos',
    'Configuración',
  ];

  @override
  Widget build(BuildContext context) {
    final authService = Provider.of<AuthService>(context);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.indigo.shade800,
        title: Text(_screenTitles[_currentIndex]),

        foregroundColor: Colors.white,
        // actions: [

        //   PopupMenuButton<String>(
        //     onSelected: (value) {
        //       if (value == 'profile') {
        //         // TODO: Implementar perfil de usuario
        //       } else if (value == 'logout') {
        //         _showLogoutDialog();
        //       }
        //     },
        //     itemBuilder: (BuildContext context) => [
        //       PopupMenuItem<String>(
        //         value: 'profile',
        //         child: Row(
        //           children: [
        //             Icon(Icons.person, color: Colors.blue),
        //             SizedBox(width: 8),
        //             Text('Mi Perfil'),
        //           ],
        //         ),
        //       ),
        //       PopupMenuItem<String>(
        //         value: 'logout',
        //         child: Row(
        //           children: [
        //             Icon(Icons.logout, color: Colors.red),
        //             SizedBox(width: 8),
        //             Text('Cerrar Sesión'),
        //           ],
        //         ),
        //       ),
        //     ],
        //   ),
        // ],
      ),
      drawer: _buildDrawer(authService),
      body: _screens[_currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        backgroundColor: Colors.indigo.shade900,
        selectedItemColor: Colors.white,
        unselectedItemColor: Colors.indigo.shade400,
        currentIndex: _currentIndex,
        selectedFontSize: 14,
        showSelectedLabels: true,

        onTap: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        type: BottomNavigationBarType.fixed,

        items: [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Inicio'),
          BottomNavigationBarItem(
            icon: Icon(Icons.document_scanner),
            label: 'Monitoreo',
          ),
          BottomNavigationBarItem(icon: Icon(Icons.people), label: 'Usuarios'),
          BottomNavigationBarItem(
            icon: Icon(Icons.devices),
            label: 'Dispositivos',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.settings),
            label: 'Configuración',
          ),
        ],
      ),
    );
  }

  Widget _buildDrawer(AuthService authService) {
    return Drawer(
      child: Column(
        children: [
          // Header del Drawer
          UserAccountsDrawerHeader(
            accountName: Text(
              authService.currentUser?.name ?? 'Usuario',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            accountEmail: Text(
              authService.currentUser?.email ?? 'email@ejemplo.com',
            ),
            currentAccountPicture: CircleAvatar(
              backgroundColor: Colors.white,
              child: Icon(Icons.person, color: Colors.indigo, size: 40),
            ),
            decoration: BoxDecoration(color: Colors.indigo),
          ),

          // Opciones del menú
          Expanded(
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                // Monitoreo de datos
                ListTile(
                  leading: Icon(Icons.home, color: Colors.indigo),
                  title: Text('Inicio'),
                  onTap: () {
                    setState(() {
                      _currentIndex = 0;
                    });
                    Navigator.pop(context);
                  },
                ),

                ListTile(
                  leading: Icon(Icons.monitor_heart, color: Colors.indigo),
                  title: Text('Reportes de monitores'),
                  onTap: () {
                    setState(() {
                      _currentIndex = 1;
                    });
                    Navigator.pop(context);
                  },
                ),

                // Gestión de usuarios (solo admin)
                if (authService.currentUser?.isAdmin ?? false)
                  ListTile(
                    leading: Icon(Icons.people, color: Colors.indigo),
                    title: Text('Gestión de Usuarios'),
                    onTap: () {
                      setState(() {
                        _currentIndex = 2;
                      });
                      Navigator.pop(context);
                    },
                  ),

                // Configuración de dispositivos
                ListTile(
                  leading: Icon(Icons.devices, color: Colors.indigo),
                  title: Text('Dispositivos ESP32'),
                  onTap: () {
                    setState(() {
                      _currentIndex = 3;
                    });
                    Navigator.pop(context);
                  },
                ),

                Divider(),

                // Configuración
                ListTile(
                  leading: Icon(Icons.settings, color: Colors.indigo),
                  title: Text('Configuración'),
                  onTap: () {
                    setState(() {
                      _currentIndex = 4;
                    });
                    Navigator.pop(context);
                  },
                ),

                // Acerca de
                ListTile(
                  leading: Icon(Icons.info, color: Colors.orange),
                  title: Text('Acerca de la App'),
                  onTap: () {
                    Navigator.pop(context);
                    _showAboutDialog();
                  },
                ),
              ],
            ),
          ),

          // Footer con botón de cerrar sesión
          Container(
            padding: EdgeInsets.all(16),
            child: ElevatedButton.icon(
              onPressed: _showLogoutDialog,
              icon: Icon(Icons.logout),
              label: Text('Cerrar Sesión'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
                minimumSize: Size(double.infinity, 50),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showLogoutDialog() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text('Cerrar Sesión'),
          content: Text('¿Estás seguro de que quieres cerrar sesión?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text('Cancelar'),
            ),
            TextButton(
              onPressed: () async {
                Navigator.pop(context);
                final authService = Provider.of<AuthService>(
                  context,
                  listen: false,
                );
                await authService.logout();
                Navigator.pushReplacementNamed(context, '/login');
              },
              child: Text('Cerrar Sesión', style: TextStyle(color: Colors.red)),
            ),
          ],
        );
      },
    );
  }

  void _showAboutDialog() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(
            'Acerca de Illapa Sense',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          content: SingleChildScrollView(
            child: ListBody(
              children: [
                Image(image: AssetImage('assets/images/logo.png')),
                Text('Illapa Sense v2.0.0'),
                SizedBox(height: 10),
                Text('Sistema de monitoreo de temperatura y humedad'),
                SizedBox(height: 10),
                Text('Desarrollado con Flutter y Firebase'),
                SizedBox(height: 10),
                Text('Compatibilidad: ESP32 con SHT31'),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text('Cerrar', style: TextStyle(color: Colors.indigo)),
            ),
          ],
        );
      },
    );
  }
}
