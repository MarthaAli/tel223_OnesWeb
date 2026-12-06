class FechaNacimiento {
  static DateTime? parsear(String texto, DateTime hoy) {
    final partes = texto.replaceAll(' ', '').split('/');
    if (partes.length != 3) return null;
    final d = int.tryParse(partes[0]);
    final m = int.tryParse(partes[1]);
    final y = int.tryParse(partes[2]);
    if (d == null || m == null || y == null || y < 1920 || y > hoy.year || m < 1 || m > 12 || d < 1 || d > 31) return null;
    final fecha = DateTime(y, m, d);
    if (fecha.year != y || fecha.month != m || fecha.day != d || fecha.isAfter(DateTime(hoy.year, hoy.month, hoy.day))) return null;
    return fecha;
  }

  static int edad(DateTime fecha, DateTime hoy) {
    final cumplio = hoy.month > fecha.month ||
        (hoy.month == fecha.month && hoy.day >= fecha.day);
    return hoy.year - fecha.year - (cumplio ? 0 : 1);
  }
}
