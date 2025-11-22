import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_auth/firebase_auth.dart';

class GestionUsuariosScreen extends StatefulWidget {
  const GestionUsuariosScreen({super.key});

  @override
  _GestionUsuariosScreenState createState() => _GestionUsuariosScreenState();
}

class _GestionUsuariosScreenState extends State<GestionUsuariosScreen> {
  final DatabaseReference _pacientesRef = FirebaseDatabase.instance.ref().child('Pacientes');
  final DatabaseReference _usuariosRef = FirebaseDatabase.instance.ref().child('usuarios');
  List<Map<String, dynamic>> pacientes = [];
  List<Map<String, dynamic>> usuarios = [];
  List<Map<String, dynamic>> usuariosCombinados = [];
  bool isLoading = true;
  String searchQuery = '';
  String _filtroTipo = 'todos'; // 'todos', 'conDatos', 'sinDatos'
  String _filtroRol = 'todos'; // 'todos', 'usuario', 'administrador'

  @override
  void initState() {
    super.initState();
    _cargarDatos();
  }

  Future<void> _cargarDatos() async {
    try {
      final pacientesEvent = await _pacientesRef.once();
      final usuariosEvent = await _usuariosRef.once();

      List<Map<String, dynamic>> listaPacientes = [];
      List<Map<String, dynamic>> listaUsuarios = [];

      if (pacientesEvent.snapshot.exists) {
        Map<dynamic, dynamic> pacientesValues = pacientesEvent.snapshot.value as Map<dynamic, dynamic>;
        pacientesValues.forEach((key, value) {
          if (value is Map) {
            Map<String, dynamic> pacienteData = Map<String, dynamic>.from(value);
            pacienteData['uid'] = key;
            pacienteData['tipo'] = 'conDatos';
            listaPacientes.add(pacienteData);
          }
        });
      }

      if (usuariosEvent.snapshot.exists) {
        Map<dynamic, dynamic> usuariosValues = usuariosEvent.snapshot.value as Map<dynamic, dynamic>;
        usuariosValues.forEach((key, value) {
          if (value is Map) {
            Map<String, dynamic> usuarioData = Map<String, dynamic>.from(value);
            usuarioData['uid'] = key;
            
            // Verificar si este usuario tiene datos de paciente
            bool tieneDatos = listaPacientes.any((paciente) => paciente['uid'] == key);
            usuarioData['tipo'] = tieneDatos ? 'conDatos' : 'sinDatos';
            
            listaUsuarios.add(usuarioData);
          }
        });
      }

      // Combinar datos
      List<Map<String, dynamic>> listaCombinada = [];
      
      // Primero agregar todos los usuarios
      for (var usuario in listaUsuarios) {
        // Buscar si existe paciente con el mismo UID
        var pacienteCorrespondiente = listaPacientes.firstWhere(
          (paciente) => paciente['uid'] == usuario['uid'],
          orElse: () => {},
        );
        
        Map<String, dynamic> usuarioCombinado = {
          ...usuario,
          ...pacienteCorrespondiente,
        };
        
        listaCombinada.add(usuarioCombinado);
      }

      setState(() {
        pacientes = listaPacientes;
        usuarios = listaUsuarios;
        usuariosCombinados = listaCombinada;
        isLoading = false;
      });
    } catch (e) {
      print('Error al cargar datos: $e');
      setState(() {
        isLoading = false;
      });
    }
  }

  List<Map<String, dynamic>> get usuariosFiltrados {
    List<Map<String, dynamic>> listaFiltrada = usuariosCombinados;

    // Aplicar filtro de tipo
    if (_filtroTipo != 'todos') {
      listaFiltrada = listaFiltrada.where((usuario) => usuario['tipo'] == _filtroTipo).toList();
    }

    // Aplicar filtro de rol
    if (_filtroRol != 'todos') {
      listaFiltrada = listaFiltrada.where((usuario) => usuario['rol'] == _filtroRol).toList();
    }

    // Aplicar búsqueda
    if (searchQuery.isNotEmpty) {
      listaFiltrada = listaFiltrada.where((usuario) {
        final nombre = usuario['nombre']?.toString().toLowerCase() ?? '';
        final ci = usuario['documentoIdentidad']?.toString().toLowerCase() ?? '';
        final email = usuario['email']?.toString().toLowerCase() ?? '';
        final rol = usuario['rol']?.toString().toLowerCase() ?? '';
        
        return nombre.contains(searchQuery.toLowerCase()) ||
               ci.contains(searchQuery.toLowerCase()) ||
               email.contains(searchQuery.toLowerCase()) ||
               rol.contains(searchQuery.toLowerCase());
      }).toList();
    }
    
    return listaFiltrada;
  }

