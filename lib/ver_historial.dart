import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:pdf/pdf.dart';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:open_file/open_file.dart';
import 'package:intl/intl.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

String stripAccents(String text) {
  const withAccents = 'áÁéÉíÍóÓúÚñÑ';
  const withoutAccents = 'aAeEiIoOuUnN';
  for (var i = 0; i < withAccents.length; i++) {
    text = text.replaceAll(withAccents[i], withoutAccents[i]);
  }
  return text;
}

class VerHistorialScreen extends StatefulWidget {
  const VerHistorialScreen({super.key});

  @override
  _VerHistorialScreenState createState() => _VerHistorialScreenState();
}

class _VerHistorialScreenState extends State<VerHistorialScreen> {
  final DatabaseReference _pacientesRef = FirebaseDatabase.instance.ref().child('Pacientes');
  final DatabaseReference _pdfsRef = FirebaseDatabase.instance.ref().child('PDFs');
  List<Map<String, dynamic>> items = [];
  bool isLoading = true;
  String userRole = 'usuario';

  @override
  void initState() {
    super.initState();
    _loadUserRole();
  }

  Future<void> _loadUserRole() async {
    try {
      User? user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        String uid = user.uid;
        DatabaseReference userRef = FirebaseDatabase.instance.ref().child('usuarios').child(uid);
        DatabaseEvent event = await userRef.once();
        
        if (event.snapshot.exists) {
          Map<dynamic, dynamic> userData = event.snapshot.value as Map<dynamic, dynamic>;
          setState(() {
            userRole = userData['rol'] ?? 'usuario';
          });
        }
      }
      await _cargarDatos();
    } catch (e) {
      print('Error al cargar rol: $e');
      setState(() {
        isLoading = false;
      });
    }
  }

  Future<void> _cargarDatos() async {
    try {
      if (userRole == 'administrador') {
        await _cargarPacientes();
      } else {
        await _cargarDatosUsuario();
      }
    } catch (e) {
      print('Error al cargar datos: $e');
      setState(() {
        isLoading = false;
      });
    }
  }

  Future<void> _cargarPacientes() async {
    try {
      DatabaseEvent event = await _pacientesRef.once();
      DataSnapshot snapshot = event.snapshot;

      if (snapshot.exists) {
        Map<dynamic, dynamic> values = snapshot.value as Map<dynamic, dynamic>;
        List<Map<String, dynamic>> listaPacientes = [];

        values.forEach((key, value) {
          if (value is Map) {
            Map<String, dynamic> pacienteData = Map<String, dynamic>.from(value);
            pacienteData['uid'] = key;
            pacienteData['tipo'] = 'paciente';
            listaPacientes.add(pacienteData);
          }
        });

        setState(() {
          items = listaPacientes;
          isLoading = false;
        });
      } else {
        setState(() {
          isLoading = false;
        });
      }
    } catch (e) {
      print('Error al cargar pacientes: $e');
      setState(() {
        isLoading = false;
      });
    }
  }

  Future<void> _cargarDatosUsuario() async {
    try {
      User? user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        String uid = user.uid;
        
        DatabaseReference userRef = _pacientesRef.child(uid);
        DatabaseEvent event = await userRef.once();
        DataSnapshot snapshot = event.snapshot;

        if (snapshot.exists) {
          Map<String, dynamic> pacienteData = Map<String, dynamic>.from(
            snapshot.value as Map,
          );
          pacienteData['uid'] = uid;
          pacienteData['tipo'] = 'paciente';
          
          setState(() {
            items = [pacienteData];
            isLoading = false;
          });
        } else {
          await _cargarPDFsUsuario();
        }
      }
    } catch (e) {
      print('Error al cargar datos usuario: $e');
      setState(() {
        isLoading = false;
      });
    }
  }

  Future<void> _cargarPDFsUsuario() async {
    try {
      User? user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        String uid = user.uid;
        
        DatabaseEvent event = await _pdfsRef.orderByChild('usuarioId').equalTo(uid).once();
        DataSnapshot snapshot = event.snapshot;

        if (snapshot.exists) {
          Map<dynamic, dynamic> values = snapshot.value as Map<dynamic, dynamic>;
          List<Map<String, dynamic>> listaPDFs = [];

          values.forEach((key, value) {
            if (value is Map) {
              Map<String, dynamic> pdfData = Map<String, dynamic>.from(value);
              pdfData['id'] = key;
              pdfData['tipo'] = 'pdf';
              listaPDFs.add(pdfData);
            }
          });

          // Ordenar por fecha de descarga (más reciente primero)
          listaPDFs.sort((a, b) => (b['fechaDescarga'] ?? '').compareTo(a['fechaDescarga'] ?? ''));

          setState(() {
            items = listaPDFs;
            isLoading = false;
          });
        } else {
          setState(() {
            isLoading = false;
          });
        }
      }
    } catch (e) {
      print('Error al cargar PDFs: $e');
      setState(() {
        isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          userRole == 'administrador' ? 'Historiales Clínicos' : 'Mi Historial Clínico',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        backgroundColor: Color(0xFF00AEEF),
        iconTheme: IconThemeData(color: Colors.white),
        centerTitle: true,
        actions: [
          // Botón de actualizar para ambos roles
          IconButton(
            icon: Icon(Icons.refresh),
            onPressed: _cargarDatos,
            tooltip: 'Actualizar lista',
          ),
          // Botón de historial de PDFs para ambos roles
          IconButton(
            icon: Icon(Icons.history),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => HistorialPDFsScreen(userRole: userRole),
                ),
              );
            },
            tooltip: 'Ver historial de PDFs',
          ),
        ],
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFFB2EBF2), Color(0xFFE0F7FA)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: isLoading
            ? Center(child: CircularProgressIndicator())
            : items.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          userRole == 'administrador' 
                            ? Icons.medical_services 
                            : Icons.medical_information,
                          size: 64, 
                          color: Colors.grey
                        ),
                        SizedBox(height: 16),
                        Text(
                          userRole == 'administrador' 
                            ? 'No hay pacientes registrados'
                            : 'No tienes datos médicos registrados',
                          style: TextStyle(fontSize: 18, color: Colors.grey),
                        ),
                        if (userRole == 'usuario') ...[
                          SizedBox(height: 8),
                          Text(
                            'Completa tus datos personales para ver tu historial',
                            style: TextStyle(fontSize: 14, color: Colors.grey),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: EdgeInsets.all(20),
                    itemCount: items.length,
                    itemBuilder: (context, index) {
                      final item = items[index];
                      final bool esPDF = item['tipo'] == 'pdf';
                      
                      return Card(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 4,
                        margin: EdgeInsets.only(bottom: 20),
                        child: ListTile(
                          leading: Icon(
                            esPDF ? Icons.picture_as_pdf : Icons.person,
                            color: Color(0xFF00AEEF),
                            size: 32,
                          ),
                          title: Text(
                            esPDF 
                              ? item['nombreArchivo'] ?? 'PDF sin nombre'
                              : item['nombre'] ?? 'Nombre no disponible',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontFamily: 'Montserrat',
                            ),
                          ),
                          subtitle: Text(
                            esPDF
                              ? 'Descargado: ${_formatearFecha(item['fechaDescarga'])}'
                              : 'CI: ${item['documentoIdentidad'] ?? 'No especificado'}',
                          ),
                          trailing: Icon(
                            Icons.arrow_forward_ios,
                            color: Color(0xFF00AEEF),
                          ),
                          onTap: () {
                            if (esPDF) {
                              _verInformacionPDF(context, item);
                            } else {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => DetalleHistorialScreen(
                                    pacienteData: item,
                                    userRole: userRole,
                                  ),
                                ),
                              );
                            }
                          },
                        ),
                      );
                    },
                  ),
      ),
    );
  }

  String _formatearFecha(String? fechaISO) {
    if (fechaISO == null) return 'Fecha no disponible';
    try {
      DateTime fecha = DateTime.parse(fechaISO);
      return DateFormat('dd/MM/yyyy HH:mm').format(fecha);
    } catch (e) {
      return fechaISO;
    }
  }

  void _verInformacionPDF(BuildContext context, Map<String, dynamic> pdfData) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Información del PDF'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _infoRow('Nombre:', pdfData['nombreArchivo'] ?? 'No disponible'),
              _infoRow('Fecha:', _formatearFecha(pdfData['fechaDescarga'])),
              _infoRow('Tamaño:', pdfData['tamaño'] ?? 'No disponible'),
              _infoRow('Tipo:', pdfData['tipoDocumento'] ?? 'Historial Médico'),
              if (pdfData['pacienteNombre'] != null)
                _infoRow('Paciente:', pdfData['pacienteNombre']),
              if (pdfData['descripcion'] != null)
                _infoRow('Descripción:', pdfData['descripcion']),
              if (pdfData['generadoPor'] != null)
                _infoRow('Generado por:', pdfData['generadoPor']),
              SizedBox(height: 10),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cerrar'),
          ),
        ],
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          SizedBox(width: 8),
          Expanded(
            child: Text(value),
          ),
        ],
      ),
    );
  }
}

