import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:get/get.dart';
import 'package:latlong2/latlong.dart';
import '../../application/reportar_controller.dart';
import '../../model/app_constants.dart';
import '../../model/ubicacion_seleccionada.dart';


class SeleccionarUbicacionScreen extends StatefulWidget {
  const SeleccionarUbicacionScreen({super.key});


  @override
  State<SeleccionarUbicacionScreen> createState() => _SeleccionarUbicacionScreenState();
}


class _SeleccionarUbicacionScreenState extends State<SeleccionarUbicacionScreen> {
  final ReportarController _ctrl = Get.find<ReportarController>();
  LatLng _centro = const LatLng(AppConstants.defaultLat, AppConstants.defaultLon);
  UbicacionSeleccionada? _ubicacionActual;
  bool _resolviendo = false;


  @override
  void initState() {
    super.initState();
    final previa = _ctrl.ubicacion.value;
    if (previa != null) {
      _centro = LatLng(previa.latitud, previa.longitud);
    }
    _actualizarDireccion(_centro);
  }


  Future<void> _actualizarDireccion(LatLng punto) async {
    setState(() => _resolviendo = true);
    final res = await _ctrl.resolverCoordenadasMapa(punto.latitude, punto.longitude);
    if (mounted) {
      setState(() {
        _ubicacionActual = res;
        _resolviendo = false;
      });
    }
  }


  @override
  Widget build(BuildContext context) {
    final acento = _ctrl.esZonaRoja.value ? AppConstants.rojoZona : AppConstants.azulPrimario;


    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: TextButton.icon(
                onPressed: () => Get.back(),
                icon: Icon(Icons.arrow_back, color: acento),
                label: Text('Volver', style: TextStyle(color: acento, fontWeight: FontWeight.w700)),
              ),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: Text(
                'Seleccionar ubicación',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(22),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      FlutterMap(
                        options: MapOptions(
                          initialCenter: _centro,
                          initialZoom: 15,
                          maxZoom: 19,
                          onPositionChanged: (camera, hasGesture) {
                            _centro = camera.center;
                          },
                          onMapEvent: (event) {
                            if (event is MapEventMoveEnd) {
                              _actualizarDireccion(_centro);
                            }
                          },
                        ),
                        children: [
                          TileLayer(
                            urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                            userAgentPackageName: 'bo.edu.ucb.chukuta_alerta',
                          ),
                        ],
                      ),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 36),
                        child: Icon(Icons.location_on, size: 46, color: acento),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Container(
              margin: const EdgeInsets.all(16),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                  boxShadow: const [BoxShadow(color: Color(0x10172D64), blurRadius: 14, offset: Offset(0, 4))],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Ubicación seleccionada',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Icon(Icons.location_on_outlined, color: acento, size: 18),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          _resolviendo
                              ? 'Obteniendo dirección de OpenStreetMap...'
                              : (_ubicacionActual?.direccionOsm ?? 'La Paz, Bolivia'),
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Puedes mover el mapa para ajustar el punto.',
                    style: TextStyle(fontSize: 11.5, color: AppConstants.textoSecundario),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    height: 46,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: acento,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: (_ubicacionActual == null || _resolviendo)
                          ? null
                          : () {
                              _ctrl.aplicarUbicacion(_ubicacionActual!);
                              Get.back();
                            },
                      child: const Text(
                        'Confirmar ubicación',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
