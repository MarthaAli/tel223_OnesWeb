import '../widgets/app_notificaciones.dart';
import '../widgets/app_estado.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:get/get.dart';
import 'package:latlong2/latlong.dart';
import '../../application/historial_controller.dart';
import '../../application/mapa_controller.dart';
import '../../model/app_constants.dart';
import '../../services/osm_location_service.dart';
import '../widgets/estado_badge.dart';


class MapaTab extends StatefulWidget {
  const MapaTab({super.key});


  @override
  State<MapaTab> createState() => _MapaTabState();
}


class _MapaTabState extends State<MapaTab> {
  final MapController _mapController = MapController();
  final OsmLocationService _locationService = OsmLocationService();
  bool _ubicando = false;
  LatLng? _ubicacionActual;

  Future<void> _centrarEnMiUbicacion(MapaController ctrl) async {
    if (_ubicando || ctrl.cargando.value || ctrl.errorCarga.value != null) return;
    setState(() => _ubicando = true);
    try {
      final posicion = await _locationService.obtenerGpsActual()
          .timeout(const Duration(seconds: 30));
      if (!mounted) return;
      final punto = LatLng(posicion.latitude, posicion.longitude);
      setState(() => _ubicacionActual = punto);
      if (!ctrl.cargando.value && ctrl.errorCarga.value == null) {
        _mapController.move(punto, 16);
      }
    } catch (e) {
      if (!mounted) return;
      final detalle = e.toString();
      final mensaje = detalle.contains('Activa el GPS') ||
              detalle.contains('Permiso de ubicación')
          ? detalle.replaceFirst('Exception: ', '')
          : 'No pudimos obtener tu ubicación. Comprueba el GPS e inténtalo nuevamente.';
      AppNotificaciones.mostrar('Ubicación no disponible', mensaje,
          backgroundColor: AppConstants.rojoZona,
          colorText: Colors.white,
          icon: const Icon(Icons.location_off_outlined, color: Colors.white),
          margin: const EdgeInsets.all(16),
          borderRadius: 16);
    } finally {
      if (mounted) setState(() => _ubicando = false);
    }
  }



  // Mismo centro y zoom de La Paz que el portal municipal web
  static const LatLng _centroLaPaz = LatLng(-16.4950, -68.1350);
  static const double _zoomLaPaz = 13.0;