  void _mostrarDetallesUsuario(Map<String, dynamic> usuario) {
    bool tieneDatos = usuario['tipo'] == 'conDatos';
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Detalles del ${tieneDatos ? 'Paciente' : 'Usuario'}'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _infoDialog('Nombre:', usuario['nombre'] ?? 'No disponible'),
              _infoDialog('Email:', usuario['email'] ?? 'No disponible'),
              _infoDialog('Rol:', usuario['rol'] ?? 'No disponible'),
              _infoDialog('Tipo:', tieneDatos ? 'Con datos de paciente' : 'Usuario básico'),
              _infoDialog('Fecha creación:', _formatearFecha(usuario['fechaCreacion'])),
              
              if (tieneDatos) ...[
                SizedBox(height: 10),
                Text('Datos de Paciente:', style: TextStyle(fontWeight: FontWeight.bold)),
                _infoDialog('  CI:', usuario['documentoIdentidad'] ?? 'No disponible'),
                _infoDialog('  Teléfono:', usuario['telefono'] ?? 'No disponible'),
                _infoDialog('  Dirección:', usuario['direccion'] ?? 'No disponible'),
                _infoDialog('  Fecha Nacimiento:', usuario['fechaNacimiento'] ?? 'No disponible'),
                _infoDialog('  Sexo:', usuario['sexo'] ?? 'No disponible'),
                _infoDialog('  Estado Civil:', usuario['estadoCivil'] ?? 'No disponible'),
                _infoDialog('  Profesión:', usuario['profesion'] ?? 'No disponible'),
                _infoDialog('  Nivel Educativo:', usuario['nivelEducativo'] ?? 'No disponible'),
                
                if (usuario['contactoEmergencia'] != null) ...[
                  SizedBox(height: 5),
                  Text('  Contacto Emergencia:', style: TextStyle(fontWeight: FontWeight.bold)),
                  _infoDialog('    Nombre:', usuario['contactoEmergencia']['nombre'] ?? 'No disponible'),
                  _infoDialog('    Relación:', usuario['contactoEmergencia']['relacion'] ?? 'No disponible'),
                  _infoDialog('    Teléfono:', usuario['contactoEmergencia']['telefono'] ?? 'No disponible'),
                ],
                
                if (usuario['datosAntropometricos'] != null) ...[
                  SizedBox(height: 5),
                  Text('  Datos Antropométricos:', style: TextStyle(fontWeight: FontWeight.bold)),
                  _infoDialog('    Peso:', '${usuario['datosAntropometricos']['peso'] ?? 'No disponible'} kg'),
                  _infoDialog('    Altura:', '${usuario['datosAntropometricos']['altura'] ?? 'No disponible'} cm'),
                  _infoDialog('    IMC:', usuario['datosAntropometricos']['imc'] ?? 'No disponible'),
                ],
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cerrar'),
          ),
          if (tieneDatos)
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                _editarPaciente(usuario);
              },
              child: Text('Editar Paciente'),
            ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _editarUsuario(usuario);
            },
            child: Text('Editar Usuario'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _eliminarUsuario(usuario);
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

  String _formatearFecha(String? fecha) {
    if (fecha == null) return 'No disponible';
    try {
      DateTime date = DateTime.parse(fecha);
      return '${date.day}/${date.month}/${date.year}';
    } catch (e) {
      return fecha;
    }
  }

  Widget _infoDialog(String label, String value) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(fontWeight: FontWeight.w500),
          ),
          SizedBox(width: 8),
          Expanded(
            child: Text(value),
          ),
        ],
      ),
    );
  }

  void _editarPaciente(Map<String, dynamic> paciente) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => EditarPacienteScreen(
          paciente: paciente,
          onPacienteActualizado: _cargarDatos,
        ),
      ),
    );
  }

  void _editarUsuario(Map<String, dynamic> usuario) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => EditarUsuarioScreen(
          usuario: usuario,
          onUsuarioActualizado: _cargarDatos,
        ),
      ),
    );
  }

  void _crearNuevoPaciente() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CrearPacienteScreen(
          onPacienteCreado: _cargarDatos,
        ),
      ),
    );
  }

  void _crearNuevoUsuario() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CrearUsuarioScreen(
          onUsuarioCreado: _cargarDatos,
        ),
      ),
    );
  }

  void _eliminarUsuario(Map<String, dynamic> usuario) {
    bool tieneDatos = usuario['tipo'] == 'conDatos';
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Eliminar ${tieneDatos ? 'Paciente' : 'Usuario'}'),
        content: Text('¿Estás seguro de que deseas eliminar a ${usuario['nombre']}? Esta acción no se puede deshacer.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () async {
              try {
                String uid = usuario['uid'];
                
                // Eliminar paciente si existe
                if (tieneDatos) {
                  await _pacientesRef.child(uid).remove();
                }
                
                // Eliminar usuario
                await _usuariosRef.child(uid).remove();
                
                // También eliminar de Firebase Auth si es necesario
                try {
                  await FirebaseAuth.instance.currentUser?.delete();
                } catch (e) {
                  print('Error al eliminar de Auth: $e');
                }
                
                Navigator.pop(context);
                _mostrarMensaje('${tieneDatos ? 'Paciente' : 'Usuario'} eliminado exitosamente');
                _cargarDatos();
              } catch (e) {
                Navigator.pop(context);
                _mostrarMensaje('Error al eliminar: $e');
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: Text('Eliminar'),
          ),
        ],
      ),
    );
  }

  void _mostrarMensaje(String mensaje) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(mensaje)),
    );
  }

  void _mostrarEstadisticas() {
    int totalUsuarios = usuariosCombinados.length;
    int usuariosConDatos = usuariosCombinados.where((u) => u['tipo'] == 'conDatos').length;
    int usuariosSinDatos = usuariosCombinados.where((u) => u['tipo'] == 'sinDatos').length;
    int administradores = usuariosCombinados.where((u) => u['rol'] == 'administrador').length;
    int usuariosNormales = usuariosCombinados.where((u) => u['rol'] == 'usuario').length;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Estadísticas del Sistema'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _estadisticaItem('Total de Usuarios:', totalUsuarios.toString()),
            _estadisticaItem('Usuarios con Datos:', usuariosConDatos.toString()),
            _estadisticaItem('Usuarios sin Datos:', usuariosSinDatos.toString()),
            _estadisticaItem('Administradores:', administradores.toString()),
            _estadisticaItem('Usuarios Normales:', usuariosNormales.toString()),
            SizedBox(height: 10),
            Container(
              width: double.infinity,
              height: 1,
              color: Colors.grey[300],
            ),
            SizedBox(height: 10),
            Text(
              'Distribución por Sexo:',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            _estadisticaItem('  Masculino:', _contarPorSexo('Masculino').toString()),
            _estadisticaItem('  Femenino:', _contarPorSexo('Femenino').toString()),
          ],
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

  Widget _estadisticaItem(String label, String value) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label),
          Text(
            value,
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  int _contarPorSexo(String sexo) {
    return usuariosCombinados.where((usuario) => usuario['sexo'] == sexo).length;
  }

  Widget _buildFiltroChip(String label, String value, String currentValue, VoidCallback onSelected) {
    return ChoiceChip(
      label: Text(label),
      selected: currentValue == value,
      onSelected: (selected) => onSelected(),
      selectedColor: Color(0xFF00AEEF),
      labelStyle: TextStyle(
        color: currentValue == value ? Colors.white : Colors.black,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    int totalUsuarios = usuariosCombinados.length;
    int usuariosConDatos = usuariosCombinados.where((u) => u['tipo'] == 'conDatos').length;
    int usuariosSinDatos = usuariosCombinados.where((u) => u['tipo'] == 'sinDatos').length;
    int administradores = usuariosCombinados.where((u) => u['rol'] == 'administrador').length;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Gestión de Usuarios',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: Color(0xFF00AEEF),
        iconTheme: IconThemeData(color: Colors.white),
        centerTitle: true,
        actions: [
          IconButton(
            icon: Icon(Icons.refresh, color: Colors.white),
            onPressed: _cargarDatos,
            tooltip: 'Actualizar lista',
          ),
          IconButton(
            icon: Icon(Icons.analytics, color: Colors.white),
            onPressed: _mostrarEstadisticas,
            tooltip: 'Ver estadísticas',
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
            // Barra de búsqueda
            Padding(
              padding: EdgeInsets.all(16),
              child: TextField(
                decoration: InputDecoration(
                  hintText: 'Buscar por nombre, CI, email o rol...',
                  prefixIcon: Icon(Icons.search),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  filled: true,
                  fillColor: Colors.white,
                ),
                onChanged: (value) {
                  setState(() {
                    searchQuery = value;
                  });
                },
              ),
            ),
            
            // Filtros
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Filtrar por tipo:',
                    style: TextStyle(fontWeight: FontWeight.w500),
                  ),
                  SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: [
                      _buildFiltroChip('Todos', 'todos', _filtroTipo, () {
                        setState(() => _filtroTipo = 'todos');
                      }),
                      _buildFiltroChip('Con Datos', 'conDatos', _filtroTipo, () {
                        setState(() => _filtroTipo = 'conDatos');
                      }),
                      _buildFiltroChip('Sin Datos', 'sinDatos', _filtroTipo, () {
                        setState(() => _filtroTipo = 'sinDatos');
                      }),
                    ],
                  ),
                  SizedBox(height: 12),
                  Text(
                    'Filtrar por rol:',
                    style: TextStyle(fontWeight: FontWeight.w500),
                  ),
                  SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: [
                      _buildFiltroChip('Todos', 'todos', _filtroRol, () {
                        setState(() => _filtroRol = 'todos');
                      }),
                      _buildFiltroChip('Usuarios', 'usuario', _filtroRol, () {
                        setState(() => _filtroRol = 'usuario');
                      }),
                      _buildFiltroChip('Administradores', 'administrador', _filtroRol, () {
                        setState(() => _filtroRol = 'administrador');
                      }),
                    ],
                  ),
                ],
              ),
            ),
            
            // Resumen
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
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildResumenItem('Total', totalUsuarios.toString(), Icons.people),
                  _buildResumenItem('Con Datos', usuariosConDatos.toString(), Icons.person),
                  _buildResumenItem('Sin Datos', usuariosSinDatos.toString(), Icons.person_off),
                  _buildResumenItem('Admins', administradores.toString(), Icons.admin_panel_settings),
                ],
              ),
            ),
            
            // Botones de acción
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _crearNuevoPaciente,
                      icon: Icon(Icons.person_add),
                      label: Text('Nuevo Paciente'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                        padding: EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                  ),
                  SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _crearNuevoUsuario,
                      icon: Icon(Icons.add_moderator),
                      label: Text('Nuevo Usuario'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Color(0xFF00AEEF),
                        foregroundColor: Colors.white,
                        padding: EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            
            SizedBox(height: 16),
            
            Expanded(
              child: isLoading
                  ? Center(child: CircularProgressIndicator())
                  : usuariosFiltrados.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.people_outline, size: 64, color: Colors.grey),
                              SizedBox(height: 16),
                              Text(
                                searchQuery.isEmpty && _filtroTipo == 'todos' && _filtroRol == 'todos'
                                    ? 'No hay usuarios registrados'
                                    : 'No se encontraron resultados',
                                style: TextStyle(fontSize: 18, color: Colors.grey),
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        )
                      : ListView.builder(
                          padding: EdgeInsets.all(16),
                          itemCount: usuariosFiltrados.length,
                          itemBuilder: (context, index) {
                            final usuario = usuariosFiltrados[index];
                            bool tieneDatos = usuario['tipo'] == 'conDatos';
                            
                            return Card(
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              elevation: 4,
                              margin: EdgeInsets.only(bottom: 12),
                              child: ListTile(
                                leading: CircleAvatar(
                                  backgroundColor: usuario['rol'] == 'administrador' 
                                      ? Colors.orange 
                                      : Color(0xFF00AEEF),
                                  child: Icon(
                                    tieneDatos ? Icons.person : Icons.person_outline,
                                    color: Colors.white,
                                  ),
                                ),
                                title: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        usuario['nombre'] ?? 'Sin nombre',
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontFamily: 'Montserrat',
                                        ),
                                      ),
                                    ),
                                    if (usuario['rol'] == 'administrador')
                                      Icon(Icons.admin_panel_settings, color: Colors.orange, size: 16),
                                  ],
                                ),
                                subtitle: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('Email: ${usuario['email'] ?? 'No especificado'}'),
                                    Text('Rol: ${usuario['rol'] ?? 'No especificado'}'),
                                    Text('Tipo: ${tieneDatos ? 'Paciente' : 'Usuario básico'}'),
                                    if (tieneDatos && usuario['documentoIdentidad'] != null)
                                      Text('CI: ${usuario['documentoIdentidad']}'),
                                  ],
                                ),
                                trailing: PopupMenuButton<String>(
                                  onSelected: (value) {
                                    if (value == 'detalles') {
                                      _mostrarDetallesUsuario(usuario);
                                    } else if (value == 'editarPaciente' && tieneDatos) {
                                      _editarPaciente(usuario);
                                    } else if (value == 'editarUsuario') {
                                      _editarUsuario(usuario);
                                    } else if (value == 'eliminar') {
                                      _eliminarUsuario(usuario);
                                    }
                                  },
                                  itemBuilder: (context) => [
                                    PopupMenuItem(
                                      value: 'detalles',
                                      child: Row(
                                        children: [
                                          Icon(Icons.visibility, size: 20),
                                          SizedBox(width: 8),
                                          Text('Ver Detalles'),
                                        ],
                                      ),
                                    ),
                                    if (tieneDatos)
                                      PopupMenuItem(
                                        value: 'editarPaciente',
                                        child: Row(
                                          children: [
                                            Icon(Icons.medical_services, size: 20),
                                            SizedBox(width: 8),
                                            Text('Editar Paciente'),
                                          ],
                                        ),
                                      ),
                                    PopupMenuItem(
                                      value: 'editarUsuario',
                                      child: Row(
                                        children: [
                                          Icon(Icons.person, size: 20),
                                          SizedBox(width: 8),
                                          Text('Editar Usuario'),
                                        ],
                                      ),
                                    ),
                                    PopupMenuItem(
                                      value: 'eliminar',
                                      child: Row(
                                        children: [
                                          Icon(Icons.delete, color: Colors.red, size: 20),
                                          SizedBox(width: 8),
                                          Text(
                                            'Eliminar',
                                            style: TextStyle(color: Colors.red),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                onTap: () => _mostrarDetallesUsuario(usuario),
                              ),
                            );
                          },
                        ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _cargarDatos,
        backgroundColor: Color(0xFF00AEEF),
        child: Icon(Icons.refresh, color: Colors.white),
        tooltip: 'Actualizar lista',
      ),
    );
  }

  Widget _buildResumenItem(String label, String value, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: Color(0xFF00AEEF), size: 24),
        SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Color(0xFF00AEEF),
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey[600],
          ),
        ),
      ],
    );
  }
}

