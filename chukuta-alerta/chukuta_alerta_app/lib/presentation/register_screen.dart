import 'widgets/app_notificaciones.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../application/auth_controller.dart';
import '../model/app_constants.dart';
import '../model/fecha_nacimiento.dart';
import 'package:intl/intl.dart';


class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});


  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}


class _RegisterScreenState extends State<RegisterScreen> {
  final _nombreCtrl = TextEditingController();
  final _correoCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  final _fechaCtrl = TextEditingController();


  bool _nombreTocado = false;
  bool _correoTocado = false;
  bool _passTocada = false;
  bool _confirmTocada = false;
  bool _fechaTocada = false;


  static final _emailRegex = RegExp(r'^[\w\.\-]+@([\w\-]+\.)+[a-zA-Z]{2,}$');
  static final _nombreRegex = RegExp(r"^[a-zA-ZáéíóúÁÉÍÓÚñÑüÜ\s']+$");


  String? get _errorNombre {
    if (!_nombreTocado) return null;
    final val = _nombreCtrl.text.trim();
    if (val.isEmpty) return 'Ingresa tu nombre completo.';
    if (val.length < 3) return 'Debe tener al menos 3 caracteres.';
    if (!_nombreRegex.hasMatch(val)) return 'Usa solo letras y espacios.';
    return null;
  }


  String? get _errorCorreo {
    if (!_correoTocado) return null;
    final val = _correoCtrl.text.trim();
    if (val.isEmpty) return 'Ingresa tu correo electrónico.';
    if (!_emailRegex.hasMatch(val)) return 'Correo inválido (ej. nombre@correo.com).';
    return null;
  }


  String? get _errorPass {
    if (!_passTocada) return null;
    final val = _passCtrl.text;
    if (val.isEmpty) return 'Crea una contraseña.';
    if (val.length < 8) return 'Faltan ${8 - val.length} caracteres (mínimo 8).';
    return null;
  }


  String? get _errorConfirm {
    if (!_confirmTocada) return null;
    if (_confirmCtrl.text.isEmpty) return 'Confirma tu contraseña.';
    if (_confirmCtrl.text != _passCtrl.text) return 'Las contraseñas no coinciden.';
    return null;
  }


  String? get _errorFecha {
    if (!_fechaTocada) return null;
    if (_fechaCtrl.text.isEmpty) return 'Selecciona tu fecha de nacimiento.';
    final hoy = DateTime.now();
    final fecha = FechaNacimiento.parsear(_fechaCtrl.text, hoy);
    if (fecha == null) return 'Fecha de nacimiento inválida.';
    if (FechaNacimiento.edad(fecha, hoy) < 18) return 'Debes tener al menos 18 años.';
    return null;
  }

