import '../widgets/app_notificaciones.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import '../../application/auth_controller.dart';
import '../../model/app_constants.dart';
import '../widgets/estado_badge.dart';


class ReporteEnviadoScreen extends StatelessWidget {
  const ReporteEnviadoScreen({super.key});


  @override
  Widget build(BuildContext context) {
    final rawArgs = Get.arguments;
    final args = rawArgs is Map ? Map<String, dynamic>.from(rawArgs) : <String, dynamic>{};


    final codigo = (args['codigo'] ?? 'CHA-00001').toString();
    final categoria = (args['categoria'] ?? 'Reporte').toString();
    final zona = (args['zona'] ?? 'La Paz').toString();
    final esZonaRoja = args['esZonaRoja'] == true;
    final acento = esZonaRoja ? AppConstants.rojoZona : AppConstants.azulPrimario;


    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const Text(
                'CHUKUTA ALERTA',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: AppConstants.azulPrimario,
                ),
              ),
              const Spacer(),
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: const [BoxShadow(color: Color(0x10172D64), blurRadius: 14, offset: Offset(0, 4))],
                ),
                child: Icon(Icons.check_circle_outline, size: 40, color: acento),
              ),
              const SizedBox(height: 16),
              const Text(
                '¡Enviado!',
                style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 4),
              const Text(
                'Tu información fue recibida correctamente.',
                style: TextStyle(color: AppConstants.textoSecundario),
              ),
              const SizedBox(height: 24),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: const [BoxShadow(color: Color(0x10172D64), blurRadius: 14, offset: Offset(0, 4))],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      esZonaRoja ? 'Identificador de zona roja' : 'Identificador del reporte',
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Text(
                          codigo,
                          style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
                        ),
                        IconButton(
                          icon: const Icon(Icons.copy, size: 20),
                          onPressed: () {
                            Clipboard.setData(ClipboardData(text: codigo));
                            AppNotificaciones.mostrar('Copiado', 'Código $codigo copiado al portapapeles.');
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(categoria, style: const TextStyle(fontWeight: FontWeight.w700)),
                              Text(
                                zona,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppConstants.textoSecundario,
                                ),
                              ),
                            ],
                          ),
                        ),
                        EstadoBadge(estado: esZonaRoja ? 'Pendiente' : 'Recibido'),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      esZonaRoja
                          ? 'Tu registro será revisado antes de aparecer públicamente en el mapa.'
                          : 'Tu reporte se encuentra registrado y pendiente de revisión.',
                      style: const TextStyle(fontSize: 11.5, color: AppConstants.textoSecundario),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: acento,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: () {
                    Get.find<AuthController>().tabIndex.value = 2;
                    Get.offAllNamed('/home');
                  },
                  child: const Text(
                    'Ver mis registros',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
