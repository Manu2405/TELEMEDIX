import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:intl/intl.dart';

class EditarDatosPersonalesScreen extends StatefulWidget {
  const EditarDatosPersonalesScreen({super.key});

  @override
  _EditarDatosPersonalesScreenState createState() =>
      _EditarDatosPersonalesScreenState();
}

class _EditarDatosPersonalesScreenState
    extends State<EditarDatosPersonalesScreen> {
  final _formKey = GlobalKey<FormState>();
  // Controladores para todos los campos
  TextEditingController nombreController = TextEditingController();
  TextEditingController ciController = TextEditingController();
  TextEditingController nacionalidadController = TextEditingController();
  TextEditingController direccionController = TextEditingController();
  TextEditingController telefonoController = TextEditingController();
  TextEditingController correoController = TextEditingController();
  TextEditingController estadoCivilController = TextEditingController();
  TextEditingController profesionController = TextEditingController();
  TextEditingController contactoNombreController = TextEditingController();
  TextEditingController contactoRelacionController = TextEditingController();
  TextEditingController contactoTelefonoController = TextEditingController();
  TextEditingController pesoController = TextEditingController();
  TextEditingController alturaController = TextEditingController();
  TextEditingController imcController = TextEditingController();
  TextEditingController perimetroAbdominalController = TextEditingController();
  TextEditingController motivoConsultaController = TextEditingController();
  TextEditingController tiempoEvolucionController = TextEditingController();
  TextEditingController gradoDolorController = TextEditingController();
  TextEditingController signosVitalesController = TextEditingController();
  TextEditingController antecedentesRelevantesController =
      TextEditingController();
  TextEditingController sintomasAdicionalesController = TextEditingController();
  TextEditingController estadoEmocionalController = TextEditingController();
  TextEditingController registroECGController = TextEditingController();
  TextEditingController registroFCController = TextEditingController();
  TextEditingController registroSpO2Controller = TextEditingController();
  TextEditingController registroTemperaturaController = TextEditingController();
  TextEditingController alertasAnomaliasController = TextEditingController();
  TextEditingController fechaHoraRegistroController = TextEditingController();
  TextEditingController alimentacionController = TextEditingController();
  TextEditingController calidadSuenoController = TextEditingController();
  TextEditingController tiempoSintomasController = TextEditingController();
  TextEditingController antecedentesController = TextEditingController();
  TextEditingController ecgController = TextEditingController();
  TextEditingController fcController = TextEditingController();
  TextEditingController spo2Controller = TextEditingController();
  TextEditingController temperaturaController = TextEditingController();
  TextEditingController alertasController = TextEditingController();
  TextEditingController tabacoContoller = TextEditingController();
  TextEditingController cantidadController = TextEditingController();
  TextEditingController tipoContoller = TextEditingController();
  TextEditingController frecuenciaContoller = TextEditingController();
  TextEditingController duracionContoller = TextEditingController();
  TextEditingController cantidad2Controller = TextEditingController();
  TextEditingController frecuencia1Contoller = TextEditingController();
  TextEditingController frecuencia2Contoller = TextEditingController();

  // Variables para manejar el estado de los switches y sliders
  bool tobaccoConsumption = false;
  bool alcoholConsumption = false;
  double tobaccoFrequency = 0;
  double alcoholFrequency = 0;
  double exerciseFrequency = 0;
  double exerciseDuration = 0;

  // Controlador para la fecha de nacimiento
  final TextEditingController _dobController = TextEditingController();

  // Variables para selección
  String? selectedGender = 'Masculino';
  String? selectedEducationLevel;

  // Referencia a la base de datos
  final DatabaseReference database = FirebaseDatabase.instance.ref();

  // ID de usuario obtenido desde Firebase Authentication
  String userId = "";
  bool isLoading = true;
  // Controllers para Telemedicina (misma nomenclatura que usaste en captura)
  final registroHrCalibradaController = TextEditingController();
  final registroPulsoController = TextEditingController();

  @override
  void initState() {
    super.initState();

    // Obtén el userId del usuario autenticado
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      userId = user.uid;
      _loadUserData();
    }

    // Formatea y asigna la fecha y hora actual al cargar
    final now = DateTime.now();
    final formattedDateTime = DateFormat('yyyy-MM-dd HH:mm').format(now);
    fechaHoraRegistroController.text = formattedDateTime;
  }

  @override
  void dispose() {
    // … tus otros dispose() …
    registroHrCalibradaController.dispose();
    registroPulsoController.dispose();
    registroSpO2Controller.dispose();
    registroTemperaturaController.dispose();
    super.dispose();
  }

  // Método para cargar los datos del usuario desde Firebase
  Future<void> _loadUserData() async {
    try {
      final ref = database.child('Pacientes').child(userId);
      final snapshot = await ref.get();

      if (snapshot.exists) {
        final data = snapshot.value as Map<dynamic, dynamic>;

        // Datos personales básicos
        nombreController.text = data['nombre'] ?? '';
        _dobController.text = data['fechaNacimiento'] ?? '';
        selectedGender = data['sexo'] ?? 'Masculino';
        ciController.text = data['documentoIdentidad'] ?? '';
        nacionalidadController.text = data['nacionalidad'] ?? '';
        direccionController.text = data['direccion'] ?? '';
        telefonoController.text = data['telefono'] ?? '';
        correoController.text = data['correo'] ?? '';
        estadoCivilController.text = data['estadoCivil'] ?? '';
        profesionController.text = data['profesion'] ?? '';
        selectedEducationLevel = data['nivelEducativo'] ?? '';

        // Contacto de emergencia
        if (data['contactoEmergencia'] != null) {
          final contacto = data['contactoEmergencia'] as Map<dynamic, dynamic>;
          contactoNombreController.text = contacto['nombre'] ?? '';
          contactoRelacionController.text = contacto['relacion'] ?? '';
          contactoTelefonoController.text = contacto['telefono'] ?? '';
        }

        // Datos antropométricos
        if (data['datosAntropometricos'] != null) {
          final antropometricos =
              data['datosAntropometricos'] as Map<dynamic, dynamic>;
          pesoController.text = antropometricos['peso'] ?? '';
          alturaController.text = antropometricos['altura'] ?? '';
          imcController.text = antropometricos['imc'] ?? '';
          perimetroAbdominalController.text =
              antropometricos['perimetroAbdominal'] ?? '';
        }

        // Historial clínico
        if (data['historialClinico'] != null) {
          final historial = data['historialClinico'] as Map<dynamic, dynamic>;
          motivoConsultaController.text = historial['motivoConsulta'] ?? '';
          tiempoSintomasController.text = historial['tiempoSintomas'] ?? '';
          gradoDolorController.text = historial['gradoDolor'] ?? '';
          signosVitalesController.text = historial['signosVitales'] ?? '';
          antecedentesController.text =
              historial['antecedentesRelevantes'] ?? '';
          sintomasAdicionalesController.text =
              historial['sintomasAdicionales'] ?? '';
          estadoEmocionalController.text = historial['estadoEmocional'] ?? '';
        }

        // Telemedicina y IoT
        // Telemedicina y IoT
        if (data['telemedicinaIoT'] != null) {
          final tele = data['telemedicinaIoT'] as Map<dynamic, dynamic>;

          // Pulso HW-827 (antes en registroPulsoController)
          ecgController.text =
              tele['registroPulsoHW827'] // la clave donde guardaste el HW-827
              ??
              tele['registroECG'] // fallback si aún tuvieras registroECG
              ??
              '';

          // FC calibrada (MAX30102)
          fcController.text =
              tele['registroFC_Calibrada'] // la clave que guardaste para hr_calibrated
              ??
              tele['registroFC'] ??
              '';

          // SpO₂ (MAX30102)
          spo2Controller.text =
              tele['registroSpO2'] // clave exacta que guardaste
              ??
              '';

          // Temperatura (MLX90614)
          temperaturaController.text =
              tele['registroTemperatura'] // clave exacta que guardaste
              ??
              '';

          // Fecha y hora (si la quieres editar)
          fechaHoraRegistroController.text =
              tele['fechaHoraRegistro'] // clave donde guardaste la fecha
              ??
              fechaHoraRegistroController.text;
        }

        // Estilo de vida
        if (data['estiloVida'] != null) {
          final estiloVida = data['estiloVida'] as Map<dynamic, dynamic>;
          tobaccoConsumption = estiloVida['tabaquismo'] ?? false;
          alcoholConsumption = estiloVida['alcoholismo'] ?? false;
          frecuencia1Contoller.text = estiloVida['frecuenciaTabaquismo'] ?? '';
          frecuencia2Contoller.text = estiloVida['frecuenciaAlcoholismo'] ?? '';
          alimentacionController.text = estiloVida['alimentacion'] ?? '';
          calidadSuenoController.text = estiloVida['calidadSueno'] ?? '';
          cantidad2Controller.text = estiloVida['cantidadTabaquismo'] ?? '';
          cantidadController.text = estiloVida['cantidadAlcoholismo'] ?? '';
        }
      }
    } catch (e) {
      print('Error al cargar datos: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error al cargar los datos del usuario')),
      );
    } finally {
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
          'Editar Datos Personales',
          style: TextStyle(color: Colors.white),
        ),
        backgroundColor: Color(0xFF00AEEF),
        centerTitle: true,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body:
          isLoading
              ? Center(child: CircularProgressIndicator())
              : Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Color.fromARGB(255, 149, 208, 216),
                      Color.fromARGB(255, 158, 182, 185),
                    ],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                ),
                child: SafeArea(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.all(16),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          sectionTitle('Datos Personales Básicos'),
                          formField('Nombre completo', nombreController),
                          dateOfBirthField(),
                          genderField(),
                          formField(
                            'Número de documento de identidad CI',
                            ciController,
                          ),
                          formField('Procedencia', nacionalidadController),
                          formField('Residencia', direccionController),
                          formField(
                            'Número de teléfono (WhatsApp incluido)',
                            telefonoController,
                          ),
                          formField('Correo electrónico', correoController),
                          formField('Estado civil', estadoCivilController),
                          formField(
                            'Profesión u ocupación',
                            profesionController,
                          ),
                          educationLevelField(),

                          sectionTitle('Contacto de Emergencia'),
                          formField('Nombre', contactoNombreController),
                          formField('Relación', contactoRelacionController),
                          formField('Teléfono', contactoTelefonoController),

                          sectionTitle('Datos Antropométricos'),
                          formField('Peso actual (kg)', pesoController),
                          formField('Altura (cm)', alturaController),
                          formField(
                            'Índice de Masa Corporal (IMC)',
                            imcController,
                          ),

                          //formField(
                          //'Perímetro abdominal',
                          //perimetroAbdominalController,
                          //),
                          sectionTitle('Historial Clínico Específico'),
                          formField(
                            'Motivo de consulta actual',
                            motivoConsultaController,
                          ),

                          //formField('Tiempo de evolución de síntomas', tiempoSintomasController),
                          //formField('Grado de dolor o incomodidad (0 al 10)', gradoDolorController),
                          //formField('Signos vitales (automáticos IoT)', signosVitalesController),
                          //formField('Antecedentes recientes relevantes', antecedentesController),
                          //formField('Síntomas adicionales', sintomasAdicionalesController),
                          //formField('Estado emocional o psicológico actual', estadoEmocionalController),
                          sectionTitle('Telemedicina y Monitoreo IoT'),
                          formField(
                            'Frecuencia Cardiaca Calibrada (bpm)',
                            registroHrCalibradaController,
                          ),
                          formField(
                            'Pulso HW-827 (bpm)',
                            registroPulsoController,
                          ),
                          formField(
                            'Oxigenación (SpO₂ %)',
                            registroSpO2Controller,
                          ),
                          formField(
                            'Temperatura Corporal (°C)',
                            registroTemperaturaController,
                          ),

                          //formField('Alertas automáticas por anomalías', alertasAnomaliasController),
                          //formField('Alertas automáticas por anomalías', alertasController),
                          TextFormField(
                            controller: fechaHoraRegistroController,
                            decoration: InputDecoration(
                              labelText: 'Fecha y hora del registro',
                              border: OutlineInputBorder(),
                            ),
                            readOnly: true,
                          ),
                          sectionTitle('Estilo de Vida y Hábitos'),
                          //tobaccoFormField(),
                          //alcoholFormField(),
                          //exerciseFormField(),
                          formField('Alimentación', alimentacionController),
                          formField(
                            'Calidad del sueño',
                            calidadSuenoController,
                          ),

                          SizedBox(height: 20),
                          Center(
                            child: ElevatedButton(
                              onPressed: _submitForm,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Color(0xFF00AEEF),
                                padding: EdgeInsets.symmetric(
                                  horizontal: 40,
                                  vertical: 16,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: Text('Guardar Cambios'),
                            ),
                          ),
                          SizedBox(height: 40),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
    );
  }

  // Método para enviar los datos actualizados
  Future<void> _submitForm() async {
    if (_formKey.currentState!.validate()) {
      try {
        final ref = database.child('Pacientes').child(userId);

        // Actualizar todos los datos
        await ref.update({
          'nombre': nombreController.text,
          'fechaNacimiento': _dobController.text,
          'sexo': selectedGender,
          'documentoIdentidad': ciController.text,
          'nacionalidad': nacionalidadController.text,
          'direccion': direccionController.text,
          'telefono': telefonoController.text,
          'correo': correoController.text,
          'estadoCivil': estadoCivilController.text,
          'profesion': profesionController.text,
          'nivelEducativo': selectedEducationLevel,
          'contactoEmergencia': {
            'nombre': contactoNombreController.text,
            'relacion': contactoRelacionController.text,
            'telefono': contactoTelefonoController.text,
          },
          'datosAntropometricos': {
            'peso': pesoController.text,
            'altura': alturaController.text,
            'imc': imcController.text,
            'perimetroAbdominal': perimetroAbdominalController.text,
          },
          'historialClinico': {
            'motivoConsulta': motivoConsultaController.text,
            'tiempoSintomas': tiempoSintomasController.text,
            'gradoDolor': gradoDolorController.text,
            'signosVitales': signosVitalesController.text,
            'antecedentesRelevantes': antecedentesController.text,
            'sintomasAdicionales': sintomasAdicionalesController.text,
            'estadoEmocional': estadoEmocionalController.text,
          },
          'telemedicinaIoT': {
            'registroFC_Calibrada': registroHrCalibradaController.text,
            'registroPulsoHW827': registroPulsoController.text,
            'registroSpO2': registroSpO2Controller.text,
            'registroTemperatura': registroTemperaturaController.text,
            'fechaHoraRegistro': fechaHoraRegistroController.text,
          },

          'estiloVida': {
            'tabaquismo': tobaccoConsumption,
            'frecuenciaTabaquismo': frecuencia1Contoller.text,
            'alcoholismo': alcoholConsumption,
            'frecuenciaAlcoholismo': frecuencia2Contoller.text,
            'alimentacion': alimentacionController.text,
            'calidadSueno': calidadSuenoController.text,
            'cantidadTabaquismo': cantidad2Controller.text,
            'cantidadAlcoholismo': cantidadController.text,
          },
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Datos actualizados correctamente')),
        );

        // Opcional: regresar a la pantalla anterior después de guardar
        Navigator.pop(context);
      } catch (error) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al actualizar los datos: $error')),
        );
      }
    }
  }

  // Widgets auxiliares (se mantienen igual que en tu código original)
  Widget formField(String label, TextEditingController controller) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: TextFormField(
        controller: controller,
        style: TextStyle(color: Colors.white),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: TextStyle(fontFamily: 'Montserrat', color: Colors.white),
          filled: true,
          fillColor: Colors.blueGrey[700],
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
        ),
        validator:
            (value) =>
                value == null || value.isEmpty
                    ? 'Este campo es requerido'
                    : null,
      ),
    );
  }

  Widget educationLevelField() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Row(
        children: [
          Text('Nivel educativo: ', style: TextStyle(color: Colors.white)),
          DropdownButton<String>(
            value: selectedEducationLevel,
            onChanged: (String? newValue) {
              setState(() {
                selectedEducationLevel = newValue;
              });
            },
            items:
                <String>[
                  'Primaria',
                  'Secundaria',
                  'Técnico',
                  'Universitario',
                  'Postgrado',
                ].map<DropdownMenuItem<String>>((String value) {
                  return DropdownMenuItem<String>(
                    value: value,
                    child: Text(value, style: TextStyle(color: Colors.white)),
                  );
                }).toList(),
            dropdownColor: Colors.blueGrey[700],
            style: TextStyle(color: Colors.white),
          ),
        ],
      ),
    );
  }

  Widget sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12.0),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 18,
          fontFamily: 'Montserrat',
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      ),
    );
  }

  Widget genderField() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Row(
        children: [
          Text('Sexo biológico: ', style: TextStyle(color: Colors.white)),
          DropdownButton<String>(
            value: selectedGender,
            onChanged: (String? newValue) {
              setState(() {
                selectedGender = newValue;
              });
            },
            items:
                <String>['Masculino', 'Femenino'].map<DropdownMenuItem<String>>(
                  (String value) {
                    return DropdownMenuItem<String>(
                      value: value,
                      child: Text(value, style: TextStyle(color: Colors.white)),
                    );
                  },
                ).toList(),
            dropdownColor: Colors.blueGrey[700],
            style: TextStyle(color: Colors.white),
          ),
        ],
      ),
    );
  }

  Widget dateOfBirthField() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: TextFormField(
        controller: _dobController,
        style: TextStyle(color: Colors.white),
        decoration: InputDecoration(
          labelText: 'Fecha de nacimiento',
          labelStyle: TextStyle(fontFamily: 'Montserrat', color: Colors.white),
          filled: true,
          fillColor: Colors.blueGrey[700],
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          suffixIcon: Icon(Icons.calendar_today, color: Colors.white),
        ),
        readOnly: true,
        onTap: () async {
          DateTime? selectedDate = await showDatePicker(
            context: context,
            initialDate:
                _dobController.text.isNotEmpty
                    ? DateFormat('yyyy-MM-dd').parse(_dobController.text)
                    : DateTime.now(),
            firstDate: DateTime(1900),
            lastDate: DateTime.now(),
          );
          if (selectedDate != null) {
            _dobController.text = DateFormat('yyyy-MM-dd').format(selectedDate);
          }
        },
        validator:
            (value) =>
                value == null || value.isEmpty
                    ? 'Este campo es requerido'
                    : null,
      ),
    );
  }

  Widget tobaccoFormField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        sectionTitle('Consumo de Tabaco'),
        Row(
          children: [
            Text('¿Consume tabaco?', style: TextStyle(color: Colors.white)),
            Switch(
              value: tobaccoConsumption,
              onChanged: (value) {
                setState(() {
                  tobaccoConsumption = value;
                });
              },
              activeColor: Colors.blue,
            ),
          ],
        ),
        formField(
          'Frecuencia (diaria, semanal, mensual)',
          frecuencia1Contoller,
        ),
        formField('Cantidad (cigarrillos/día)', cantidad2Controller),
      ],
    );
  }

  Widget alcoholFormField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        sectionTitle('Consumo de Alcohol'),
        Row(
          children: [
            Text('¿Consume alcohol?', style: TextStyle(color: Colors.white)),
            Switch(
              value: alcoholConsumption,
              onChanged: (value) {
                setState(() {
                  alcoholConsumption = value;
                });
              },
              activeColor: Colors.blue,
            ),
          ],
        ),
        formField(
          'Frecuencia (diaria, semanal, mensual)',
          frecuencia2Contoller,
        ),
        formField('Cantidad (bebidas/día)', cantidadController),
      ],
    );
  }

  Widget exerciseFormField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        sectionTitle('Ejercicio Físico'),
        formField('Tipo de ejercicio (cardio, fuerza, etc.)', tipoContoller),
        formField('Frecuencia semanal', frecuenciaContoller),
        formField('Duración de cada sesión (minutos)', duracionContoller),
      ],
    );
  }
}
