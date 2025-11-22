import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:fl_chart/fl_chart.dart';

class EstadisticasScreen extends StatefulWidget {
  const EstadisticasScreen({super.key});

  @override
  _EstadisticasScreenState createState() => _EstadisticasScreenState();
}

class _EstadisticasScreenState extends State<EstadisticasScreen> {
  final DatabaseReference _pacientesRef = FirebaseDatabase.instance.ref().child('Pacientes');
  final DatabaseReference _pdfsRef = FirebaseDatabase.instance.ref().child('PDFs');
  final DatabaseReference _usuariosRef = FirebaseDatabase.instance.ref().child('usuarios');
  
  List<Map<String, dynamic>> pacientes = [];
  List<Map<String, dynamic>> pdfs = [];
  List<Map<String, dynamic>> usuarios = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _cargarDatos();
  }

  Future<void> _cargarDatos() async {
    try {
      final pacientesEvent = await _pacientesRef.once();
      final pdfsEvent = await _pdfsRef.once();
      final usuariosEvent = await _usuariosRef.once();

      List<Map<String, dynamic>> listaPacientes = [];
      List<Map<String, dynamic>> listaPDFs = [];
      List<Map<String, dynamic>> listaUsuarios = [];

      if (pacientesEvent.snapshot.exists) {
        Map<dynamic, dynamic> values = pacientesEvent.snapshot.value as Map<dynamic, dynamic>;
        values.forEach((key, value) {
          if (value is Map) {
            Map<String, dynamic> data = Map<String, dynamic>.from(value);
            data['uid'] = key;
            listaPacientes.add(data);
          }
        });
      }

      if (pdfsEvent.snapshot.exists) {
        Map<dynamic, dynamic> values = pdfsEvent.snapshot.value as Map<dynamic, dynamic>;
        values.forEach((key, value) {
          if (value is Map) {
            Map<String, dynamic> data = Map<String, dynamic>.from(value);
            data['id'] = key;
            listaPDFs.add(data);
          }
        });
      }

      if (usuariosEvent.snapshot.exists) {
        Map<dynamic, dynamic> values = usuariosEvent.snapshot.value as Map<dynamic, dynamic>;
        values.forEach((key, value) {
          if (value is Map) {
            Map<String, dynamic> data = Map<String, dynamic>.from(value);
            data['uid'] = key;
            listaUsuarios.add(data);
          }
        });
      }

      setState(() {
        pacientes = listaPacientes;
        pdfs = listaPDFs;
        usuarios = listaUsuarios;
        isLoading = false;
      });
    } catch (e) {
      print('Error al cargar estadísticas: $e');
      setState(() {
        isLoading = false;
      });
    }
  }

  // Métodos para calcular estadísticas
  int get totalPacientes => pacientes.length;
  int get totalUsuarios => usuarios.length;
  int get totalPDFs => pdfs.length;
  int get usuariosConDatos => pacientes.length;
  int get usuariosSinDatos => totalUsuarios - usuariosConDatos;

  Map<String, int> get distribucionSexo {
    Map<String, int> distribucion = {'Masculino': 0, 'Femenino': 0, 'No especificado': 0};
    
    for (var paciente in pacientes) {
      String sexo = paciente['sexo']?.toString() ?? 'No especificado';
      if (sexo == 'Masculino' || sexo == 'Femenino') {
        distribucion[sexo] = (distribucion[sexo] ?? 0) + 1;
      } else {
        distribucion['No especificado'] = (distribucion['No especificado'] ?? 0) + 1;
      }
    }
    
    return distribucion;
  }

  Map<String, int> get distribucionEstadoCivil {
    Map<String, int> distribucion = {};
    
    for (var paciente in pacientes) {
      String estado = paciente['estadoCivil']?.toString() ?? 'No especificado';
      distribucion[estado] = (distribucion[estado] ?? 0) + 1;
    }
    
    return distribucion;
  }

  Map<String, int> get pdfsPorMes {
    Map<String, int> porMes = {};
    
    for (var pdf in pdfs) {
      String fecha = pdf['fechaDescarga']?.toString() ?? '';
      if (fecha.isNotEmpty) {
        try {
          DateTime date = DateTime.parse(fecha);
          String mes = '${date.year}-${date.month.toString().padLeft(2, '0')}';
          porMes[mes] = (porMes[mes] ?? 0) + 1;
        } catch (e) {
          // Ignorar fechas inválidas
        }
      }
    }
    
    return porMes;
  }

  // Datos para el gráfico de sexo
  List<PieChartSectionData> _getPieChartSections() {
    final total = totalPacientes.toDouble();
    if (total == 0) {
      return [
        PieChartSectionData(
          color: Colors.grey,
          value: 1,
          title: 'Sin datos',
          radius: 60,
          titleStyle: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        )
      ];
    }

    final data = [
      _PieChartData('Masculino', distribucionSexo['Masculino'] ?? 0, Colors.blue),
      _PieChartData('Femenino', distribucionSexo['Femenino'] ?? 0, Colors.pink),
      _PieChartData('No especificado', distribucionSexo['No especificado'] ?? 0, Colors.grey),
    ];

    return data.map((data) {
      final value = data.value.toDouble();
      return PieChartSectionData(
        color: data.color,
        value: value,
        title: value > 0 ? '${((value / total) * 100).toStringAsFixed(1)}%' : '',
        radius: 60,
        titleStyle: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      );
    }).toList();
  }

  // Datos para el gráfico de barras de PDFs
  BarChartData _getBarChartData() {
    final entries = pdfsPorMes.entries.toList();
    
    return BarChartData(
      barGroups: entries.asMap().entries.map((entry) {
        final index = entry.key;
        final mesData = entry.value;
        return BarChartGroupData(
          x: index,
          barRods: [
            BarChartRodData(
              toY: mesData.value.toDouble(),
              color: Color(0xFF00AEEF),
              width: 16,
            ),
          ],
        );
      }).toList(),
      borderData: FlBorderData(show: false),
      gridData: FlGridData(show: false),
      titlesData: FlTitlesData(
        bottomTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            getTitlesWidget: (value, meta) {
              if (value.toInt() < entries.length) {
                final mes = entries[value.toInt()].key;
                return Padding(
                  padding: const EdgeInsets.only(top: 8.0),
                  child: Text(
                    mes.split('-')[1],
                    style: TextStyle(fontSize: 10),
                  ),
                );
              }
              return Text('');
            },
          ),
        ),
        leftTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            getTitlesWidget: (value, meta) {
              return Text(value.toInt().toString());
            },
          ),
        ),
        topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
        rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Estadísticas del Sistema', style: TextStyle(color: Colors.white)),
        backgroundColor: Color(0xFF00AEEF),
        iconTheme: IconThemeData(color: Colors.white),
        centerTitle: true,
        actions: [
          IconButton(
            icon: Icon(Icons.refresh),
            onPressed: _cargarDatos,
            tooltip: 'Actualizar estadísticas',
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
            : SingleChildScrollView(
                padding: EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Tarjetas de resumen - Corregido el layout
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _buildStatCard('Total Usuarios', totalUsuarios.toString(), Icons.people, Colors.blue),
                          SizedBox(width: 16),
                          _buildStatCard('Pacientes Registrados', totalPacientes.toString(), Icons.person, Colors.green),
                          SizedBox(width: 16),
                          _buildStatCard('PDFs Generados', totalPDFs.toString(), Icons.picture_as_pdf, Colors.orange),
                          SizedBox(width: 16),
                          _buildStatCard('Usuarios sin Datos', usuariosSinDatos.toString(), Icons.person_off, Colors.red),
                        ],
                      ),
                    ),

                    SizedBox(height: 24),

                    // Gráfico de distribución por sexo
                    _buildSectionTitle('Distribución por Sexo'),
                    Container(
                      height: 300,
                      padding: EdgeInsets.all(16),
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
                      child: PieChart(
                        PieChartData(
                          sections: _getPieChartSections(),
                          centerSpaceRadius: 40,
                        ),
                      ),
                    ),

                    // Leyenda del gráfico de sexo
                    _buildPieChartLegend(),

                    SizedBox(height: 24),

                    // Estadísticas detalladas
                    _buildSectionTitle('Estadísticas Detalladas'),
                    _buildDetailStats(),

                    SizedBox(height: 24),

                    // Distribución por estado civil
                    _buildSectionTitle('Distribución por Estado Civil'),
                    _buildEstadoCivilStats(),

                    SizedBox(height: 24),

                    // Actividad de PDFs
                    _buildSectionTitle('Actividad de PDFs por Mes'),
                    Container(
                      height: 300,
                      padding: EdgeInsets.all(16),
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
                      child: BarChart(_getBarChartData()),
                    ),

                    SizedBox(height: 40),
                  ],
                ),
              ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _cargarDatos,
        backgroundColor: Color(0xFF00AEEF),
        child: Icon(Icons.refresh),
        tooltip: 'Actualizar estadísticas',
      ),
    );
  }

  Widget _buildPieChartLegend() {
    return Container(
      padding: EdgeInsets.all(16),
      child: Wrap(
        spacing: 20,
        runSpacing: 10,
        alignment: WrapAlignment.center,
        children: [
          _buildLegendItem('Masculino', Colors.blue, distribucionSexo['Masculino'] ?? 0),
          _buildLegendItem('Femenino', Colors.pink, distribucionSexo['Femenino'] ?? 0),
          _buildLegendItem('No especificado', Colors.grey, distribucionSexo['No especificado'] ?? 0),
        ],
      ),
    );
  }

  Widget _buildLegendItem(String text, Color color, int value) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        SizedBox(width: 4),
        Text('$text: $value'),
      ],
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 8),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.bold,
          color: Color(0xFF007BFF),
          fontFamily: 'Montserrat',
        ),
      ),
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon, Color color) {
    return Container(
      width: 150,
      padding: EdgeInsets.all(16),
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
          Icon(icon, size: 40, color: color),
          SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey[600],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailStats() {
    return Container(
      padding: EdgeInsets.all(16),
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
          _buildStatRow('Porcentaje de usuarios con datos:', '${totalUsuarios > 0 ? ((usuariosConDatos / totalUsuarios) * 100).toStringAsFixed(1) : '0'}%'),
          _buildStatRow('Promedio de PDFs por usuario:', '${totalUsuarios > 0 ? (totalPDFs / totalUsuarios).toStringAsFixed(1) : '0'}'),
          _buildStatRow('Usuarios masculinos:', '${distribucionSexo['Masculino']} (${totalPacientes > 0 ? ((distribucionSexo['Masculino']! / totalPacientes) * 100).toStringAsFixed(1) : '0'}%)'),
          _buildStatRow('Usuarios femeninos:', '${distribucionSexo['Femenino']} (${totalPacientes > 0 ? ((distribucionSexo['Femenino']! / totalPacientes) * 100).toStringAsFixed(1) : '0'}%)'),
        ],
      ),
    );
  }

  Widget _buildEstadoCivilStats() {
    return Container(
      padding: EdgeInsets.all(16),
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
        children: distribucionEstadoCivil.entries.map((entry) {
          return _buildStatRow('${entry.key}:', '${entry.value} (${totalPacientes > 0 ? ((entry.value / totalPacientes) * 100).toStringAsFixed(1) : '0'}%)');
        }).toList(),
      ),
    );
  }

  Widget _buildStatRow(String label, String value) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: Color(0xFF00AEEF),
            ),
          ),
        ],
      ),
    );
  }
}

class _PieChartData {
  final String label;
  final int value;
  final Color color;

  _PieChartData(this.label, this.value, this.color);
}