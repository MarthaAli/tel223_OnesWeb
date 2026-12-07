# Validación de la base de datos

Desde `chukuta-alerta/servidor`, definir C como en README según la configuración efectiva. Copiar el script al contenedor y ejecutar con solicitud interactiva de contraseña (no se muestra al escribir):

```bash
"${C[@]}" cp pruebas_bd.sql db:/tmp/pruebas_bd.sql
"${C[@]}" exec db mysql -u chukuta_app -p chukuta_db
```

Dentro del cliente MySQL:

```sql
source /tmp/pruebas_bd.sql
exit
```

Eliminar la copia temporal con `"${C[@]}" exec db rm -f /tmp/pruebas_bd.sql`. Si el contenedor no permite copiar a /tmp, ejecutar las consultas manualmente en el cliente. Los resultados no incluyen hashes ni correos de usuarios. El script no modifica datos.

| Prueba | Resultado esperado |
|---|---|
| Estructura | 12 tablas según esquema original |
| Restricciones | PK, UNIQUE, FK y CHECK según esquema |
| Triggers | Cuatro triggers del esquema original; visibilidad depende de permisos |
| JOIN | Reportes relacionados con zona, categoría y estado |
| Duplicados | Ninguna fila |
| Huérfanos | 0 |
| Reportes inválidos | 0 |
| Evidencias inválidas | 0 |

Estos son resultados esperados, no resultados ejecutados. Registrar el resultado real y adjuntar capturas sin credenciales. La inspección de restricciones no equivale a probar su rechazo activo. Para pruebas negativas utilizar una instancia desechable: intentar insertar un usuario menor de edad, una categoría incompatible o una evidencia ciudadana de zona roja; comprobar el error SQLSTATE 45000. Para probar UNIQUE en reportes usar UPDATE sobre dos códigos existentes, no INSERT porque el trigger genera automáticamente el código. No ejecutar estas modificaciones en la BD de defensa.

Para integración, crear un reporte de prueba desde Flutter, comprobar su código en el portal y consultar ese código en MySQL; verificar el cambio de estado desde el portal y su historial. Coordinar con el responsable del servidor. Registrar entrada, esperado, obtenido y evidencia.
