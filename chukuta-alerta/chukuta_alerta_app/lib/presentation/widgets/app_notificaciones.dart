import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../model/app_constants.dart';

class AppNotificaciones {
  static void mostrar(String titulo, String mensaje, {
    Color? backgroundColor, Color? colorText, EdgeInsets? margin,
    double? borderRadius, Widget? icon, SnackPosition? snackPosition,
    Duration? duration,
  }) {
    final exito = titulo == 'Perfil actualizado' || titulo == 'Copiado';
    final parcial = titulo.startsWith('Reporte creado');
    final color = exito ? const Color(0xFF28805B) : parcial
        ? const Color(0xFF946419) : const Color(0xFFC43E54);
    final tecnico = mensaje.contains('SocketException') || mensaje.contains('ClientException') || mensaje.contains('TimeoutException');
    Get.snackbar(titulo, tecnico ? 'No pudimos conectar con el servidor. Comprueba tu conexión e inténtalo nuevamente.' : mensaje.replaceFirst('Exception: ', ''),
      backgroundColor: Colors.white, colorText: AppConstants.azulOscuro,
      margin: const EdgeInsets.all(16), borderRadius: 16,
      icon: Icon(exito ? Icons.check_circle_outline : parcial
          ? Icons.warning_amber_outlined : Icons.error_outline, color: color),
      borderColor: color, borderWidth: 1,
      snackPosition: snackPosition ?? SnackPosition.TOP,
      duration: duration ?? const Duration(seconds: 4));
  }
}
