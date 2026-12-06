import 'package:get/get.dart';
import '../model/incidencia_model.dart';
import '../services/incidencia_service.dart';

class MapaController extends GetxController {
  final IncidenciaService _service;
  MapaController(this._service);

  final RxList<IncidenciaModel> todosLosPines = <IncidenciaModel>[].obs;
  final RxString filtroActivo = 'TODOS'.obs; // 'TODOS', 'REPORTE', 'ZONA_ROJA'
  final Rxn<IncidenciaModel> pinSeleccionado = Rxn<IncidenciaModel>();
  final RxBool cargando = true.obs;
  final RxnString errorCarga = RxnString();

  @override
  void onInit() {
    super.onInit();
    cargarPines();
  }

  List<IncidenciaModel> get pinesFiltrados {
    if (filtroActivo.value == 'TODOS') return todosLosPines;
    return todosLosPines.where((p) => p.tipo == filtroActivo.value).toList();
  }

  Future<void> cargarPines() async {
    cargando.value = true;
    errorCarga.value = null;
    try {
      todosLosPines.value = await _service.obtenerPinesMapa();
    } catch (e) {
      errorCarga.value = 'No pudimos cargar la información. Comprueba tu conexión.';
    } finally {
      cargando.value = false;
    }
  }
}