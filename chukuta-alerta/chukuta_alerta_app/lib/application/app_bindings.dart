import 'package:get/get.dart';
import '../services/api_client_service.dart';
import '../services/auth_service.dart';
import '../services/catalogo_service.dart';
import '../services/incidencia_service.dart';
import '../services/osm_location_service.dart';
import 'auth_controller.dart';
import 'historial_controller.dart';
import 'mapa_controller.dart';
import 'perfil_controller.dart';
import 'reportar_controller.dart';

class AppBindings extends Bindings {
  @override
  void dependencies() {
    // Servicios Singleton
    final apiClient = Get.put(ApiClientService(), permanent: true);
    final authService = Get.put(AuthService(apiClient), permanent: true);
    final catalogoService = Get.put(CatalogoService(apiClient), permanent: true);
    final incidenciaService = Get.put(IncidenciaService(apiClient), permanent: true);
    final osmService = Get.put(OsmLocationService(), permanent: true);

    // Controladores GetX
    final auth = Get.put(AuthController(authService, apiClient, catalogoService), permanent: true);
    apiClient.onSessionExpired = auth.sesionVencida;
    Get.lazyPut(() => MapaController(incidenciaService), fenix: true);
    Get.lazyPut(() => ReportarController(incidenciaService, osmService), fenix: true);
    Get.lazyPut(() => HistorialController(incidenciaService), fenix: true);
    Get.lazyPut(() => PerfilController(authService), fenix: true);
  }
}