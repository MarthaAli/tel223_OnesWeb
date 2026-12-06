import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../application/auth_controller.dart';
import '../../application/perfil_controller.dart';
import '../../model/app_constants.dart';


class PerfilTab extends StatefulWidget {
  const PerfilTab({super.key});


  @override
  State<PerfilTab> createState() => _PerfilTabState();
}


class _PerfilTabState extends State<PerfilTab> {
  String? _errorNombre;
  String? _errorTelefono;


  void _validarNombre(String v) {
    final val = v.trim();
    setState(() {
      if (val.isEmpty) {
        _errorNombre = 'El nombre es obligatorio.';
      } else if (val.length < 3) {
        _errorNombre = 'Debe tener al menos 3 caracteres.';
      } else {
        _errorNombre = null;
      }
    });
  }


  void _validarTelefono(String v) {
    final val = v.trim();
    setState(() {
      if (val.isEmpty) {
        _errorTelefono = null; // Opcional
      } else if (!RegExp(r'^[67]\d{7}$').hasMatch(val)) {
        _errorTelefono = 'Ingresa un celular boliviano válido de 8 dígitos (ej. 71234567).';
      } else {
        _errorTelefono = null;
      }
    });
  }


  @override
  Widget build(BuildContext context) {
    final auth = Get.find<AuthController>();
    final ctrl = Get.find<PerfilController>();


    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: Obx(() {
          final user = auth.usuarioActual.value;
          final zonas = auth.catalogos.value?.zonas ?? [];
          final puedeGuardar = _errorNombre == null && _errorTelefono == null && !ctrl.guardando.value;


          return Column(
            children: [
              const Text(
                'CHUKUTA ALERTA',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppConstants.azulPrimario),
              ),
              const SizedBox(height: 16),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), boxShadow: const [BoxShadow(color: Color(0x10172D64), blurRadius: 14, offset: Offset(0, 4))]),
                child: Column(
                  children: [
                    CircleAvatar(
                      radius: 36,
                      backgroundColor: AppConstants.inputFondo,
                      child: const Icon(Icons.person_outline, size: 38, color: AppConstants.azulPrimario),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      user?.nombre ?? 'Ciudadano',
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                    ),
                    Text(
                      '${user?.zona ?? 'La Paz'} · La Paz',
                      style: const TextStyle(color: AppConstants.textoSecundario, fontSize: 13),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppConstants.inputFondo,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Text(
                        'Cuenta Activa',
                        style: TextStyle(color: AppConstants.azulPrimario, fontWeight: FontWeight.w700, fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), boxShadow: const [BoxShadow(color: Color(0x10172D64), blurRadius: 14, offset: Offset(0, 4))]),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Nombre completo', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                    const SizedBox(height: 6),
                    TextField(
                      controller: ctrl.nombreCtrl,
                      onChanged: _validarNombre,
                      decoration: InputDecoration(errorText: _errorNombre),
                    ),
                    const SizedBox(height: 14),
                    const Text('Correo electrónico', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                    const SizedBox(height: 6),
                    TextField(controller: ctrl.correoCtrl, readOnly: true),
                    const SizedBox(height: 14),
                    const Text('Número de teléfono', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                    const SizedBox(height: 6),
                    TextField(
                      controller: ctrl.telefonoCtrl,
                      keyboardType: TextInputType.phone,
                      onChanged: _validarTelefono,
                      decoration: InputDecoration(
                        hintText: 'Ej. 71234567',
                        errorText: _errorTelefono,
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text('Zona de residencia', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<int>(
                      isExpanded: true,
                      initialValue: zonas.any((z) => z.idZona == ctrl.idZonaSeleccionada.value)
                          ? ctrl.idZonaSeleccionada.value
                          : null,
                      items: zonas
                          .map((z) => DropdownMenuItem(value: z.idZona, child: Text('${z.nombre}, La Paz')))
                          .toList(),
                      onChanged: (v) => ctrl.idZonaSeleccionada.value = v,
                    ),
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppConstants.azulPrimario,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        onPressed: puedeGuardar
                            ? () {
                                _validarNombre(ctrl.nombreCtrl.text);
                                _validarTelefono(ctrl.telefonoCtrl.text);
                                if (_errorNombre == null && _errorTelefono == null) {
                                  ctrl.guardarCambios();
                                }
                              }
                            : null,
                        child: const Text('Guardar cambios', style: TextStyle(fontWeight: FontWeight.w700)),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppConstants.rojoZona,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: () async {
                    final confirmar = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
                      title: const Text('¿Cerrar sesión?'),
                      content: const Text('Podrás volver a ingresar con tu correo y contraseña.'),
                      actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
                        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Cerrar sesión'))],
                    ));
                    if (confirmar == true) await auth.cerrarSesion();
                  },
                  icon: const Icon(Icons.logout),
                  label: const Text('Cerrar Sesión', style: TextStyle(fontWeight: FontWeight.w700)),
                ),
              ),
            ],
          );
        }),
      ),
    );
  }
}