// Pantalla para editar paciente (se mantiene igual)
class EditarPacienteScreen extends StatefulWidget {
  final Map<String, dynamic> paciente;
  final VoidCallback onPacienteActualizado;

  const EditarPacienteScreen({
    Key? key,
    required this.paciente,
    required this.onPacienteActualizado,
  }) : super(key: key);

  @override
  _EditarPacienteScreenState createState() => _EditarPacienteScreenState();
}

class _EditarPacienteScreenState extends State<EditarPacienteScreen> {
  final _formKey = GlobalKey<FormState>();
  final DatabaseReference _pacientesRef = FirebaseDatabase.instance.ref().child('Pacientes');
  
  // Controladores para los campos del formulario
  final TextEditingController _nombreController = TextEditingController();
  final TextEditingController _ciController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _telefonoController = TextEditingController();
  final TextEditingController _direccionController = TextEditingController();
  final TextEditingController _fechaNacimientoController = TextEditingController();
  final TextEditingController _profesionController = TextEditingController();
  
  String? _sexo;
  String? _estadoCivil;
  String? _nivelEducativo;
  
  // Listas para los dropdowns
  final List<String> _sexoOpciones = ['Masculino', 'Femenino'];
  final List<String> _estadoCivilOpciones = ['Soltero/a', 'Casado/a', 'Divorciado/a', 'Viudo/a', 'Unión libre'];
  final List<String> _nivelEducativoOpciones = ['Primaria', 'Secundaria', 'Técnico', 'Universitario', 'Postgrado'];
  