class HistorialPDFsScreen extends StatefulWidget {
  final String userRole;

  const HistorialPDFsScreen({super.key, required this.userRole});

  @override
  _HistorialPDFsScreenState createState() => _HistorialPDFsScreenState();
}

class _HistorialPDFsScreenState extends State<HistorialPDFsScreen> {
  final DatabaseReference _pdfsRef = FirebaseDatabase.instance.ref().child('PDFs');
  List<Map<String, dynamic>> pdfs = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _cargarHistorialPDFs();
  }

  Future<void> _cargarHistorialPDFs() async {
    try {
      if (widget.userRole == 'administrador') {
        // Administrador ve todos los PDFs
        await _cargarTodosLosPDFs();
      } else {
        // Usuario ve solo sus PDFs
        await _cargarPDFsUsuario();
      }
    } catch (e) {
      print('Error al cargar historial de PDFs: $e');
      setState(() {
        isLoading = false;
      });
    }
  }

  Future<void> _cargarTodosLosPDFs() async {
    try {
      DatabaseEvent event = await _pdfsRef.once();
      DataSnapshot snapshot = event.snapshot;

      if (snapshot.exists) {
        Map<dynamic, dynamic> values = snapshot.value as Map<dynamic, dynamic>;
        List<Map<String, dynamic>> listaPDFs = [];

        values.forEach((key, value) {
          if (value is Map) {
            Map<String, dynamic> pdfData = Map<String, dynamic>.from(value);
            pdfData['id'] = key;
            listaPDFs.add(pdfData);
          }
        });

        // Ordenar por fecha de descarga (más reciente primero)
        listaPDFs.sort((a, b) => (b['fechaDescarga'] ?? '').compareTo(a['fechaDescarga'] ?? ''));

        setState(() {
          pdfs = listaPDFs;
          isLoading = false;
        });
      } else {
        setState(() {
          isLoading = false;
        });
      }
    } catch (e) {
      print('Error al cargar todos los PDFs: $e');
      setState(() {
        isLoading = false;
      });
    }
  }

  Future<void> _cargarPDFsUsuario() async {
    try {
      User? user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        String uid = user.uid;
        
        DatabaseEvent event = await _pdfsRef.orderByChild('usuarioId').equalTo(uid).once();
        DataSnapshot snapshot = event.snapshot;

        if (snapshot.exists) {
          Map<dynamic, dynamic> values = snapshot.value as Map<dynamic, dynamic>;
          List<Map<String, dynamic>> listaPDFs = [];

          values.forEach((key, value) {
            if (value is Map) {
              Map<String, dynamic> pdfData = Map<String, dynamic>.from(value);
              pdfData['id'] = key;
              listaPDFs.add(pdfData);
            }
          });

          // Ordenar por fecha de descarga (más reciente primero)
          listaPDFs.sort((a, b) => (b['fechaDescarga'] ?? '').compareTo(a['fechaDescarga'] ?? ''));

          setState(() {
            pdfs = listaPDFs;
            isLoading = false;
          });
        } else {
          setState(() {
            isLoading = false;
          });
        }
      }
    } catch (e) {
      print('Error al cargar PDFs de usuario: $e');
      setState(() {
        isLoading = false;
      });
    }
  }

  String _formatearFecha(String? fechaISO) {
    if (fechaISO == null) return 'Fecha no disponible';
    try {
      DateTime fecha = DateTime.parse(fechaISO);
      return DateFormat('dd/MM/yyyy HH:mm').format(fecha);
    } catch (e) {
      return fechaISO;
    }
  }

  void _eliminarPDF(String pdfId) async {
    try {
      await _pdfsRef.child(pdfId).remove();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('PDF eliminado del historial')),
      );
      _cargarHistorialPDFs(); // Recargar la lista
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error al eliminar PDF: $e')),
      );
    }
  }

  void _mostrarOpcionesPDF(Map<String, dynamic> pdf) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Opciones del PDF'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('¿Qué deseas hacer con este PDF?'),
            SizedBox(height: 10),
            Text(
              pdf['nombreArchivo'] ?? 'PDF sin nombre',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancelar'),
          ),
          if (widget.userRole == 'administrador')
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                _eliminarPDF(pdf['id']);
              },
              child: Text(
                'Eliminar',
                style: TextStyle(color: Colors.red),
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.userRole == 'administrador' 
            ? 'Historial General de PDFs' 
            : 'Mis PDFs Descargados',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        backgroundColor: Color(0xFF00AEEF),
        iconTheme: IconThemeData(color: Colors.white),
        centerTitle: true,
        actions: [
          IconButton(
            icon: Icon(Icons.refresh),
            onPressed: _cargarHistorialPDFs,
            tooltip: 'Actualizar historial',
          ),
        ],
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFFB2EBF2), Color(0xFFE0F7FA)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: isLoading
            ? Center(child: CircularProgressIndicator())
            : pdfs.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.picture_as_pdf, size: 64, color: Colors.grey),
                        SizedBox(height: 16),
                        Text(
                          widget.userRole == 'administrador'
                            ? 'No hay PDFs en el sistema'
                            : 'No tienes PDFs descargados',
                          style: TextStyle(fontSize: 18, color: Colors.grey),
                        ),
                        SizedBox(height: 8),
                        Text(
                          widget.userRole == 'administrador'
                            ? 'Los PDFs aparecerán aquí cuando los usuarios los descarguen'
                            : 'Los PDFs aparecerán aquí después de descargarlos',
                          style: TextStyle(fontSize: 14, color: Colors.grey),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  )
                : Column(
                    children: [
                      // Estadísticas para administrador
                      if (widget.userRole == 'administrador')
                        Container(
                          width: double.infinity,
                          padding: EdgeInsets.all(16),
                          margin: EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black12,
                                blurRadius: 4,
                                offset: Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Column(
                            children: [
                              Text(
                                'Resumen de PDFs',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF00AEEF),
                                ),
                              ),
                              SizedBox(height: 8),
                              Text(
                                'Total de PDFs en el sistema: ${pdfs.length}',
                                style: TextStyle(fontSize: 16),
                              ),
                            ],
                          ),
                        ),
                      Expanded(
                        child: ListView.builder(
                          padding: EdgeInsets.all(16),
                          itemCount: pdfs.length,
                          itemBuilder: (context, index) {
                            final pdf = pdfs[index];
                            return Card(
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              elevation: 4,
                              margin: EdgeInsets.only(bottom: 16),
                              child: Padding(
                                padding: EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Icon(Icons.picture_as_pdf, color: Color(0xFF00AEEF), size: 24),
                                        SizedBox(width: 12),
                                        Expanded(
                                          child: Text(
                                            pdf['nombreArchivo'] ?? 'PDF sin nombre',
                                            style: TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 16,
                                              fontFamily: 'Montserrat',
                                            ),
                                          ),
                                        ),
                                        if (widget.userRole == 'administrador')
                                          IconButton(
                                            icon: Icon(Icons.more_vert, color: Colors.grey),
                                            onPressed: () => _mostrarOpcionesPDF(pdf),
                                            tooltip: 'Opciones',
                                          ),
                                      ],
                                    ),
                                    SizedBox(height: 12),
                                    _buildInfoRow('Fecha de descarga:', _formatearFecha(pdf['fechaDescarga'])),
                                    _buildInfoRow('Tamaño:', pdf['tamaño'] ?? 'No disponible'),
                                    _buildInfoRow('Tipo:', pdf['tipoDocumento'] ?? 'Historial Médico'),
                                    if (pdf['pacienteNombre'] != null)
                                      _buildInfoRow('Paciente:', pdf['pacienteNombre']),
                                    if (pdf['generadoPor'] != null)
                                      _buildInfoRow('Generado por:', pdf['generadoPor']),
                                    if (pdf['descripcion'] != null)
                                      _buildInfoRow('Descripción:', pdf['descripcion']),
                                    SizedBox(height: 8),
                                    Container(
                                      width: double.infinity,
                                      height: 1,
                                      color: Colors.grey[300],
                                    ),
                                    SizedBox(height: 8),
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            'ID: ${pdf['id']}',
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: Colors.grey,
                                              fontFamily: 'Monospace',
                                            ),
                                          ),
                                        ),
                                        if (widget.userRole == 'administrador')
                                          Text(
                                            'Usuario: ${pdf['usuarioId']?.substring(0, 8) ?? 'N/A'}...',
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: Colors.grey,
                                            ),
                                          ),
                                      ],
                                    ),
                                  ],
                                ),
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

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontWeight: FontWeight.w500,
              color: Colors.grey[700],
              fontSize: 14,
            ),
          ),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontSize: 14,
                color: Colors.black87,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class DetalleHistorialScreen extends StatefulWidget {
  final Map<String, dynamic> pacienteData;
  final String userRole;

  const DetalleHistorialScreen({
    super.key, 
    required this.pacienteData,
    required this.userRole,
  });

  @override
  _DetalleHistorialScreenState createState() => _DetalleHistorialScreenState();
}

