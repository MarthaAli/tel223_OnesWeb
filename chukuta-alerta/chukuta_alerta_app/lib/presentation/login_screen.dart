import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../application/auth_controller.dart';
import '../model/app_constants.dart';


class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});


  @override
  State<LoginScreen> createState() => _LoginScreenState();
}


class _LoginScreenState extends State<LoginScreen> {
  final _correoCtrl = TextEditingController();
  final _passCtrl = TextEditingController();


  bool _correoTocado = false;
  bool _passTocada = false;


  static final _emailRegex = RegExp(r'^[\w\.\-]+@([\w\-]+\.)+[a-zA-Z]{2,}$');


  String? get _errorCorreo {
    if (!_correoTocado) return null;
    final val = _correoCtrl.text.trim();
    if (val.isEmpty) return 'Ingresa tu correo electrónico.';
    if (!_emailRegex.hasMatch(val)) return 'Formato de correo inválido.';
    return null;
  }


  String? get _errorPass {
    if (!_passTocada) return null;
    if (_passCtrl.text.isEmpty) return 'Ingresa tu contraseña.';
    return null;
  }


  bool get _esValido =>
      _emailRegex.hasMatch(_correoCtrl.text.trim()) && _passCtrl.text.isNotEmpty;


  @override
  void dispose() {
    _correoCtrl.dispose();
    _passCtrl.dispose();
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
              const SizedBox(height: 12),
              const Text(
                'Iniciar sesión',
                style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: AppConstants.textoPrincipal),
              ),
              const SizedBox(height: 4),
              const Text(
                'Ingresa a tu cuenta para continuar.',
                style: TextStyle(color: AppConstants.textoSecundario),
              ),
              const SizedBox(height: 24),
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
                    const Text('Correo electrónico', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _correoCtrl,
                      keyboardType: TextInputType.emailAddress,
                      onChanged: (_) => setState(() => _correoTocado = true),
                      decoration: InputDecoration(
                        hintText: 'Ingresa tu correo',
                        errorText: _errorCorreo,
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text('Contraseña', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _passCtrl,
                      obscureText: true,
                      onChanged: (_) => setState(() => _passTocada = true),
                      decoration: InputDecoration(
                        hintText: 'Ingresa tu contraseña',
                        errorText: _errorPass,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Align(
                      alignment: Alignment.centerRight,
                      child: Text(
                        '¿Olvidaste tu contraseña?',
                        style: TextStyle(fontSize: 12, color: AppConstants.azulPrimario.withValues(alpha: 0.85)),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              Obx(() => SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _esValido
                            ? AppConstants.azulPrimario
                            : AppConstants.azulPrimario.withValues(alpha: 0.55),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      onPressed: auth.cargando.value
                          ? null
                          : () {
                              setState(() {
                                _correoTocado = true;
                                _passTocada = true;
                              });
                              if (_esValido) {
                                auth.login(_correoCtrl.text, _passCtrl.text);
                              }
                            },
                      child: auth.cargando.value
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5),
                            )
                          : const Text('Iniciar sesión', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                    ),
                  )),
              const SizedBox(height: 18),
              Center(
                child: GestureDetector(
                  onTap: () => Get.offNamed('/register'),
                  child: RichText(
                    text: const TextSpan(
                      text: '¿No tienes una cuenta? ',
                      style: TextStyle(color: AppConstants.textoSecundario, fontSize: 13),
                      children: [
                        TextSpan(
                          text: 'Regístrate',
                          style: TextStyle(color: AppConstants.azulPrimario, fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
