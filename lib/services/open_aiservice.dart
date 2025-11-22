// lib/services/openai_service.dart

import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;

class OpenAIService {
  final String _apiKey;
  final String _baseUrl = 'https://api.openai.com/v1/chat/completions';
  static const Duration _timeout = Duration(seconds: 30);

  OpenAIService({required String apiKey}) : _apiKey = apiKey;

  Future<String> getMedicalDiagnosis(Map<String, dynamic> patientData) async {
    try {
      final prompt = _buildMedicalPrompt(patientData);
      final response = await http.post(
        Uri.parse(_baseUrl),
        headers: _buildHeaders(),
        body: jsonEncode(_buildRequestBody(prompt)),
      ).timeout(_timeout);

      return _parseResponse(response);
    } on TimeoutException {
      return "Tiempo de espera agotado. Por favor intente nuevamente.";
    } on http.ClientException {
      return "Error de conexión. Verifique su internet.";
    } catch (e) {
      return "Error al procesar la solicitud: ${e.toString()}";
    }
  }

  Map<String, String> _buildHeaders() {
    return {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $_apiKey',
    };
  }

  Map<String, dynamic> _buildRequestBody(String prompt) {
    return {
      "model": "gpt-3.5-turbo",
      "messages": [
        {"role": "system", "content": _getSystemInstructions()},
        {"role": "user", "content": prompt}
      ],
      "temperature": 0.7,
      "max_tokens": 500,
    };
  }

  String _buildMedicalPrompt(Map<String, dynamic> data) {
    return '''
    ## Información del Paciente ##
    Nombre: ${data['nombre'] ?? 'No proporcionado'}
    Edad: ${_calculateAge(data['fechaNacimiento'])} años
    Sexo: ${data['sexo'] ?? 'No especificado'}
    
    ## Síntomas Principales ##
    ${data['historialClinico']?['sintomasAdicionales'] ?? 'No reportados'}
    
    ## Antecedentes Relevantes ##
    ${data['historialClinico']?['antecedentesRelevantes'] ?? 'No relevantes'}
    
    ## Datos Antropométricos ##
    Peso: ${data['datosAntropometricos']?['peso'] ?? 'NR'} kg
    Altura: ${data['datosAntropometricos']?['altura'] ?? 'NR'} cm
    IMC: ${data['datosAntropometricos']?['imc'] ?? 'NC'}
    
    Por favor proporcione un diagnóstico preliminar conciso con recomendaciones.
    ''';
  }

  String _getSystemInstructions() {
    return '''
    Eres un médico experto. Analiza los datos del paciente y:
    1. Proporciona un diagnóstico preliminar basado en los síntomas
    2. Incluye recomendaciones generales
    3. Destaca cualquier señal de alerta
    4. Usa lenguaje profesional pero comprensible
    5. Limita la respuesta a 150 palabras máximo
    ''';
  }

  String _parseResponse(http.Response response) {
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return data['choices'][0]['message']['content'] ?? "No se pudo generar el diagnóstico";
    } else {
      throw "Error en la API (Código ${response.statusCode})";
    }
  }
  
  int _calculateAge(String? birthDate) {
    if (birthDate == null) return 0;
    final parts = birthDate.split('-');
    final birth = DateTime(int.parse(parts[0]), int.parse(parts[1]), int.parse(parts[2]));
    final now = DateTime.now();
    return now.year - birth.year - (now.isBefore(DateTime(now.year, birth.month, birth.day)) ? 1 : 0);
  }
}