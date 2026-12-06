import '../model/catalogo_model.dart';
import 'api_client_service.dart';

class CatalogoService {
  final ApiClientService _client;
  CatalogoService(this._client);

  Future<CatalogosData> cargarCatalogos() async {
    final data = await _client.get('/catalogos', auth: false);
    return CatalogosData.fromJson(data);
  }
}