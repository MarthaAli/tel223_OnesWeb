import os
import uuid
import logging
from pathlib import Path
from contextlib import contextmanager
from datetime import date
from typing import Any

import pymysql
from fastapi import FastAPI, File, Header, HTTPException, UploadFile
from fastapi.responses import JSONResponse
from pydantic import BaseModel, Field

app = FastAPI(title="Chukuta Alerta — Servicios Completos (MySQL)")
logger = logging.getLogger("uvicorn.error")

UPLOAD_DIR = Path("/tmp/uploads")
UPLOAD_DIR.mkdir(parents=True, exist_ok=True)


@contextmanager
def conexion():
    db = pymysql.connect(
        host=os.environ["DB_HOST"],
        port=int(os.environ.get("DB_PORT", "3306")),
        user=os.environ["DB_USER"],
        password=os.environ["DB_PASSWORD"],
        database=os.environ["DB_NAME"],
        charset="utf8mb4",
        cursorclass=pymysql.cursors.DictCursor,
        connect_timeout=5,
        read_timeout=10,
        write_timeout=10,
        autocommit=False,
    )
    try:
        yield db
        db.commit()
    except Exception:
        db.rollback()
        raise
    finally:
        db.close()


@app.exception_handler(pymysql.MySQLError)
async def error_base_datos(request, error):
    codigo_sql = error.args[0] if error.args else 0
    mensaje_sql = str(error.args[1]) if len(error.args) > 1 else "Error de base de datos"
    if codigo_sql in (1644, 3819, 1062):
        return JSONResponse(status_code=400, content={"error": "validacion_bd", "mensaje": mensaje_sql})
    return JSONResponse(status_code=503, content={"error": "base_de_datos_no_disponible", "mensaje": mensaje_sql})


def error_http(codigo: int, clave: str, mensaje: str):
    raise HTTPException(status_code=codigo, detail={"error": clave, "mensaje": mensaje})


def extraer_id_usuario(authorization: str | None) -> int:
    if not authorization or not authorization.startswith("Bearer token-usuario-"):
        error_http(401, "no_autenticado", "Token Bearer inválido o ausente")
    try:
        return int(authorization.replace("Bearer token-usuario-", "").strip())
    except ValueError:
        error_http(401, "token_invalido", "Formato de token incorrecto")


class LoginReq(BaseModel):
    correo: str
    password: str


class RegistroReq(BaseModel):
    nombre: str
    correo: str
    password: str
    fecha_nacimiento: date
    telefono: str | None = None
    id_zona: int | None = None


class PerfilUpdateReq(BaseModel):
    nombre: str
    telefono: str | None = None
    id_zona: int | None = None


class CambioEstadoReq(BaseModel):
    id_estado: int
    id_usuario_actor: int = 3
    id_usuario_asignado: int | None = None
    observacion: str = ""
    url_constancia: str | None = None


class ZonaRojaNuevaReq(BaseModel):
    id_usuario: int = 1
    id_categoria: int = 5
    id_zona: int = 1
    descripcion: str = Field(..., min_length=10)
    latitud: float
    longitud: float
    direccion_osm: str
    referencia_ubicacion: str | None = None


@app.get("/api/health")
def salud():
    with conexion() as db:
        with db.cursor() as cursor:
            cursor.execute("SELECT 1")
            cursor.fetchone()
    return {"servicio": "chukuta-api", "base_de_datos": "conectada"}


