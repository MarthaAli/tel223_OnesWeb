import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import '../../application/auth_controller.dart';
import '../../application/reportar_controller.dart';
import '../../model/app_constants.dart';
import '../../model/catalogo_model.dart';


class ReportarTab extends StatelessWidget {
  const ReportarTab({super.key});


  IconData _iconoPorNombre(String nombre, bool zonaRoja) {
    final n = nombre.toLowerCase();
    if (!zonaRoja) {
      if (n.contains('alumbrado')) return Icons.lightbulb_outline;
      if (n.contains('vía') || n.contains('bache')) return Icons.add_road;
      if (n.contains('limpieza') || n.contains('basura')) return Icons.delete_outline;
      return Icons.more_horiz;
    } else {
      if (n.contains('robo') || n.contains('asalto')) return Icons.gpp_bad_outlined;
      if (n.contains('acoso')) return Icons.warning_amber_rounded;
      if (n.contains('seguridad') || n.contains('iluminación')) return Icons.visibility_off_outlined;
      return Icons.more_horiz;
    }
  }


  List<CategoriaCatalogo> _categoriasConRespaldo(AuthController auth, bool zonaRoja) {
    final desdeApi = zonaRoja
        ? auth.catalogos.value?.categoriasZonaRoja ?? []
        : auth.catalogos.value?.categoriasReporte ?? [];


    if (desdeApi.isNotEmpty) return desdeApi;


    if (!zonaRoja) {
      return [
        CategoriaCatalogo(idCategoria: 1, nombre: 'Alumbrado', tipoEntidad: 'REPORTE'),
        CategoriaCatalogo(idCategoria: 2, nombre: 'Vías públicas', tipoEntidad: 'REPORTE'),
        CategoriaCatalogo(idCategoria: 3, nombre: 'Limpieza', tipoEntidad: 'REPORTE'),
        CategoriaCatalogo(idCategoria: 4, nombre: 'Otros', tipoEntidad: 'REPORTE'),
      ];
    } else {
      return [
        CategoriaCatalogo(idCategoria: 5, nombre: 'Robos y asaltos', tipoEntidad: 'ZONA_ROJA'),
        CategoriaCatalogo(idCategoria: 6, nombre: 'Acoso o agresiones', tipoEntidad: 'ZONA_ROJA'),
        CategoriaCatalogo(idCategoria: 7, nombre: 'Falta de seguridad', tipoEntidad: 'ZONA_ROJA'),
        CategoriaCatalogo(idCategoria: 8, nombre: 'Otros', tipoEntidad: 'ZONA_ROJA'),
      ];
    }
  }


