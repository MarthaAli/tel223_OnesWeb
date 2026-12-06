import 'package:flutter/material.dart';
import '../../model/app_constants.dart';
import '../../model/incidencia_model.dart';
import 'estado_badge.dart';

class IncidenciaCard extends StatelessWidget {
  final IncidenciaModel item;
  final VoidCallback onTap;

  const IncidenciaCard({super.key, required this.item, required this.onTap});

  IconData _iconoCategoria(String cat) {
    final c = cat.toLowerCase();
    if (c.contains('alumbrado')) return Icons.lightbulb_outline;
    if (c.contains('vía') || c.contains('bache')) return Icons.add_road;
    if (c.contains('limpieza') || c.contains('basura')) return Icons.delete_outline;
    if (c.contains('robo') || c.contains('asalto')) return Icons.gpp_bad_outlined;
    if (c.contains('acoso')) return Icons.warning_amber_rounded;
    if (c.contains('seguridad') || c.contains('iluminación')) return Icons.visibility_off_outlined;
    return Icons.more_horiz;
  }

  @override
  Widget build(BuildContext context) {
    final acento = item.esZonaRoja ? AppConstants.rojoZona : AppConstants.azulPrimario;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppConstants.cardBlanco,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: acento.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(_iconoCategoria(item.categoria), color: acento, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          item.categoria,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                            color: AppConstants.textoPrincipal,
                          ),
                        ),
                      ),
                      EstadoBadge(estado: item.estado),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${item.codigo} · ${item.creadoEn.split('T').first}',
                    style: const TextStyle(fontSize: 11.5, color: AppConstants.textoSecundario),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(Icons.location_on_outlined, size: 14, color: acento),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          '${item.zona}, La Paz',
                          style: const TextStyle(fontSize: 12, color: AppConstants.textoSecundario),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Ver detalles →',
                    style: TextStyle(
                      color: acento,
                      fontWeight: FontWeight.w700,
                      fontSize: 12.5,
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