
# CHUKUTA ALERTA — Instalación del servidor

Plataforma de reportes urbanos y zonas de riesgo. Nginx recibe las solicitudes HTTP y las dirige al core Java o al backend FastAPI según la ruta solicitada. FastAPI utiliza MySQL 8.0 como motor de base de datos. El portal municipal y la aplicación móvil Flutter consumen la API sin acceder directamente a MySQL.

La infraestructura utiliza un archivo Compose unificado que integra Nginx, Spring Boot, FastAPI, MySQL y Uptime Kuma. Este último permite supervisar la disponibilidad de los servicios mediante monitores y una página de estado.

## 1. Requisitos

- Ubuntu.
- Docker Engine.
- Docker Compose v2.24.4 o posterior.
- Git.
- Python 3.
- OpenSSL.
- Acceso a las imágenes de contenedores.
- dnsmasq para el servicio DNS del servidor.

La dirección IP de referencia es `10.0.2.15`. Debe adaptarse a la configuración real de la red.

## 2. Obtención del proyecto

Clonar el repositorio:

```bash
git clone https://github.com/MarthaAli/tel223_OnesWeb.git
cd tel223_OnesWeb/chukuta-alerta/servidor
```

Todos los comandos de despliegue deben ejecutarse desde el directorio `chukuta-alerta/servidor`, utilizando Bash.

Si el usuario no dispone de permisos para utilizar Docker, ejecutar los comandos correspondientes con `sudo`.

## 3. Configuración inicial

### 3.1. Archivos de entorno

En una instalación nueva, crear los archivos locales a partir de las plantillas, sin sobrescribir configuraciones existentes:

```bash
umask 077

for f in .env .env.db .env.backend .env.coreauth; do
  [ -e "$f" ] || cp "$f.example" "$f"
  chmod 600 "$f"
done
```

Los archivos de configuración cumplen las siguientes funciones:

| Archivo | Función |
|---|---|
| `.env` | Variables generales de configuración de Compose. |
| `.env.db` | Configuración y credenciales de MySQL. |
| `.env.backend` | Configuración de FastAPI, conexión a MySQL y autenticación JWT. |
| `.env.coreauth` | Configuración del servicio Java y validación de tokens JWT. |

Las plantillas con extensión `.example` pueden almacenarse en el repositorio. Los archivos de entorno reales deben mantenerse fuera del control de versiones.

### 3.2. Configuración de MySQL

Editar los archivos `.env.db` y `.env.backend`.

Establecer una contraseña aleatoria para la cuenta de aplicación, utilizando el mismo valor en las variables `MYSQL_PASSWORD` y `DB_PASSWORD`.

Establecer una contraseña diferente para `MYSQL_ROOT_PASSWORD`.

Mantener los nombres de la base de datos y del usuario coherentes entre ambos archivos.

Para generar contraseñas aleatorias:

```bash
openssl rand -hex 32
```

No publicar los valores reales en capturas, documentación ni commits.

### 3.3. Configuración de autenticación JWT

Generar una clave textual aleatoria:

```bash
openssl rand -hex 32
```

Colocar el valor generado en la variable `PERFIL_JWT_KEY` del archivo `.env.backend`.

En `.env.coreauth`, la variable `PERFIL_JWT_KEY_B64` debe contener la representación Base64 de los bytes UTF-8 de esa misma clave textual, sin salto de línea.

La conversión puede realizarse localmente mediante:

```bash
printf %s "$CLAVE" | base64 -w0
```

La variable `CLAVE` debe contener previamente el valor textual generado.

FastAPI firma los tokens mediante HS256 y el core Java valida la firma, el emisor `chukuta-login` y la audiencia `chukuta-perfil`.

No se requiere un proveedor OIDC externo para el decodificador HS256 utilizado actualmente.

Ambas representaciones de la clave deben mantenerse privadas.

## 4. Infraestructura de contenedores

El archivo `compose.yaml` centraliza la configuración de los servicios:

| Servicio | Responsabilidad |
|---|---|
| Nginx | Gateway HTTP y distribución de solicitudes. |
| Spring Boot | Servicio core y validación de autenticación. |
| FastAPI | API REST y operaciones de la plataforma. |
| MySQL 8.0 | Persistencia de información. |
| Uptime Kuma | Monitorización de disponibilidad. |