  Future<void> _seleccionarFecha() async {
    FocusScope.of(context).unfocus();
    final hoy = DateTime.now();
    final fecha = await showDatePicker(
      context: context,
      initialDate: FechaNacimiento.parsear(_fechaCtrl.text, hoy) ?? DateTime(hoy.year - 18, hoy.month, 1),
      firstDate: DateTime(1920),
      lastDate: DateTime(hoy.year, hoy.month, hoy.day),
      initialDatePickerMode: DatePickerMode.year,
      helpText: 'Fecha de nacimiento',
      cancelText: 'Cancelar',
      confirmText: 'Aceptar',
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: Theme.of(context).colorScheme.copyWith(
            primary: AppConstants.azulPrimario,
            surface: Colors.white,
          ),
        ),
        child: child!,
      ),
    );
    if (!mounted || fecha == null) return;
    setState(() {
      _fechaCtrl.text = DateFormat('dd / MM / yyyy').format(fecha);
      _fechaTocada = true;
    });
    if (FechaNacimiento.edad(fecha, DateTime.now()) < 18) {
      AppNotificaciones.mostrar('Registro no permitido',
        'Chukuta Alerta es exclusivamente para personas de 18 años o más.',
        backgroundColor: AppConstants.rojoZona,
        colorText: Colors.white,
        margin: const EdgeInsets.all(16),
        borderRadius: 16,
        icon: const Icon(Icons.info_outline, color: Colors.white),
      );
    }
  }

  bool get _formularioValido {
    final hoy = DateTime.now();
    final fecha = FechaNacimiento.parsear(_fechaCtrl.text, hoy);
    final fechaOk = fecha != null && FechaNacimiento.edad(fecha, hoy) >= 18;
    return _nombreCtrl.text.trim().length >= 3 &&
        _nombreRegex.hasMatch(_nombreCtrl.text.trim()) &&
        _emailRegex.hasMatch(_correoCtrl.text.trim()) &&
        _passCtrl.text.length >= 8 &&
        _confirmCtrl.text == _passCtrl.text &&
        fechaOk;
  }


  @override
  void dispose() {
    _nombreCtrl.dispose();
    _correoCtrl.dispose();
    _passCtrl.dispose();
    _confirmCtrl.dispose();
    _fechaCtrl.dispose();
    super.dispose();
  }


  @override
  Widget build(BuildContext context) {
    final auth = Get.find<AuthController>();


    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              IconButton(
                onPressed: () => Get.back(),
                icon: const Icon(Icons.arrow_back, color: AppConstants.azulPrimario),
                padding: EdgeInsets.zero,
                alignment: Alignment.centerLeft,
              ),
              const SizedBox(height: 8),
              const Text(
                'Crear cuenta',
                style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: AppConstants.textoPrincipal),
              ),
              const SizedBox(height: 4),
              const Text(
                'Regístrate para contribuir con tu ciudad.',
                style: TextStyle(color: AppConstants.textoSecundario),
              ),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: const [BoxShadow(color: Color(0x10172D64), blurRadius: 14, offset: Offset(0, 4))],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Nombre completo', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _nombreCtrl,
                      onChanged: (_) => setState(() => _nombreTocado = true),
                      decoration: InputDecoration(
                        hintText: 'Ingresa tu nombre completo',
                        errorText: _errorNombre,
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text('Correo electrónico', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _correoCtrl,
                      keyboardType: TextInputType.emailAddress,
                      onChanged: (_) => setState(() => _correoTocado = true),
                      decoration: InputDecoration(
                        hintText: 'Ingresa tu correo',
                        errorText: _errorCorreo,
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text('Contraseña', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _passCtrl,
                      obscureText: true,
                      onChanged: (_) => setState(() => _passTocada = true),
                      decoration: InputDecoration(
                        hintText: 'Crea una contraseña (mín. 8 caracteres)',
                        errorText: _errorPass,
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text('Confirmar contraseña', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _confirmCtrl,
                      obscureText: true,
                      onChanged: (_) => setState(() => _confirmTocada = true),
                      decoration: InputDecoration(
                        hintText: 'Repite tu contraseña',
                        errorText: _errorConfirm,
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text('Fecha de nacimiento', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _fechaCtrl,
                      readOnly: true,
                      onTap: _seleccionarFecha,
                      decoration: InputDecoration(
                        hintText: 'DD / MM / AAAA',
                        suffixIcon: const Icon(Icons.calendar_month_outlined, color: AppConstants.azulPrimario),
                        errorText: _errorFecha,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              Obx(() => SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _formularioValido
                            ? AppConstants.azulPrimario
                            : AppConstants.azulPrimario.withValues(alpha: 0.55),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      onPressed: auth.cargando.value
                          ? null
                          : () {
                              setState(() {
                                _nombreTocado = true;
                                _correoTocado = true;
                                _passTocada = true;
                                _confirmTocada = true;
                                _fechaTocada = true;
                              });
                              if (_formularioValido) {
                                auth.registrar(
                                  nombre: _nombreCtrl.text,
                                  correo: _correoCtrl.text,
                                  password: _passCtrl.text,
                                  confirmarPassword: _confirmCtrl.text,
                                  fechaTexto: _fechaCtrl.text,
                                );
                              }
                            },
                      child: auth.cargando.value
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5),
                            )
                          : const Text('Crear cuenta', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                    ),
                  )),
            ],
          ),
        ),
      ),
    );
  }
}
