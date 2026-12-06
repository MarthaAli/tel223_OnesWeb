import '../model/usuario_model.dart';
import 'api_client_service.dart';

class AuthService {
  final ApiClientService _client;
  AuthService(this._client);

  Future<UsuarioModel> login(String correo, String password) async {
    final data = await _client.post(
      '/auth/login',
      {'correo': correo.trim(), 'password': password},
      auth: false,
    );
    await _client.guardarToken(data['access_token']);
    return UsuarioModel.fromJson(data['usuario']);
  }

  Future<void> registrar({
    required String nombre,
    required String correo,
    required String password,
    required String fechaNacimientoIso, // YYYY-MM-DD
    String? telefono,
    int? idZona,
  }) async {
    await _client.post(
      '/auth/registro',
      {
        'nombre': nombre.trim(),
        'correo': correo.trim(),
        'password': password,
        'fecha_nacimiento': fechaNacimientoIso,
        'telefono': telefono,
        'id_zona': idZona,
      },
      auth: false,
    );
  }

  Future<UsuarioModel> obtenerPerfil() async {
    final data = await _client.get('/perfil');
    return UsuarioModel.fromJson(data);
  }

  Future<void> actualizarPerfil({
    required String nombre,
    String? telefono,
    int? idZona,
  }) async {
    await _client.patch('/perfil', {
      'nombre': nombre.trim(),
      'telefono': telefono?.trim(),
      'id_zona': idZona,
    });
  }

  Future<void> cerrarSesion() async {
    await _client.limpiarToken();
  }
}