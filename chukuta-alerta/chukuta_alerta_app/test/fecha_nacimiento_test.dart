import 'package:flutter_test/flutter_test.dart';
import 'package:chukuta_alerta_app/model/fecha_nacimiento.dart';

void main() {
  final hoy = DateTime(2026, 12, 6);
  test('Cumple 18 hoy', () => expect(FechaNacimiento.edad(DateTime(2008, 12, 6), hoy), 18));
  test('Cumple 18 mañana', () => expect(FechaNacimiento.edad(DateTime(2008, 12, 7), hoy), 17));
  test('Fecha inexistente', () => expect(FechaNacimiento.parsear('31 / 02 / 2000', hoy), isNull));
  test('Fecha futura', () => expect(FechaNacimiento.parsear('07 / 12 / 2026', hoy), isNull));
  test('Fecha válida de menor', () => expect(FechaNacimiento.parsear('01 / 01 / 2020', hoy), DateTime(2020, 1, 1)));
  test('Bisiesto: cumple el 1 de marzo en año no bisiesto', () {
    expect(FechaNacimiento.edad(DateTime(2008, 2, 29), DateTime(2026, 2, 28)), 17);
    expect(FechaNacimiento.edad(DateTime(2008, 2, 29), DateTime(2026, 3, 1)), 18);
  });
}
