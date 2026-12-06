import 'package:flutter/material.dart';
import '../../model/app_constants.dart';
class AppEstado extends StatelessWidget {
  final String mensaje;
  final bool cargando;
  final VoidCallback? reintentar;
  const AppEstado(this.mensaje, {super.key, this.cargando = false, this.reintentar});
  @override
  Widget build(BuildContext context) => Center(child: SingleChildScrollView(child: Padding(
    padding: const EdgeInsets.all(24), child: Column(mainAxisSize: MainAxisSize.min, children: [
      Container(width: 64, height: 64, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
        child: Center(child: cargando ? const CircularProgressIndicator() : Icon(reintentar == null ? Icons.inbox_outlined : Icons.error_outline, size: 32, color: reintentar == null ? AppConstants.azulPrimario : AppConstants.rojoZona))),
      const SizedBox(height: 16), Text(mensaje, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w600)),
      if (reintentar != null) ...[const SizedBox(height: 12), FilledButton.icon(onPressed: reintentar, icon: const Icon(Icons.refresh), label: const Text('Reintentar'))],
    ]),
  )));
}
