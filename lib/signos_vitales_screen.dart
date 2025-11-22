import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';

class SignosVitalesScreen extends StatefulWidget {
  const SignosVitalesScreen({super.key});

  @override
  State<SignosVitalesScreen> createState() => _SignosVitalesScreenState();
}

class _SignosVitalesScreenState extends State<SignosVitalesScreen> {
  // Ref al nodo donde tu ESP32 escribe:
  final DatabaseReference _ref = FirebaseDatabase.instance.ref(
    'telemedix5/datos',
  );
  // 2) Variables para “congelar” y guardar los datos:
  bool _isFrozen = false;
  Map<String, String>? _frozenData;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Signos Vitales',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: const Color(0xFF00AEEF),
        centerTitle: true,
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFFB2EBF2), Color(0xFFE0F7FA)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: StreamBuilder<DatabaseEvent>(
            // Escucha sólo el último registro
            stream: _ref.orderByKey().limitToLast(1).onValue,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Center(child: Text('Error: ${snapshot.error}'));
              }
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              // -------------------------
              // 2.1) JSON “crudo” de Firebase
              final raw = snapshot.data!.snapshot.value;
              if (raw == null) {
                return const Center(child: Text('Sin datos aún'));
              }

              //---------------------
              // 2.2) Mapea campos a String
              final lastMapRaw = (raw as Map).values.first as Map;
              //------
              final currentData = {
                'hrCalib': lastMapRaw['hr_calibrated']?.toString() ?? '--',
                'hrHw827': lastMapRaw['hr_hw827']?.toString() ?? '--',
                'spo2': lastMapRaw['spo2_percent']?.toString() ?? '--',
                'tempObj':
                    lastMapRaw['temperature_object_c']?.toString() ?? '--',
                'tempAmb':
                    lastMapRaw['temperature_ambient_c']?.toString() ?? '--',
              };
              //-----
              // 2.3) Elige datos en vivo o datos “congelados”
              final displayData =
                  (_isFrozen && _frozenData != null)
                      ? _frozenData!
                      : currentData;

              return SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 30,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    const Text(
                      'Tus Signos Vitales',
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF007BFF),
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Aquí puedes ver y monitorear tus signos vitales.',
                      style: TextStyle(fontSize: 16, color: Colors.black87),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 40),

                    //_buildSignoCard(
                    //  icon: Icons.favorite,
                    //  label: 'Frecuencia (sensor)',
                    //  value: '$hrSensor bpm',
                    //),
                    const SizedBox(height: 20),
                    _buildSignoCard(
                      icon: Icons.favorite,
                      label: 'Frecuencia Cardiaca',
                      value: '${displayData['hrCalib']} bpm',
                    ),
                    const SizedBox(height: 20),
                    _buildSignoCard(
                      icon: Icons.monitor_heart,
                      label: 'Pulso HW-827',
                      value: '${displayData['hrHw827']} bpm',
                    ),
                    const SizedBox(height: 20),
                    _buildSignoCard(
                      icon: Icons.air,
                      label: 'Oxigenación (SpO₂)',
                      value: '${displayData['spo2']}%',
                    ),
                    const SizedBox(height: 20),
                    _buildSignoCard(
                      icon: Icons.thermostat,
                      label: 'Temp. Corporal',
                      value: '${displayData['tempObj']}°C',
                    ),
                    const SizedBox(height: 20),
                    _buildSignoCard(
                      icon: Icons.thermostat_auto,
                      label: 'Temp. Ambiente',
                      value: '${displayData['tempAmb']}°C',
                    ),
                    const SizedBox(height: 60),
                    //---------------
                    ElevatedButton(
                      onPressed: () {
                        setState(() {
                          if (!_isFrozen) {
                            // Congelamos: guardamos snapshot actual
                            _isFrozen = true;
                            _frozenData = currentData;
                          } else {
                            // Reanudamos: borramos datos guardados
                            _isFrozen = false;
                            _frozenData = null;
                          }
                        });
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _isFrozen ? Colors.grey : Colors.green,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 12,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: Text(
                        _isFrozen ? 'Reanudar datos' : 'Capturar datos',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),

                    //-----------------
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildSignoCard({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 4,
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Row(
          children: [
            Icon(icon, color: const Color(0xFF00AEEF), size: 40),
            const SizedBox(width: 20),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  value,
                  style: const TextStyle(fontSize: 16, color: Colors.black54),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
