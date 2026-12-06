class UbicacionSeleccionada {
  final double latitud;
  final double longitud;
  final String direccionOsm;
  final String? zonaDetectada;
  final String? osmPlaceId;

  UbicacionSeleccionada({
    required this.latitud,
    required this.longitud,
    required this.direccionOsm,
    this.zonaDetectada,
    this.osmPlaceId,
  });
}