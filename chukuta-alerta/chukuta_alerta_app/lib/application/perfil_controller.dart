import '../presentation/widgets/app_notificaciones.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../services/auth_service.dart';
import 'auth_controller.dart';

class PerfilController extends GetxController {
  final AuthService _authService;
  PerfilController(this._authService);

  final nombreCtrl = TextEditingController();
  final correoCtrl = TextEditingController();
  final telefonoCtrl = TextEditingController();
  final RxnInt idZonaSeleccionada = RxnInt();
  final RxBool guardando = false.obs;

  @override
  void onInit() {
    super.onInit();
    cargarDatosDesdeSesion();
  }

  void cargarDatosDesdeSesion() {
    final auth = Get.find<AuthController>();
    final u = auth.usuarioActual.value;
    if (u != null) {
      nombreCtrl.text = u.nombre;
      correoCtrl.text = u.correo;
      telefonoCtrl.text = u.telefono ?? '';
      final zonas = auth.catalogos.value?.zonas ?? [];
      final zMatch = zonas.firstWhereOrNull((z) => z.nombre == u.zona);
      idZonaSeleccionada.value = zMatch?.idZona ?? (zonas.isNotEmpty ? zonas.first.idZona : null);
    }
  }

  Future<void> guardarCambios() async {
    guardando.value = true;
    try {
      await _authService.actualizarPerfil(
        nombre: nombreCtrl.text,
        telefono: telefonoCtrl.text,
        idZona: idZonaSeleccionada.value,
      );
      final auth = Get.find<AuthController>();
      auth.usuarioActual.value = await _authService.obtenerPerfil();
      AppNotificaciones.mostrar('Perfil actualizado', 'Tus datos se guardaron correctamente.');
    } catch (e) {
      AppNotificaciones.mostrar('Error al guardar', e.toString());
    } finally {
      guardando.value = false;
    }
  }

  @override
  void onClose() {
    nombreCtrl.dispose();
    correoCtrl.dispose();
    telefonoCtrl.dispose();
    super.onClose();
  }
}