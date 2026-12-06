# Chukuta Alerta — entrega Android/iOS
Aplicación móvil de seguridad ciudadana para consultar incidencias y zonas rojas, registrar reportes con evidencia y gestionar el perfil. Desarrollada con Flutter y GetX, consume una API FastAPI conectada a MySQL. El backend se entrega por separado; no se modifica SQL.

## Estructura
- `lib/`: código Dart, controladores GetX, servicios y presentación.
- `android/` e `ios/`: integración nativa.
- `test/`: pruebas unitarias.
- `tools/`: instalación opcional de Poppins.

## Corrección de recursos Android
Se reemplazó el color literal de ambos launch_background.xml por `@color/splash_background`, declarado en values/colors.xml. Se conserva el diseño. Se verificó XML, pero falta recompilar el APK.

## Android (Windows)
Abrir chukuta_alerta_app. Ejecutar `flutter pub get`, `flutter analyze`, `flutter test`, `flutter run -d <id Android>` (consultar `flutter devices`). No actualizar dependencias indiscriminadamente. Para generar el APK: `flutter build apk --release`. Salida: `build/app/outputs/flutter-apk/app-release.apk`.

## iPhone (macOS)
Instalar Flutter compatible con el SDK indicado en pubspec, Xcode y herramientas requeridas por `flutter doctor`. Ejecutar `flutter pub get`, abrir `ios/Runner.xcworkspace` en Xcode, seleccionar Runner, configurar Team y un identificador de aplicación propio si es necesario, conectar iPhone, habilitar Developer Mode y confiar en el equipo. Ejecutar `flutter run -d <id iPhone>`. Para distribución, configurar firma y aprovisionamiento de Apple. No se incluye IPA firmado. Bonjour se integra en AppDelegate mediante el registro del motor implícito existente. Probar en dispositivo real, no solo simulador. Si Xcode/Flutter requiere regenerar integración de plugins, seguir sus diagnósticos; no sustituir AppDelegate ni Info.plist sin preservar cambios.

## Red
Servidor y teléfono en misma LAN, servicio anunciado `_chukuta._tcp.local.` con puerto accesible (18080 habitual). Ejemplo Linux en equipo que expone el puerto: `avahi-publish-service 'Chukuta Alerta' _chukuta._tcp 18080`. iOS solicita permiso de red local; Bonjour devuelve hostname .local. ATS permite red local, sin desactivar globalmente seguridad. Si falla, comprobar resolución .local, permisos, aislamiento Wi-Fi y firewall. Respaldo `flutter run --dart-define=CHUKUTA_SERVER_URL=http://IP:18080` (en iOS el HTTP a IP literal depende de ATS y versión; preferir hostname .local o HTTPS). HTTP y mDNS no autentican al servidor; usar red de laboratorio confiable, HTTPS para producción. No se cambian rutas ni JSON.

## Tipografía
Poppins no estaba en los archivos originales y no se pudo descargar en este entorno. Se mantiene la fuente del sistema para que no falten assets. Opcional: desde el proyecto ejecutar `python tools/instalar_poppins.py` con Internet, descarga fuentes oficiales y licencia OFL y configura pubspec y ThemeData. Luego `flutter pub get`. No se han probado desbordamientos con Poppins.

## Cambios
Notificaciones centralizadas (éxito/error/parcial), estados reutilizables, badges con iconos, botones, confirmación de cierre de sesión, indicador de detalle en historial y mapa, recuperación de 401 autenticado (no login incorrecto), mensajes de red y GPS. Se corrige el uso silencioso del centro de La Paz cuando falla GPS en reportes. Iconos de instalación y splash Android/iOS nuevos. Se conservan filtros, coordenadas, edad, endpoints, borrador y reintento de evidencia. El borrador anterior guarda metadatos, no bytes de foto después de reiniciar; no se amplió esa persistencia. El manejo de sesión debe probarse con peticiones concurrentes y cambio de usuario; no se garantiza aislamiento completo de borradores preexistentes entre cuentas. No se reintentan POST automáticamente.

## Pruebas pendientes
- Compilar Android y iOS, flutter analyze y flutter test (SDK no disponible aquí).
- Registro menor/adulto, correo duplicado, login correcto/incorrecto, expiración JWT durante lectura y envío, reconexión sin pérdida de token, borrador y foto pendiente, cambio de cuenta.
- Mapa, filtros, GPS concedido/denegado/bloqueado, ubicación manual, historial vacío/error/carga/éxito, detalle desde mapa e historial, perfil, cierre cancelado/confirmado.
- Cámara y galería iPhone (HEIC puede requerir conversión a JPEG; no se añadió conversor), tamaño de foto, éxito parcial y reintento sin duplicar reporte.
- Bonjour en iPhone real, NSD Android, cambio Wi-Fi, red sin multicast, permiso de red local, ATS, firma y lanzamiento.
- Pantallas pequeñas, teclado, texto ampliado, contraste, orientación, notch y Poppins si se activa. No se ha hecho una auditoría visual ejecutada de cada pantalla.

Validaciones realizadas: sintaxis Swift (parse sin SDK Apple), XML/plist y sintaxis Python. No equivalen a compilación ni pruebas funcionales. Algunos estados secundarios (catálogos, perfil y fallos de teselas OSM) mantienen comportamiento previo; no se garantiza cobertura exhaustiva de estados. No se modificó la BD.
