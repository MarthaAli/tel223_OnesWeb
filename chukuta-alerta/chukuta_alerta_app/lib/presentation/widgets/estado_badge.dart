import 'package:flutter/material.dart';

class EstadoBadge extends StatelessWidget {
  final String estado;
  const EstadoBadge({super.key, required this.estado});

  @override
  Widget build(BuildContext context) {
    IconData icon = Icons.info_outline;
    Color bg = const Color(0xFFE0E7FF);
    Color fg = const Color(0xFF3730A3);

    switch (estado.toLowerCase()) {
      case 'en revisión':
        icon = Icons.search;
        break;
      case 'pendiente':
        icon = Icons.schedule;
        bg = const Color(0xFFFEF3C7);
        fg = const Color(0xFFB45309);
        break;
      case 'atendido':
      case 'validada':
        icon = Icons.check_circle_outline;
        bg = const Color(0xFFD1FAE5);
        fg = const Color(0xFF047857);
        break;
      case 'rechazado':
      case 'rechazada':
        icon = Icons.cancel_outlined;
        bg = const Color(0xFFFEE2E2);
        fg = const Color(0xFFB91C1C);
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [Icon(icon, size: 13, color: fg), const SizedBox(width: 4), Text(
        estado,
        style: TextStyle(color: fg, fontSize: 11, fontWeight: FontWeight.w700),
      ),]),
    );
  }
}