import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../model/app_constants.dart';
import '../../model/incidencia_model.dart';
import '../../services/api_client_service.dart';
import '../widgets/estado_badge.dart';
import '../widgets/mapa_preview_card.dart';


class DetalleIncidenciaScreen extends StatelessWidget {
  const DetalleIncidenciaScreen({super.key});


  @override
  Widget build(BuildContext context) {
    final IncidenciaModel item = Get.arguments as IncidenciaModel;
    final acento = item.esZonaRoja ? AppConstants.rojoZona : AppConstants.azulPrimario;


    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextButton.icon(
                onPressed: () => Get.back(),
                icon: Icon(Icons.arrow_back, color: acento),
                label: Text(
                  'Detalle',
                  style: TextStyle(color: acento, fontWeight: FontWeight.w700),
                ),
              ),
              Text(
                item.categoria,
                style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
              ),
              Text(
                item.esZonaRoja ? 'Zona ${item.codigo}' : 'Reporte ${item.codigo}',
                style: const TextStyle(color: AppConstants.textoSecundario),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  EstadoBadge(estado: item.estado),
                  Text(
                    item.creadoEn.split('T').first,
                    style: const TextStyle(fontSize: 12, color: AppConstants.textoSecundario),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _tarjetaSeccion(
                titulo: item.esZonaRoja
                    ? 'Descripción de la situación'
                    : 'Descripción del problema',
                child: Text(item.descripcion, style: const TextStyle(height: 1.4)),
              ),
              if (!item.esZonaRoja && item.evidencias.isNotEmpty) ...[
                const SizedBox(height: 14),
                _tarjetaSeccion(
                  titulo: 'Evidencia fotográfica',
                  child: Column(
                    children: item.evidencias
                        .map(
                          (ev) => Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: _EvidenciaFotoView(urlArchivo: ev.urlArchivo),
                          ),
                        )
                        .toList(),
                  ),
                ),
              ],
              const SizedBox(height: 14),
              _tarjetaSeccion(
                titulo: item.esZonaRoja ? 'Ubicación de la zona' : 'Ubicación del reporte',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.location_on_outlined, color: acento, size: 18),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            item.direccionOsm,
                            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    MapaPreviewCard(
                      latitud: item.latitud,
                      longitud: item.longitud,
                      colorPin: acento,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              _tarjetaSeccion(
                titulo: 'Seguimiento',
                child: Column(
                  children: item.historial.isEmpty
                      ? [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Registro recibido',
                                style: TextStyle(fontWeight: FontWeight.w700),
                              ),
                              EstadoBadge(estado: item.estado),
                            ],
                          ),
                        ]
                      : item.historial
                          .map(
                            (h) => Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Icon(Icons.check_circle_outline, size: 18, color: acento),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          h.observacion ?? h.estadoNuevo,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w600,
                                            fontSize: 13,
                                          ),
                                        ),
                                        Text(
                                          'Por ${h.actor} · ${h.creadoEn.split('T').first}',
                                          style: const TextStyle(
                                            fontSize: 11.5,
                                            color: AppConstants.textoSecundario,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  EstadoBadge(estado: h.estadoNuevo),
                                ],
                              ),
                            ),
                          )
                          .toList(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }


  Widget _tarjetaSeccion({required String titulo, required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
                  boxShadow: const [BoxShadow(color: Color(0x10172D64), blurRadius: 14, offset: Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(titulo, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
          const SizedBox(height: 8),
          child,
        ],
      ),
    );
  }
}


class _EvidenciaFotoView extends StatefulWidget {
  final String urlArchivo;
  const _EvidenciaFotoView({required this.urlArchivo});


  @override
  State<_EvidenciaFotoView> createState() => _EvidenciaFotoViewState();
}


class _EvidenciaFotoViewState extends State<_EvidenciaFotoView> {
  late List<String> _candidatas;
  int _indice = 0;
  String? _token;
  bool _tokenCargado = false;


  @override
  void initState() {
    super.initState();
    _candidatas = _construirUrlsCandidatas(widget.urlArchivo);
    _cargarToken();
  }


  Future<void> _cargarToken() async {
    try {
      final t = await Get.find<ApiClientService>().obtenerToken();
      if (mounted) {
        setState(() {
          _token = t;
          _tokenCargado = true;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _tokenCargado = true);
      }
    }
  }


  List<String> _construirUrlsCandidatas(String raw) {
    final limpio = raw.trim();
    if (limpio.isEmpty) return [];


    final urls = <String>{};
    String pathRelativo = limpio;


    if (limpio.startsWith('http://') || limpio.startsWith('https://')) {
      final parsed = Uri.tryParse(limpio);
      if (parsed != null) {
        if (parsed.host == 'localhost' || parsed.host == '127.0.0.1') {
          final rootUri = Uri.parse(AppConstants.serverRootUrl);
          urls.add(
            parsed.replace(scheme: rootUri.scheme, host: rootUri.host, port: rootUri.port).toString(),
          );
        } else {
          urls.add(limpio);
        }
        pathRelativo = parsed.path;
      } else {
        urls.add(limpio);
      }
    }


    if (!pathRelativo.startsWith('/')) {
      pathRelativo = '/$pathRelativo';
    }


    // 1) Ruta directa en la raíz del servidor (ej. http://192.168.1.169:18080/uploads/...)
    urls.add('${AppConstants.serverRootUrl}$pathRelativo');


    // 2) Rutas detrás del prefijo /api o /api/integrados en Nginx
    if (!pathRelativo.startsWith('/api/')) {
      urls.add('${AppConstants.baseUrl}$pathRelativo');
      urls.add('${AppConstants.baseUrl}/integrados$pathRelativo');
    } else {
      final sinApi = pathRelativo.substring(4);
      urls.add('${AppConstants.baseUrl}/integrados$sinApi');
      urls.add('${AppConstants.serverRootUrl}$sinApi');
    }


    return urls.toList();
  }


  @override
  Widget build(BuildContext context) {
    if (!_tokenCargado) {
      return const SizedBox(
        height: 140,
        child: Center(child: CircularProgressIndicator(strokeWidth: 2.2)),
      );
    }


    if (_candidatas.isEmpty || _indice >= _candidatas.length) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppConstants.inputFondo,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Imagen adjunta registrada en el servidor.',
              style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
            ),
            const SizedBox(height: 4),
            Text(
              'Ruta: ${widget.urlArchivo}',
              style: const TextStyle(fontSize: 11, color: AppConstants.textoSecundario),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () => setState(() => _indice = 0),
                icon: const Icon(Icons.refresh, size: 16),
                label: const Text('Reintentar'),
              ),
            ),
          ],
        ),
      );
    }


    final urlActual = _candidatas[_indice];
    final headers = <String, String>{
      if (_token != null && _token!.isNotEmpty) 'Authorization': 'Bearer $_token',
    };


    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Image.network(
        urlActual,
        key: ValueKey(urlActual),
        headers: headers,
        height: 195,
        width: double.infinity,
        fit: BoxFit.cover,
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) return child;
          return const SizedBox(
            height: 195,
            child: Center(child: CircularProgressIndicator(strokeWidth: 2.2)),
          );
        },
        errorBuilder: (_, _, _) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted && _indice < _candidatas.length) {
              setState(() => _indice++);
            }
          });
          return const SizedBox(
            height: 195,
            child: Center(child: CircularProgressIndicator(strokeWidth: 2.2)),
          );
        },
      ),
    );
  }
}
