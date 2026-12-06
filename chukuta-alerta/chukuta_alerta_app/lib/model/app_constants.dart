import 'package:flutter/material.dart';


class AppConstants {
  static String serverRootUrl = const String.fromEnvironment('CHUKUTA_SERVER_URL');
  static String get baseUrl => '$serverRootUrl/api';


  // Centro por defecto: La Paz, Bolivia (alineado con el portal web)
  static const double defaultLat = -16.4950;
  static const double defaultLon = -68.1350;


  // Paleta de colores
  static const Color bgLavanda = Color(0xFFE5ECFF);
  static const Color cardBlanco = Color(0xFFFFFFFF);
  static const Color inputFondo = Color(0xFFF1F4FC);
  static const Color azulPrimario = Color(0xFF607ED4);
  static const Color azulOscuro = Color(0xFF172D64);
  static const Color rojoZona = Color(0xFFE34F63);
  static const Color textoPrincipal = Color(0xFF172D64);
  static const Color textoSecundario = Color(0xFF64748B);
  static const Color bordeSuave = Color(0xFFD7E1F5);
}