  // Contacto de emergencia
  final TextEditingController _contactoNombreController = TextEditingController();
  final TextEditingController _contactoRelacionController = TextEditingController();
  final TextEditingController _contactoTelefonoController = TextEditingController();
  
  // Datos antropométricos
  final TextEditingController _pesoController = TextEditingController();
  final TextEditingController _alturaController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _cargarDatosPaciente();
  }

  void _cargarDatosPaciente() {
    final paciente = widget.paciente;
    
    _nombreController.text = paciente['nombre'] ?? '';
    _ciController.text = paciente['documentoIdentidad'] ?? '';
    _emailController.text = paciente['correo'] ?? '';
    _telefonoController.text = paciente['telefono'] ?? '';
    _direccionController.text = paciente['direccion'] ?? '';
    _fechaNacimientoController.text = paciente['fechaNacimiento'] ?? '';
    _profesionController.text = paciente['profesion'] ?? '';
    
    // Manejar valores nulos o no coincidentes en los dropdowns
    _sexo = _validarValorDropdown(paciente['sexo'], _sexoOpciones);
    _estadoCivil = _validarValorDropdown(paciente['estadoCivil'], _estadoCivilOpciones);
    _nivelEducativo = _validarValorDropdown(paciente['nivelEducativo'], _nivelEducativoOpciones);
    
    // Cargar contacto de emergencia
    if (paciente['contactoEmergencia'] != null) {
      _contactoNombreController.text = paciente['contactoEmergencia']['nombre'] ?? '';
      _contactoRelacionController.text = paciente['contactoEmergencia']['relacion'] ?? '';
      _contactoTelefonoController.text = paciente['contactoEmergencia']['telefono'] ?? '';
    }
    
    // Cargar datos antropométricos
    if (paciente['datosAntropometricos'] != null) {
      _pesoController.text = paciente['datosAntropometricos']['peso']?.toString() ?? '';
      _alturaController.text = paciente['datosAntropometricos']['altura']?.toString() ?? '';
    }
  }

  // Función para validar y corregir valores del dropdown
  String? _validarValorDropdown(String? valor, List<String> opciones) {
    if (valor == null || valor.isEmpty) return opciones.first;
    
    // Buscar coincidencia exacta
    if (opciones.contains(valor)) return valor;
    
    // Buscar coincidencia insensible a mayúsculas
    for (String opcion in opciones) {
      if (opcion.toLowerCase() == valor.toLowerCase()) {
        return opcion;
      }
    }
    
    // Si no encuentra coincidencia, usar el primer valor
    return opciones.first;
  }

  Future<void> _guardarCambios() async {
    if (_formKey.currentState!.validate()) {
      try {
        Map<String, dynamic> datosActualizados = {
          'nombre': _nombreController.text,
          'documentoIdentidad': _ciController.text,
          'correo': _emailController.text,
          'telefono': _telefonoController.text,
          'direccion': _direccionController.text,
          'fechaNacimiento': _fechaNacimientoController.text,
          'sexo': _sexo,
          'estadoCivil': _estadoCivil,
          'profesion': _profesionController.text,
          'nivelEducativo': _nivelEducativo,
          'fechaActualizacion': DateTime.now().toIso8601String(),
        };

        // Agregar contacto de emergencia si está completo
        if (_contactoNombreController.text.isNotEmpty &&
            _contactoRelacionController.text.isNotEmpty &&
            _contactoTelefonoController.text.isNotEmpty) {
          datosActualizados['contactoEmergencia'] = {
            'nombre': _contactoNombreController.text,
            'relacion': _contactoRelacionController.text,
            'telefono': _contactoTelefonoController.text,
          };
        }

        // Agregar datos antropométricos si están completos
        if (_pesoController.text.isNotEmpty && _alturaController.text.isNotEmpty) {
          double peso = double.parse(_pesoController.text);
          double altura = double.parse(_alturaController.text) / 100; // convertir a metros
          double imc = peso / (altura * altura);
          
          datosActualizados['datosAntropometricos'] = {
            'peso': peso,
            'altura': double.parse(_alturaController.text),
            'imc': imc.toStringAsFixed(2),
          };
        }

        await _pacientesRef.child(widget.paciente['uid']).update(datosActualizados);
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Paciente actualizado exitosamente')),
        );
        
        widget.onPacienteActualizado();
        Navigator.pop(context);
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al actualizar paciente: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Editar Paciente'),
        backgroundColor: Color(0xFF00AEEF),
        actions: [
          IconButton(
            icon: Icon(Icons.save),
            onPressed: _guardarCambios,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              _buildTextField(_nombreController, 'Nombre completo', Icons.person, true),
              _buildTextField(_ciController, 'Documento de identidad', Icons.badge, true),
              _buildTextField(_emailController, 'Correo electrónico', Icons.email, false),
              _buildTextField(_telefonoController, 'Teléfono', Icons.phone, false),
              _buildTextField(_direccionController, 'Dirección', Icons.location_on, false),
              _buildTextField(_fechaNacimientoController, 'Fecha de nacimiento (YYYY-MM-DD)', Icons.cake, false),
              _buildTextField(_profesionController, 'Profesión', Icons.work, false),
              
              _buildDropdown('Sexo', _sexo, _sexoOpciones, (value) {
                setState(() => _sexo = value);
              }),
              
              _buildDropdown('Estado Civil', _estadoCivil, _estadoCivilOpciones, (value) {
                setState(() => _estadoCivil = value);
              }),
              
              _buildDropdown('Nivel Educativo', _nivelEducativo, _nivelEducativoOpciones, (value) {
                setState(() => _nivelEducativo = value);
              }),
              
              // Contacto de emergencia
              _buildSectionTitle('Contacto de Emergencia'),
              _buildTextField(_contactoNombreController, 'Nombre del contacto', Icons.person, false),
              _buildTextField(_contactoRelacionController, 'Relación', Icons.group, false),
              _buildTextField(_contactoTelefonoController, 'Teléfono del contacto', Icons.phone, false),
              
              // Datos antropométricos
              _buildSectionTitle('Datos Antropométricos'),
              _buildTextField(_pesoController, 'Peso (kg)', Icons.monitor_weight, false, TextInputType.number),
              _buildTextField(_alturaController, 'Altura (cm)', Icons.height, false, TextInputType.number),
              
              SizedBox(height: 20),
              ElevatedButton(
                onPressed: _guardarCambios,
                child: Text('Guardar Cambios'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Color(0xFF00AEEF),
                  foregroundColor: Colors.white,
                  minimumSize: Size(double.infinity, 50),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 16),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: Color(0xFF00AEEF),
        ),
      ),
    );
  }

  Widget _buildTextField(TextEditingController controller, String label, IconData icon, bool isRequired, [TextInputType keyboardType = TextInputType.text]) {
    return Padding(
      padding: EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon),
          border: OutlineInputBorder(),
        ),
        validator: (value) {
          if (isRequired && (value == null || value.isEmpty)) {
            return 'Este campo es obligatorio';
          }
          return null;
        },
      ),
    );
  }

  Widget _buildDropdown(String label, String? value, List<String> items, ValueChanged<String?> onChanged) {
    return Padding(
      padding: EdgeInsets.only(bottom: 16),
      child: DropdownButtonFormField<String>(
        value: value,
        decoration: InputDecoration(
          labelText: label,
          border: OutlineInputBorder(),
        ),
        items: items.map((String item) {
          return DropdownMenuItem<String>(
            value: item,
            child: Text(item),
          );
        }).toList(),
        onChanged: onChanged,
        validator: (value) {
          if (value == null) {
            return 'Por favor selecciona una opción';
          }
          return null;
        },
      ),
    );
  }
}