@app.get("/api/catalogos")
def catalogos():
    with conexion() as db:
        with db.cursor() as cursor:
            cursor.execute("SELECT id_macrodistrito, nombre FROM macrodistrito ORDER BY id_macrodistrito")
            macrodistritos = cursor.fetchall()
            cursor.execute("SELECT id_zona, id_macrodistrito, nombre FROM zona ORDER BY id_zona")
            zonas = cursor.fetchall()
            cursor.execute("SELECT c.id_categoria, c.nombre, t.codigo AS tipo FROM categoria c JOIN tipo_entidad t ON t.id_tipo_entidad = c.id_tipo_entidad ORDER BY c.id_categoria")
            categorias = cursor.fetchall()
            cursor.execute("SELECT e.id_estado, e.nombre, e.es_inicial, t.codigo AS tipo FROM estado e JOIN tipo_entidad t ON t.id_tipo_entidad = e.id_tipo_entidad ORDER BY e.id_estado")
            estados = cursor.fetchall()

    def por_tipo(filas, tipo):
        return [{k: v for k, v in f.items() if k != "tipo"} for f in filas if f["tipo"] == tipo]

    return {
        "macrodistritos": macrodistritos,
        "zonas": zonas,
        "categorias_reporte": por_tipo(categorias, "REPORTE"),
        "categorias_zona_roja": por_tipo(categorias, "ZONA_ROJA"),
        "estados_reporte": por_tipo(estados, "REPORTE"),
        "estados_zona_roja": por_tipo(estados, "ZONA_ROJA"),
    }

# ============================================================================
# SERVICIOS 1 Y 2: AUTENTICACIÓN Y PERFIL
# ============================================================================
@app.post("/api/auth/registro", status_code=201)
def registrar_usuario(datos: RegistroReq):
    with conexion() as db:
        with db.cursor() as cursor:
            cursor.execute(
                """INSERT INTO usuario (id_rol, id_zona, nombre, correo, password_hash, fecha_nacimiento, telefono)
                   VALUES (1, %s, %s, %s, %s, %s, %s)""",
                (datos.id_zona, datos.nombre.strip(), datos.correo.strip(), datos.password, datos.fecha_nacimiento, datos.telefono),
            )
            nuevo_id = cursor.lastrowid
            cursor.execute(
                """SELECT u.id_usuario AS id, u.nombre, u.correo, u.telefono, u.id_zona, r.nombre AS rol
                   FROM usuario u JOIN rol r ON r.id_rol = u.id_rol WHERE u.id_usuario = %s""",
                (nuevo_id,),
            )
            return cursor.fetchone()


@app.post("/api/auth/login")
def login(datos: LoginReq):
    with conexion() as db:
        with db.cursor() as cursor:
            cursor.execute(
                """SELECT u.id_usuario, u.nombre, u.correo, u.telefono, u.id_zona,
                          u.password_hash, u.activo, r.nombre AS rol, z.nombre AS zona
                   FROM usuario u
                   JOIN rol r ON r.id_rol = u.id_rol
                   LEFT JOIN zona z ON z.id_zona = u.id_zona
                   WHERE u.correo = %s""",
                (datos.correo.strip(),),
            )
            user = cursor.fetchone()

    if not user or not user["activo"]:
        error_http(401, "credenciales_invalidas", "Correo o contraseña incorrectos")

    clave_valida = user["password_hash"] == datos.password
    if not clave_valida and user["password_hash"].startswith("$2"):
        try:
            import bcrypt
            clave_valida = bcrypt.checkpw(datos.password.encode(), user["password_hash"].encode())
        except Exception:
            clave_valida = False

    if not clave_valida:
        error_http(401, "credenciales_invalidas", "Correo o contraseña incorrectos")

    return {
        "access_token": f"token-usuario-{user['id_usuario']}",
        "token_type": "bearer",
        "usuario": {
            "id": user["id_usuario"],
            "nombre": user["nombre"],
            "correo": user["correo"],
            "telefono": user["telefono"],
            "rol": user["rol"],
            "id_zona": user["id_zona"],
            "zona": user["zona"],
        },
    }


@app.get("/api/perfil")
def obtener_perfil(authorization: str | None = Header(default=None)):
    id_user = extraer_id_usuario(authorization)
    with conexion() as db:
        with db.cursor() as cursor:
            cursor.execute(
                """SELECT u.id_usuario AS id, u.nombre, u.correo, u.telefono,
                          DATE_FORMAT(u.fecha_nacimiento, '%%Y-%%m-%%d') AS fecha_nacimiento,
                          r.nombre AS rol, u.id_zona, z.nombre AS zona,
                          (SELECT COUNT(*) FROM reporte_urbano ru WHERE ru.id_usuario = u.id_usuario) AS total_reportes
                   FROM usuario u
                   JOIN rol r ON r.id_rol = u.id_rol
                   LEFT JOIN zona z ON z.id_zona = u.id_zona
                   WHERE u.id_usuario = %s""",
                (id_user,),
            )
            perfil = cursor.fetchone()
    if not perfil:
        error_http(404, "no_existe", "Usuario no encontrado")
    return perfil


