import 'dart:typed_data';
import '../model/incidencia_model.dart';
import 'api_client_service.dart';

class IncidenciaService {
  final ApiClientService _client;
  IncidenciaService(this._client);

  Future<List<IncidenciaModel>> obtenerPinesMapa() async {
    // auth: true (por defecto) para enviar el JWT Bearer y evitar el 401
    final data = await _client.get('/mapa');

    if (data is List) {
      return data
          .whereType()
          .map((e) => IncidenciaModel.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    }

    final mapData = data is Map ? Map<String, dynamic>.from(data) : <String, dynamic>{};

    final rawReportes = (mapData['reportes'] ?? mapData['reportes_urbanos'] ?? []) as List? ?? [];
    final rawZonas = (mapData['zonas_rojas'] ?? mapData['zonas'] ?? []) as List? ?? [];

    final reportes = rawReportes
        .whereType()
        .map((e) => IncidenciaModel.fromJson(Map<String, dynamic>.from(e), tipoForzado: 'REPORTE'))
        .toList();

    final zonas = rawZonas
        .whereType()
        .map((e) => IncidenciaModel.fromJson(Map<String, dynamic>.from(e), tipoForzado: 'ZONA_ROJA'))
        .toList();

    return [...reportes, ...zonas];
  }

  Future<List<IncidenciaModel>> listarMisReportes() async {
    final data = await _client.get('/reportes');
    final lista = data is List
        ? data
        : (data is Map && data['reportes'] is List ? data['reportes'] as List : <dynamic>[]);
    return lista
        .whereType()
        .map((e) => IncidenciaModel.fromJson(Map<String, dynamic>.from(e), tipoForzado: 'REPORTE'))
        .toList();
  }

  Future<List<IncidenciaModel>> listarMisZonasRojas() async {
    final data = await _client.get('/zonas');
    final lista = data is List
        ? data
        : (data is Map && data['zonas_rojas'] is List ? data['zonas_rojas'] as List : <dynamic>[]);
    return lista
        .whereType()
        .map((e) => IncidenciaModel.fromJson(Map<String, dynamic>.from(e), tipoForzado: 'ZONA_ROJA'))
        .toList();
  }

  Future<IncidenciaModel> obtenerDetalleReporte(int idReporte) async {
    final data = await _client.get('/integrados/reportes/$idReporte');
    final mapData = data is Map ? Map<String, dynamic>.from(data) : <String, dynamic>{};
    final payload = mapData['reporte'] is Map
        ? Map<String, dynamic>.from(mapData['reporte'])
        : mapData;
    return IncidenciaModel.fromJson(payload, tipoForzado: 'REPORTE');
  }

  Future<IncidenciaModel> obtenerDetalleZonaRoja(int idZonaRoja) async {
    final data = await _client.get('/integrados/zonas/$idZonaRoja');
    final mapData = data is Map ? Map<String, dynamic>.from(data) : <String, dynamic>{};
    final payload = mapData['zona_roja'] is Map
        ? Map<String, dynamic>.from(mapData['zona_roja'])
        : mapData;
    return IncidenciaModel.fromJson(payload, tipoForzado: 'ZONA_ROJA');
  }

  Future crearReporteUrbano({
    required int idCategoria,
    required int idZona,
    required String descripcion,
    required double latitud,
    required double longitud,
    required String direccionOsm,
    String? referenciaUbicacion,
    String? osmPlaceId,
  }) async {
    final resp = await _client.post('/reportes', {
      'id_categoria': idCategoria,
      'id_zona': idZona,
      'descripcion': descripcion.trim(),
      'latitud': latitud,
      'longitud': longitud,
      'direccion_osm': direccionOsm,
      'referencia_ubicacion': referenciaUbicacion?.trim(),
      'osm_place_id': osmPlaceId,
    });

    if (resp is Map) {
      final mapResp = Map<String, dynamic>.from(resp);
      if (mapResp['reporte'] is Map) {
        return {
          ...mapResp,
          ...Map<String, dynamic>.from(mapResp['reporte']),
        };
      }
      return mapResp;
    }
    return <String, dynamic>{};
  }

  Future<void> subirEvidenciaReporte({
    required int idReporte,
    required Uint8List bytes,
    required String filename,
    String descripcion = 'Evidencia ciudadana inicial',
  }) async {
    await _client.subirImagenMultipartBytes(
      '/reportes/$idReporte/evidencia',
      bytes,
      filename: filename,
      descripcion: descripcion,
    );
  }

  Future crearZonaRoja({
    required int idCategoria,
    required int idZona,
    required String descripcion,
    required double latitud,
    required double longitud,
    required String direccionOsm,
    String? referenciaUbicacion,
    String? osmPlaceId,
  }) async {
    final resp = await _client.post('/zonas', {
      'id_categoria': idCategoria,
      'id_zona': idZona,
      'descripcion': descripcion.trim(),
      'latitud': latitud,
      'longitud': longitud,
      'direccion_osm': direccionOsm,
      'referencia_ubicacion': referenciaUbicacion?.trim(),
      'osm_place_id': osmPlaceId,
    });

    if (resp is Map) {
      final mapResp = Map<String, dynamic>.from(resp);
      if (mapResp['zona_roja'] is Map) {
        return {
          ...mapResp,
          ...Map<String, dynamic>.from(mapResp['zona_roja']),
        };
      }
      return mapResp;
    }
    return <String, dynamic>{};
  }
}