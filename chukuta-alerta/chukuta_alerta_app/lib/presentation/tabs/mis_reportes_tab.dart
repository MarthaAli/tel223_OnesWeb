import '../widgets/app_estado.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../application/historial_controller.dart';
import '../../model/app_constants.dart';
import '../widgets/incidencia_card.dart';


class MisReportesTab extends StatelessWidget {
  const MisReportesTab({super.key});


  @override
  Widget build(BuildContext context) {
    final ctrl = Get.find<HistorialController>();


    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18),
        child: Obx(() {
          final zonaRoja = ctrl.verZonasRojas.value;
          final lista = zonaRoja ? ctrl.misZonasRojas : ctrl.misReportes;


          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 12),
              const Center(
                child: Text(
                  'CHUKUTA ALERTA',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppConstants.azulPrimario),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _pillTab('Reportes', !zonaRoja, AppConstants.azulPrimario, () => ctrl.verZonasRojas.value = false),
                  const SizedBox(width: 8),
                  _pillTab('Zonas Rojas', zonaRoja, AppConstants.rojoZona, () => ctrl.verZonasRojas.value = true),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                ctrl.cargando.value || ctrl.errorCarga.value != null ? 'Historial' : zonaRoja ? '${lista.length} zonas registradas' : '${lista.length} reportes registrados',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: ctrl.cargandoDetalle.value ? const AppEstado('Cargando detalle...', cargando: true) : ctrl.cargando.value ? const AppEstado('Cargando historial...', cargando: true) : ctrl.errorCarga.value != null ? AppEstado(ctrl.errorCarga.value!, reintentar: ctrl.cargarTodo) : RefreshIndicator(
                  onRefresh: ctrl.cargarTodo,
                  child: lista.isEmpty
                      ? ListView(
                          children: const [
                            SizedBox(height: 80),
                            AppEstado('Aún no tienes registros en esta categoría.'),
                          ],
                        )
                      : ListView.builder(
                          itemCount: lista.length,
                          itemBuilder: (_, i) => IncidenciaCard(
                            item: lista[i],
                            onTap: () => ctrl.abrirDetalle(lista[i]),
                          ),
                        ),
                ),
              ),
            ],
          );
        }),
      ),
    );
  }


  Widget _pillTab(String texto, bool activo, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        decoration: BoxDecoration(
          color: activo ? color : Colors.white,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          texto,
          style: TextStyle(color: activo ? Colors.white : color, fontWeight: FontWeight.w700, fontSize: 12.5),
        ),
      ),
    );
  }
}