@app.patch("/api/perfil")
def actualizar_perfil(datos: PerfilUpdateReq, authorization: str | None = Header(default=None)):
    id_user = extraer_id_usuario(authorization)
    with conexion() as db:
        with db.cursor() as cursor:
            cursor.execute(
                "UPDATE usuario SET nombre = %s, telefono = %s, id_zona = %s WHERE id_usuario = %s",
                (datos.nombre.strip(), datos.telefono, datos.id_zona, id_user),
            )
            if cursor.rowcount == 0:
                error_http(404, "no_existe", "Usuario no encontrado")
            cursor.execute(
                "SELECT id_usuario AS id, nombre, correo, telefono, id_zona FROM usuario WHERE id_usuario = %s",
                (id_user,),
            )
            return cursor.fetchone()

# ============================================================================
# SERVICIOS 3 Y 4: REPORTES URBANOS Y EVIDENCIAS
# ============================================================================
@app.get("/api/reportes")
def listar_reportes(id_zona: int | None = None, id_estado: int | None = None):
    filtros, params = [], []
    if id_zona:
        filtros.append("r.id_zona = %s")
        params.append(id_zona)
    if id_estado:
        filtros.append("r.id_estado = %s")
        params.append(id_estado)
    where_sql = f"WHERE {' AND '.join(filtros)}" if filtros else ""

    with conexion() as db:
        with db.cursor() as cursor:
            cursor.execute(
                f"""SELECT r.id_reporte_urbano AS id, r.codigo, r.descripcion,
                           CAST(r.latitud AS DOUBLE) AS latitud,
                           CAST(r.longitud AS DOUBLE) AS longitud,
                           r.direccion_osm, r.referencia_ubicacion,
                           DATE_FORMAT(r.creado_en, '%%d/%%m/%%Y %%H:%%i') AS fecha,
                           c.nombre AS categoria, z.nombre AS zona, m.nombre AS macrodistrito,
                           e.id_estado, e.nombre AS estado,
                           u.nombre AS ciudadano, u.telefono AS telefono_ciudadano,
                           (SELECT ev.url_archivo FROM evidencia ev
                            WHERE ev.id_reporte_urbano = r.id_reporte_urbano
                            ORDER BY ev.id_evidencia LIMIT 1) AS foto_url
                    FROM reporte_urbano r
                    JOIN categoria c ON c.id_categoria = r.id_categoria
                    JOIN zona z ON z.id_zona = r.id_zona
                    JOIN macrodistrito m ON m.id_macrodistrito = z.id_macrodistrito
                    JOIN estado e ON e.id_estado = r.id_estado
                    JOIN usuario u ON u.id_usuario = r.id_usuario
                    {where_sql}
                    ORDER BY r.id_reporte_urbano DESC""",
                tuple(params),
            )
            return cursor.fetchall()