// NUEVA PANTALLA: Editar Usuario
class EditarUsuarioScreen extends StatefulWidget {
  final Map<String, dynamic> usuario;
  final VoidCallback onUsuarioActualizado;

  const EditarUsuarioScreen({
    Key? key,
    required this.usuario,
    required this.onUsuarioActualizado,
  }) : super(key: key);

  @override
  _EditarUsuarioScreenState createState() => _EditarUsuarioScreenState();
}

class _EditarUsuarioScreenState extends State<EditarUsuarioScreen> {
  final _formKey = GlobalKey<FormState>();
  final DatabaseReference _usuariosRef = FirebaseDatabase.instance.ref().child('usuarios');
  
  // Controladores para los campos del formulario
  final TextEditingController _nombreController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  String _selectedRole = 'usuario';

  @override
  void initState() {
    super.initState();
    _cargarDatosUsuario();
  }

  void _cargarDatosUsuario() {
    final usuario = widget.usuario;
    
    _nombreController.text = usuario['nombre'] ?? '';
    _emailController.text = usuario['email'] ?? '';
    _selectedRole = usuario['rol'] ?? 'usuario';
  }

  Future<void> _guardarCambios() async {
    if (_formKey.currentState!.validate()) {
      try {
        Map<String, dynamic> datosActualizados = {
          'nombre': _nombreController.text,
          'email': _emailController.text,
          'rol': _selectedRole,
          'fechaActualizacion': DateTime.now().toIso8601String(),
        };

        await _usuariosRef.child(widget.usuario['uid']).update(datosActualizados);
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Usuario actualizado exitosamente')),
        );
        
        widget.onUsuarioActualizado();
        Navigator.pop(context);
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al actualizar usuario: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Editar Usuario'),
        backgroundColor: Color(0xFF00AEEF),
        actions: [
          IconButton(
            icon: Icon(Icons.save),
            onPressed: _guardarCambios,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              _buildTextField(_nombreController, 'Nombre completo', Icons.person, true),
              _buildTextField(_emailController, 'Correo electrónico', Icons.email, true),
              
              // Selector de Rol
              Container(
                width: double.infinity,
                padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                margin: EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: Color(0xFFF8FDFF),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Color(0xFFE0F7F8), width: 2),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Tipo de cuenta',
                      style: TextStyle(
                        color: Colors.grey,
                        fontSize: 14,
                      ),
                    ),
                    DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: _selectedRole,
                        icon: Icon(Icons.arrow_drop_down, color: Color(0xFF007BFF)),
                        isExpanded: true,
                        onChanged: (String? newValue) {
                          setState(() {
                            _selectedRole = newValue!;
                          });
                        },
                        items: <String>['usuario', 'administrador']
                            .map<DropdownMenuItem<String>>((String value) {
                          return DropdownMenuItem<String>(
                            value: value,
                            child: Text(value == 'usuario' ? '👤 Usuario' : '👑 Administrador'),
                          );
                        }).toList(),
                      ),
                    ),
                  ],
                ),
              ),
              
              SizedBox(height: 20),
              ElevatedButton(
                onPressed: _guardarCambios,
                child: Text('Guardar Cambios'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Color(0xFF00AEEF),
                  foregroundColor: Colors.white,
                  minimumSize: Size(double.infinity, 50),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTextField(TextEditingController controller, String label, IconData icon, bool isRequired, [TextInputType keyboardType = TextInputType.text]) {
    return Padding(
      padding: EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon),
          border: OutlineInputBorder(),
        ),
        validator: (value) {
          if (isRequired && (value == null || value.isEmpty)) {
            return 'Este campo es obligatorio';
          }
          return null;
        },
      ),
    );
  }
}

