import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_auth/firebase_auth.dart';

class EmergenciaPage extends StatefulWidget {
  const EmergenciaPage({super.key});

  @override
  State<EmergenciaPage> createState() => _EmergenciaPageState();
}

class _EmergenciaPageState extends State<EmergenciaPage> {
  final DatabaseReference _ref = FirebaseDatabase.instance.ref();
  Map<String, dynamic> userData = {};
  bool isLoading = true;
  bool _enviandoMensaje = false;

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  void _loadUserData() async {
    try {
      User? user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        String uid = user.uid;
        DatabaseReference userRef = _ref.child('Pacientes/$uid');

        DatabaseEvent event = await userRef.once();
        final snapshot = event.snapshot;

        if (snapshot.exists && snapshot.value is Map) {
          setState(() {
            userData = Map<String, dynamic>.from(snapshot.value as Map);
            isLoading = false;
          });
        } else {
          setState(() {
            userData = {};
            isLoading = false;
          });
        }
      } else {
        setState(() {
          userData = {};
          isLoading = false;
        });
      }
    } catch (e) {
      print('Error al cargar datos: $e');
      setState(() {
        userData = {};
        isLoading = false;
      });
    }
  }

  String _construirMensajeEmergencia() {
    String nombre = userData['nombre'] ?? 'Paciente';
    String telefono = userData['telefono'] ?? 'No disponible';
    String direccion = userData['direccion'] ?? 'No disponible';
    
    // Datos médicos críticos
    String motivoConsulta = userData['historialClinico']?['motivoConsulta'] ?? 'No especificado';
    String pulso = userData['telemedicinaIoT']?['registroPulsoHW827'] ?? 'No disponible';
    String frecuenciaCardiaca = userData['telemedicinaIoT']?['registroFC_Calibrada'] ?? 'No disponible';
    String spO2 = userData['telemedicinaIoT']?['registroSpO2'] ?? 'No disponible';
    String temperatura = userData['telemedicinaIoT']?['registroTemperatura'] ?? 'No disponible';
    
    // Contacto de emergencia
    String contactoEmergencia = userData['contactoEmergencia']?['nombre'] ?? 'No disponible';
    String telefonoEmergencia = userData['contactoEmergencia']?['telefono'] ?? 'No disponible';

    return '''
🚨 *EMERGENCIA MÉDICA* 🚨

*Paciente:* $nombre
*Teléfono:* $telefono
*Ubicación:* $direccion

*📊 SIGNOS VITALES CRÍTICOS:*
• Pulso: $pulso bpm
• Frecuencia Cardíaca: $frecuenciaCardiaca bpm
• Oxigenación (SpO2): $spO2%
• Temperatura: $temperatura°C

*🩺 MOTIVO DE CONSULTA:*
$motivoConsulta

*📞 CONTACTO DE EMERGENCIA:*
$contactoEmergencia - $telefonoEmergencia

*⚠️ INFORMACIÓN IMPORTANTE:*
El paciente requiere atención médica URGENTE. Los signos vitales indican una situación de riesgo.

*📍 DATOS DE CONTACTO PARA EMERGENCIA:*
• Nombre: $nombre
• Teléfono: $telefono
• Dirección: $direccion

*🆘 POR FAVOR, PROPORCIONE AYUDA INMEDIATA*
''';
  }

  Future<void> _enviarWhatsAppEmergencia() async {
    setState(() {
      _enviandoMensaje = true;
    });

    try {
      String mensaje = _construirMensajeEmergencia();
      String telefonoEmergencia = '59179366846'; // Reemplaza con tu número de emergencia
      
      // Codificar el mensaje para URL
      String mensajeCodificado = Uri.encodeComponent(mensaje);
      
      String url = 'https://wa.me/$telefonoEmergencia?text=$mensajeCodificado';
      
      // Usar launchUrl con mode para forzar el navegador externo
      if (await canLaunchUrl(Uri.parse(url))) {
        await launchUrl(
          Uri.parse(url),
          mode: LaunchMode.externalApplication, // Esto fuerza a abrir en la app externa
        );
      } else {
        // Si no puede abrir WhatsApp, intentar abrir en el navegador
        String webUrl = 'https://web.whatsapp.com/send?phone=$telefonoEmergencia&text=$mensajeCodificado';
        if (await canLaunchUrl(Uri.parse(webUrl))) {
          await launchUrl(
            Uri.parse(webUrl),
            mode: LaunchMode.externalApplication,
          );
        } else {
          throw 'No se pudo abrir WhatsApp. Por favor, instala WhatsApp o usa la versión web.';
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al enviar mensaje: $e'),
            backgroundColor: Colors.red,
            duration: Duration(seconds: 5),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _enviandoMensaje = false;
        });
      }
    }
  }

  void _mostrarDialogoConfirmacion() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.warning, color: Colors.red, size: 30),
              SizedBox(width: 10),
              Flexible(
                child: Text(
                  '¡EMERGENCIA MÉDICA!',
                  style: TextStyle(fontSize: 18),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '¿Estás seguro de que necesitas ayuda médica de emergencia?',
                style: TextStyle(fontSize: 16),
              ),
              SizedBox(height: 10),
              Text(
                'Se enviará un mensaje de WhatsApp con tus datos médicos críticos.',
                style: TextStyle(fontSize: 14, color: Colors.red),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text('Cancelar', style: TextStyle(color: Colors.grey)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                Navigator.pop(context);
                _enviarWhatsAppEmergencia();
              },
              child: Text('ENVIAR EMERGENCIA'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Botón de Emergencia',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.red,
        iconTheme: IconThemeData(color: Colors.white),
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFFFFE0E0), Color(0xFFFFCDD2)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Icono de advertencia
                Icon(
                  Icons.warning_amber_rounded,
                  color: Colors.red,
                  size: 80,
                ),
                SizedBox(height: 20),
                
                // Título principal
                Text(
                  'BOTÓN DE EMERGENCIA',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.red,
                  ),
                  textAlign: TextAlign.center,
                ),
                SizedBox(height: 10),
                
                // Descripción
                Text(
                  'Usa este botón SOLO en caso de emergencia médica real. Se enviará automáticamente un mensaje con tus datos críticos.',
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.red[800],
                  ),
                  textAlign: TextAlign.center,
                ),
                SizedBox(height: 30),
                
                // Información del paciente
                if (!isLoading && userData.isNotEmpty)
                  Card(
                    color: Colors.white,
                    elevation: 4,
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Tus datos médicos:',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                              color: Colors.red,
                            ),
                          ),
                          SizedBox(height: 10),
                          _buildDatoEmergencia('Nombre', userData['nombre']),
                          _buildDatoEmergencia('Teléfono', userData['telefono']),
                          _buildDatoEmergencia('Motivo consulta', 
                            userData['historialClinico']?['motivoConsulta']),
                          _buildDatoEmergencia('Frecuencia cardíaca', 
                            userData['telemedicinaIoT']?['registroFC_Calibrada']),
                          _buildDatoEmergencia('Oxigenación', 
                            userData['telemedicinaIoT']?['registroSpO2']),
                        ],
                      ),
                    ),
                  ),
                
                Spacer(),
                
                // Botón de emergencia grande - CORREGIDO
                Container(
                  width: double.infinity,
                  height: 80,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                      elevation: 8,
                      shadowColor: Colors.red.withOpacity(0.5),
                    ),
                    onPressed: _enviandoMensaje ? null : _mostrarDialogoConfirmacion,
                    child: _enviandoMensaje
                        ? Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              CircularProgressIndicator(color: Colors.white),
                              SizedBox(height: 8),
                              Flexible(
                                child: Text(
                                  'ENVIANDO...',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                  textAlign: TextAlign.center,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          )
                        : Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.emergency, size: 30),
                              SizedBox(height: 5),
                              Flexible(
                                child: Text(
                                  'EMERGENCIA',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                  textAlign: TextAlign.center,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                  ),
                ),
                
                SizedBox(height: 20),
                
                // Información adicional
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20.0),
                  child: Text(
                    '⚠️ Este mensaje se enviará a los contactos de emergencia configurados',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.red[700],
                      fontStyle: FontStyle.italic,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDatoEmergencia(String label, dynamic value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$label: ',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          Expanded(
            child: Text(
              value?.toString() ?? 'No disponible',
              style: TextStyle(color: Colors.grey[700]),
            ),
          ),
        ],
      ),
    );
  }
}