@app.post("/api/reportes", status_code=201)
def crear_reporte(payload: dict[str, Any]):
    descripcion = str(payload.get("descripcion", "")).strip()
    ubicacion = payload.get("ubicacion") or {}
    latitud = ubicacion.get("latitud") if isinstance(ubicacion, dict) else payload.get("latitud")
    longitud = ubicacion.get("longitud") if isinstance(ubicacion, dict) else payload.get("longitud")
    direccion_osm = payload.get("direccion_osm") or f"Punto GPS ({latitud}, {longitud}), La Paz"
    referencia = payload.get("referencia_ubicacion")
    id_usuario = int(payload.get("id_usuario", 1))
    id_zona = int(payload.get("id_zona", 1))

    with conexion() as db:
        with db.cursor() as cursor:
            cat_valor = payload.get("id_categoria") or payload.get("categoria")
            if isinstance(cat_valor, int):
                id_categoria = cat_valor
            else:
                cursor.execute(
                    "SELECT id_categoria FROM categoria WHERE id_tipo_entidad = 1 AND LOWER(nombre) = LOWER(%s)",
                    (str(cat_valor or "Otros"),),
                )
                fila_cat = cursor.fetchone()
                id_categoria = fila_cat["id_categoria"] if fila_cat else 4

            cursor.execute(
                """INSERT INTO reporte_urbano
                   (id_usuario, id_categoria, id_zona, id_estado, descripcion, latitud, longitud, direccion_osm, referencia_ubicacion)
                   VALUES (%s, %s, %s, 1, %s, %s, %s, %s, %s)""",
                (id_usuario, id_categoria, id_zona, descripcion, latitud, longitud, direccion_osm, referencia),
            )
            nuevo_id = cursor.lastrowid

            evidencias = payload.get("evidencias") or []
            for idx, ev in enumerate(evidencias):
                url = ev.get("url") or ev.get("urlArchivo") or ev.get("nombreArchivo") or f"/uploads/reportes/evidencia-{nuevo_id}-{idx+1}.jpg"
                cursor.execute(
                    """INSERT INTO evidencia (id_reporte_urbano, id_usuario_subio, tipo_evidencia, url_archivo, descripcion)
                       VALUES (%s, %s, 'REPORTE_CIUDADANO', %s, %s)""",
                    (nuevo_id, id_usuario, url, ev.get("descripcion")),
                )

            cursor.execute(
                """INSERT INTO historial_estado (id_reporte_urbano, id_usuario_actor, id_estado_anterior, id_estado_nuevo, observacion_constancia)
                   VALUES (%s, %s, NULL, 1, 'Reporte creado desde aplicación móvil')""",
                (nuevo_id, id_usuario),
            )

            cursor.execute(
                """SELECT id_reporte_urbano AS id, codigo, descripcion,
                          CAST(latitud AS DOUBLE) AS latitud, CAST(longitud AS DOUBLE) AS longitud,
                          direccion_osm, id_estado
                   FROM reporte_urbano WHERE id_reporte_urbano = %s""",
                (nuevo_id,),
            )
            return cursor.fetchone()


@app.get("/api/mis-reportes")
def mis_reportes(authorization: str | None = Header(default=None)):
    id_user = extraer_id_usuario(authorization)
    with conexion() as db:
        with db.cursor() as cursor:
            cursor.execute(
                """SELECT r.id_reporte_urbano AS id, r.codigo, r.descripcion, r.direccion_osm,
                          CAST(r.latitud AS DOUBLE) AS latitud, CAST(r.longitud AS DOUBLE) AS longitud,
                          DATE_FORMAT(r.creado_en, '%%d/%%m/%%Y') AS fecha,
                          c.nombre AS categoria, z.nombre AS zona, e.nombre AS estado
                   FROM reporte_urbano r
                   JOIN categoria c ON c.id_categoria = r.id_categoria
                   JOIN zona z ON z.id_zona = r.id_zona
                   JOIN estado e ON e.id_estado = r.id_estado
                   WHERE r.id_usuario = %s
                   ORDER BY r.id_reporte_urbano DESC""",
                (id_user,),
            )
            return cursor.fetchall()


