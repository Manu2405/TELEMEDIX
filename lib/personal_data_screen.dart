import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'dart:async';
import 'package:flutter/widgets.dart';

class PersonalDataScreen extends StatefulWidget {
  const PersonalDataScreen({super.key});

  @override
  _PersonalDataScreenState createState() => _PersonalDataScreenState();
}

class _PersonalDataScreenState extends State<PersonalDataScreen> {
  final _formKey = GlobalKey<FormState>();
  // 1.1) Guarda la suscripción al stream de IoT
  // 1) Referencia al nodo de IoT
  late final DatabaseReference _iotRef;

  late final StreamSubscription<DatabaseEvent> _iotSub;

  // 1.2) Bandera para saber si estamos “congelados” (pausados) o no
  bool _isFrozen = false;
  // Controladores para manejar los campos del formulario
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
  //TextEditingController registroSpO2Controller = TextEditingController();
  //TextEditingController registroTemperaturaController = TextEditingController();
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
  // Nuevo controller específico para Pulso HW-827
  TextEditingController registroPulsoController = TextEditingController();
  TextEditingController registroHrCalibradaController = TextEditingController();
  TextEditingController registroSpO2Controller = TextEditingController();
  TextEditingController registroTemperaturaController = TextEditingController();

  // Variables para manejar el estado de los switches y sliders
  bool tobaccoConsumption = false;
  bool alcoholConsumption = false;
  double tobaccoFrequency = 0;
  double alcoholFrequency = 0;
  double exerciseFrequency = 0;
  double exerciseDuration = 0;

  // Controlador para la fecha de nacimiento
  final TextEditingController _dobController = TextEditingController();

  // Variable para el sexo biológico
  String? selectedGender = 'Masculino';

  // Variable para el nivel educativo
  String? selectedEducationLevel;

  // Referencia a la base de datos
  final DatabaseReference database = FirebaseDatabase.instance.ref();

  // Variable para el ID de usuario obtenido desde Firebase Authentication
  String userId = ""; // Lo actualizaremos en el initState

  @override
  void initState() {
    super.initState();
    // 2.1) Después de inicializar la suscripción IoT, añade:
    pesoController.addListener(_calculateIMC);
    alturaController.addListener(_calculateIMC);

    // (Opcional) si ya hay valores pre-cargados:
    WidgetsBinding.instance.addPostFrameCallback((_) => _calculateIMC());
    // — Obtén el userId del usuario autenticado —
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      userId = user.uid;
    }

    // — Formatea y asigna la fecha y hora actual —
    final now = DateTime.now();
    fechaHoraRegistroController.text = DateFormat(
      'yyyy-MM-dd HH:mm',
    ).format(now);

    // ————— Paso 2: Inicializa la ref de IoT y la suscripción —————
    _iotRef = FirebaseDatabase.instance.ref('telemedix5/datos');