Los servicios se comunican mediante las redes internas definidas en Docker Compose.

El backend utiliza MySQL para almacenar y consultar información. Los clientes consumen los servicios a través del gateway, evitando conexiones directas a la base de datos.

## 5. Preparación de Uptime Kuma

Uptime Kuma utiliza un volumen externo denominado `chukuta-monitoreo_kuma_data`.

Antes de iniciar los contenedores, comprobar si el volumen existe. En una instalación nueva, crearlo únicamente cuando sea necesario:

```bash
docker volume inspect chukuta-monitoreo_kuma_data >/dev/null 2>&1 || docker volume create chukuta-monitoreo_kuma_data
```

Este volumen permite conservar la configuración de los monitores y su historial independientemente del ciclo de vida del contenedor.

No eliminar el volumen durante las operaciones habituales de mantenimiento.

## 6. Arranque y verificación

Definir el comando correspondiente al Compose unificado:

```bash
C=(docker compose -f compose.yaml)
```

Validar la configuración:

```bash
"${C[@]}" config --quiet
```

Construir e iniciar los servicios:

```bash
"${C[@]}" up -d --build --wait
```

Comprobar el estado de los contenedores:

```bash
"${C[@]}" ps
```

Verificar el endpoint de salud integrado:

```bash
curl -i http://127.0.0.1:8080/api/integrados/health
```

La respuesta esperada es HTTP 200 y un estado que indique que la base de datos se encuentra conectada.

Comprobar que los contenedores estén operativos y que MySQL y FastAPI no publiquen directamente sus puertos al host.

La inicialización SQL se ejecuta al crear un volumen MySQL vacío. No eliminar volúmenes ni volver a ejecutar los scripts iniciales sobre bases de datos existentes sin realizar previamente una copia de seguridad.

Modificar las contraseñas de una base de datos existente requiere actualizar las cuentas correspondientes en MySQL, además de los archivos de entorno.

## 7. Configuración del servicio DNS

El servicio DNS del servidor utiliza dnsmasq.

La configuración del proyecto se encuentra en:

```text
infra/dns/chukuta.conf
```

Revisar la dirección IP y la interfaz de red antes de instalar o actualizar la configuración de dnsmasq.

Configurar el cliente para utilizar la dirección IP del servidor como DNS.

Verificar la resolución de nombres:

```bash
dig @10.0.2.15 portal.repomunicipal.test
```

```bash
dig @10.0.2.15 api-reportes.repomunicipal.test
```

Sustituir `10.0.2.15` por la dirección IP real del servidor cuando corresponda.

La resolución correcta de un nombre DNS no garantiza por sí sola la disponibilidad del servicio HTTP asociado. Ambas funcionalidades deben verificarse de forma independiente.

## 8. Acceso a los servicios

### 8.1. Portal municipal

```text
http://portal.repomunicipal.test:8080/municipal/dashboard.html
```

La dirección IP y el puerto del servidor deben ser alcanzables desde el equipo cliente.

Utilizar las cuentas de prueba proporcionadas de forma privada.

### 8.2. API REST

La API se consume a través del gateway Nginx.

El endpoint de diagnóstico integrado puede consultarse desde el servidor mediante:

```text
http://127.0.0.1:8080/api/integrados/health
```

### 8.3. Aplicación móvil

La aplicación Flutter debe utilizar una dirección del servidor alcanzable desde el dispositivo móvil.

No utilizar `127.0.0.1` como dirección del servidor desde un dispositivo móvil físico, ya que esta dirección representa al propio dispositivo.

La aplicación se comunica con la API mediante solicitudes HTTP y no establece conexiones directas con MySQL.

### 8.4. Uptime Kuma

La interfaz de monitorización está disponible desde el servidor en:

```text
http://127.0.0.1:3001
```

La página de estado configurada para el proyecto se encuentra en:

```text
http://127.0.0.1:3001/status/chukuta
```

En una instalación nueva, configurar los monitores correspondientes a:

- Portal web.
- Backend.
- Servicio de autenticación.

Posteriormente, crear la página de estado con el identificador `chukuta` e incorporar los monitores correspondientes.

Verificar que los monitores reflejen el estado real de los servicios.

