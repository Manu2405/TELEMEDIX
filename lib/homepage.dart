import 'package:flutter/material.dart';
import 'calendar_screen.dart';
import 'login.dart';
import 'personal_data_screen.dart';
import 'signos_vitales_screen.dart';
import 'historial_clinico.dart';
import 'ver_historial.dart';
import 'editar_datos_personales.dart';
import 'hospitales_page.dart';
import 'emergencia_page.dart';
import 'gestion_usuarios.dart';
import 'estadisticas.dart';

class HomePage extends StatelessWidget {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final String nombreUsuario;
  final String userRole;

  HomePage({super.key, required this.nombreUsuario, required this.userRole});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey,
      appBar: AppBar(
        title: Text(
          'Bienvenido',
          style: TextStyle(
            fontFamily: 'Montserrat',
            fontWeight: FontWeight.bold,
            fontSize: 18,
            color: Colors.white,
          ),
        ),
        backgroundColor: Color(0xFF00AEEF),
        centerTitle: true,
        automaticallyImplyLeading: false,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16.0),
            child: Chip(
              label: Text(
                userRole.toUpperCase(),
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
              backgroundColor: userRole == 'administrador' ? Colors.orange : Colors.green,
            ),
          ),
        ],
      ),
      extendBodyBehindAppBar: true,
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFFB2EBF2), Color(0xFFE0F7FA)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: EdgeInsets.symmetric(horizontal: 20, vertical: 30),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Center(
                        child: Column(
                          children: [
                            Text(
                              '¡Hola, $nombreUsuario!',
                              style: TextStyle(
                                fontSize: 28,
                                fontWeight: FontWeight.bold,
                                fontFamily: 'Montserrat',
                                color: Color(0xFF007BFF),
                              ),
                              textAlign: TextAlign.center,
                            ),
                            SizedBox(height: 10),
                            Text(
                              'Es un gusto tenerte de vuelta. ¡Esperamos que hoy tengas un gran día!',
                              style: TextStyle(
                                fontSize: 16,
                                color: Colors.black87,
                                fontFamily: 'Montserrat',
                              ),
                              textAlign: TextAlign.center,
                            ),
                            SizedBox(height: 10),
                            Container(
                              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                              decoration: BoxDecoration(
                                color: userRole == 'administrador' ? Colors.orange.withOpacity(0.2) : Colors.green.withOpacity(0.2),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: userRole == 'administrador' ? Colors.orange : Colors.green,
                                ),
                              ),
                              child: Text(
                                'Rol: ${userRole.toUpperCase()}',
                                style: TextStyle(
                                  color: userRole == 'administrador' ? Colors.orange[800] : Colors.green[800],
                                  fontWeight: FontWeight.bold,
                                  fontFamily: 'Montserrat',
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(height: 40),
                      
                      // BOTONES SEGÚN ROL
                      Wrap(
                        spacing: 20,
                        runSpacing: 20,
                        alignment: WrapAlignment.center,
                        children: [
                          // BOTONES SOLO PARA USUARIOS NORMALES
                          if (userRole == 'usuario') ...[
                            _buildMainButton(
                              context,
                              'Ingresar datos personales',
                              Icons.person_add,
                              () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => PersonalDataScreen(),
                                  ),
                                );
                              },
                            ),
                            _buildMainButton(
                              context,
                              'Historial Clínico',
                              Icons.library_books,
                              () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => HistorialClinicoScreen(),
                                  ),
                                );
                              },
                            ),
                            _buildMainButton(
                              context,
                              'Editar datos personales',
                              Icons.edit,
                              () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => EditarDatosPersonalesScreen(),
                                  ),
                                );
                              },
                            ),
                            _buildMainButton(
                              context,
                              'Mis Signos Vitales',
                              Icons.monitor_heart,
                              () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => SignosVitalesScreen(),
                                  ),
                                );
                              },
                            ),
                            _buildMainButton(
                              context,
                              'Mi Historial',
                              Icons.history,
                              () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => VerHistorialScreen(),
                                  ),
                                );
                              },
                            ),
                            _buildMainButton(
                              context,
                              'Botón de Emergencia',
                              Icons.emergency,
                              () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => EmergenciaPage(),
                                  ),
                                );
                              },
                            ),
                          ],
                          
                          // BOTONES EXCLUSIVOS PARA ADMINISTRADORES
                          if (userRole == 'administrador') ...[
                            _buildMainButton(
                              context,
                              'Ver Signos Vitales',
                              Icons.monitor_heart,
                              () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => SignosVitalesScreen(),
                                  ),
                                );
                              },
                            ),
                            _buildMainButton(
                              context,
                              'Ver historiales clínicos',
                              Icons.history,
                              () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => VerHistorialScreen(),
                                  ),
                                );
                              },
                            ),
                            _buildMainButton(
                              context,
                              'Gestión Usuarios',
                              Icons.people,
                              () {
                                _showAdminFeature(context, 'Gestión de Usuarios');
                              },
                            ),
                            _buildMainButton(
                              context,
                              'Estadísticas',
                              Icons.analytics,
                              () {
                                _showAdminFeature(context, 'Estadísticas');
                              },
                            ),
                            _buildMainButton(
                              context,
                              'Botón de Emergencia',
                              Icons.emergency,
                              () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => EmergenciaPage(),
                                  ),
                                );
                              },
                            ),
                          ],
                        ],
                      ),
                      
                      SizedBox(height: 40),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          foregroundColor: Colors.white,
                          backgroundColor: Color(0xFF00AEEF),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          padding: EdgeInsets.all(16),
                          elevation: 4,
                        ),
                        onPressed: () {
                          Navigator.pushReplacement(
                            context,
                            MaterialPageRoute(
                              builder: (context) => LoginScreen(),
                            ),
                          );
                        },
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.logout, size: 36),
                            SizedBox(height: 10),
                            Text(
                              'Cerrar sesión',
                              style: TextStyle(
                                fontSize: 14,
                                fontFamily: 'Montserrat',
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(height: 60),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 40.0,
                  vertical: 20.0,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _buildBottomNavigationIcon(
                      icon: Icons.calendar_today,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => CalendarScreen(),
                          ),
                        );
                      },
                    ),
                    _buildBottomNavigationIcon(icon: Icons.home, onTap: () {}),
                    _buildBottomNavigationIcon(
                      icon: Icons.map,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const HospitalesPage(),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      drawer: Drawer(
        child: Container(
          color: Color(0xFF00AEEF),
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              DrawerHeader(
                decoration: BoxDecoration(color: Color(0xFF00AEEF)),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.account_circle, color: Colors.white, size: 40),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            nombreUsuario,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontFamily: 'Montserrat',
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 10),
                    Container(
                      padding: EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        'Rol: $userRole',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontFamily: 'Montserrat',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              ListTile(
                leading: Icon(Icons.home, color: Colors.white),
                title: Text(
                  'Inicio',
                  style: TextStyle(
                    color: Colors.white,
                    fontFamily: 'Montserrat',
                  ),
                ),
                onTap: () => Navigator.pop(context),
              ),
              ListTile(
                leading: Icon(Icons.local_hospital, color: Colors.white),
                title: Text(
                  'Hospitales',
                  style: TextStyle(
                    color: Colors.white,
                    fontFamily: 'Montserrat',
                  ),
                ),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const HospitalesPage()),
                  );
                },
              ),
              ListTile(
                leading: Icon(Icons.emergency, color: Colors.white),
                title: Text(
                  'Emergencia',
                  style: TextStyle(
                    color: Colors.white,
                    fontFamily: 'Montserrat',
                  ),
                ),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => EmergenciaPage()),
                  );
                },
              ),
              
              // OPCIONES EXCLUSIVAS PARA ADMINISTRADORES EN EL DRAWER
              if (userRole == 'administrador') ...[
                Divider(color: Colors.white.withOpacity(0.3)),
                Padding(
                  padding: const EdgeInsets.only(left: 16.0, top: 8.0),
                  child: Text(
                    'ADMINISTRACIÓN',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.7),
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'Montserrat',
                    ),
                  ),
                ),
                ListTile(
                  leading: Icon(Icons.monitor_heart, color: Colors.white),
                  title: Text(
                    'Signos Vitales',
                    style: TextStyle(
                      color: Colors.white,
                      fontFamily: 'Montserrat',
                    ),
                  ),
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => SignosVitalesScreen()),
                    );
                  },
                ),
                ListTile(
                  leading: Icon(Icons.history, color: Colors.white),
                  title: Text(
                    'Ver Historiales',
                    style: TextStyle(
                      color: Colors.white,
                      fontFamily: 'Montserrat',
                    ),
                  ),
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => VerHistorialScreen()),
                    );
                  },
                ),
                ListTile(
                  leading: Icon(Icons.people, color: Colors.white),
                  title: Text(
                    'Gestión Usuarios',
                    style: TextStyle(
                      color: Colors.white,
                      fontFamily: 'Montserrat',
                    ),
                  ),
                  onTap: () {
                    Navigator.pop(context);
                    _showAdminFeature(context, 'Gestión de Usuarios');
                  },
                ),
                ListTile(
                  leading: Icon(Icons.analytics, color: Colors.white),
                  title: Text(
                    'Estadísticas',
                    style: TextStyle(
                      color: Colors.white,
                      fontFamily: 'Montserrat',
                    ),
                  ),
                  onTap: () {
                    Navigator.pop(context);
                    _showAdminFeature(context, 'Estadísticas');
                  },
                ),
              ],
              
              // OPCIONES EXCLUSIVAS PARA USUARIOS EN EL DRAWER
              if (userRole == 'usuario') ...[
                Divider(color: Colors.white.withOpacity(0.3)),
                Padding(
                  padding: const EdgeInsets.only(left: 16.0, top: 8.0),
                  child: Text(
                    'MI CUENTA',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.7),
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'Montserrat',
                    ),
                  ),
                ),
                ListTile(
                  leading: Icon(Icons.person_add, color: Colors.white),
                  title: Text(
                    'Ingresar Datos',
                    style: TextStyle(
                      color: Colors.white,
                      fontFamily: 'Montserrat',
                    ),
                  ),
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => PersonalDataScreen()),
                    );
                  },
                ),
                ListTile(
                  leading: Icon(Icons.edit, color: Colors.white),
                  title: Text(
                    'Editar Datos',
                    style: TextStyle(
                      color: Colors.white,
                      fontFamily: 'Montserrat',
                    ),
                  ),
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => EditarDatosPersonalesScreen()),
                    );
                  },
                ),
                ListTile(
                  leading: Icon(Icons.library_books, color: Colors.white),
                  title: Text(
                    'Mi Historial',
                    style: TextStyle(
                      color: Colors.white,
                      fontFamily: 'Montserrat',
                    ),
                  ),
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => HistorialClinicoScreen()),
                    );
                  },
                ),
              ],
              
              Divider(color: Colors.white.withOpacity(0.3)),
              ListTile(
                leading: Icon(Icons.logout, color: Colors.white),
                title: Text(
                  'Cerrar sesión',
                  style: TextStyle(
                    color: Colors.white,
                    fontFamily: 'Montserrat',
                  ),
                ),
                onTap: () {
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(builder: (context) => LoginScreen()),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showAdminFeature(BuildContext context, String feature) {
    if (feature == 'Gestión de Usuarios') {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => GestionUsuariosScreen()),
      );
    } else if (feature == 'Estadísticas') {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => EstadisticasScreen()),
      );
    }
  }

  Widget _buildBottomNavigationIcon({
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: Duration(milliseconds: 200),
        height: 60,
        width: 60,
        decoration: BoxDecoration(
          color: Color(0xFF00AEEF),
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.3),
              blurRadius: 5,
              spreadRadius: 2,
            ),
          ],
        ),
        child: Icon(icon, color: Colors.white, size: 35),
      ),
    );
  }

  Widget _buildMainButton(
    BuildContext context,
    String label,
    IconData icon,
    VoidCallback onTap,
  ) {
    return SizedBox(
      width: MediaQuery.of(context).size.width * 0.4,
      height: 120,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          foregroundColor: Colors.white,
          backgroundColor: Color(0xFF00AEEF),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          padding: EdgeInsets.all(16),
          elevation: 4,
        ),
        onPressed: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 36),
            SizedBox(height: 10),
            Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, fontFamily: 'Montserrat'),
            ),
          ],
        ),
      ),
    );
  }
}