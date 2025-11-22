const {onCall} = require("firebase-functions/v2/https");
const {HttpsError} = require("firebase-functions/v2/https");
const OpenAI = require("openai");

const openai = new OpenAI({
  apiKey: process.env.OPENAI_API_KEY,
});

exports.generateMedicalDiagnosis = onCall(async (request) => {
  // Verificar autenticación
  if (!request.auth) {
    throw new HttpsError("unauthenticated", "Authentication required");
  }

  // Validar datos de entrada
  const {patientData} = request.data;
  if (!patientData) {
    throw new HttpsError("invalid-argument", "Patient data is required");
  }

  try {
    // Configuración del modelo
    const completion = await openai.chat.completions.create({
      model: "gpt-3.5-turbo",
      messages: [
        {
          role: "system",
          content: "Eres un asistente médico. Proporciona un análisis conciso (máximo 150 palabras) basado en estos datos. Incluye posibles diagnósticos y recomendaciones generales."
        },
        {
          role: "user",
          content: `Analiza estos datos médicos:\n${JSON.stringify(patientData)}`
        }
      ],
      temperature: 0.7,
      max_tokens: 300
    });

    return {diagnosis: completion.choices[0]?.message?.content};
  } catch (error) {
    console.error("OpenAI Error:", error);
    throw new HttpsError("internal", "Failed to generate diagnosis", error.message);
  }
});