@app.patch("/api/reportes/{codigo_o_id}")
def actualizar_estado_reporte(codigo_o_id: str, datos: CambioEstadoReq):
    with conexion() as db:
        with db.cursor() as cursor:
            cursor.execute(
                "SELECT id_reporte_urbano, id_estado FROM reporte_urbano WHERE codigo = %s OR id_reporte_urbano = %s",
                (codigo_o_id, codigo_o_id if codigo_o_id.isdigit() else -1),
            )
            rep = cursor.fetchone()
            if not rep:
                error_http(404, "no_existe", f"Reporte {codigo_o_id} no encontrado")

            cursor.execute(
                "UPDATE reporte_urbano SET id_estado = %s, id_usuario_asignado = COALESCE(%s, id_usuario_asignado) WHERE id_reporte_urbano = %s",
                (datos.id_estado, datos.id_usuario_asignado, rep["id_reporte_urbano"]),
            )
            cursor.execute(
                """INSERT INTO historial_estado (id_reporte_urbano, id_usuario_actor, id_estado_anterior, id_estado_nuevo, observacion_constancia)
                   VALUES (%s, %s, %s, %s, %s)""",
                (rep["id_reporte_urbano"], datos.id_usuario_actor, rep["id_estado"], datos.id_estado, datos.observacion),
            )
            if datos.url_constancia:
                cursor.execute(
                    """INSERT INTO evidencia (id_reporte_urbano, id_usuario_subio, tipo_evidencia, url_archivo, descripcion)
                       VALUES (%s, %s, 'CONSTANCIA_MUNICIPAL', %s, %s)""",
                    (rep["id_reporte_urbano"], datos.id_usuario_actor, datos.url_constancia, datos.observacion),
                )
            return {"actualizado": True, "id": rep["id_reporte_urbano"], "id_estado": datos.id_estado}


@app.post("/api/reportes/{codigo_o_id}/evidencia", status_code=201)
async def subir_evidencia_reporte(
    codigo_o_id: str,
    archivo: UploadFile = File(...),
    descripcion: str = "Evidencia adjunta",
    authorization: str | None = Header(default=None),
):
    id_user = extraer_id_usuario(authorization)
    ext = Path(archivo.filename or "").suffix.lower()
    if ext not in {".jpg", ".jpeg", ".png", ".webp", ".pdf"}:
        error_http(400, "archivo_invalido", "Formatos permitidos: .jpg, .png, .webp, .pdf")

    contenido = await archivo.read()
    nombre = f"{codigo_o_id}_{uuid.uuid4().hex[:8]}{ext}"
    (UPLOAD_DIR / nombre).write_bytes(contenido)
    url_publica = f"/uploads/reportes/{nombre}"

    with conexion() as db:
        with db.cursor() as cursor:
            cursor.execute(
                "SELECT id_reporte_urbano FROM reporte_urbano WHERE codigo = %s OR id_reporte_urbano = %s",
                (codigo_o_id, codigo_o_id if codigo_o_id.isdigit() else -1),
            )
            rep = cursor.fetchone()
            if not rep:
                error_http(404, "no_existe", f"Reporte {codigo_o_id} no encontrado")

            cursor.execute(
                """INSERT INTO evidencia (id_reporte_urbano, id_usuario_subio, tipo_evidencia, url_archivo, descripcion)
                   VALUES (%s, %s, 'REPORTE_CIUDADANO', %s, %s)""",
                (rep["id_reporte_urbano"], id_user, url_publica, descripcion),
            )
            return {"id_evidencia": cursor.lastrowid, "url_archivo": url_publica}

# ============================================================================
# SERVICIO 5: ZONAS ROJAS Y DASHBOARD MUNICIPAL
# ============================================================================
@app.get("/api/zonas-rojas")
def listar_zonas_rojas(solo_validadas: bool = False):
    filtro = "WHERE zr.id_estado = 5" if solo_validadas else ""
    with conexion() as db:
        with db.cursor() as cursor:
            cursor.execute(
                f"""SELECT zr.id_zona_roja AS id, zr.codigo, zr.descripcion,
                           CAST(zr.latitud AS DOUBLE) AS latitud,
                           CAST(zr.longitud AS DOUBLE) AS longitud,
                           zr.direccion_osm, zr.referencia_ubicacion,
                           DATE_FORMAT(zr.creado_en, '%%d/%%m/%%Y') AS fecha,
                           c.nombre AS categoria, z.nombre AS zona, m.nombre AS macrodistrito,
                           e.id_estado, e.nombre AS estado
                    FROM zona_roja zr
                    JOIN categoria c ON c.id_categoria = zr.id_categoria
                    JOIN zona z ON z.id_zona = zr.id_zona
                    JOIN macrodistrito m ON m.id_macrodistrito = z.id_macrodistrito
                    JOIN estado e ON e.id_estado = zr.id_estado
                    {filtro}
                    ORDER BY zr.id_zona_roja DESC"""
            )
            return cursor.fetchall()