class _DetalleHistorialScreenState extends State<DetalleHistorialScreen> {
  bool _generandoPDF = false;
  String _aiDiagnosis = "Diagnóstico no disponible en este momento";

  // Función para obtener diagnóstico de OpenAI
  Future<String> getDiagnosis(String userPrompt) async {
    const apiKey = 'SIN_API_KEY';
    final url = Uri.parse('https://api.openai.com/v1/chat/completions');

    int retries = 3;
    int backoffDelay = 2;

    for (int attempt = 0; attempt < retries; attempt++) {
      try {
        final response = await http
            .post(
              url,
              headers: {
                'Content-Type': 'application/json',
                'Authorization': 'Bearer $apiKey',
              },
              body: jsonEncode({
                "model": "gpt-3.5-turbo-16k",
                "messages": [
                  {
                    "role": "system",
                    "content":
                        "Eres un asistente médico. Proporciona un diagnóstico preliminar basado en los datos del paciente. Sé conciso y profesional.",
                  },
                  {"role": "user", "content": userPrompt},
                ],
                "max_tokens": 500,
              }),
            )
            .timeout(Duration(seconds: 30));

        if (response.statusCode == 200) {
          final raw = utf8.decode(response.bodyBytes);
          final data = jsonDecode(raw);
          final aiText = data['choices'][0]['message']['content'] as String;
          return stripAccents(aiText);
        } else if (response.statusCode == 429) {
          print("Límite de tasa alcanzado. Reintentando en $backoffDelay segundos...");
          await Future.delayed(Duration(seconds: backoffDelay));
          backoffDelay *= 2;
        } else {
          return "Error en la API: ${response.statusCode}";
        }
      } catch (e) {
        if (e.toString().contains('TimeoutException')) {
          return "Error al conectar con el servicio: Timeout, intente nuevamente.";
        } else {
          return "Error al conectar con el servicio: ${e.toString()}";
        }
      }
    }

    return "No se pudo completar la solicitud después de varios intentos.";
  }

