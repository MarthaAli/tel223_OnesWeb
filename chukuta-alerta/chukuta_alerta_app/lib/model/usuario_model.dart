class UsuarioModel {
  final int idUsuario;
  final String nombre;
  final String correo;
  final String rol;
  final String? fechaNacimiento;
  final String? telefono;
  final String? zona;
  final String? macrodistrito;
  final bool mfaHabilitado;
  final int totalReportesUrbanos;
  final int totalZonasRojas;

  UsuarioModel({
    required this.idUsuario,
    required this.nombre,
    required this.correo,
    required this.rol,
    this.fechaNacimiento,
    this.telefono,
    this.zona,
    this.macrodistrito,
    this.mfaHabilitado = false,
    this.totalReportesUrbanos = 0,
    this.totalZonasRojas = 0,
  });

  factory UsuarioModel.fromJson(Map<String, dynamic> json) {
    return UsuarioModel(
      idUsuario: json['id_usuario'] ?? 0,
      nombre: json['nombre'] ?? '',
      correo: json['correo'] ?? '',
      rol: json['rol'] ?? 'ciudadano',
      fechaNacimiento: json['fecha_nacimiento']?.toString(),
      telefono: json['telefono']?.toString(),
      zona: json['zona']?.toString(),
      macrodistrito: json['macrodistrito']?.toString(),
      mfaHabilitado: json['mfa_habilitado'] == true || json['mfa_habilitado'] == 1,
      totalReportesUrbanos: json['total_reportes_urbanos'] ?? 0,
      totalZonasRojas: json['total_zonas_rojas'] ?? 0,
    );
  }
}