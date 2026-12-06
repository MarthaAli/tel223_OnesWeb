import '../presentation/widgets/app_notificaciones.dart';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../model/ubicacion_seleccionada.dart';
import '../services/incidencia_service.dart';
import '../services/osm_location_service.dart';
import 'auth_controller.dart';
import 'historial_controller.dart';
import 'mapa_controller.dart';

class ReportarController extends GetxController with WidgetsBindingObserver {
  final IncidenciaService _incidenciaService;
  final OsmLocationService _osmService;

  ReportarController(this._incidenciaService, this._osmService);

  static const String _draftKey = 'chukuta_borrador_reporte_v1';

  final RxBool esZonaRoja = false.obs;
  final RxInt idCategoriaSeleccionada = 1.obs;

  // Imagen en memoria (Android/iOS y Flutter Web)
  final Rxn<XFile> imagenSeleccionada = Rxn<XFile>();
  final Rxn<Uint8List> bytesImagen = Rxn<Uint8List>();

  // Estado para reintentar solo la foto si el reporte ya se creó
  final RxnInt idReportePendienteFoto = RxnInt();
  final RxnString codigoReportePendienteFoto = RxnString();

  final Rxn<UbicacionSeleccionada> ubicacion = Rxn<UbicacionSeleccionada>();
  final RxBool cargandoUbicacion = false.obs;
  final RxBool enviando = false.obs;

  // Validación en tiempo real
  final RxString descripcionTexto = ''.obs;
  final RxBool descripcionTocada = false.obs;
  final RxBool borradorRestaurado = false.obs;

  final TextEditingController descripcionCtrl = TextEditingController();
  final ImagePicker _picker = ImagePicker();
  bool _restaurando = false;

  int get longitudDescripcion => descripcionTexto.value.trim().length;
  bool get descripcionValida => longitudDescripcion >= 10;
  bool get ubicacionValida => ubicacion.value != null;
  bool get formularioValido => descripcionValida && ubicacionValida;

  String? get errorDescripcionTiempoReal {
    if (!descripcionTocada.value && descripcionTexto.value.isEmpty) return null;
    if (longitudDescripcion == 0) {
      return 'La descripción es obligatoria (mínimo 10 caracteres).';
    }
    if (longitudDescripcion < 10) {
      final faltan = 10 - longitudDescripcion;
      return 'Faltan $faltan ${faltan == 1 ? 'caracter' : 'caracteres'} para el mínimo (10).';
    }
    return null;
  }