@app.post("/api/zonas-rojas", status_code=201)
def crear_zona_roja(datos: ZonaRojaNuevaReq):
    with conexion() as db:
        with db.cursor() as cursor:
            cursor.execute(
                """INSERT INTO zona_roja
                   (id_usuario, id_categoria, id_zona, id_estado, descripcion, latitud, longitud, direccion_osm, referencia_ubicacion)
                   VALUES (%s, %s, %s, 4, %s, %s, %s, %s, %s)""",
                (datos.id_usuario, datos.id_categoria, datos.id_zona, datos.descripcion, datos.latitud, datos.longitud, datos.direccion_osm, datos.referencia_ubicacion),
            )
            nuevo_id = cursor.lastrowid
            cursor.execute(
                """INSERT INTO historial_estado (id_zona_roja, id_usuario_actor, id_estado_anterior, id_estado_nuevo, observacion_constancia)
                   VALUES (%s, %s, NULL, 4, 'Alerta de zona roja reportada desde app móvil')""",
                (nuevo_id, datos.id_usuario),
            )
            cursor.execute(
                "SELECT id_zona_roja AS id, codigo, descripcion, direccion_osm, id_estado FROM zona_roja WHERE id_zona_roja = %s",
                (nuevo_id,),
            )
            return cursor.fetchone()


@app.patch("/api/zonas-rojas/{codigo_o_id}")
def validar_zona_roja(codigo_o_id: str, datos: CambioEstadoReq):
    with conexion() as db:
        with db.cursor() as cursor:
            cursor.execute(
                "SELECT id_zona_roja, id_estado FROM zona_roja WHERE codigo = %s OR id_zona_roja = %s",
                (codigo_o_id, codigo_o_id if codigo_o_id.isdigit() else -1),
            )
            zr = cursor.fetchone()
            if not zr:
                error_http(404, "no_existe", f"Zona roja {codigo_o_id} no encontrada")

            cursor.execute(
                "UPDATE zona_roja SET id_estado = %s, id_usuario_asignado = COALESCE(%s, id_usuario_asignado) WHERE id_zona_roja = %s",
                (datos.id_estado, datos.id_usuario_asignado, zr["id_zona_roja"]),
            )
            cursor.execute(
                """INSERT INTO historial_estado (id_zona_roja, id_usuario_actor, id_estado_anterior, id_estado_nuevo, observacion_constancia)
                   VALUES (%s, %s, %s, %s, %s)""",
                (zr["id_zona_roja"], datos.id_usuario_actor, zr["id_estado"], datos.id_estado, datos.observacion),
            )
            if datos.url_constancia:
                cursor.execute(
                    """INSERT INTO evidencia (id_zona_roja, id_usuario_subio, tipo_evidencia, url_archivo, descripcion)
                       VALUES (%s, %s, 'CONSTANCIA_MUNICIPAL', %s, %s)""",
                    (zr["id_zona_roja"], datos.id_usuario_actor, datos.url_constancia, datos.observacion),
                )
            return {"actualizado": True, "id": zr["id_zona_roja"], "id_estado": datos.id_estado}