  int _calculateAge(String? birthDate) {
    if (birthDate == null || birthDate.isEmpty) return 0;

    try {
      final dateParts = birthDate.split('-');
      final birthYear = int.parse(dateParts[0]);
      final birthMonth = int.parse(dateParts[1]);
      final birthDay = int.parse(dateParts[2]);

      final now = DateTime.now();
      final birth = DateTime(birthYear, birthMonth, birthDay);

      int age = now.year - birth.year;
      if (now.month < birth.month || (now.month == birth.month && now.day < birth.day)) {
        age--;
      }
      return age;
    } catch (e) {
      return 0;
    }
  }

  Future<void> _generarPDF() async {
    try {
      setState(() {
        _generandoPDF = true;
      });

      // Primero generar el diagnóstico
      final prompt = """
Médico clínico: con base en los datos, da un diagnóstico preliminar.

Edad: ${_calculateAge(widget.pacienteData['fechaNacimiento'])}, Sexo: ${widget.pacienteData['sexo'] ?? 'ND'}
Motivo: ${widget.pacienteData['historialClinico']?['motivoConsulta'] ?? 'ND'}
Síntomas: ${widget.pacienteData['historialClinico']?['sintomasAdicionales'] ?? 'ND'} (${widget.pacienteData['historialClinico']?['tiempoSintomas'] ?? 'ND'}, dolor: ${widget.pacienteData['historialClinico']?['gradoDolor'] ?? 'ND'})
Antecedentes: ${widget.pacienteData['historialClinico']?['antecedentesRelevantes'] ?? 'ND'}
FC: ${widget.pacienteData['telemedicinaIoT']?['registroFC_Calibrada'] ?? 'ND'}, SpO2: ${widget.pacienteData['telemedicinaIoT']?['registroSpO2'] ?? 'ND'}%, Temp: ${widget.pacienteData['telemedicinaIoT']?['registroTemperatura'] ?? 'ND'}°C

Responde:
1. Diagnóstico preliminar
2. Estudios sugeridos
3. Recomendaciones
""";

      _aiDiagnosis = await getDiagnosis(prompt);

      if (_aiDiagnosis.contains("Error") || _aiDiagnosis.isEmpty) {
        _aiDiagnosis = "No se pudo generar el diagnóstico automático. Consulte a su médico.";
      }

      final pdf = pw.Document();

      // Función auxiliar para crear secciones
      pw.Widget _buildSection(String title, List<Map<String, String>> fields) {
        return pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.SizedBox(height: 8),
            pw.Text(
              title,
              style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold),
            ),
            pw.SizedBox(height: 4),
            ...fields.map(
              (field) => pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Expanded(
                    flex: 2,
                    child: pw.Text(
                      '${field['label']}:',
                      style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10),
                    ),
                  ),
                  pw.Expanded(
                    flex: 3,
                    child: pw.Text(
                      '${field['value']}',
                      style: pw.TextStyle(fontSize: 10),
                    ),
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 8),
          ],
        );
      }

      // Función para limpiar y formatear el diagnóstico
      String _cleanDiagnosisText(String text) {
        return text
            .replaceAll('###', '')
            .replaceAll('**', '')
            .replaceAll('#', '')
            .replaceAll('*', '')
            .trim();
      }

      // Función para formatear el diagnóstico en el mismo estilo
      List<pw.Widget> _buildDiagnosisSection() {
        String cleanDiagnosis = _cleanDiagnosisText(_aiDiagnosis);
        List<Map<String, String>> diagnosisFields = [];
        List<String> lines = cleanDiagnosis.split('\n');
        String currentSection = 'Diagnóstico Preliminar';
        String currentContent = '';
        
        for (String line in lines) {
          line = line.trim();
          if (line.isEmpty) continue;
          
          if (line.length < 60 && 
              (line.endsWith(':') || 
               line.contains('Diagnóstico') || 
               line.contains('Estudios') || 
               line.contains('Recomendaciones') ||
               line.contains('1)') ||
               line.contains('2)') ||
               line.contains('3)'))) {
            if (currentSection.isNotEmpty && currentContent.isNotEmpty) {
              diagnosisFields.add({
                'label': currentSection,
                'value': currentContent.trim()
              });
              currentContent = '';
            }
            currentSection = line;
          } else {
            currentContent += line + ' ';
          }
        }
        
        if (currentContent.isNotEmpty) {
          diagnosisFields.add({
            'label': currentSection,
            'value': currentContent.trim()
          });
        }
        
        if (diagnosisFields.isEmpty) {
          diagnosisFields.add({
            'label': 'Diagnóstico Preliminar',
            'value': cleanDiagnosis
          });
        }
        
        return [
          pw.SizedBox(height: 15),
          pw.Text(
            'Diagnóstico por IA',
            style: pw.TextStyle(
              fontSize: 16,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.SizedBox(height: 8),
          ...diagnosisFields.map(
            (field) => pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Expanded(
                  flex: 2,
                  child: pw.Text(
                    '${field['label']}:',
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10),
                  ),
                ),
                pw.Expanded(
                  flex: 3,
                  child: pw.Text(
                    '${field['value']}',
                    style: pw.TextStyle(fontSize: 10),
                  ),
                ),
              ],
            ),
          ),
        ];
      }
      pdf.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          margin: pw.EdgeInsets.all(20),
          build: (pw.Context context) {
            return [
              // Encabezado
              pw.Center(
                child: pw.Text(
                  'Historial Clínico del Paciente',
                  style: pw.TextStyle(
                    fontSize: 18,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ),
              pw.SizedBox(height: 15),
              
              // Datos Personales
              _buildSection('Datos Personales Básicos', [
                {'label': 'Nombre completo', 'value': widget.pacienteData['nombre'] ?? 'No disponible'},
                {'label': 'Fecha de nacimiento', 'value': widget.pacienteData['fechaNacimiento'] ?? 'No disponible'},
                {'label': 'Edad', 'value': '${_calculateAge(widget.pacienteData['fechaNacimiento'])} años'},
                {'label': 'Sexo', 'value': widget.pacienteData['sexo'] ?? 'No disponible'},
                {'label': 'Documento de identidad', 'value': widget.pacienteData['documentoIdentidad'] ?? 'No disponible'},
                {'label': 'Procedencia', 'value': widget.pacienteData['nacionalidad'] ?? 'No disponible'},
                {'label': 'Residencia', 'value': widget.pacienteData['direccion'] ?? 'No disponible'},
                {'label': 'Teléfono', 'value': widget.pacienteData['telefono'] ?? 'No disponible'},
                {'label': 'Correo', 'value': widget.pacienteData['correo'] ?? 'No disponible'},
                {'label': 'Estado Civil', 'value': widget.pacienteData['estadoCivil'] ?? 'No disponible'},
                {'label': 'Profesión', 'value': widget.pacienteData['profesion'] ?? 'No disponible'},
                {'label': 'Nivel Educativo', 'value': widget.pacienteData['nivelEducativo'] ?? 'No disponible'},
              ]),

              // Contacto de Emergencia
              if (widget.pacienteData['contactoEmergencia'] != null)
                _buildSection('Contacto de Emergencia', [
                  {'label': 'Nombre', 'value': widget.pacienteData['contactoEmergencia']?['nombre'] ?? 'No disponible'},
                  {'label': 'Relación', 'value': widget.pacienteData['contactoEmergencia']?['relacion'] ?? 'No disponible'},
                  {'label': 'Teléfono', 'value': widget.pacienteData['contactoEmergencia']?['telefono'] ?? 'No disponible'},
                ]),

              // Datos Antropométricos
              if (widget.pacienteData['datosAntropometricos'] != null)
                _buildSection('Datos Antropométricos', [
                  {'label': 'Peso', 'value': '${widget.pacienteData['datosAntropometricos']?['peso'] ?? 'No disponible'} kg'},
                  {'label': 'Altura', 'value': '${widget.pacienteData['datosAntropometricos']?['altura'] ?? 'No disponible'} cm'},
                  {'label': 'IMC', 'value': widget.pacienteData['datosAntropometricos']?['imc'] ?? 'No disponible'},
                ]),

              // Historial Clínico
              if (widget.pacienteData['historialClinico'] != null)
                _buildSection('Historial Clínico', [
                  {'label': 'Motivo de consulta', 'value': widget.pacienteData['historialClinico']?['motivoConsulta'] ?? 'No disponible'},
                ]),

              // Telemedicina
              if (widget.pacienteData['telemedicinaIoT'] != null)
                _buildSection('Telemedicina y IoT', [
                  {'label': 'Pulso HW-827 (bpm)', 'value': widget.pacienteData['telemedicinaIoT']?['registroPulsoHW827'] ?? 'No disponible'},
                  {'label': 'Frecuencia Cardiaca (bpm)', 'value': widget.pacienteData['telemedicinaIoT']?['registroFC_Calibrada'] ?? 'No disponible'},
                  {'label': 'Registro SpO2', 'value': widget.pacienteData['telemedicinaIoT']?['registroSpO2'] ?? 'No disponible'},
                  {'label': 'Registro Temperatura', 'value': widget.pacienteData['telemedicinaIoT']?['registroTemperatura'] ?? 'No disponible'},
                  {'label': 'Fecha y hora de registro', 'value': widget.pacienteData['telemedicinaIoT']?['fechaHoraRegistro'] ?? 'No disponible'},
                ]),

              // Estilo de Vida
              if (widget.pacienteData['estiloVida'] != null)
                _buildSection('Estilo de Vida', [
                  {'label': 'Alimentación', 'value': widget.pacienteData['estiloVida']?['alimentacion'] ?? 'No disponible'},
                  {'label': 'Calidad del sueño', 'value': widget.pacienteData['estiloVida']?['calidadSueno'] ?? 'No disponible'},
                ]),

              // Diagnóstico por IA con el mismo formato
              ..._buildDiagnosisSection(),

              // Fecha de generación
              pw.SizedBox(height: 15),
              pw.Center(
                child: pw.Text(
                  'Documento generado el: ${DateFormat('yyyy-MM-dd HH:mm').format(DateTime.now())}',
                  style: pw.TextStyle(
                    fontSize: 8,
                    fontStyle: pw.FontStyle.italic,
                  ),
                ),
              ),
            ];
          },
        ),
      );

      // Guardar PDF localmente
      final output = await getTemporaryDirectory();
      final file = File("${output.path}/historial_${widget.pacienteData['documentoIdentidad'] ?? 'paciente'}.pdf");
      await file.writeAsBytes(await pdf.save());

      // Guardar referencia en Firebase
      await _guardarPDFEnFirebase(file);

      setState(() {
        _generandoPDF = false;
      });

      await _mostrarOpcionesPDF(context, file);

    } catch (e) {
      setState(() {
        _generandoPDF = false;
      });
      _mostrarError('Error al generar PDF: $e');
    }
  }

  Future<void> _guardarPDFEnFirebase(File file) async {
    try {
      User? user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        Map<String, dynamic> pdfData = {
          'nombreArchivo': 'Historial_${widget.pacienteData['nombre'] ?? 'Paciente'}.pdf',
          'fechaDescarga': DateTime.now().toIso8601String(),
          'tamaño': '${file.lengthSync() ~/ 1024} KB',
          'pacienteId': widget.pacienteData['uid'],
          'pacienteNombre': widget.pacienteData['nombre'],
          'usuarioId': user.uid,
          'tipoDocumento': 'Historial Médico Completo',
          'descripcion': 'Historial médico completo del paciente incluyendo datos personales, antropométricos, clínicos y de telemedicina.',
          'generadoPor': widget.userRole == 'administrador' ? 'Administrador' : 'Usuario',
          'timestamp': ServerValue.timestamp,
        };

        final DatabaseReference _pdfsRef = FirebaseDatabase.instance.ref().child('PDFs');
        await _pdfsRef.push().set(pdfData);
      }
    } catch (e) {
      print('Error al guardar PDF en Firebase: $e');
    }
  }

  Future<void> _mostrarOpcionesPDF(BuildContext context, File file) async {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('PDF Generado'),
        content: Text('Historial médico de ${widget.pacienteData['nombre'] ?? 'paciente'} generado exitosamente. El registro se ha guardado en tu historial.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cerrar'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              await _abrirPDF(file);
            },
            child: Text('Abrir PDF'),
          ),
        ],
      ),
    );
  }

  Future<void> _abrirPDF(File file) async {
    try {
      await OpenFile.open(file.path);
    } catch (e) {
      _mostrarError('Error al abrir PDF: $e');
    }
  }

  void _mostrarError(String mensaje) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Error'),
        content: Text(mensaje),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Aceptar'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Detalle del Historial',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        backgroundColor: Color(0xFF00AEEF),
        iconTheme: IconThemeData(color: Colors.white),
        centerTitle: true,
        actions: [
          _generandoPDF
              ? Padding(
                  padding: EdgeInsets.all(8.0),
                  child: CircularProgressIndicator(color: Colors.white),
                )
              : IconButton(
                  icon: Icon(Icons.picture_as_pdf),
                  onPressed: _generarPDF,
                  tooltip: 'Generar PDF',
                ),
        ],
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFFB2EBF2), Color(0xFFE0F7FA)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: EdgeInsets.all(16),
              color: Colors.white.withOpacity(0.9),
              child: _generandoPDF
                  ? Center(
                      child: Column(
                        children: [
                          CircularProgressIndicator(),
                          SizedBox(height: 8),
                          Text('Generando PDF...'),
                        ],
                      ),
                    )
                  : ElevatedButton.icon(
                      onPressed: _generarPDF,
                      icon: Icon(Icons.download),
                      label: Text('DESCARGAR PDF DEL HISTORIAL'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Color(0xFF00AEEF),
                        foregroundColor: Colors.white,
                        padding: EdgeInsets.symmetric(vertical: 15),
                      ),
                    ),
            ),
            Expanded(
              child: ListView(
                padding: EdgeInsets.all(20),
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: _buildSecciones(),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildSecciones() {
    return [
      _seccion('Datos Personales Básicos', [
        'Nombre completo: ${widget.pacienteData['nombre'] ?? 'No disponible'}',
        'Fecha de nacimiento: ${widget.pacienteData['fechaNacimiento'] ?? 'No disponible'}',
        'Sexo biológico: ${widget.pacienteData['sexo'] ?? 'No disponible'}',
        'CI: ${widget.pacienteData['documentoIdentidad'] ?? 'No disponible'}',
        'Procedencia: ${widget.pacienteData['nacionalidad'] ?? 'No disponible'}',
        'Residencia: ${widget.pacienteData['direccion'] ?? 'No disponible'}',
        'Teléfono: ${widget.pacienteData['telefono'] ?? 'No disponible'}',
        'Correo: ${widget.pacienteData['correo'] ?? 'No disponible'}',
        'Estado civil: ${widget.pacienteData['estadoCivil'] ?? 'No disponible'}',
        'Profesión: ${widget.pacienteData['profesion'] ?? 'No disponible'}',
        'Nivel educativo: ${widget.pacienteData['nivelEducativo'] ?? 'No disponible'}',
      ]),

      if (widget.pacienteData['contactoEmergencia'] != null)
        _seccion('Contacto de Emergencia', [
          'Nombre: ${widget.pacienteData['contactoEmergencia']['nombre'] ?? 'No disponible'}',
          'Relación: ${widget.pacienteData['contactoEmergencia']['relacion'] ?? 'No disponible'}',
          'Teléfono: ${widget.pacienteData['contactoEmergencia']['telefono'] ?? 'No disponible'}',
        ]),

      if (widget.pacienteData['datosAntropometricos'] != null)
        _seccion('Datos Antropométricos', [
          'Peso: ${widget.pacienteData['datosAntropometricos']['peso'] ?? 'No disponible'}',
          'Altura: ${widget.pacienteData['datosAntropometricos']['altura'] ?? 'No disponible'}',
          'IMC: ${widget.pacienteData['datosAntropometricos']['imc'] ?? 'No disponible'}',
        ]),

      if (widget.pacienteData['historialClinico'] != null)
        _seccion('Historial Clínico', [
          'Motivo de consulta: ${widget.pacienteData['historialClinico']['motivoConsulta'] ?? 'No disponible'}',
        ]),

      if (widget.pacienteData['telemedicinaIoT'] != null)
        _seccion('Telemedicina y Monitoreo', [
          'FC calibrada: ${widget.pacienteData['telemedicinaIoT']['registroFC_Calibrada'] ?? 'No disponible'}',
          'Pulso HW-827: ${widget.pacienteData['telemedicinaIoT']['registroPulsoHW827'] ?? 'No disponible'}',
          'SpO₂: ${widget.pacienteData['telemedicinaIoT']['registroSpO2'] ?? 'No disponible'}',
          'Temperatura: ${widget.pacienteData['telemedicinaIoT']['registroTemperatura'] ?? 'No disponible'}',
          'Fecha y hora: ${widget.pacienteData['telemedicinaIoT']['fechaHoraRegistro'] ?? 'No disponible'}',
        ]),

      if (widget.pacienteData['estiloVida'] != null)
        _seccion('Estilo de Vida y Hábitos', [
          'Alimentación: ${widget.pacienteData['estiloVida']['alimentacion'] ?? 'No disponible'}',
          'Calidad del sueño: ${widget.pacienteData['estiloVida']['calidadSueno'] ?? 'No disponible'}',
        ]),
    ];
  }

  Widget _seccion(String titulo, List<String> contenidos) {
    return Card(
      margin: EdgeInsets.only(bottom: 20),
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              titulo,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Color(0xFF00AEEF),
                fontFamily: 'Montserrat',
              ),
            ),
            SizedBox(height: 10),
            ...contenidos.map(
              (texto) => Padding(
                padding: EdgeInsets.symmetric(vertical: 4),
                child: Text(
                  texto,
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.black87,
                    fontFamily: 'Montserrat',
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}