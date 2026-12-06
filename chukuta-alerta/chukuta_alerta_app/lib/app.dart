import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'application/app_bindings.dart';
import 'model/app_constants.dart';
import 'presentation/home_shell_screen.dart';
import 'presentation/login_screen.dart';
import 'presentation/register_screen.dart';
import 'presentation/screens/detalle_incidencia_screen.dart';
import 'presentation/screens/reporte_enviado_screen.dart';
import 'presentation/screens/seleccionar_ubicacion_screen.dart';
import 'presentation/splash_screen.dart';
import 'presentation/welcome_screen.dart';


class ChukutaAlertaApp extends StatelessWidget {
  const ChukutaAlertaApp({super.key});


  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: 'Chukuta Alerta',
      debugShowCheckedModeBanner: false,
      initialBinding: AppBindings(),
      theme: ThemeData(
        useMaterial3: true,
        fontFamily: 'Poppins',
        visualDensity: VisualDensity.standard,
        iconTheme: const IconThemeData(size: 24, color: AppConstants.azulPrimario),
        textTheme: const TextTheme(
          bodyMedium: TextStyle(color: AppConstants.textoPrincipal, height: 1.35),
          bodySmall: TextStyle(color: AppConstants.textoSecundario, height: 1.35),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: AppConstants.bgLavanda,
          foregroundColor: AppConstants.azulOscuro,
          elevation: 0,
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(elevation: 0, minimumSize: const Size(0, 48), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(minimumSize: const Size(0, 48), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
        ),
        scaffoldBackgroundColor: AppConstants.bgLavanda,
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppConstants.azulPrimario,
          primary: AppConstants.azulPrimario,
          error: AppConstants.rojoZona,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: AppConstants.inputFondo,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none,
          ),
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        ),
      ),
      initialRoute: '/splash',
      getPages: [
        GetPage(name: '/splash', page: () => const SplashScreen()),
        GetPage(name: '/welcome', page: () => const WelcomeScreen()),
        GetPage(name: '/login', page: () => const LoginScreen()),
        GetPage(name: '/register', page: () => const RegisterScreen()),
        GetPage(name: '/home', page: () => const HomeShellScreen()),
        GetPage(name: '/seleccionar-ubicacion', page: () => const SeleccionarUbicacionScreen()),
        GetPage(name: '/enviado', page: () => const ReporteEnviadoScreen()),
        GetPage(name: '/reporte-enviado', page: () => const ReporteEnviadoScreen()),
        GetPage(name: '/detalle', page: () => const DetalleIncidenciaScreen()),
      ],
    );
  }
}