@app.get("/api/dashboard/resumen")
def resumen_dashboard():
    with conexion() as db:
        with db.cursor() as cursor:
            cursor.execute("""
                SELECT e.nombre AS estado, COUNT(r.id_reporte_urbano) AS total
                FROM estado e
                LEFT JOIN reporte_urbano r ON r.id_estado = e.id_estado
                WHERE e.id_tipo_entidad = 1
                GROUP BY e.id_estado, e.nombre
            """)
            por_estado = cursor.fetchall()

            cursor.execute("""
                SELECT z.nombre AS zona, COUNT(r.id_reporte_urbano) AS total
                FROM zona z
                LEFT JOIN reporte_urbano r ON r.id_zona = z.id_zona
                GROUP BY z.id_zona, z.nombre
                ORDER BY total DESC
            """)
            por_zona = cursor.fetchall()

            cursor.execute("SELECT COUNT(*) AS total FROM zona_roja WHERE id_estado = 5")
            zonas_validadas = cursor.fetchone()["total"]

    return {
        "reportes_por_estado": por_estado,
        "reportes_por_zona": por_zona,
        "zonas_rojas_validadas": zonas_validadas,
    }

# ============================================================================
# SERVICIO DE GEOLOCALIZACIÓN (PUNTOS CERCANOS Y DIRECCIÓN OSM)
# ============================================================================
@app.get("/api/geo/cercanos")
def puntos_cercanos(lat: float, lng: float, radio_km: float = 2.0):
    with conexion() as db:
        with db.cursor() as cursor:
            cursor.execute(
                """SELECT id_reporte_urbano AS id, codigo, 'REPORTE' AS tipo, descripcion,
                          CAST(latitud AS DOUBLE) AS latitud, CAST(longitud AS DOUBLE) AS longitud,
                          direccion_osm,
                          ROUND(6371 * ACOS(
                              COS(RADIANS(%s)) * COS(RADIANS(latitud)) *
                              COS(RADIANS(longitud) - RADIANS(%s)) +
                              SIN(RADIANS(%s)) * SIN(RADIANS(latitud))
                          ), 3) AS distancia_km
                   FROM reporte_urbano
                   HAVING distancia_km <= %s
                   ORDER BY distancia_km ASC""",
                (lat, lng, lat, radio_km),
            )
            reportes = cursor.fetchall()

            cursor.execute(
                """SELECT id_zona_roja AS id, codigo, 'ZONA_ROJA' AS tipo, descripcion,
                          CAST(latitud AS DOUBLE) AS latitud, CAST(longitud AS DOUBLE) AS longitud,
                          direccion_osm,
                          ROUND(6371 * ACOS(
                              COS(RADIANS(%s)) * COS(RADIANS(latitud)) *
                              COS(RADIANS(longitud) - RADIANS(%s)) +
                              SIN(RADIANS(%s)) * SIN(RADIANS(latitud))
                          ), 3) AS distancia_km
                   FROM zona_roja
                   WHERE id_estado = 5
                   HAVING distancia_km <= %s
                   ORDER BY distancia_km ASC""",
                (lat, lng, lat, radio_km),
            )
            zonas_rojas = cursor.fetchall()

    return {
        "centro": {"lat": lat, "lng": lng},
        "radio_km": radio_km,
        "reportes_cercanos": reportes,
        "zonas_rojas_cercanas": zonas_rojas,
    }


@app.get("/api/geo/reverse")
def geocodificacion_inversa(lat: float, lng: float):
    import json
    import urllib.request

    url = f"https://nominatim.openstreetmap.org/reverse?format=jsonv2&lat={lat}&lon={lng}&accept-language=es"
    req = urllib.request.Request(url, headers={"User-Agent": "ChukutaAlerta-TEL223/1.0"})
    try:
        with urllib.request.urlopen(req, timeout=5) as resp:
            datos = json.loads(resp.read().decode("utf-8"))
        addr = datos.get("address", {})
        barrio = addr.get("suburb") or addr.get("neighbourhood") or addr.get("city_district") or ""
        return {
            "latitud": lat,
            "longitud": lng,
            "direccion_osm": datos.get("display_name", f"Punto ({lat}, {lng}), La Paz"),
            "osm_place_id": str(datos.get("place_id", "")),
            "zona_detectada": barrio,
        }
    except Exception:
        return {
            "latitud": lat,
            "longitud": lng,
            "direccion_osm": f"Punto GPS ({lat}, {lng}), La Paz",
            "osm_place_id": None,
            "zona_detectada": None,
        }
