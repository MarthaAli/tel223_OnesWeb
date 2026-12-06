import '../presentation/widgets/app_notificaciones.dart';
import 'package:get/get.dart';
import 'package:flutter/material.dart';
import '../model/app_constants.dart';
import '../model/fecha_nacimiento.dart';
import '../model/catalogo_model.dart';
import '../model/usuario_model.dart';
import '../services/api_client_service.dart';
import '../services/auth_service.dart';
import '../services/catalogo_service.dart';

class AuthController extends GetxController {
  final AuthService _authService;
  final ApiClientService _apiClient;
  final CatalogoService _catalogoService;

  AuthController(this._authService, this._apiClient, this._catalogoService);

  final Rxn<UsuarioModel> usuarioActual = Rxn<UsuarioModel>();
  final Rxn<CatalogosData> catalogos = Rxn<CatalogosData>();
  final RxBool cargando = false.obs;
  final RxnString errorInicio = RxnString();
  final RxInt tabIndex = 0.obs;

  @override
  void onInit() {
    super.onInit();
    iniciarApp();
  }

  Future<void> iniciarApp() async {
    errorInicio.value = null;
    await Future.delayed(const Duration(milliseconds: 1400));
    await cargarCatalogos();
    final token = await _apiClient.obtenerToken();
    if (token != null) {
      try {
        usuarioActual.value = await _authService.obtenerPerfil();
        Get.offAllNamed('/home');
        return;
      } catch (e) {
        if (e is ApiException && e.statusCode == 401) {
          await _apiClient.limpiarToken();
        } else {
          errorInicio.value = 'No pudimos conectar con el servidor. Comprueba la red Wi-Fi.';
          return;
        }
      }
    }
    Get.offAllNamed('/welcome');
  }

  Future<void> cargarCatalogos() async {
    try {
      catalogos.value = await _catalogoService.cargarCatalogos();
    } catch (_) {
      // Se reintentará al abrir formularios si el backend aún está iniciando
    }
  }

  Future<void> login(String correo, String password) async {
    if (correo.trim().isEmpty || password.isEmpty) {
      AppNotificaciones.mostrar('Campos requeridos', 'Ingresa tu correo y contraseña.');
      return;
    }
    cargando.value = true;
    try {
      await _authService.login(correo, password);
      usuarioActual.value = await _authService.obtenerPerfil();
      if (catalogos.value == null) await cargarCatalogos();
      tabIndex.value = 0;
      Get.offAllNamed('/home');
    } catch (e) {
      AppNotificaciones.mostrar('No se pudo iniciar sesión', e.toString());
    } finally {
      cargando.value = false;
    }
  }

  Future<void> registrar({
    required String nombre,
    required String correo,
    required String password,
    required String confirmarPassword,
    required String fechaTexto, // DD / MM / AAAA
  }) async {
    if (nombre.trim().length < 3) {
      AppNotificaciones.mostrar('Dato inválido', 'Ingresa tu nombre completo.');
      return;
    }
    if (password.length < 8) {
      AppNotificaciones.mostrar('Contraseña débil', 'Debe tener al menos 8 caracteres.');
      return;
    }
    if (password != confirmarPassword) {
      AppNotificaciones.mostrar('Error', 'Las contraseñas no coinciden.');
      return;
    }

    final hoy = DateTime.now();
    final fecha = FechaNacimiento.parsear(fechaTexto, hoy);
    if (fecha == null) {
      AppNotificaciones.mostrar('Fecha inválida', 'Selecciona una fecha de nacimiento válida.');
      return;
    }
    if (FechaNacimiento.edad(fecha, hoy) < 18) {
      AppNotificaciones.mostrar('Registro no permitido',
        'Chukuta Alerta es exclusivamente para personas de 18 años o más.',
        backgroundColor: AppConstants.rojoZona,
        colorText: Colors.white,
        margin: const EdgeInsets.all(16),
        borderRadius: 16,
      );
      return;
    }
    final fechaIso = fecha.toIso8601String().split('T').first;

    cargando.value = true;
    try {
      await _authService.registrar(
        nombre: nombre,
        correo: correo,
        password: password,
        fechaNacimientoIso: fechaIso,
      );
      await login(correo, password);
    } catch (e) {
      AppNotificaciones.mostrar('Error al crear cuenta', e.toString());
    } finally {
      cargando.value = false;
    }
  }

  Future<void> sesionVencida() async {
    if (usuarioActual.value == null) return;
    usuarioActual.value = null;
    await _apiClient.limpiarToken();
    Get.offAllNamed('/login');
    AppNotificaciones.mostrar('Sesión finalizada', 'Vuelve a iniciar sesión para continuar.');
  }

  Future<void> cerrarSesion() async {
    await _authService.cerrarSesion();
    usuarioActual.value = null;
    Get.offAllNamed('/welcome');
  }
}