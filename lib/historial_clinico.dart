  import 'package:flutter/material.dart';
  import 'package:firebase_database/firebase_database.dart';
  import 'package:firebase_auth/firebase_auth.dart';
  import 'package:open_file/open_file.dart';
  import 'package:pdf/pdf.dart';
  import 'package:pdf/widgets.dart' as pw;
  import 'package:path_provider/path_provider.dart';
  import 'dart:io';
  import 'package:printing/printing.dart';
  import 'package:http/http.dart' as http;
  import 'dart:convert';
  import 'package:intl/intl.dart';
  import 'personal_data_screen.dart';

  String stripAccents(String text) {
    const withAccents = 'áÁéÉíÍóÓúÚñÑ';
    const withoutAccents = 'aAeEiIoOuUnN';
    for (var i = 0; i < withAccents.length; i++) {
      text = text.replaceAll(withAccents[i], withoutAccents[i]);
    }
    return text;
  }

  class HistorialClinicoScreen extends StatefulWidget {
    const HistorialClinicoScreen({super.key});

    @override
    _HistorialClinicoScreenState createState() => _HistorialClinicoScreenState();
  }

  class _HistorialClinicoScreenState extends State<HistorialClinicoScreen> {
    final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

    final DatabaseReference _ref = FirebaseDatabase.instance.ref();
    Map<String, dynamic> userData = {};
    bool isLoading = true;
    bool isGeneratingDiagnosis = false;
    String aiDiagnosis = "Diagnóstico no disponible en este momento";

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

    @override
    Widget build(BuildContext context) {
      return Scaffold(
        key: _scaffoldKey,
        appBar: AppBar(
          title: Text('Mi Historial Clínico', style: TextStyle(color: Colors.white)),
          backgroundColor: Color(0xFF00AEEF),
          iconTheme: IconThemeData(color: Colors.white),
        ),
        body: isLoading
            ? Center(child: CircularProgressIndicator())
            : userData.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.medical_services, size: 64, color: Colors.grey),
                        SizedBox(height: 16),
                        Text(
                          'No tienes datos médicos registrados',
                          style: TextStyle(fontSize: 18, color: Colors.grey),
                        ),
                        SizedBox(height: 8),
                        Text(
                          'Completa tus datos personales primero',
                          style: TextStyle(fontSize: 14, color: Colors.grey),
                        ),
                        SizedBox(height: 20),
                        ElevatedButton(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(builder: (context) => PersonalDataScreen()),
                            );
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Color(0xFF00AEEF),
                            padding: EdgeInsets.symmetric(horizontal: 30, vertical: 15),
                          ),
                          child: Text(
                            'Ingresar Datos Personales',
                            style: TextStyle(color: Colors.white),
                          ),
                        ),
                      ],
                    ),
                  )
                : Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Color(0xFFB2EBF2), Color(0xFFE0F7FA)],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      ),
                    ),
                    child: SafeArea(
                      child: SingleChildScrollView(
                        padding: EdgeInsets.symmetric(horizontal: 20, vertical: 30),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _sectionTitle('Mi Historial Clínico'),
                            _sectionSubtitle(
                              'Aquí puedes revisar los detalles de tu consulta y antecedentes médicos.',
                            ),
                            SizedBox(height: 20),

                            _sectionTitle('Datos Personales Básicos'),
                            _buildReadOnlyField(
                              'Nombre completo',
                              userData['nombre'] ?? 'No disponible',
                            ),
                            _buildReadOnlyField(
                              'Fecha de nacimiento',
                              userData['fechaNacimiento'] ?? 'No disponible',
                            ),
                            _buildReadOnlyField(
                              'Sexo',
                              userData['sexo'] ?? 'No disponible',
                            ),
                            _buildReadOnlyField(
                              'Documento de identidad',
                              userData['documentoIdentidad'] ?? 'No disponible',
                            ),
                            _buildReadOnlyField(
                              'Procedencia',
                              userData['nacionalidad'] ?? 'No disponible',
                            ),
                            _buildReadOnlyField(
                              'Residencia',
                              userData['direccion'] ?? 'No disponible',
                            ),
                            _buildReadOnlyField(
                              'Teléfono',
                              userData['telefono'] ?? 'No disponible',
                            ),
                            _buildReadOnlyField(
                              'Correo',
                              userData['correo'] ?? 'No disponible',
                            ),
                            _buildReadOnlyField(
                              'Estado Civil',
                              userData['estadoCivil'] ?? 'No disponible',
                            ),
                            _buildReadOnlyField(
                              'Profesión',
                              userData['profesion'] ?? 'No disponible',
                            ),
                            _buildReadOnlyField(
                              'Nivel Educativo',
                              userData['nivelEducativo'] ?? 'No disponible',
                            ),

                            SizedBox(height: 20),
                            _sectionTitle('Contacto de Emergencia'),
                            _buildReadOnlyField(
                              'Nombre',
                              userData['contactoEmergencia']?['nombre'] ?? 'No disponible',
                            ),
                            _buildReadOnlyField(
                              'Relación',
                              userData['contactoEmergencia']?['relacion'] ?? 'No disponible',
                            ),
                            _buildReadOnlyField(
                              'Teléfono',
                              userData['contactoEmergencia']?['telefono'] ?? 'No disponible',
                            ),

                            SizedBox(height: 20),
                            _sectionTitle('Datos Antropométricos'),
                            _buildReadOnlyField(
                              'Peso',
                              '${userData['datosAntropometricos']?['peso'] ?? 'No disponible'} kg',
                            ),
                            _buildReadOnlyField(
                              'Altura',
                              '${userData['datosAntropometricos']?['altura'] ?? 'No disponible'} cm',
                            ),
                            _buildReadOnlyField(
                              'IMC',
                              userData['datosAntropometricos']?['imc'] ?? 'No disponible',
                            ),

                            SizedBox(height: 20),
                            _sectionTitle('Historial Clínico'),
                            _buildReadOnlyField(
                              'Motivo de consulta',
                              userData['historialClinico']?['motivoConsulta'] ?? 'No disponible',
                            ),

                            SizedBox(height: 20),
                            _sectionTitle('Telemedicina y IoT'),
                            _buildReadOnlyField(
                              'Pulso HW-827 (bpm)',
                              userData['telemedicinaIoT']?['registroPulsoHW827'] ?? 'No disponible',
                            ),
                            _buildReadOnlyField(
                              'Frecuencia Cardiaca (bpm)',
                              userData['telemedicinaIoT']?['registroFC_Calibrada'] ?? 'No disponible',
                            ),
                            _buildReadOnlyField(
                              'Registro SpO2',
                              userData['telemedicinaIoT']?['registroSpO2'] ?? 'No disponible',
                            ),
                            _buildReadOnlyField(
                              'Registro Temperatura',
                              userData['telemedicinaIoT']?['registroTemperatura'] ?? 'No disponible',
                            ),
                            _buildReadOnlyField(
                              'Fecha y hora de registro',
                              userData['telemedicinaIoT']?['fechaHoraRegistro'] ?? 'No disponible',
                            ),

                            SizedBox(height: 20),
                            _sectionTitle('Estilo de Vida'),
                            _buildReadOnlyField(
                              'Alimentación',
                              userData['estiloVida']?['alimentacion'] ?? 'No disponible',
                            ),
                            _buildReadOnlyField(
                              'Calidad del sueño',
                              userData['estiloVida']?['calidadSueno'] ?? 'No disponible',
                            ),

                            SizedBox(height: 40),
                            Center(
                              child: ElevatedButton.icon(
                                onPressed: isGeneratingDiagnosis ? null : _generatePDF,
                                icon: isGeneratingDiagnosis
                                    ? SizedBox(
                                        width: 20,
                                        height: 20,
                                        child: CircularProgressIndicator(
                                          color: Colors.white,
                                        ),
                                      )
                                    : Icon(Icons.picture_as_pdf),
                                label: Text(
                                  isGeneratingDiagnosis ? 'Generando PDF...' : 'Descargar en PDF',
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Color(0xFF00AEEF),
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 30,
                                    vertical: 15,
                                  ),
                                  textStyle: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
      );
    }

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
                          "Eres un asistente médico. Proporciona la siguiente información, dividida en subtítulos claros y el subtitulo en negrita y letra grande sin #: 1) Diagnóstico diferencial • Describe al menos tres posibles diagnósticos. • Indica a qué nivel de atención debe acudir el paciente: primer nivel (atención primaria/posta), segundo nivel (hospital general) o tercer nivel (hospital especializado) en la region donde reside 2) Estudios prioritarios • Señala qué pruebas o estudios son urgentes. • Para cada estudio, especifica en qué nivel de atención deben realizarse. 3) Medidas iniciales y medicamentos a tomar • Detalla el manejo inmediato y los fármacos recomendados. • Indica si estas medidas se pueden dar en primer nivel, segundo o tercer nivel. 4) Signos de alarma • Enumera los signos que obligan a buscar atención urgente en un hospital de mayor complejidad (segundo o tercer nivel). 5) Recomendaciones de medicina natural en el lugar de residencia • Sugiere al menos tres medidas que el paciente pueda implementar sin desplazarse a un centro de salud. La respuesta debe tener entre 200 y 500 palabras.",
                    },
                    {"role": "user", "content": userPrompt},
                  ],
                  "max_tokens": 1000,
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

    Widget _buildReadOnlyField(String label, dynamic value) {
      if (value is bool) {
        value = value ? 'Sí' : 'No';
      }

      return Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontFamily: 'Montserrat',
              ),
            ),
            SizedBox(height: 4),
            Container(
              width: double.infinity,
              padding: EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(color: Colors.black12),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                value ?? 'No disponible',
                style: TextStyle(fontSize: 15, fontFamily: 'Montserrat'),
              ),
            ),
          ],
        ),
      );
    }

    Widget _sectionTitle(String title) {
      return Padding(
        padding: const EdgeInsets.only(top: 10, bottom: 6),
        child: Text(
          title,
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            fontFamily: 'Montserrat',
            color: Color(0xFF007BFF),
          ),
        ),
      );
    }

    Widget _sectionSubtitle(String text) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Text(
          text,
          style: TextStyle(fontSize: 16, fontFamily: 'Montserrat'),
        ),
      );
    }

    Future<void> _generatePDF() async {
      setState(() {
        isGeneratingDiagnosis = true;
      });

      try {
        // Primero generar el diagnóstico
        final prompt = """
  Médico clínico: con base en los datos, da un diagnóstico preliminar.

  Edad: ${_calculateAge(userData['fechaNacimiento'])}, Sexo: ${userData['sexo'] ?? 'ND'}
  Motivo: ${userData['historialClinico']?['motivoConsulta'] ?? 'ND'}
  Síntomas: ${userData['historialClinico']?['sintomasAdicionales'] ?? 'ND'} (${userData['historialClinico']?['tiempoSintomas'] ?? 'ND'}, dolor: ${userData['historialClinico']?['gradoDolor'] ?? 'ND'})
  Antecedentes: ${userData['historialClinico']?['antecedentesRelevantes'] ?? 'ND'}
  FC: ${userData['telemedicinaIoT']?['registroFC_Calibrada'] ?? 'ND'}, SpO2: ${userData['telemedicinaIoT']?['registroSpO2'] ?? 'ND'}%, Temp: ${userData['telemedicinaIoT']?['registroTemperatura'] ?? 'ND'}°C

  Responde:
  1. Diagnóstico
  2. Estudios sugeridos
  3. Tratamiento
  """;

        aiDiagnosis = await getDiagnosis(prompt);

        if (aiDiagnosis.contains("Error") || aiDiagnosis.isEmpty) {
          aiDiagnosis = "No se pudo generar el diagnóstico automático. Consulte a su médico.";
        }

        final pdf = pw.Document();
        
        // Función auxiliar para crear secciones optimizada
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
          // Remover caracteres especiales como ###, **, etc.
          return text
              .replaceAll('###', '')
              .replaceAll('**', '')
              .replaceAll('#', '')
              .replaceAll('*', '')
              .trim();
        }

        // Función para formatear el diagnóstico en el mismo estilo
        List<pw.Widget> _buildDiagnosisSection() {
          // Limpiar el diagnóstico primero
          String cleanDiagnosis = _cleanDiagnosisText(aiDiagnosis);
          
          // Dividir el diagnóstico en líneas y crear campos individuales
          List<Map<String, String>> diagnosisFields = [];
          
          // Procesar el diagnóstico para dividirlo en secciones
          List<String> lines = cleanDiagnosis.split('\n');
          String currentSection = 'Diagnóstico Preliminar';
          String currentContent = '';
          
          for (String line in lines) {
            line = line.trim();
            if (line.isEmpty) continue;
            
            // Detectar si es un título/subtítulo (líneas cortas que podrían ser títulos)
            if (line.length < 60 && 
                (line.endsWith(':') || 
                line.contains('Diagnóstico') || 
                line.contains('Estudios') || 
                line.contains('Medidas') || 
                line.contains('Signos') || 
                line.contains('Recomendaciones') ||
                line.contains('1)') ||
                line.contains('2)') ||
                line.contains('3)') ||
                line.contains('4)') ||
                line.contains('5)'))) {
              // Si hay contenido previo, agregarlo como campo
              if (currentSection.isNotEmpty && currentContent.isNotEmpty) {
                diagnosisFields.add({
                  'label': currentSection,
                  'value': currentContent.trim()
                });
                currentContent = '';
              }
              currentSection = line;
            } else {
              // Es contenido normal
              currentContent += line + ' ';
            }
          }
          
          // Agregar el último contenido
          if (currentContent.isNotEmpty) {
            diagnosisFields.add({
              'label': currentSection,
              'value': currentContent.trim()
            });
          }
          
          // Si no se pudieron dividir las secciones, mostrar todo como un campo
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
                  {'label': 'Nombre completo', 'value': userData['nombre'] ?? 'No disponible'},
                  {'label': 'Fecha de nacimiento', 'value': userData['fechaNacimiento'] ?? 'No disponible'},
                  {'label': 'Edad', 'value': '${_calculateAge(userData['fechaNacimiento'])} años'},
                  {'label': 'Sexo', 'value': userData['sexo'] ?? 'No disponible'},
                  {'label': 'Documento de identidad', 'value': userData['documentoIdentidad'] ?? 'No disponible'},
                  {'label': 'Procedencia', 'value': userData['nacionalidad'] ?? 'No disponible'},
                  {'label': 'Residencia', 'value': userData['direccion'] ?? 'No disponible'},
                  {'label': 'Teléfono', 'value': userData['telefono'] ?? 'No disponible'},
                  {'label': 'Correo', 'value': userData['correo'] ?? 'No disponible'},
                  {'label': 'Estado Civil', 'value': userData['estadoCivil'] ?? 'No disponible'},
                  {'label': 'Profesión', 'value': userData['profesion'] ?? 'No disponible'},
                  {'label': 'Nivel Educativo', 'value': userData['nivelEducativo'] ?? 'No disponible'},
                ]),

                // Contacto de Emergencia
                _buildSection('Contacto de Emergencia', [
                  {'label': 'Nombre', 'value': userData['contactoEmergencia']?['nombre'] ?? 'No disponible'},
                  {'label': 'Relación', 'value': userData['contactoEmergencia']?['relacion'] ?? 'No disponible'},
                  {'label': 'Teléfono', 'value': userData['contactoEmergencia']?['telefono'] ?? 'No disponible'},
                ]),

                // Datos Antropométricos
                if (userData['datosAntropometricos'] != null)
                  _buildSection('Datos Antropométricos', [
                    {'label': 'Peso', 'value': '${userData['datosAntropometricos']?['peso'] ?? 'No disponible'} kg'},
                    {'label': 'Altura', 'value': '${userData['datosAntropometricos']?['altura'] ?? 'No disponible'} cm'},
                    {'label': 'IMC', 'value': userData['datosAntropometricos']?['imc'] ?? 'No disponible'},
                  ]),

                // Historial Clínico
                if (userData['historialClinico'] != null)
                  _buildSection('Historial Clínico', [
                    {'label': 'Motivo de consulta', 'value': userData['historialClinico']?['motivoConsulta'] ?? 'No disponible'},
                  ]),

                // Telemedicina
                _buildSection('Telemedicina y IoT', [
                  {'label': 'Pulso HW-827 (bpm)', 'value': userData['telemedicinaIoT']?['registroPulsoHW827'] ?? 'No disponible'},
                  {'label': 'Frecuencia Cardiaca (bpm)', 'value': userData['telemedicinaIoT']?['registroFC_Calibrada'] ?? 'No disponible'},
                  {'label': 'Registro SpO2', 'value': userData['telemedicinaIoT']?['registroSpO2'] ?? 'No disponible'},
                  {'label': 'Registro Temperatura', 'value': userData['telemedicinaIoT']?['registroTemperatura'] ?? 'No disponible'},
                  {'label': 'Fecha y hora de registro', 'value': userData['telemedicinaIoT']?['fechaHoraRegistro'] ?? 'No disponible'},
                ]),

                // Estilo de Vida
                _buildSection('Estilo de Vida', [
                  {'label': 'Alimentación', 'value': userData['estiloVida']?['alimentacion'] ?? 'No disponible'},
                  {'label': 'Calidad del sueño', 'value': userData['estiloVida']?['calidadSueno'] ?? 'No disponible'},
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

        final output = await getTemporaryDirectory();
        final file = File('${output.path}/historial_clinico_${DateTime.now().millisecondsSinceEpoch}.pdf');
        await file.writeAsBytes(await pdf.save());

        // Compartir el PDF
        await Printing.sharePdf(
          bytes: await pdf.save(),
          filename: 'historial_clinico.pdf',
        );
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('PDF generado exitosamente')),
        );
      } catch (e) {
        print('Error al generar PDF: $e');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al generar PDF: $e')),
        );
      } finally {
        setState(() {
          isGeneratingDiagnosis = false;
        });
      }
    }
  }