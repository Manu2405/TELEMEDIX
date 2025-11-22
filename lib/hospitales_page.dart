import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:http/http.dart' as http;
import 'dart:async';
import 'dart:convert';

class HospitalesPage extends StatefulWidget {
  const HospitalesPage({super.key});

  @override
  State<HospitalesPage> createState() => _HospitalesPageState();
}

class _HospitalesPageState extends State<HospitalesPage> {
  MapController _mapController = MapController();
  LatLng? _miUbicacion;
  final List<Hospital> _hospitales = [];
  bool _cargando = false;
  bool _ubicacionObtenida = false;
  List<Polyline> _rutasActuales = [];
  Hospital? _hospitalSeleccionado;
  StreamSubscription<Position>? _posicionSubscription;
  Marker? _miUbicacionMarker;

  // Estilo visual moderno
  final Color _colorPrimario = const Color(0xFF2563EB);
  final Color _colorSecundario = const Color(0xFF10B981);
  final Color _fondoColor = const Color(0xFFF8FAFC);

  @override
  void initState() {
    super.initState();
    _obtenerUbicacion();
  }

  @override
  void dispose() {
    _posicionSubscription?.cancel();
    super.dispose();
  }

  Future<void> _obtenerUbicacion() async {
    try {
      LocationPermission permiso = await Geolocator.checkPermission();
      if (permiso == LocationPermission.denied) {
        permiso = await Geolocator.requestPermission();
      }

      if (permiso == LocationPermission.denied ||
          permiso == LocationPermission.deniedForever) {
        if (mounted) {
          _mostrarSnackBar('Habilita los permisos de ubicación para continuar');
        }
        return;
      }

      // Obtener ubicación inicial con alta precisión
      final Position pos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.best,
      );

      setState(() {
        _miUbicacion = LatLng(pos.latitude, pos.longitude);
        _ubicacionObtenida = true;
        _actualizarMarcadorUbicacion();
      });

      _mapController.move(_miUbicacion!, 17.0); // Zoom más cercano para mejor precisión
      _buscarHospitales();

      // Escuchar actualizaciones de ubicación en tiempo real
      _posicionSubscription = Geolocator.getPositionStream(
        locationSettings: LocationSettings(
          accuracy: LocationAccuracy.best,
          distanceFilter: 3, // Actualizar cada 3 metros para máxima precisión
        ),
      ).listen((Position position) {
        if (mounted) {
          setState(() {
            _miUbicacion = LatLng(position.latitude, position.longitude);
            _actualizarMarcadorUbicacion();
          });
        }
      });

    } catch (e) {
      if (mounted) {
        _mostrarSnackBar('Error al obtener ubicación: $e');
      }
    }
  }

  void _actualizarMarcadorUbicacion() {
    if (_miUbicacion != null) {
      _miUbicacionMarker = Marker(
        point: _miUbicacion!,
        width: 45,
        height: 45,
        child: Container(
          decoration: BoxDecoration(
            color: Colors.blue,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 3),
            boxShadow: [
              BoxShadow(
                color: Colors.blue.withOpacity(0.4),
                blurRadius: 8,
                spreadRadius: 1,
                offset: Offset(0, 3),
              ),
            ],
          ),
          child: Icon(Icons.navigation, color: Colors.white, size: 22),
        ),
      );
    }
  }

  Future<void> _buscarHospitales() async {
    if (_miUbicacion == null || _cargando) return;

    setState(() => _cargando = true);
    _hospitales.clear();

    try {
      final double radio = 5000;
      final String overpassQuery = '''
        [out:json][timeout:30];
        (
          node["amenity"="hospital"](around:$radio,${_miUbicacion!.latitude},${_miUbicacion!.longitude});
          way["amenity"="hospital"](around:$radio,${_miUbicacion!.latitude},${_miUbicacion!.longitude});
          relation["amenity"="hospital"](around:$radio,${_miUbicacion!.latitude},${_miUbicacion!.longitude});
        );
        out center;
      ''';

      final response = await http.post(
        Uri.parse('https://overpass-api.de/api/interpreter'),
        body: overpassQuery,
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final elementos = data['elements'] as List;

        for (final element in elementos) {
          double lat, lng;
          
          if (element['type'] == 'node') {
            lat = element['lat'];
            lng = element['lon'];
          } else {
            lat = element['center']['lat'];
            lng = element['center']['lon'];
          }

          final String nombre = element['tags']['name'] ?? 'Hospital';
          final String direccion = element['tags']['addr:street'] ?? 'Dirección no disponible';
          final String telefono = element['tags']['phone'] ?? 'No disponible';

          _hospitales.add(Hospital(
            nombre: nombre,
            direccion: direccion,
            telefono: telefono,
            latitud: lat,
            longitud: lng,
          ));
        }

        setState(() {});
        
        if (_hospitales.isNotEmpty) {
          _mostrarSnackBar('Se encontraron ${_hospitales.length} hospitales cercanos');
        } else {
          _mostrarSnackBar('No se encontraron hospitales en el área');
        }
      }
    } catch (e) {
      if (mounted) {
        _mostrarSnackBar('Error al buscar hospitales: $e');
      }
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  Future<void> _mostrarRutaDetallada(Hospital hospital) async {
    if (_miUbicacion == null) return;

    setState(() {
      _cargando = true;
      _hospitalSeleccionado = hospital;
      _rutasActuales.clear();
    });

    try {
      // Usar OpenRouteService para rutas detalladas y gratuitas
      final response = await http.post(
        Uri.parse('https://api.openrouteservice.org/v2/directions/driving-car/geojson'),
        headers: {
          'Authorization': '5b3ce3597851110001cf6248b7e8e5e3e6d94b9da0e5a4f6f8b9c7d4',
          'Content-Type': 'application/json',
        },
        body: json.encode({
          "coordinates": [
            [_miUbicacion!.longitude, _miUbicacion!.latitude],
            [hospital.longitud, hospital.latitud]
          ],
          "instructions": true,
          "geometry": true
        }),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final features = data['features'] as List;
        
        if (features.isNotEmpty) {
          final geometry = features[0]['geometry'];
          final coordinates = geometry['coordinates'] as List;
          
          final List<LatLng> puntosRuta = [];
          for (final coord in coordinates) {
            puntosRuta.add(LatLng(coord[1].toDouble(), coord[0].toDouble()));
          }

          // Crear ruta principal
          final rutaPrincipal = Polyline(
            points: puntosRuta,
            strokeWidth: 6,
            color: _colorPrimario,
            borderColor: Colors.white,
            borderStrokeWidth: 2,
          );

          setState(() {
            _rutasActuales = [rutaPrincipal];
          });

          // Mover el mapa para mostrar toda la ruta
          _mapController.fitBounds(
            LatLngBounds.fromPoints(puntosRuta),
            options: const FitBoundsOptions(padding: EdgeInsets.all(60)),
          );

          _mostrarSnackBar('🗺️ Ruta detallada calculada - Sigue la línea azul');
        }
      } else {
        // Fallback a OSRM si OpenRouteService falla
        await _usarOSRMParaRuta(hospital);
      }
    } catch (e) {
      print('Error obteniendo ruta OpenRouteService: $e');
      // Fallback a OSRM
      await _usarOSRMParaRuta(hospital);
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  Future<void> _usarOSRMParaRuta(Hospital hospital) async {
    try {
      final response = await http.get(
        Uri.parse(
          'https://router.project-osrm.org/route/v1/driving/'
          '${_miUbicacion!.longitude},${_miUbicacion!.latitude};'
          '${hospital.longitud},${hospital.latitud}?overview=full&geometries=geojson'
        ),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final routes = data['routes'] as List;
        
        if (routes.isNotEmpty) {
          final geometry = routes[0]['geometry'];
          final coordinates = geometry['coordinates'] as List;
          
          final List<LatLng> puntosRuta = [];
          for (final coord in coordinates) {
            puntosRuta.add(LatLng(coord[1].toDouble(), coord[0].toDouble()));
          }

          final rutaPrincipal = Polyline(
            points: puntosRuta,
            strokeWidth: 6,
            color: _colorPrimario,
            borderColor: Colors.white,
            borderStrokeWidth: 2,
          );

          setState(() {
            _rutasActuales = [rutaPrincipal];
          });

          _mapController.fitBounds(
            LatLngBounds.fromPoints(puntosRuta),
            options: const FitBoundsOptions(padding: EdgeInsets.all(60)),
          );

          _mostrarSnackBar('🗺️ Ruta detallada calculada - Sigue la línea azul');
        }
      } else {
        _crearRutaRecta(hospital);
      }
    } catch (e) {
      _crearRutaRecta(hospital);
    }
  }

  void _crearRutaRecta(Hospital hospital) {
    setState(() {
      _rutasActuales = [
        Polyline(
          points: [_miUbicacion!, LatLng(hospital.latitud, hospital.longitud)],
          strokeWidth: 4,
          color: Colors.orange.withOpacity(0.7),
          borderColor: Colors.white,
          borderStrokeWidth: 1,
          strokeCap: StrokeCap.round,
        )
      ];
    });

    _mapController.fitBounds(
      LatLngBounds.fromPoints([_miUbicacion!, LatLng(hospital.latitud, hospital.longitud)]),
      options: const FitBoundsOptions(padding: EdgeInsets.all(50)),
    );

    _mostrarSnackBar('📍 Dirección general mostrada');
  }

  void _limpiarRuta() {
    setState(() {
      _rutasActuales.clear();
      _hospitalSeleccionado = null;
    });
  }

  void _mostrarSnackBar(String mensaje) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(Icons.directions, color: Colors.white, size: 20),
            SizedBox(width: 8),
            Expanded(child: Text(mensaje)),
          ],
        ),
        backgroundColor: _colorPrimario,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  Future<void> _abrirComoLlegar(double lat, double lng) async {
    final String url = 'https://www.google.com/maps/dir/?api=1'
        '&origin=${_miUbicacion!.latitude},${_miUbicacion!.longitude}'
        '&destination=$lat,$lng'
        '&travelmode=driving'
        '&dir_action=navigate';
    
    if (await canLaunchUrl(Uri.parse(url))) {
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    } else {
      _mostrarSnackBar('❌ No se pudo abrir la aplicación de mapas');
    }
  }

  void _centrarEnMiUbicacion() {
    if (_miUbicacion != null) {
      _limpiarRuta();
      _mapController.move(_miUbicacion!, 17.0); // Zoom más cercano
    }
  }

  void _mostrarDetallesHospital(Hospital hospital) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.42,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.3),
              blurRadius: 20,
              offset: Offset(0, -5),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 60,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              SizedBox(height: 16),
              Row(
                children: [
                  Container(
                    padding: EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: _colorPrimario.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(Icons.local_hospital, color: _colorPrimario, size: 24),
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      hospital.nombre,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: _colorPrimario,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              SizedBox(height: 16),
              _buildInfoItem(Icons.location_on, hospital.direccion),
              SizedBox(height: 10),
              _buildInfoItemTelefono(hospital.telefono),
              SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _colorPrimario,
                        foregroundColor: Colors.white,
                        padding: EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      onPressed: () {
                        Navigator.pop(context);
                        _mostrarRutaDetallada(hospital);
                      },
                      icon: Icon(Icons.directions, size: 18),
                      label: Text(
                        'RUTA',
                        style: TextStyle(fontSize: 12),
                      ),
                    ),
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _colorSecundario,
                        foregroundColor: Colors.white,
                        padding: EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      onPressed: () {
                        Navigator.pop(context);
                        _abrirComoLlegar(hospital.latitud, hospital.longitud);
                      },
                      icon: Icon(Icons.navigation, size: 18),
                      label: Text(
                        'NAVEGAR',
                        style: TextStyle(fontSize: 12),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfoItem(IconData icon, String text) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: _colorPrimario, size: 18),
        SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: TextStyle(fontSize: 13, color: Colors.grey[700]),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  Widget _buildInfoItemTelefono(String telefono) {
    // Dividir los teléfonos por comas y crear una lista
    List<String> telefonos = telefono.split(',').map((t) => t.trim()).toList();
    
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Icons.phone, color: _colorPrimario, size: 18),
        SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Teléfono:',
                style: TextStyle(fontSize: 13, color: Colors.grey[700]),
              ),
              SizedBox(height: 4),
              // Mostrar cada teléfono en una línea separada
              ...telefonos.map((telefonoIndividual) => 
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  margin: EdgeInsets.only(bottom: 4),
                  decoration: BoxDecoration(
                    color: _colorPrimario.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: SelectableText(
                    telefonoIndividual,
                    style: TextStyle(
                      fontSize: 12,
                      color: _colorPrimario,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                )
              ).toList(),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _fondoColor,
      appBar: AppBar(
        backgroundColor: _colorPrimario,
        foregroundColor: Colors.white,
        title: Text(
          '🏥 Hospitales Cercanos',
          style: TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 16,
          ),
        ),
        centerTitle: true,
        elevation: 1,
        actions: [
          IconButton(
            icon: Icon(Icons.my_location, size: 22),
            onPressed: _centrarEnMiUbicacion,
            tooltip: 'Mi ubicación exacta',
          ),
          if (_rutasActuales.isNotEmpty)
            IconButton(
              icon: Icon(Icons.clear, size: 22),
              onPressed: _limpiarRuta,
              tooltip: 'Limpiar ruta',
            ),
        ],
      ),
      body: Column(
        children: [
          // Indicador de ruta activa
          if (_rutasActuales.isNotEmpty && _hospitalSeleccionado != null)
            Container(
              padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [_colorPrimario.withOpacity(0.9), _colorPrimario.withOpacity(0.7)],
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                ),
              ),
              child: SafeArea(
                bottom: false,
                child: Row(
                  children: [
                    Icon(Icons.directions, color: Colors.white, size: 18),
                    SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Ruta activa:',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          Text(
                            _hospitalSeleccionado!.nombre,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        'DETALLADA',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          
          // Mapa
          Expanded(
            flex: 2,
            child: _buildMapa(),
          ),
          
          // Lista de hospitales
          Expanded(
            flex: 1,
            child: _buildListaHospitales(),
          ),
        ],
      ),
      floatingActionButton: Container(
        margin: EdgeInsets.only(bottom: 16),
        child: FloatingActionButton(
          backgroundColor: _colorSecundario,
          foregroundColor: Colors.white,
          onPressed: _buscarHospitales,
          mini: true,
          child: _cargando
              ? SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : Icon(Icons.search, size: 20),
        ),
      ),
    );
  }

  Widget _buildMapa() {
    return Padding(
      padding: EdgeInsets.all(8.0),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: FlutterMap(
          mapController: _mapController,
          options: MapOptions(
            center: _miUbicacion ?? LatLng(-17.3895, -66.1568),
            zoom: _miUbicacion != null ? 17.0 : 12.0, // Zoom más cercano
            maxZoom: 19.0, // Zoom máximo aumentado
            minZoom: 10.0,
          ),
          children: [
            TileLayer(
              urlTemplate: 'https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png',
              subdomains: ['a', 'b', 'c'],
              userAgentPackageName: 'com.example.brayanfirebase',
            ),
            
            if (_rutasActuales.isNotEmpty)
              PolylineLayer(
                polylines: _rutasActuales,
              ),
            
            MarkerLayer(
              markers: _buildMarcadores(),
            ),
          ],
        ),
      ),
    );
  }

  List<Marker> _buildMarcadores() {
    final List<Marker> marcadores = [];

    // Marcador de mi ubicación (fijo y preciso)
    if (_miUbicacionMarker != null) {
      marcadores.add(_miUbicacionMarker!);
    }

    // Marcadores de hospitales
    for (int i = 0; i < _hospitales.length; i++) {
      final hospital = _hospitales[i];
      final bool esSeleccionado = _hospitalSeleccionado == hospital;
      
      marcadores.add(
        Marker(
          point: LatLng(hospital.latitud, hospital.longitud),
          width: 38,
          height: 38,
          child: Container(
            decoration: BoxDecoration(
              color: esSeleccionado ? Colors.orange : Colors.red,
              shape: BoxShape.circle,
              border: Border.all(
                color: Colors.white, 
                width: esSeleccionado ? 2 : 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: (esSeleccionado ? Colors.orange : Colors.red).withOpacity(0.3),
                  blurRadius: 4,
                  offset: Offset(0, 1),
                ),
              ],
            ),
            child: Icon(
              Icons.local_hospital,
              color: Colors.white,
              size: esSeleccionado ? 18 : 16,
            ),
          ),
        ),
      );
    }

    return marcadores;
  }

  Widget _buildListaHospitales() {
    return Column(
      children: [
        Container(
          padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.1),
                blurRadius: 8,
                offset: Offset(0, -2),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                padding: EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: _colorPrimario.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(Icons.medical_services, color: _colorPrimario, size: 18),
              ),
              SizedBox(width: 8),
              Text(
                'Hospitales Cercanos',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: _colorPrimario,
                  fontSize: 14,
                ),
              ),
              Spacer(),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: _colorPrimario,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '${_hospitales.length}',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),
        
        Expanded(
          child: _hospitales.isEmpty
              ? _buildEstadoVacio()
              : ListView.builder(
                  padding: EdgeInsets.all(0),
                  itemCount: _hospitales.length,
                  itemBuilder: (context, index) {
                    final hospital = _hospitales[index];
                    return _buildItemHospital(hospital, index);
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildEstadoVacio() {
    return Container(
      padding: EdgeInsets.all(20),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.medical_services_outlined,
            size: 60,
            color: Colors.grey[400],
          ),
          SizedBox(height: 16),
          Text(
            _ubicacionObtenida 
                ? 'Presiona la lupa para buscar hospitales cercanos'
                : 'Obteniendo tu ubicación...',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.grey[600],
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildItemHospital(Hospital hospital, int index) {
    final bool esSeleccionado = _hospitalSeleccionado == hospital;
    
    return Container(
      margin: EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: Material(
        elevation: esSeleccionado ? 2 : 1,
        borderRadius: BorderRadius.circular(12),
        color: esSeleccionado ? _colorPrimario.withOpacity(0.1) : Colors.white,
        child: ListTile(
          contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          leading: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: esSeleccionado ? _colorPrimario : _colorSecundario,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.local_hospital,
              color: Colors.white,
              size: 18,
            ),
          ),
          title: Text(
            hospital.nombre,
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: esSeleccionado ? _colorPrimario : Colors.black,
              fontSize: 13,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(height: 2),
              Row(
                children: [
                  Icon(Icons.location_on, size: 12, color: Colors.grey[600]),
                  SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      hospital.direccion,
                      style: TextStyle(
                        fontSize: 11, 
                        color: Colors.grey[600],
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              SizedBox(height: 2),
              // Mostrar teléfonos uno debajo del otro
              ..._buildTelefonosLista(hospital.telefono),
            ],
          ),
          trailing: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 2,
                  offset: Offset(0, 1),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: Icon(
                    Icons.directions, 
                    color: esSeleccionado ? _colorPrimario : _colorPrimario,
                    size: 16,
                  ),
                  padding: EdgeInsets.all(4),
                  constraints: BoxConstraints(),
                  onPressed: () => _mostrarRutaDetallada(hospital),
                  tooltip: 'Ruta detallada',
                ),
                Container(
                  width: 1,
                  height: 16,
                  color: Colors.grey[300],
                ),
                IconButton(
                  icon: Icon(
                    Icons.navigation, 
                    color: _colorSecundario,
                    size: 16,
                  ),
                  padding: EdgeInsets.all(4),
                  constraints: BoxConstraints(),
                  onPressed: () => _abrirComoLlegar(hospital.latitud, hospital.longitud),
                  tooltip: 'Abrir navegación',
                ),
              ],
            ),
          ),
          onTap: () => _mostrarDetallesHospital(hospital),
        ),
      ),
    );
  }

  List<Widget> _buildTelefonosLista(String telefono) {
    // Dividir los teléfonos por comas
    List<String> telefonos = telefono.split(',').map((t) => t.trim()).toList();
    
    return telefonos.map((telefonoIndividual) => 
      Padding(
        padding: EdgeInsets.only(top: 1),
        child: Row(
          children: [
            Icon(Icons.phone, size: 10, color: Colors.grey[500]),
            SizedBox(width: 4),
            Expanded(
              child: Text(
                telefonoIndividual,
                style: TextStyle(
                  fontSize: 9, 
                  color: Colors.grey[500],
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      )
    ).toList();
  }
}

class Hospital {
  final String nombre;
  final String direccion;
  final String telefono;
  final double latitud;
  final double longitud;

  Hospital({
    required this.nombre,
    required this.direccion,
    required this.telefono,
    required this.latitud,
    required this.longitud,
  });
}