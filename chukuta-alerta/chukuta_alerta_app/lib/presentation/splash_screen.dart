import 'package:get/get.dart';
import '../application/auth_controller.dart';
import 'widgets/app_estado.dart';
import 'package:flutter/material.dart';
import '../model/app_constants.dart';
import 'widgets/illimani_header_art.dart';


class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: CustomPaint(
        painter: IllimaniBackgroundPainter(),
        child: SafeArea(
          child: SizedBox.expand(
            child: Column(
              children: [
                const Spacer(flex: 2),
                const Text(
                  'CHUKUTA\nALERTA',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 42,
                    fontWeight: FontWeight.w800,
                    height: 1.0,
                    letterSpacing: 1.2,
                    color: AppConstants.azulPrimario,
                  ),
                ),
                const Spacer(flex: 4),
                Obx(() => Get.find<AuthController>().errorInicio.value != null ? AppEstado(Get.find<AuthController>().errorInicio.value!, reintentar: Get.find<AuthController>().iniciarApp) : const SizedBox(
                  width: 26,
                  height: 26,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.8,
                    color: AppConstants.azulPrimario,
                  ),
                )),
                const SizedBox(height: 10),
                Obx(() => Get.find<AuthController>().errorInicio.value != null ? const SizedBox.shrink() : const Text(
                  'Cargando...',
                  style: TextStyle(
                    color: AppConstants.azulOscuro,
                    fontWeight: FontWeight.w600,
                  ),
                )),
                const SizedBox(height: 36),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