  @override
  Widget build(BuildContext context) {
    final ctrl = Get.find<ReportarController>();
    final auth = Get.find<AuthController>();


    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: Obx(() {
          final zonaRoja = ctrl.esZonaRoja.value;
          final acento = zonaRoja ? AppConstants.rojoZona : AppConstants.azulPrimario;
          final cats = _categoriasConRespaldo(auth, zonaRoja);
          final pendienteFoto = !zonaRoja && ctrl.idReportePendienteFoto.value != null;
          final errorDesc = ctrl.errorDescripcionTiempoReal;
          final lenDesc = ctrl.longitudDescripcion;


          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Center(
                child: Text(
                  'CHUKUTA ALERTA',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: AppConstants.azulPrimario,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _pillModo('Reportes', !zonaRoja, AppConstants.azulPrimario, () => ctrl.cambiarModo(false)),
                  const SizedBox(width: 8),
                  _pillModo('Zonas Rojas', zonaRoja, AppConstants.rojoZona, () => ctrl.cambiarModo(true)),
                ],
              ),
              if (ctrl.borradorRestaurado.value && !pendienteFoto) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: acento.withValues(alpha: 0.4)),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.restore, size: 18, color: acento),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'Borrador recuperado automáticamente.',
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                        ),
                      ),
                      TextButton(
                        onPressed: ctrl.descartarBorrador,
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: const Text('Limpiar', style: TextStyle(fontSize: 12, color: Colors.redAccent)),
                      ),
                    ],
                  ),
                ),
              ],
              if (pendienteFoto) ...[
                const SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.amber.shade50,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.amber.shade400),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Reporte ${ctrl.codigoReportePendienteFoto.value ?? ''} creado',
                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Solo falta subir la fotografía. Puedes reintentar la subida o continuar sin foto.',
                        style: TextStyle(fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 18),
              Text(
                zonaRoja ? '¿Qué situación ocurre en esta zona?' : '¿Qué problema encontraste?',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 10),
              GridView.builder(
                shrinkWrap: true,
                primary: false,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: cats.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: 1.55,
                ),
                itemBuilder: (_, i) {
                  final c = cats[i];
                  return Obx(() {
                    final seleccionada = ctrl.idCategoriaSeleccionada.value == c.idCategoria;
                    return Material(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(18),
                        onTap: () {
                          FocusScope.of(context).unfocus();
                          ctrl.seleccionarCategoria(c.idCategoria);
                        },
                        child: Container(
                          width: double.infinity,
                          height: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: seleccionada ? acento.withValues(alpha: 0.06) : Colors.white,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: seleccionada ? acento : AppConstants.bordeSuave,
                              width: seleccionada ? 1.6 : 1,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(_iconoPorNombre(c.nombre, zonaRoja), color: acento, size: 24),
                              const SizedBox(height: 8),
                              Text(
                                c.nombre,
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13.5,
                                  color: seleccionada ? acento : AppConstants.textoPrincipal,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  });
                },
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Describe el problema', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                  Text(
                    '$lenDesc / 10 mín.',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: lenDesc >= 10 ? Colors.green.shade700 : AppConstants.textoSecundario,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: errorDesc != null
                        ? AppConstants.rojoZona
                        : (lenDesc >= 10 ? Colors.green.shade400 : Colors.transparent),
                    width: 1.5,
                  ),
                ),
                child: TextField(
                  controller: ctrl.descripcionCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    hintText: 'Describe brevemente lo que sucede (mín. 10 caracteres)...',
                    fillColor: Colors.white,
                    border: InputBorder.none,
                  ),
                ),
              ),
              if (errorDesc != null) ...[
                const SizedBox(height: 4),
                Text(
                  errorDesc,
                  style: const TextStyle(color: AppConstants.rojoZona, fontSize: 12, fontWeight: FontWeight.w600),
                ),
              ],
              if (!zonaRoja) ...[
                const SizedBox(height: 16),
                const Text('Evidencia fotográfica', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                  boxShadow: const [BoxShadow(color: Color(0x10172D64), blurRadius: 14, offset: Offset(0, 4))],
                  ),
                  child: Column(
                    children: [
                      if (ctrl.bytesImagen.value != null) ...[
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.memory(
                            ctrl.bytesImagen.value!,
                            height: 160,
                            width: double.infinity,
                            fit: BoxFit.cover,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton.icon(
                            onPressed: ctrl.quitarImagen,
                            icon: const Icon(Icons.delete_outline, size: 18, color: Colors.redAccent),
                            label: const Text(
                              'Quitar foto',
                              style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.w600),
                            ),
                          ),
                        ),
                      ] else ...[
                        const Icon(Icons.camera_alt_outlined, color: AppConstants.azulPrimario, size: 28),
                        const SizedBox(height: 6),
                        const Text(
                          'Adjunta fotografía del problema',
                          style: TextStyle(fontSize: 12, color: AppConstants.textoSecundario),
                        ),
                        const SizedBox(height: 10),
                      ],
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () => ctrl.seleccionarImagen(source: ImageSource.camera),
                              icon: const Icon(Icons.photo_camera, size: 18),
                              label: const Text('Tomar foto', style: TextStyle(fontWeight: FontWeight.w700)),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppConstants.azulPrimario,
                                side: const BorderSide(color: AppConstants.azulPrimario),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () => ctrl.seleccionarImagen(source: ImageSource.gallery),
                              icon: const Icon(Icons.photo_library_outlined, size: 18),
                              label: const Text('Galería', style: TextStyle(fontWeight: FontWeight.w700)),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppConstants.azulPrimario,
                                side: const BorderSide(color: AppConstants.azulPrimario),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    zonaRoja ? 'Ubicación de la zona' : 'Ubicación del problema',
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                  ),
                  Text(
                    ctrl.ubicacionValida ? 'Confirmada' : 'Requerida',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: ctrl.ubicacionValida ? Colors.green.shade700 : AppConstants.rojoZona,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: ctrl.ubicacionValida ? Colors.green.shade400 : Colors.transparent,
                    width: 1.5,
                  ),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Icon(Icons.location_on_outlined, color: acento),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            ctrl.ubicacion.value?.direccionOsm ?? 'Seleccionar ubicación en OpenStreetMap',
                            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: acento,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        onPressed: () => Get.toNamed('/seleccionar-ubicacion'),
                        child: const Text('Seleccionar en el mapa', style: TextStyle(fontWeight: FontWeight.w700)),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: ctrl.cargandoUbicacion.value ? null : ctrl.usarUbicacionActual,
                      icon: Icon(Icons.my_location, size: 16, color: acento),
                      label: Text(
                        ctrl.cargandoUbicacion.value ? 'Obteniendo GPS...' : 'Usar mi ubicación actual',
                        style: TextStyle(color: acento, fontSize: 12.5, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: ctrl.formularioValido ? acento : acento.withValues(alpha: 0.55),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: ctrl.enviando.value ? null : ctrl.enviarFormulario,
                  child: ctrl.enviando.value
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5),
                        )
                      : Text(
                          pendienteFoto
                              ? 'Reintentar foto'
                              : (zonaRoja ? 'Registrar zona' : 'Enviar reporte'),
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                        ),
                ),
              ),
              if (pendienteFoto) ...[
                const SizedBox(height: 8),
                Center(
                  child: TextButton(
                    onPressed: ctrl.enviando.value ? null : ctrl.finalizarSinFoto,
                    child: const Text(
                      'Continuar sin fotografía',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              ],
            ],
          );
        }),
      ),
    );
  }


  Widget _pillModo(String texto, bool activo, Color color, VoidCallback onTap) {
    return Material(
      color: activo ? color : Colors.white,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          child: Text(
            texto,
            style: TextStyle(
              color: activo ? Colors.white : color,
              fontWeight: FontWeight.w700,
              fontSize: 12.5,
            ),
          ),
        ),
      ),
    );
  }
}
