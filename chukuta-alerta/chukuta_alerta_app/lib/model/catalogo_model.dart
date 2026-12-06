class ZonaCatalogo {
  final int idZona;
  final String nombre;
  final int idMacrodistrito;
  final String macrodistrito;

  ZonaCatalogo({
    required this.idZona,
    required this.nombre,
    required this.idMacrodistrito,
    required this.macrodistrito,
  });

  factory ZonaCatalogo.fromJson(Map<String, dynamic> json) {
    return ZonaCatalogo(
      idZona: json['id_zona'],
      nombre: json['nombre'],
      idMacrodistrito: json['id_macrodistrito'],
      macrodistrito: json['macrodistrito'] ?? '',
    );
  }
}

class CategoriaCatalogo {
  final int idCategoria;
  final String nombre;
  final String tipoEntidad;

  CategoriaCatalogo({
    required this.idCategoria,
    required this.nombre,
    required this.tipoEntidad,
  });

  factory CategoriaCatalogo.fromJson(Map<String, dynamic> json) {
    return CategoriaCatalogo(
      idCategoria: json['id_categoria'],
      nombre: json['nombre'],
      tipoEntidad: json['tipo_entidad'] ?? '',
    );
  }
}

class CatalogosData {
  final List<ZonaCatalogo> zonas;
  final List<CategoriaCatalogo> categoriasReporte;
  final List<CategoriaCatalogo> categoriasZonaRoja;

  CatalogosData({
    required this.zonas,
    required this.categoriasReporte,
    required this.categoriasZonaRoja,
  });

  factory CatalogosData.fromJson(Map<String, dynamic> json) {
    return CatalogosData(
      zonas: (json['zonas'] as List? ?? [])
          .map((e) => ZonaCatalogo.fromJson(e))
          .toList(),
      categoriasReporte: (json['categorias_reporte'] as List? ?? [])
          .map((e) => CategoriaCatalogo.fromJson(e))
          .toList(),
      categoriasZonaRoja: (json['categorias_zona_roja'] as List? ?? [])
          .map((e) => CategoriaCatalogo.fromJson(e))
          .toList(),
    );
  }
}