El estado operativo actual no debe confundirse con el porcentaje histórico de disponibilidad registrado por Uptime Kuma.

## 9. Operación y mantenimiento

Los siguientes comandos utilizan la variable `C` definida en el apartado de arranque. Si se abre una nueva terminal, definirla nuevamente:

```bash
C=(docker compose -f compose.yaml)
```

### Consultar el estado de los contenedores

```bash
"${C[@]}" ps
```

### Consultar los registros generales

```bash
"${C[@]}" logs --tail=50
```

### Consultar los registros del gateway y backend

```bash
"${C[@]}" logs --tail=30 gateway backend
```

### Reiniciar un servicio

Por ejemplo, para reiniciar el backend:

```bash
"${C[@]}" restart backend
```

### Detener los servicios sin eliminar los datos

```bash
"${C[@]}" stop
```

### Iniciar nuevamente los servicios

```bash
"${C[@]}" start
```

No utilizar comandos que eliminen volúmenes persistentes como parte del mantenimiento habitual.

## 10. Pruebas y diagnóstico

Consultar el documento [PRUEBAS.md](PRUEBAS.md) para realizar las verificaciones de funcionamiento e integridad de la base de datos.

El archivo [pruebas_bd.sql](pruebas_bd.sql) contiene consultas destinadas a comprobar la estructura, las relaciones y la integridad de la información almacenada en MySQL.

Ante una falla, seguir el siguiente orden de diagnóstico:

1. Comprobar el estado de los contenedores.
2. Revisar los registros del servicio afectado.
3. Verificar la conectividad y resolución DNS.
4. Comprobar el endpoint de salud del backend.
5. Verificar la conexión con MySQL.
6. Revisar los monitores de Uptime Kuma.
7. Aplicar la corrección correspondiente.
8. Comprobar nuevamente el funcionamiento del servicio.

Las consultas y verificaciones deben ejecutarse sobre el entorno desplegado para obtener evidencias reales de funcionamiento.

## 11. Seguridad

- No versionar archivos de entorno reales, contraseñas, tokens, claves privadas ni copias de datos sensibles.
- Utilizar las plantillas `.example` como referencia de configuración.
- Mantener permisos restringidos sobre los archivos de entorno.
- Utilizar contraseñas diferentes para la administración de MySQL y la cuenta de aplicación.
- Mantener coherencia entre las claves JWT utilizadas por FastAPI y Spring Boot.
- Evitar la exposición directa de MySQL y FastAPI hacia los clientes.
- Revisar y cambiar las contraseñas de las cuentas iniciales de demostración antes de exponer el sistema.
- Restringir el acceso administrativo a Uptime Kuma.
- Realizar copias de seguridad antes de modificar datos persistentes.
- Revisar las carpetas históricas y el historial Git para identificar posibles credenciales previamente publicadas.

La incorporación de plantillas seguras y reglas de exclusión en `.gitignore` no elimina automáticamente los secretos que pudieran haberse publicado anteriormente.

El uso de HTTP sin TLS se limita al entorno académico y de laboratorio controlado. Un despliegue en producción requiere HTTPS, certificados válidos y medidas adicionales de protección.

## 12. Archivos principales de documentación

| Archivo | Descripción |
|---|---|
| `README.md` | Instalación, configuración y operación del servidor. |
| `compose.yaml` | Orquestación unificada de los servicios. |
| `.env.example` | Plantilla de configuración general. |
| `.env.db.example` | Plantilla de configuración de MySQL. |
| `.env.backend.example` | Plantilla de configuración de FastAPI. |
| `.env.coreauth.example` | Plantilla de configuración del core Java. |
| `.gitignore` | Exclusión de archivos locales y sensibles del control de versiones. |
| `PRUEBAS.md` | Procedimiento de validación y pruebas. |
| `pruebas_bd.sql` | Consultas SQL de verificación de integridad. |

## 13. Contexto académico

CHUKUTA ALERTA es un proyecto desarrollado para la asignatura TEL223 — Servicios de Internet e Intranet.

El proyecto integra servicios web, API REST, autenticación, bases de datos, resolución DNS, contenedores, aplicaciones cliente y monitorización de disponibilidad dentro de una infraestructura centralizada.

Repositorio del proyecto:

https://github.com/MarthaAli/tel223_OnesWeb
