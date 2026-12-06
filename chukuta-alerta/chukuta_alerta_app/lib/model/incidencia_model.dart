int _toInt(dynamic value, [int fallback = 0]) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value.trim()) ?? fallback;
  return fallback;
}

double _toDouble(dynamic value, [double fallback = 0.0]) {
  if (value is double) return value;
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value.trim()) ?? fallback;
  return fallback;
}

class EvidenciaItem {
  final int idEvidencia;
  final String tipoEvidencia;
  final String urlArchivo;
  final String? descripcion;

  EvidenciaItem({
    required this.idEvidencia,
    required this.tipoEvidencia,
    required this.urlArchivo,
    this.descripcion,
  });

  factory EvidenciaItem.fromJson(Map<String, dynamic> json) {
    return EvidenciaItem(
      idEvidencia: _toInt(json['id_evidencia'] ?? json['id']),
      tipoEvidencia: (json['tipo_evidencia'] ?? 'REPORTE_CIUDADANO').toString(),
      urlArchivo: (json['url_archivo'] ?? json['url'] ?? '').toString(),
      descripcion: json['descripcion']?.toString(),
    );
  }
}

class HistorialItem {
  final int idHistorial;
  final String estadoNuevo;
  final String actor;
  final String? observacion;
  final String creadoEn;

  HistorialItem({
    required this.idHistorial,
    required this.estadoNuevo,
    required this.actor,
    this.observacion,
    required this.creadoEn,
  });

  factory HistorialItem.fromJson(Map<String, dynamic> json) {
    return HistorialItem(
      idHistorial: _toInt(json['id_historial_estado'] ?? json['id']),
      estadoNuevo: (json['estado_nuevo'] ?? json['estado'] ?? '').toString(),
      actor: (json['actor'] ?? 'Sistema').toString(),
      observacion: json['observacion_constancia']?.toString() ?? json['observacion']?.toString(),
      creadoEn: (json['creado_en'] ?? '').toString(),
    );
  }
}

class IncidenciaModel {
  final int id;
  final String tipo; // 'REPORTE' o 'ZONA_ROJA'
  final String codigo;
  final String categoria;
  final String zona;
  final String? macrodistrito;
  final String estado;
  final String descripcion;
  final double latitud;
  final double longitud;
  final String direccionOsm;
  final String? referenciaUbicacion;
  final String creadoEn;
  final List<EvidenciaItem> evidencias;
  final List<HistorialItem> historial;

  IncidenciaModel({
    required this.id,
    required this.tipo,
    required this.codigo,
    required this.categoria,
    required this.zona,
    this.macrodistrito,
    required this.estado,
    required this.descripcion,
    required this.latitud,
    required this.longitud,
    required this.direccionOsm,
    this.referenciaUbicacion,
    required this.creadoEn,
    this.evidencias = const [],
    this.historial = const [],
  });

  bool get esZonaRoja => tipo == 'ZONA_ROJA';

  factory IncidenciaModel.fromJson(Map<String, dynamic> json, {String? tipoForzado}) {
    final tipoDetectado = tipoForzado ??
        json['tipo']?.toString() ??
        (json.containsKey('id_zona_roja') ? 'ZONA_ROJA' : 'REPORTE');

    final idDetectado = _toInt(
      json['id'] ?? json['id_reporte_urbano'] ?? json['id_zona_roja'],
    );

    final rawCat = json['categoria'];
    final categoriaNombre = rawCat is Map
        ? (rawCat['nombre'] ?? '').toString()
        : (rawCat ?? json['nombre_categoria'] ?? '').toString();

    final rawZona = json['zona'];
    final zonaNombre = rawZona is Map
        ? (rawZona['nombre'] ?? '').toString()
        : (rawZona ?? json['nombre_zona'] ?? '').toString();

    final rawEstado = json['estado'];
    final estadoNombre = rawEstado is Map
        ? (rawEstado['nombre'] ?? '').toString()
        : (rawEstado ?? json['nombre_estado'] ?? 'Recibido').toString();

    return IncidenciaModel(
      id: idDetectado,
      tipo: tipoDetectado,
      codigo: (json['codigo'] ?? '').toString(),
      categoria: categoriaNombre,
      zona: zonaNombre,
      macrodistrito: json['macrodistrito']?.toString(),
      estado: estadoNombre,
      descripcion: (json['descripcion'] ?? '').toString(),
      latitud: _toDouble(json['latitud']),
      longitud: _toDouble(json['longitud']),
      direccionOsm: (json['direccion_osm'] ?? '').toString(),
      referenciaUbicacion: json['referencia_ubicacion']?.toString(),
      creadoEn: (json['creado_en'] ?? '').toString(),
      evidencias: (json['evidencias'] as List? ?? [])
          .whereType()
          .map((e) => EvidenciaItem.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      historial: (json['historial'] as List? ?? [])
          .whereType()
          .map((e) => HistorialItem.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
    );
  }
}