// Pantalla para crear nuevo paciente (se mantiene igual)
class CrearPacienteScreen extends StatefulWidget {
  final VoidCallback onPacienteCreado;

  const CrearPacienteScreen({Key? key, required this.onPacienteCreado}) : super(key: key);

  @override
  _CrearPacienteScreenState createState() => _CrearPacienteScreenState();
}

class _CrearPacienteScreenState extends State<CrearPacienteScreen> {
  final _formKey = GlobalKey<FormState>();
  final DatabaseReference _pacientesRef = FirebaseDatabase.instance.ref().child('Pacientes');
  final DatabaseReference _usuariosRef = FirebaseDatabase.instance.ref().child('usuarios');
  
  // Controladores
  final TextEditingController _nombreController = TextEditingController();
  final TextEditingController _ciController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _telefonoController = TextEditingController();
  final TextEditingController _direccionController = TextEditingController();
  final TextEditingController _fechaNacimientoController = TextEditingController();
  final TextEditingController _profesionController = TextEditingController();
  
  String _sexo = 'Masculino';
  String _estadoCivil = 'Soltero/a';
  String _nivelEducativo = 'Primaria';

  // Listas para los dropdowns
  final List<String> _sexoOpciones = ['Masculino', 'Femenino'];
  final List<String> _estadoCivilOpciones = ['Soltero/a', 'Casado/a', 'Divorciado/a', 'Viudo/a', 'Unión libre'];
  final List<String> _nivelEducativoOpciones = ['Primaria', 'Secundaria', 'Técnico', 'Universitario', 'Postgrado'];

