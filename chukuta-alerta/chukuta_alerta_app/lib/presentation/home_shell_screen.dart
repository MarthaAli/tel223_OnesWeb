import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../application/auth_controller.dart';
import '../application/historial_controller.dart';
import '../application/mapa_controller.dart';
import '../model/app_constants.dart';
import 'tabs/mapa_tab.dart';
import 'tabs/mis_reportes_tab.dart';
import 'tabs/perfil_tab.dart';
import 'tabs/reportar_tab.dart';


class HomeShellScreen extends StatelessWidget {
  const HomeShellScreen({super.key});


  @override
  Widget build(BuildContext context) {
    final auth = Get.find<AuthController>();
    final tabs = const [
      MapaTab(),
      ReportarTab(),
      MisReportesTab(),
      PerfilTab(),
    ];


    return Obx(() => Scaffold(
          body: IndexedStack(
            index: auth.tabIndex.value,
            children: tabs,
          ),
          bottomNavigationBar: Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
              boxShadow: [BoxShadow(color: Color(0x15172D64), blurRadius: 18, offset: Offset(0, -4))],
            ),
            child: BottomNavigationBar(
              currentIndex: auth.tabIndex.value,
              onTap: (i) {
                auth.tabIndex.value = i;
                if (i == 0 && Get.isRegistered<MapaController>()) {
                  final mapaCtrl = Get.find<MapaController>();
                  if (mapaCtrl.todosLosPines.isEmpty && !mapaCtrl.cargando.value) {
                    mapaCtrl.cargarPines();
                  }
                } else if (i == 2 && Get.isRegistered<HistorialController>()) {
                  final histCtrl = Get.find<HistorialController>();
                  if (!histCtrl.cargando.value) {
                    histCtrl.cargarTodo();
                  }
                }
              },
              type: BottomNavigationBarType.fixed,
              backgroundColor: Colors.transparent,
              elevation: 0,
              selectedItemColor: AppConstants.azulPrimario,
              unselectedItemColor: AppConstants.textoSecundario,
              selectedFontSize: 11.5,
              selectedLabelStyle: const TextStyle(fontWeight: FontWeight.w700),
              iconSize: 24,
              unselectedFontSize: 11.5,
              items: const [
                BottomNavigationBarItem(icon: Icon(Icons.map_outlined), label: 'Mapa'),
                BottomNavigationBarItem(icon: Icon(Icons.add_circle_outline), label: 'Reportar'),
                BottomNavigationBarItem(icon: Icon(Icons.assignment_outlined), label: 'Reportes'),
                BottomNavigationBarItem(icon: Icon(Icons.person_outline), label: 'Perfil'),
              ],
            ),
          ),
        ));
  }
}