  @override
  void onInit() {
    super.onInit();
    WidgetsBinding.instance.addObserver(this);
    descripcionCtrl.addListener(_onDescripcionChanged);
    cambiarModo(false, guardarBorrador: false);
    _cargarBorradorGuardado();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.detached) {
      _guardarBorrador();
    }
  }

  void _onDescripcionChanged() {
    descripcionTexto.value = descripcionCtrl.text;
    if (descripcionCtrl.text.isNotEmpty) {
      descripcionTocada.value = true;
    }
    if (!_restaurando) {
      _guardarBorrador();
    }
  }

  Future<void> _guardarBorrador() async {
    if (_restaurando) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final ubi = ubicacion.value;
      final tieneDatos = descripcionCtrl.text.trim().isNotEmpty ||
          ubi != null ||
          idReportePendienteFoto.value != null;

      if (!tieneDatos) {
        await prefs.remove(_draftKey);
        return;
      }

      final payload = <String, dynamic>{
        'esZonaRoja': esZonaRoja.value,
        'idCategoria': idCategoriaSeleccionada.value,
        'descripcion': descripcionCtrl.text,
        'idReportePendienteFoto': idReportePendienteFoto.value,
        'codigoReportePendienteFoto': codigoReportePendienteFoto.value,
        if (ubi != null)
          'ubicacion': {
            'latitud': ubi.latitud,
            'longitud': ubi.longitud,
            'direccionOsm': ubi.direccionOsm,
            'zonaDetectada': ubi.zonaDetectada,
            'osmPlaceId': ubi.osmPlaceId,
          },
      };
      await prefs.setString(_draftKey, jsonEncode(payload));
    } catch (_) {}
  }

  Future<void> _cargarBorradorGuardado() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_draftKey);
      if (raw == null || raw.isEmpty) return;

      final data = jsonDecode(raw);
      if (data is! Map) return;

      _restaurando = true;
      final esZr = data['esZonaRoja'] == true;
      esZonaRoja.value = esZr;

      if (data['idCategoria'] is int) {
        idCategoriaSeleccionada.value = data['idCategoria'];
      }

      final desc = (data['descripcion'] ?? '').toString();
      descripcionCtrl.text = desc;
      descripcionTexto.value = desc;
      if (desc.isNotEmpty) descripcionTocada.value = true;

      if (data['idReportePendienteFoto'] is int) {
        idReportePendienteFoto.value = data['idReportePendienteFoto'];
        codigoReportePendienteFoto.value = data['codigoReportePendienteFoto']?.toString();
      }

      if (data['ubicacion'] is Map) {
        final u = Map<String, dynamic>.from(data['ubicacion']);
        ubicacion.value = UbicacionSeleccionada(
          latitud: (u['latitud'] as num).toDouble(),
          longitud: (u['longitud'] as num).toDouble(),
          direccionOsm: (u['direccionOsm'] ?? 'La Paz, Bolivia').toString(),
          zonaDetectada: u['zonaDetectada']?.toString(),
          osmPlaceId: u['osmPlaceId']?.toString(),
        );
      }

      borradorRestaurado.value = true;
    } catch (_) {
    } finally {
      _restaurando = false;
    }
  }

  Future<void> descartarBorrador() async {
    _restaurando = true;
    try {
      descripcionCtrl.clear();
      descripcionTexto.value = '';
      descripcionTocada.value = false;
      ubicacion.value = null;
      quitarImagen();
      idReportePendienteFoto.value = null;
      codigoReportePendienteFoto.value = null;
      borradorRestaurado.value = false;
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_draftKey);
    } finally {
      _restaurando = false;
    }
  }

  void seleccionarCategoria(int id) {
    idCategoriaSeleccionada.value = id;
    _guardarBorrador();
  }

  void cambiarModo(bool zonaRoja, {bool guardarBorrador = true}) {
    esZonaRoja.value = zonaRoja;
    final auth = Get.find<AuthController>();
    final cats = zonaRoja
        ? auth.catalogos.value?.categoriasZonaRoja ?? []
        : auth.catalogos.value?.categoriasReporte ?? [];

    if (cats.isNotEmpty) {
      idCategoriaSeleccionada.value = cats.first.idCategoria;
    } else {
      idCategoriaSeleccionada.value = zonaRoja ? 5 : 1;
    }

    if (zonaRoja) {
      quitarImagen();
      idReportePendienteFoto.value = null;
      codigoReportePendienteFoto.value = null;
    }

    if (guardarBorrador) {
      _guardarBorrador();
    }
  }

  void aplicarUbicacion(UbicacionSeleccionada nueva) {
    ubicacion.value = nueva;
    _guardarBorrador();
  }

  Future<UbicacionSeleccionada> resolverCoordenadasMapa(double lat, double lon) {
    return _osmService.resolverDireccionOsm(lat, lon);
  }

  Future<void> usarUbicacionActual() async {
    cargandoUbicacion.value = true;
    try {
      final actual = await _osmService.obtenerUbicacionActualCompleta();
      ubicacion.value = actual;
      _guardarBorrador();
    } catch (e) {
      AppNotificaciones.mostrar(
        'Ubicación',
        e.toString().replaceFirst('Exception: ', ''),
        snackPosition: SnackPosition.TOP,
      );
    } finally {
      cargandoUbicacion.value = false;
    }
  }

  Future<void> seleccionarImagen({ImageSource source = ImageSource.gallery}) async {
    try {
      final XFile? foto = await _picker.pickImage(
        source: source,
        imageQuality: 80,
        maxWidth: 1600,
      );
      if (foto != null) {
        final nombre = foto.name.toLowerCase();
        if (!RegExp(r'\.(jpg|jpeg|png|webp)$').hasMatch(nombre) || await foto.length() > 9 * 1024 * 1024 || await foto.length() == 0) {
          AppNotificaciones.mostrar('Fotografía no válida', 'Selecciona una imagen JPG, PNG o WEBP de hasta 9 MiB.', backgroundColor: const Color(0xFFE34F63), colorText: Colors.white);
          return;
        }
        final bytes = await foto.readAsBytes();
        imagenSeleccionada.value = foto;
        bytesImagen.value = bytes;
      }
    } catch (e) {
      AppNotificaciones.mostrar(
        'Imagen',
        'No se pudo obtener la fotografía.',
        snackPosition: SnackPosition.TOP,
      );
    }
  }

  void quitarImagen() {
    imagenSeleccionada.value = null;
    bytesImagen.value = null;
  }

  String _nombreCategoriaActual() {
    final auth = Get.find<AuthController>();
    final cats = esZonaRoja.value
        ? auth.catalogos.value?.categoriasZonaRoja ?? []
        : auth.catalogos.value?.categoriasReporte ?? [];
    for (final c in cats) {
      if (c.idCategoria == idCategoriaSeleccionada.value) return c.nombre;
    }
    const mapa = {
      1: 'Alumbrado',
      2: 'Vías públicas',
      3: 'Limpieza',
      4: 'Otros',
      5: 'Robos y asaltos',
      6: 'Acoso o agresiones',
      7: 'Falta de seguridad',
      8: 'Otros',
    };
    return mapa[idCategoriaSeleccionada.value] ?? 'Incidencia';
  }

  int _resolverIdZonaLaPaz(UbicacionSeleccionada ubi) {
    final auth = Get.find<AuthController>();
    final zonas = auth.catalogos.value?.zonas ?? [];
    final textoBusqueda = '${ubi.zonaDetectada ?? ''} ${ubi.direccionOsm}'.toLowerCase();
    for (final z in zonas) {
      if (textoBusqueda.contains(z.nombre.toLowerCase())) {
        return z.idZona;
      }
    }
    return zonas.isNotEmpty ? zonas.first.idZona : 1;
  }

  Future<void> enviarFormulario() async {
    if (enviando.value) return;

    descripcionTocada.value = true;
    final desc = descripcionCtrl.text.trim();
    if (desc.length < 10) {
      AppNotificaciones.mostrar('Descripción incompleta', 'Escribe al menos 10 caracteres describiendo lo ocurrido.');
      return;
    }
    if (ubicacion.value == null) {
      AppNotificaciones.mostrar('Ubicación requerida', 'Selecciona una ubicación en el mapa o usa tu GPS.');
      return;
    }

    enviando.value = true;
    final ubi = ubicacion.value!;
    final idZona = _resolverIdZonaLaPaz(ubi);
    final esZr = esZonaRoja.value;
    final nombreCat = _nombreCategoriaActual();

    try {
      String codigoGenerado;

      if (esZr) {
        final zr = await _incidenciaService.crearZonaRoja(
          idCategoria: idCategoriaSeleccionada.value,
          idZona: idZona,
          descripcion: desc,
          latitud: ubi.latitud,
          longitud: ubi.longitud,
          direccionOsm: ubi.direccionOsm,
          referenciaUbicacion: ubi.zonaDetectada,
          osmPlaceId: ubi.osmPlaceId,
        );
        codigoGenerado = (zr['codigo'] ?? 'ZRA-00001').toString();
      } else {
        int? idReporte = idReportePendienteFoto.value;
        codigoGenerado = codigoReportePendienteFoto.value ?? 'CHA-00001';

        if (idReporte == null) {
          final rep = await _incidenciaService.crearReporteUrbano(
            idCategoria: idCategoriaSeleccionada.value,
            idZona: idZona,
            descripcion: desc,
            latitud: ubi.latitud,
            longitud: ubi.longitud,
            direccionOsm: ubi.direccionOsm,
            referenciaUbicacion: ubi.zonaDetectada,
            osmPlaceId: ubi.osmPlaceId,
          );
          final rawId = rep['id_reporte_urbano'] ?? rep['id'];
          idReporte = rawId is int ? rawId : int.tryParse(rawId?.toString() ?? '');
          codigoGenerado = (rep['codigo'] ?? 'CHA-00001').toString();

          idReportePendienteFoto.value = idReporte;
          codigoReportePendienteFoto.value = codigoGenerado;
          await _guardarBorrador();
        }

        final bytes = bytesImagen.value;
        final foto = imagenSeleccionada.value;
        if (idReporte != null && bytes != null && foto != null) {
          try {
            await _incidenciaService.subirEvidenciaReporte(
              idReporte: idReporte,
              bytes: bytes,
              filename: foto.name,
            );
          } catch (_) {
            AppNotificaciones.mostrar(
              'Reporte creado ($codigoGenerado)',
              'El reporte se guardó, pero falló la subida de la foto. Presiona "Reintentar foto".',
              snackPosition: SnackPosition.TOP,
              duration: const Duration(seconds: 5),
            );
            return;
          }
        }
      }

      await _limpiarYConfirmar(
        codigo: codigoGenerado,
        categoria: nombreCat,
        zona: ubi.direccionOsm,
        esZonaRoja: esZr,
      );
    } catch (e, stack) {
      debugPrintStack(stackTrace: stack);
      AppNotificaciones.mostrar(
        'Error al enviar',
        e.toString().replaceFirst('Exception: ', ''),
        snackPosition: SnackPosition.TOP,
      );
    } finally {
      enviando.value = false;
    }
  }

  Future<void> finalizarSinFoto() async {
    final codigo = codigoReportePendienteFoto.value;
    final ubi = ubicacion.value;
    if (codigo == null) return;

    await _limpiarYConfirmar(
      codigo: codigo,
      categoria: _nombreCategoriaActual(),
      zona: ubi?.direccionOsm ?? 'La Paz',
      esZonaRoja: false,
    );
  }

  Future<void> _limpiarYConfirmar({
    required String codigo,
    required String categoria,
    required String zona,
    required bool esZonaRoja,
  }) async {
    await descartarBorrador();

    // Ruta registrada en app.dart como '/enviado'
    Get.offNamed(
      '/enviado',
      arguments: {
        'codigo': codigo,
        'categoria': categoria,
        'zona': zona,
        'esZonaRoja': esZonaRoja,
      },
    );

    Future.microtask(() async {
      try {
        if (Get.isRegistered<MapaController>()) {
          await Get.find<MapaController>().cargarPines();
        }
      } catch (_) {}
      try {
        if (Get.isRegistered<HistorialController>()) {
          await Get.find<HistorialController>().cargarTodo();
        }
      } catch (_) {}
    });
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    descripcionCtrl.removeListener(_onDescripcionChanged);
    descripcionCtrl.dispose();
    super.onClose();
  }
}