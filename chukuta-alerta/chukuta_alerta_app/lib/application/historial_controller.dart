import '../presentation/widgets/app_notificaciones.dart';
import 'package:get/get.dart';
import '../model/incidencia_model.dart';
import '../services/incidencia_service.dart';

class HistorialController extends GetxController {
  final IncidenciaService _service;
  HistorialController(this._service);

  final RxBool verZonasRojas = false.obs; // false = 04.1 Mis Reportes, true = 04.2 Mis Zonas Rojas
  final RxList<IncidenciaModel> misReportes = <IncidenciaModel>[].obs;
  final RxList<IncidenciaModel> misZonasRojas = <IncidenciaModel>[].obs;
  final RxBool cargandoDetalle = false.obs;
  final RxBool cargando = true.obs;
  final RxnString errorCarga = RxnString();

  @override
  void onInit() {
    super.onInit();
    cargarTodo();
  }

  Future<void> cargarTodo() async {
    cargando.value = true;
    errorCarga.value = null;
    try {
      final resultados = await Future.wait([
        _service.listarMisReportes(),
        _service.listarMisZonasRojas(),
      ]);
      misReportes.value = resultados[0];
      misZonasRojas.value = resultados[1];
    } catch (e) {
      errorCarga.value = 'No pudimos cargar la información. Comprueba tu conexión.';
    } finally {
      cargando.value = false;
    }
  }

  Future<void> abrirDetalle(IncidenciaModel item) async {
    if (cargandoDetalle.value) return;
    cargandoDetalle.value = true;
    try {
      final detalle = item.esZonaRoja
          ? await _service.obtenerDetalleZonaRoja(item.id)
          : await _service.obtenerDetalleReporte(item.id);
      if (Get.currentRoute == '/home') Get.toNamed('/detalle', arguments: detalle);
    } catch (e) {
      AppNotificaciones.mostrar('Detalle', e.toString());
    } finally { cargandoDetalle.value = false; }
  }
}