    // 2.2) Crea la suscripción y guarda en _iotSub
    _iotSub = _iotRef.orderByKey().limitToLast(1).onValue.listen((
      DatabaseEvent event,
    ) {
      final raw = event.snapshot.value as Map?;
      if (raw != null) {
        final lastMap = raw.values.first as Map;
        setState(() {
          registroHrCalibradaController.text =
              lastMap['hr_calibrated']?.toString() ?? '';
          registroPulsoController.text = lastMap['hr_hw827']?.toString() ?? '';
          registroSpO2Controller.text =
              lastMap['spo2_percent']?.toString() ?? '';
          registroTemperaturaController.text =
              lastMap['temperature_object_c']?.toString() ?? '';
        });
      }
    });
  }

  ///-------------------------------
  ///----------------------
  void _toggleFreeze() {
    setState(() {
      if (!_isFrozen) {
        // Pausa la llegada de nuevos eventos
        _iotSub.pause();
      } else {
        // Vuelve a recibir eventos
        _iotSub.resume();
      }
      _isFrozen = !_isFrozen;
    });
    // 3.1) Cada vez que cambie peso u altura, recalcula el IMC
    pesoController.addListener(_calculateIMC);
    alturaController.addListener(_calculateIMC);
  }

  ///
  @override
  void dispose() {
    // 3.1) Cancela la escucha del stream
    _iotSub.cancel();

    // 3.2) Opcional: libera los controllers que usaste para IoT
    registroHrCalibradaController.dispose();
    registroSpO2Controller.dispose();
    registroTemperaturaController.dispose();
    registroPulsoController.dispose();
    // … si tienes más controllers de IoT, dispónguelos aquí …
    pesoController.removeListener(_calculateIMC);
    alturaController.removeListener(_calculateIMC);

    imcController.dispose();
    pesoController.dispose();
    alturaController.dispose();

    super.dispose();
  }

  void _calculateIMC() {
    final peso = double.tryParse(pesoController.text.replaceAll(',', '.'));
    final alturaCm = double.tryParse(
      alturaController.text.replaceAll(',', '.'),
    );

    if (peso != null && alturaCm != null && alturaCm > 0) {
      final alturaM = alturaCm / 100;
      final imc = peso / (alturaM * alturaM);
      // Formatea a un decimal
      final imcTexto = imc.toStringAsFixed(1);
      imcController.text = imcTexto;
      // 4) Usa debugPrint para no chocar con el árbol de widgets
      debugPrint('IMC calculado: $imcTexto');
    } else {
      // Si falta alguno o es inválido, limpia el campo
      imcController.clear();
    }
  }

  ///-----------------------------
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Ingresar Datos Personales',
          style: TextStyle(color: Colors.white),
        ),
        backgroundColor: Color(0xFF00AEEF),
        centerTitle: true,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back,
            color: const Color.fromARGB(255, 255, 255, 255),
          ),
          onPressed: () {
            Navigator.pop(context);
          },
        ),
      ),
      body: Container(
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
                  formField('Profesión u ocupación', profesionController),
                  educationLevelField(),

                  sectionTitle('Contacto de Emergencia'),
                  formField('Nombre', contactoNombreController),
                  formField('Relación', contactoRelacionController),
                  formField('Teléfono', contactoTelefonoController),

                  sectionTitle('Datos Antropométricos'),
                  formField('Peso actual (kg)', pesoController),
                  formField('Altura (cm)', alturaController),
                  // --- IMC (solo lectura, calculado) ---
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: TextFormField(
                      controller: imcController,
                      readOnly: true,
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        labelText: 'Índice de Masa Corporal (IMC)',
                        labelStyle: const TextStyle(color: Colors.white),
                        border: OutlineInputBorder(),
                        filled: true,
                        fillColor: Colors.blueGrey[700],
                      ),
                    ),
                  ),

                  //formField('Perímetro abdominal', perimetroAbdominalController),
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
                  //sectionTitle('Telemedicina y Monitoreo IoT'),
                  //formField('Registro pulso cardiaco', ecgController),
                  //formField('Registro Frecuencia Cardiaca', fcController),
                  //formField(
                  // 'Registro Oxigenacion en Sangre Spo2',
                  //spo2Controller,
                  //),
                  //formField(
                  //'Registro temperatura Corporal',
                  // temperaturaController,
                  //),
                  //----------------------
                  sectionTitle('Telemedicina y Monitoreo IoT'),

                  // --- Frecuencia Cardiaca Calibrada (sólo lectura) ---
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: TextFormField(
                      controller: registroHrCalibradaController,
                      readOnly: true,
                      decoration: InputDecoration(
                        labelText: 'Frecuencia Cardiaca Calibrada (bpm)',
                        border: OutlineInputBorder(),
                        filled: true,
                        fillColor: Colors.blueGrey[700],
                      ),
                    ),
                  ),

                  // --- Pulso HW-827 (sólo lectura) ---
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: TextFormField(
                      controller: registroPulsoController,
                      readOnly: true,
                      decoration: InputDecoration(
                        labelText: 'Pulso HW-827 (bpm)',
                        border: OutlineInputBorder(),
                        filled: true,
                        fillColor: Colors.blueGrey[700],
                      ),
                    ),
                  ),

                  // --- Oxigenación (SpO₂ %) ---
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: TextFormField(
                      controller: registroSpO2Controller,
                      readOnly: true,
                      decoration: InputDecoration(
                        labelText: 'Oxigenación (SpO₂ %)',
                        border: OutlineInputBorder(),
                        filled: true,
                        fillColor: Colors.blueGrey[700],
                      ),
                    ),
                  ),

                  // --- Temperatura Corporal (°C) ---
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: TextFormField(
                      controller: registroTemperaturaController,
                      readOnly: true,
                      decoration: InputDecoration(
                        labelText: 'Temperatura Corporal (°C)',
                        border: OutlineInputBorder(),
                        filled: true,
                        fillColor: Colors.blueGrey[700],
                      ),
                    ),
                  ),
                  //---------------------
                  const SizedBox(height: 16),

                  Center(
                    child: ElevatedButton(
                      onPressed: _toggleFreeze,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _isFrozen ? Colors.grey : Colors.green,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 36,
                          vertical: 12,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: Text(
                        _isFrozen ? 'Reanudar datos' : 'Capturar datos',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 24),

                  //------------------------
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
                  formField('Alimentación (Dieta)', alimentacionController),
                  formField(
                    'Calidad del sueño (Horas de sueño)',
                    calidadSuenoController,
                  ),

                  SizedBox(height: 20),
                  Center(
                    child: ElevatedButton(
                      onPressed: () async {
                        if (_formKey.currentState!.validate()) {
                          await _submitForm();
                        }
                      },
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
                      child: Text('Enviar'),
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

  Future<void> _submitForm() async {
    if (_formKey.currentState!.validate()) {
      final ref = database.child('Pacientes').child(userId);
      final snapshot = await ref.get();

      if (snapshot.exists) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Ya has ingresado tus datos')));
      } else {
        try {
          await ref.set({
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
              'imc':
                  imcController.text, // ahora el IMC calculado automáticamente
              //'perimetroAbdominal': perimetroAbdominalController.text,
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
              // FC calibrada (hr_calibrated)
              'registroFC_Calibrada': registroHrCalibradaController.text,
              // Pulso HW-827
              'registroPulsoHW827': registroPulsoController.text,
              // SpO₂
              'registroSpO2': registroSpO2Controller.text,
              // Temperatura corporal
              'registroTemperatura': registroTemperaturaController.text,
              // Fecha y hora fija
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
            SnackBar(content: Text('Formulario enviado correctamente')),
          );
        } catch (error) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error al enviar el formulario')),
          );
        }
      }
    }

    if (_formKey.currentState!.validate()) {
      final ref = database.child('Pacientes').child(userId);
      final snapshot = await ref.get();
      if (snapshot.exists) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Ya has ingresado tus datos')));
      } else {
        // Si no existen, inserta los datos
        await ref
            .set({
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
                'gradoDolor': gradoDolorController.text,
                'signosVitales': signosVitalesController.text,
                'sintomasAdicionales': sintomasAdicionalesController.text,
                'estadoEmocional': estadoEmocionalController.text,
              },
              'telemedicinaIoT': {
                'registroECG': registroECGController.text,
                'registroFC': registroFCController.text,
                'registroSpO2': registroSpO2Controller.text,
                'registroTemperatura': registroTemperaturaController.text,
                'alertasAnomalias': alertasAnomaliasController.text,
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
            })
            .then((_) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Formulario enviado correctamente')),
              );
            })
            .catchError((error) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Error al enviar el formulario')),
              );
            });
      }
    }

    if (_formKey.currentState!.validate()) {
      final ref = database.child('Pacientes').child(userId);
      final snapshot = await ref.get();
      if (snapshot.exists) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Ya has ingresado tus datos')));
      } else {
        // Si no existen, inserta los datos
        await ref
            .set({
              'nombre':
                  'Nombre Completo', // Cambiar por el valor del formulario
              'fechaNacimiento': _dobController.text,
              'sexo': selectedGender,
              'nivelEducativo': selectedEducationLevel,
              'tobaccoConsumption': tobaccoConsumption,
              'alcoholConsumption': alcoholConsumption,
              // Agrega los demás campos según tu estructura
            })
            .then((_) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Formulario enviado correctamente')),
              );
            })
            .catchError((error) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Error al enviar el formulario')),
              );
            });
      }
    }
  }

  Widget formField(String label, TextEditingController controller) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: TextFormField(
        controller: controller, // <-- Se conecta el controlador aquí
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

  // Dropdown para nivel educativo
  Widget educationLevelField() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: DropdownButtonFormField<String>(
        value: selectedEducationLevel,
        decoration: InputDecoration(
          labelText: 'Nivel educativo',
          labelStyle: const TextStyle(color: Colors.white70),
          filled: true,
          fillColor: Colors.blueGrey[700],
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          contentPadding: const EdgeInsets.symmetric(
            vertical: 16,
            horizontal: 12,
          ),
        ),
        dropdownColor: Colors.blueGrey[700],
        style: const TextStyle(color: Colors.white),
        items:
            <String>[
                  'Primaria',
                  'Secundaria',
                  'Técnico',
                  'Universitario',
                  'Postgrado',
                ]
                .map(
                  (nivel) => DropdownMenuItem<String>(
                    value: nivel,
                    child: Text(nivel),
                  ),
                )
                .toList(),
        onChanged: (value) => setState(() => selectedEducationLevel = value),
        validator:
            (value) => value == null ? 'Selecciona un nivel educativo' : null,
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
          color: Colors.white, // Título blanco
        ),
      ),
    );
  }

  // Campo para seleccionar el sexo biológico
  Widget genderField() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: DropdownButtonFormField<String>(
        value: selectedGender,
        decoration: InputDecoration(
          labelText: 'Sexo biológico',
          labelStyle: const TextStyle(color: Colors.white70),
          filled: true,
          fillColor: Colors.blueGrey[700],
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          contentPadding: const EdgeInsets.symmetric(
            vertical: 16,
            horizontal: 12,
          ),
        ),
        dropdownColor: Colors.blueGrey[700],
        style: const TextStyle(color: Colors.white),
        items:
            ['Masculino', 'Femenino'].map((sexo) {
              return DropdownMenuItem<String>(value: sexo, child: Text(sexo));
            }).toList(),
        onChanged: (value) {
          setState(() {
            selectedGender = value;
          });
        },
        validator: (value) => value == null ? 'Selecciona un sexo' : null,
      ),
    );
  }

  // Campo para seleccionar la fecha de nacimiento
  Widget dateOfBirthField() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: TextFormField(
        controller: _dobController,
        style: TextStyle(color: Colors.white), // Texto blanco
        decoration: InputDecoration(
          labelText: 'Fecha de nacimiento',
          labelStyle: TextStyle(
            fontFamily: 'Montserrat',
            color: Colors.white,
          ), // Etiqueta blanca
          filled: true,
          fillColor: Colors.blueGrey[700],
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          suffixIcon: Icon(Icons.calendar_today, color: Colors.white),
        ),
        readOnly: true, // Evita que el usuario escriba en el campo
        onTap: () async {
          DateTime? selectedDate = await showDatePicker(
            context: context,
            initialDate: DateTime.now(),
            firstDate: DateTime(1900),
            lastDate: DateTime.now(),
          );
          if (selectedDate != null) {
            _dobController.text = DateFormat(
              'yyyy-MM-dd',
            ).format(selectedDate); // Formato de fecha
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

  // Consumo de tabaco
  //Widget tobaccoFormField() {
  //return Column(
  //crossAxisAlignment: CrossAxisAlignment.start,
  //children: [
  //sectionTitle('Consumo de Tabaco'),
  //Row(
  //children: [
  //Text('¿Consume tabaco?', style: TextStyle(color: Colors.white)),
  //Switch(
  //value: tobaccoConsumption,
  //onChanged: (value) {
  //setState(() {
  //tobaccoConsumption = value;
  //});
  //},
  //activeColor: Colors.blue,
  //),
  //],
  //)
  //formField('Frecuencia (diaria, semanal, mensual)',frecuencia1Contoller),
  //formField('Cantidad (cigarrillos/día)',cantidad2Controller),
  //],
  //);
  //}

  // Consumo de alcohol
  //Widget alcoholFormField() {
  //return Column(
  //crossAxisAlignment: CrossAxisAlignment.start,
  //children: [
  //sectionTitle('Consumo de Alcohol'),
  //Row(
  //children: [
  //Text('¿Consume alcohol?', style: TextStyle(color: Colors.white)),
  //Switch(
  //value: alcoholConsumption,
  //onChanged: (value) {
  //setState(() {
  //alcoholConsumption = value;
  //});
  //},
  //activeColor: Colors.blue,
  //),
  //],
  //),
  //formField('Frecuencia (diaria, semanal, mensual)',frecuencia2Contoller),
  //formField('Cantidad (bebidas/día)',cantidadController),
  //],
  //);
  //}

  // Ejercicio físico
  //Widget exerciseFormField() {
  //return Column(
  //crossAxisAlignment: CrossAxisAlignment.start,
  //children: [
  //sectionTitle('Ejercicio Físico'),
  //formField('Tipo de ejercicio (cardio, fuerza, etc.)',tipoContoller),
  //formField('Frecuencia semanal',frecuenciaContoller),
  //formField('Duración de cada sesión (minutos)',duracionContoller),
  //],
  //);
  //}
}
