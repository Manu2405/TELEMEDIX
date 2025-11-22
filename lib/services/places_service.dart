import 'dart:convert';
import 'package:http/http.dart' as http;

class PlaceResult {
  final String placeId;
  final String nombre;
  final String direccion;
  final double lat;
  final double lng;

  PlaceResult({
    required this.placeId,
    required this.nombre,
    required this.direccion,
    required this.lat,
    required this.lng,
  });
}

class PlacesService {
  final String apiKey;
  PlacesService(this.apiKey);

  Future<List<PlaceResult>> buscarHospitalesCercanos({
    required double lat,
    required double lng,
    int radius = 5000, // 5 km
  }) async {
    final url = Uri.parse(
      'https://maps.googleapis.com/maps/api/place/nearbysearch/json'
      '?location=$lat,$lng&radius=$radius&type=hospital&key=$apiKey',
    );

    final r = await http.get(url);
    if (r.statusCode != 200) {
      throw Exception('Error Places (${r.statusCode})');
    }
    final data = json.decode(r.body) as Map<String, dynamic>;
    final results = (data['results'] as List?) ?? [];

    return results.map((e) {
      final loc = e['geometry']['location'];
      return PlaceResult(
        placeId: e['place_id'] ?? '',
        nombre: e['name'] ?? 'Hospital',
        direccion: e['vicinity'] ?? '',
        lat: (loc['lat'] as num).toDouble(),
        lng: (loc['lng'] as num).toDouble(),
      );
    }).toList();
  }
}
