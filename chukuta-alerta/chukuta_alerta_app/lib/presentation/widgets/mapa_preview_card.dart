import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

class MapaPreviewCard extends StatelessWidget {
  final double latitud;
  final double longitud;
  final Color colorPin;
  final double height;

  const MapaPreviewCard({
    super.key,
    required this.latitud,
    required this.longitud,
    required this.colorPin,
    this.height = 135,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: FlutterMap(
          options: MapOptions(
            initialCenter: LatLng(latitud, longitud),
            initialZoom: 15.5,
            maxZoom: 19,
            interactionOptions: const InteractionOptions(flags: InteractiveFlag.none),
          ),
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'bo.edu.ucb.chukuta_alerta',
            ),
            MarkerLayer(
              markers: [
                Marker(
                  point: LatLng(latitud, longitud),
                  width: 38,
                  height: 38,
                  child: Icon(Icons.location_on, color: colorPin, size: 38),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}