  Future<void> _crearPaciente() async {
    if (_formKey.currentState!.validate()) {
      try {
        String uid = _ciController.text; // Usar CI como ID único
        
        Map<String, dynamic> nuevoPaciente = {
          'nombre': _nombreController.text,
          'documentoIdentidad': _ciController.text,
          'correo': _emailController.text,
          'telefono': _telefonoController.text,
          'direccion': _direccionController.text,
          'fechaNacimiento': _fechaNacimientoController.text,
          'sexo': _sexo,
          'estadoCivil': _estadoCivil,
          'profesion': _profesionController.text,
          'nivelEducativo': _nivelEducativo,
          'fechaCreacion': DateTime.now().toIso8601String(),
        };

        await _pacientesRef.child(uid).set(nuevoPaciente);
        
        // También crear un usuario básico
        await _usuariosRef.child(uid).set({
          'uid': uid,
          'email': _emailController.text,
          'nombre': _nombreController.text,
          'rol': 'usuario',
          'fechaCreacion': DateTime.now().toIso8601String(),
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Paciente creado exitosamente')),
        );
        
        widget.onPacienteCreado();
        Navigator.pop(context);
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al crear paciente: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Nuevo Paciente'),
        backgroundColor: Color(0xFF00AEEF),
        actions: [
          IconButton(
            icon: Icon(Icons.save),
            onPressed: _crearPaciente,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              _buildTextField(_nombreController, 'Nombre completo', Icons.person, true),
              _buildTextField(_ciController, 'Documento de identidad', Icons.badge, true),
              _buildTextField(_emailController, 'Correo electrónico', Icons.email, true),
              _buildTextField(_telefonoController, 'Teléfono', Icons.phone, false),
              _buildTextField(_direccionController, 'Dirección', Icons.location_on, false),
              _buildTextField(_fechaNacimientoController, 'Fecha de nacimiento (YYYY-MM-DD)', Icons.cake, false),
              _buildTextField(_profesionController, 'Profesión', Icons.work, false),
              
              _buildDropdown('Sexo', _sexo, _sexoOpciones, (value) {
                setState(() => _sexo = value!);
              }),
              
              _buildDropdown('Estado Civil', _estadoCivil, _estadoCivilOpciones, (value) {
                setState(() => _estadoCivil = value!);
              }),
              
              _buildDropdown('Nivel Educativo', _nivelEducativo, _nivelEducativoOpciones, (value) {
                setState(() => _nivelEducativo = value!);
              }),
              
              SizedBox(height: 20),
              ElevatedButton(
                onPressed: _crearPaciente,
                child: Text('Crear Paciente'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  foregroundColor: Colors.white,
                  minimumSize: Size(double.infinity, 50),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTextField(TextEditingController controller, String label, IconData icon, bool isRequired, [TextInputType keyboardType = TextInputType.text]) {
    return Padding(
      padding: EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon),
          border: OutlineInputBorder(),
        ),
        validator: (value) {
          if (isRequired && (value == null || value.isEmpty)) {
            return 'Este campo es obligatorio';
          }
          return null;
        },
      ),
    );
  }

  Widget _buildDropdown(String label, String value, List<String> items, ValueChanged<String?> onChanged) {
    return Padding(
      padding: EdgeInsets.only(bottom: 16),
      child: DropdownButtonFormField<String>(
        value: value,
        decoration: InputDecoration(
          labelText: label,
          border: OutlineInputBorder(),
        ),
        items: items.map((String item) {
          return DropdownMenuItem<String>(
            value: item,
            child: Text(item),
          );
        }).toList(),
        onChanged: onChanged,
        validator: (value) {
          if (value == null) {
            return 'Por favor selecciona una opción';
          }
          return null;
        },
      ),
    );
  }
}

// Pantalla para crear nuevo usuario (se mantiene igual)
class CrearUsuarioScreen extends StatefulWidget {
  final VoidCallback onUsuarioCreado;

  const CrearUsuarioScreen({Key? key, required this.onUsuarioCreado}) : super(key: key);

  @override
  _CrearUsuarioScreenState createState() => _CrearUsuarioScreenState();
}

class _CrearUsuarioScreenState extends State<CrearUsuarioScreen> {
  final _usernameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  String _selectedRole = 'usuario';
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;

  Future<void> _crearUsuario() async {
    String nombreUsuario = _usernameController.text.trim();
    String email = _emailController.text.trim();
    String password = _passwordController.text;
    String confirmPassword = _confirmPasswordController.text;

    if (nombreUsuario.isEmpty || email.isEmpty || password.isEmpty || confirmPassword.isEmpty) {
      _showErrorDialog("Por favor, completa todos los campos.");
      return;
    }

    if (password != confirmPassword) {
      _showErrorDialog("Las contraseñas no coinciden.");
      return;
    }

    try {
      UserCredential userCredential = await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      final DatabaseReference dbRef = FirebaseDatabase.instance.ref().child("usuarios");
      
      Map<String, dynamic> userData = {
        'uid': userCredential.user!.uid,
        'email': email,
        'nombre': nombreUsuario,
        'rol': _selectedRole,
        'fechaCreacion': DateTime.now().toIso8601String(),
      };

      await dbRef.child(userCredential.user!.uid).set(userData);

      DatabaseEvent verificationEvent = await dbRef.child(userCredential.user!.uid).once();
      if (verificationEvent.snapshot.exists) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Usuario creado exitosamente')),
        );
        
        widget.onUsuarioCreado();
        Navigator.pop(context);
      } else {
        _showErrorDialog("Error al guardar los datos del usuario.");
      }

    } on FirebaseAuthException catch (e) {
      _showErrorDialog(e.message ?? 'Error al crear la cuenta.');
    } catch (e) {
      _showErrorDialog("Error inesperado: $e");
    }
  }

  void _showErrorDialog(String message) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Error'),
        content: Text(message),
        actions: [
          TextButton(
            child: const Text('Aceptar'),
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Crear Nuevo Usuario'),
        backgroundColor: Color(0xFF00AEEF),
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(16),
        child: Column(
          children: [
            _buildTextField(
              controller: _usernameController,
              label: 'Nombre de usuario',
              icon: Icons.person_outline,
            ),
            SizedBox(height: 16),
            _buildTextField(
              controller: _emailController,
              label: 'Correo electrónico',
              icon: Icons.email_outlined,
              keyboardType: TextInputType.emailAddress,
            ),
            SizedBox(height: 16),
            _buildTextField(
              controller: _passwordController,
              label: 'Contraseña',
              icon: Icons.lock_outline,
              isPassword: true,
              obscureText: _obscurePassword,
              onToggleVisibility: () {
                setState(() {
                  _obscurePassword = !_obscurePassword;
                });
              },
            ),
            SizedBox(height: 16),
            _buildTextField(
              controller: _confirmPasswordController,
              label: 'Confirmar contraseña',
              icon: Icons.lock_outline,
              isPassword: true,
              obscureText: _obscureConfirmPassword,
              onToggleVisibility: () {
                setState(() {
                  _obscureConfirmPassword = !_obscureConfirmPassword;
                });
              },
            ),
            SizedBox(height: 20),
            
            // Selector de Rol
            Container(
              width: double.infinity,
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: Color(0xFFF8FDFF),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Color(0xFFE0F7F8), width: 2),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Tipo de cuenta',
                    style: TextStyle(
                      color: Colors.grey,
                      fontSize: 14,
                    ),
                  ),
                  DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: _selectedRole,
                      icon: Icon(Icons.arrow_drop_down, color: Color(0xFF007BFF)),
                      isExpanded: true,
                      onChanged: (String? newValue) {
                        setState(() {
                          _selectedRole = newValue!;
                        });
                      },
                      items: <String>['usuario', 'administrador']
                          .map<DropdownMenuItem<String>>((String value) {
                        return DropdownMenuItem<String>(
                          value: value,
                          child: Text(value == 'usuario' ? '👤 Usuario' : '👑 Administrador'),
                        );
                      }).toList(),
                    ),
                  ),
                ],
              ),
            ),
            
            SizedBox(height: 20),
            ElevatedButton(
              onPressed: _crearUsuario,
              child: Text('Crear Usuario'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Color(0xFF00AEEF),
                foregroundColor: Colors.white,
                minimumSize: Size(double.infinity, 50),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    bool isPassword = false,
    bool obscureText = false,
    VoidCallback? onToggleVisibility,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return TextField(
      controller: controller,
      obscureText: obscureText,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: Color(0xFF00AEEF)),
        suffixIcon: isPassword
            ? IconButton(
                icon: Icon(
                  obscureText ? Icons.visibility_off : Icons.visibility,
                  color: Color(0xFF00AEEF),
                ),
                onPressed: onToggleVisibility,
              )
            : null,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }
}