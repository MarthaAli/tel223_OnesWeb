import 'dart:convert';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import '../model/ubicacion_seleccionada.dart';

class OsmLocationService {
  Future<Position> obtenerGpsActual() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw Exception('Activa el GPS de tu teléfono para obtener tu ubicación.');
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        throw Exception('Permiso de ubicación denegado. Puedes seleccionar el lugar manualmente en el mapa.');
      }
    }

    if (permission == LocationPermission.deniedForever) {
      throw Exception('Permiso de ubicación bloqueado. Abre Ajustes del teléfono y permite la ubicación para Chukuta Alerta.');
    }

    return await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(accuracy: LocationAccuracy.high, timeLimit: Duration(seconds: 30)),
    );
  }

  Future<UbicacionSeleccionada> resolverDireccionOsm(double lat, double lon) async {
    try {
      final uri = Uri.parse(
        'https://nominatim.openstreetmap.org/reverse?format=jsonv2&lat=$lat&lon=$lon&zoom=18&addressdetails=1',
      );
      final resp = await http.get(
        uri,
        headers: {
          'User-Agent': 'ChukutaAlertaApp/1.0 (TEL223-UCB-LaPaz)',
          'Accept-Language': 'es',
        },
      ).timeout(const Duration(seconds: 8));

      if (resp.statusCode == 200) {
        final data = jsonDecode(utf8.decode(resp.bodyBytes));
        final address = data['address'] as Map<String, dynamic>? ?? {};

        final calle = address['road'] ?? address['pedestrian'] ?? address['footway'] ?? '';
        final barrio = address['suburb'] ?? address['neighbourhood'] ?? address['city_district'] ?? 'La Paz';
        final ciudad = address['city'] ?? address['town'] ?? 'La Paz';

        final partes = [
          if (calle.toString().isNotEmpty) calle.toString(),
          if (barrio.toString().isNotEmpty) barrio.toString(),
          ciudad.toString(),
        ];

        return UbicacionSeleccionada(
          latitud: double.parse(lat.toStringAsFixed(6)),
          longitud: double.parse(lon.toStringAsFixed(6)),
          direccionOsm: partes.isNotEmpty ? partes.join(', ') : (data['display_name'] ?? 'La Paz, Bolivia'),
          zonaDetectada: barrio.toString(),
          osmPlaceId: data['place_id'] != null ? 'osm-${data['place_id']}' : null,
        );
      }
    } catch (_) {}

    return UbicacionSeleccionada(
      latitud: double.parse(lat.toStringAsFixed(6)),
      longitud: double.parse(lon.toStringAsFixed(6)),
      direccionOsm: 'Ubicación marcada en mapa (${lat.toStringAsFixed(4)},${lon.toStringAsFixed(4)}), La Paz',
      zonaDetectada: null,
      osmPlaceId: null,
    );
  }

  Future<UbicacionSeleccionada> obtenerUbicacionActualCompleta() async {
    final pos = await obtenerGpsActual();
    return await resolverDireccionOsm(pos.latitude, pos.longitude);
  }
}