  @override
  Widget build(BuildContext context) {
    final ctrl = Get.find<MapaController>();


    return SafeArea(
      child: Column(
        children: [
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Obx(() => IconButton(
                  onPressed: _ubicando || ctrl.cargando.value || ctrl.errorCarga.value != null
                      ? null : () => _centrarEnMiUbicacion(ctrl),
                  icon: _ubicando
                      ? const SizedBox(width: 18, height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.my_location, color: AppConstants.azulPrimario),
                  tooltip: 'Mi ubicación',
                )),
                const Text(
                  'CHUKUTA ALERTA',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: AppConstants.azulPrimario,
                  ),
                ),
                Obx(() => IconButton(
                      onPressed: ctrl.cargando.value ? null : ctrl.cargarPines,
                      icon: ctrl.cargando.value
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.refresh, color: AppConstants.azulPrimario),
                      tooltip: 'Actualizar mapa',
                    )),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Obx(() => Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _chipFiltro('Todos', 'TODOS', AppConstants.azulPrimario, ctrl),
                  const SizedBox(width: 8),
                  _chipFiltro('Reportes', 'REPORTE', AppConstants.azulPrimario, ctrl),
                  const SizedBox(width: 8),
                  _chipFiltro('Zonas Rojas', 'ZONA_ROJA', AppConstants.rojoZona, ctrl),
                ],
              )),
          const SizedBox(height: 12),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(22),
                child: Obx(() {
                  if (ctrl.cargando.value) return const AppEstado('Cargando mapa...', cargando: true);
                  if (ctrl.errorCarga.value != null) return AppEstado(ctrl.errorCarga.value!, reintentar: ctrl.cargarPines);
                  final pines = ctrl.pinesFiltrados;
                  return FlutterMap(
                    mapController: _mapController,
                    options: MapOptions(
                      initialCenter: _ubicacionActual ?? _centroLaPaz,
                      initialZoom: _ubicacionActual == null ? _zoomLaPaz : 16,
                      maxZoom: 19,
                    ),
                    children: [
                      TileLayer(
                        urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                        userAgentPackageName: 'bo.edu.ucb.chukuta_alerta',
                      ),
                      MarkerLayer(
                        markers: pines.map((pin) {
                          final color = pin.esZonaRoja ? AppConstants.rojoZona : AppConstants.azulPrimario;
                          final seleccionado = ctrl.pinSeleccionado.value?.id == pin.id &&
                              ctrl.pinSeleccionado.value?.tipo == pin.tipo;
                          return Marker(
                            point: LatLng(pin.latitud, pin.longitud),
                            width: seleccionado ? 48 : 40,
                            height: seleccionado ? 48 : 40,
                            child: GestureDetector(
                              onTap: () => ctrl.pinSeleccionado.value = pin,
                              child: Center(
                                child: ctrl.filtroActivo.value == 'TODOS'
                                    ? Container(
                                        width: seleccionado ? 38 : 32,
                                        height: seleccionado ? 38 : 32,
                                        decoration: BoxDecoration(
                                          color: Colors.white,
                                          shape: BoxShape.circle,
                                          border: Border.all(color: color, width: 2),
                                          boxShadow: const [BoxShadow(color: Color(0x33172D64), blurRadius: 5)],
                                        ),
                                        child: Icon(pin.esZonaRoja ? Icons.warning_amber_rounded : Icons.assignment_outlined, color: color, size: 18),
                                      )
                                    : Container(
                                        width: seleccionado ? 26 : 18,
                                        height: seleccionado ? 26 : 18,
                                        decoration: BoxDecoration(
                                          color: color.withValues(alpha: 0.42),
                                          shape: BoxShape.circle,
                                          border: seleccionado ? Border.all(color: color, width: 2) : null,
                                        ),
                                      ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      if (_ubicacionActual != null)
                        MarkerLayer(markers: [
                          Marker(
                            point: _ubicacionActual!,
                            width: 24,
                            height: 24,
                            child: IgnorePointer(child: Container(
                              decoration: BoxDecoration(
                                color: AppConstants.azulPrimario,
                                shape: BoxShape.circle,
                                border: Border.all(color: Colors.white, width: 3),
                              ),
                            )),
                          ),
                        ]),
                    ],
                  );
                }),
              ),
            ),
          ),
          Obx(() {
            final sel = ctrl.pinSeleccionado.value;
            return Container(
              margin: const EdgeInsets.all(16),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: sel == null ? AppConstants.bordeSuave : (sel.esZonaRoja ? AppConstants.rojoZona : AppConstants.azulPrimario)),
                  boxShadow: const [BoxShadow(color: Color(0x10172D64), blurRadius: 14, offset: Offset(0, 4))],
              ),
              child: sel == null
                  ? Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppConstants.inputFondo,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(Icons.location_on_outlined, color: AppConstants.azulPrimario),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                ctrl.pinesFiltrados.isEmpty
                                    ? 'Sin marcadores cargados aún'
                                    : 'Selecciona un marcador (${ctrl.pinesFiltrados.length})',
                                style: const TextStyle(fontWeight: FontWeight.w700),
                              ),
                              Text(
                                ctrl.pinesFiltrados.isEmpty
                                    ? 'Toca el botón de actualizar arriba a la derecha.'
                                    : 'Consulta información de reportes y zonas rojas en La Paz.',
                                style: const TextStyle(fontSize: 12, color: AppConstants.textoSecundario),
                              ),
                            ],
                          ),
                        ),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                '${sel.categoria} (${sel.codigo})',
                                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5),
                              ),
                            ),
                            EstadoBadge(estado: sel.estado),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          sel.direccionOsm,
                          style: const TextStyle(fontSize: 12, color: AppConstants.textoSecundario),
                        ),
                        const SizedBox(height: 8),
                        Align(
                          alignment: Alignment.centerRight,
                          child: Obx(() {
                            final historial = Get.find<HistorialController>();
                            return TextButton(
                              onPressed: historial.cargandoDetalle.value ? null : () => historial.abrirDetalle(sel),
                              child: Text(historial.cargandoDetalle.value ? 'Cargando detalle...' : 'Ver ficha completa →'),
                            );
                          }),
                        ),
                      ],
                    ),
            );
          }),
        ],
      ),
    );
  }


  Widget _chipFiltro(String label, String valor, Color color, MapaController ctrl) {
    final activo = ctrl.filtroActivo.value == valor;
    return GestureDetector(
      onTap: () {
        ctrl.filtroActivo.value = valor;
        ctrl.pinSeleccionado.value = null;
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: activo ? color : Colors.white,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: activo ? Colors.white : color,
            fontWeight: FontWeight.w700,
            fontSize: 12.5,
          ),
        ),
      ),
    );
  }
}
