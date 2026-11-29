"""Servicios integrados de Chukuta Alerta sobre el backend del servidor."""
import uuid
from contextlib import contextmanager
from datetime import date
from pathlib import Path
import bcrypt
import pymysql
from fastapi import APIRouter, Depends, File, Form, HTTPException, UploadFile
from fastapi.responses import FileResponse
from pydantic import BaseModel, Field
from .auth_mobile import perfil
from .municipal import personal
from .main import conexion as abrir

router = APIRouter()
UPLOAD_DIR = Path("/var/lib/chukuta-evidencias")

@contextmanager
def conexion():
    with abrir() as db:
        db.begin()
        try:
            yield db
            db.commit()
        except pymysql.MySQLError as exc:
            db.rollback()
            if exc.args[0] in (1062,1452,1644,3819,1406,1048):
                raise HTTPException(400, "Revisa los datos, la edad, el correo y los valores del catálogo") from exc
            raise
        except Exception:
            db.rollback()
            raise

def error_http(codigo, clave, mensaje):
    raise HTTPException(codigo, mensaje)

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
    id_usuario_asignado: int | None = None
    observacion: str = ""
    url_constancia: str | None = None


class ZonaRojaNuevaReq(BaseModel):
    osm_place_id: str | None = None
    id_categoria: int = 5
    id_zona: int = 1
    descripcion: str = Field(..., min_length=10)
    latitud: float
    longitud: float
    direccion_osm: str
    referencia_ubicacion: str | None = None


@router.post("/api/auth/registro", status_code=201)
def registrar_usuario(datos: RegistroReq):
    clave = datos.password.encode()
    if not clave or len(clave) > 72:
        raise HTTPException(422, "Contraseña vacía o mayor a 72 bytes")
    guardado = bcrypt.hashpw(clave, bcrypt.gensalt()).decode()
    with conexion() as db:
        with db.cursor() as cursor:
            cursor.execute(
                """INSERT INTO usuario (id_rol, id_zona, nombre, correo, password_hash, fecha_nacimiento, telefono)
                   VALUES (1, %s, %s, %s, %s, %s, %s)""",
                (datos.id_zona, datos.nombre.strip(), datos.correo.strip(), guardado, datos.fecha_nacimiento, datos.telefono),
            )
            nuevo_id = cursor.lastrowid
            cursor.execute(
                """SELECT u.id_usuario AS id, u.nombre, u.correo, u.telefono, u.id_zona, r.nombre AS rol
                   FROM usuario u JOIN rol r ON r.id_rol = u.id_rol WHERE u.id_usuario = %s""",
                (nuevo_id,),
            )
            return cursor.fetchone()


@router.patch("/api/perfil")
def actualizar_perfil(datos: PerfilUpdateReq, usuario=Depends(perfil)):
    id_user = usuario["id_usuario"]
    with conexion() as db:
        with db.cursor() as cursor:
            cursor.execute(
                "UPDATE usuario SET nombre = %s, telefono = %s, id_zona = %s WHERE id_usuario = %s",
                (datos.nombre.strip(), datos.telefono, datos.id_zona, id_user),
            )
            cursor.execute(
                "SELECT id_usuario AS id, nombre, correo, telefono, id_zona FROM usuario WHERE id_usuario = %s",
                (id_user,),
            )
            return cursor.fetchone()

# ============================================================================
# SERVICIOS 3 Y 4: REPORTES URBANOS Y EVIDENCIAS
# ============================================================================
@router.get("/api/reportes")
def listar_reportes(id_zona: int | None = None, id_estado: int | None = None, usuario=Depends(perfil)):
    filtros, params = [], []
    if usuario["rol"] not in ("operador", "supervisor"):
        filtros.append("r.id_usuario = %s")
        params.append(usuario["id_usuario"])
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
                f"""SELECT r.id_reporte_urbano AS id, r.creado_en, r.codigo, r.descripcion,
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



class Ubicacion(BaseModel):
    latitud: float
    longitud: float

class Adjunto(BaseModel):
    url: str | None = None
    urlArchivo: str | None = None
    nombreArchivo: str | None = None
    descripcion: str | None = None

class ReporteNuevo(BaseModel):
    descripcion: str = Field(min_length=10)
    id_zona: int = 1
    id_categoria: int | None = None
    categoria: str | None = None
    ubicacion: Ubicacion | None = None
    latitud: float | None = None
    longitud: float | None = None
    direccion_osm: str | None = None
    referencia_ubicacion: str | None = None
    osm_place_id: str | None = None
    evidencias: list[Adjunto] = Field(default_factory=list)

@router.post("/api/reportes", status_code=201)
def crear_reporte(datos: ReporteNuevo, usuario=Depends(perfil)):
    payload = datos.model_dump()
    descripcion = str(payload.get("descripcion", "")).strip()
    ubicacion = payload.get("ubicacion") or payload
    latitud = ubicacion.get("latitud") if isinstance(ubicacion, dict) else payload.get("latitud")
    longitud = ubicacion.get("longitud") if isinstance(ubicacion, dict) else payload.get("longitud")
    if latitud is None or longitud is None:
        raise HTTPException(422, "Faltan las coordenadas")
    direccion_osm = payload.get("direccion_osm") or f"Punto GPS ({latitud}, {longitud}), La Paz"
    referencia = payload.get("referencia_ubicacion")
    id_usuario = usuario["id_usuario"]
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
                if not fila_cat:
                    raise HTTPException(422, "Categoría desconocida")
                id_categoria = fila_cat["id_categoria"]

            cursor.execute(
                """INSERT INTO reporte_urbano
                   (id_usuario, id_categoria, id_zona, id_estado, descripcion, latitud, longitud, direccion_osm, referencia_ubicacion, osm_place_id)
                   VALUES (%s, %s, %s, 1, %s, %s, %s, %s, %s, %s)""",
                (id_usuario, id_categoria, id_zona, descripcion, latitud, longitud, direccion_osm, referencia, datos.osm_place_id),
            )
            nuevo_id = cursor.lastrowid

            evidencias = payload.get("evidencias") or []
            for ev in evidencias:
                url = ev.get("url") or ev.get("urlArchivo") or ev.get("nombreArchivo")
                if not url or url.startswith("/api/integrados/archivos/"):
                    raise HTTPException(422, "Falta la referencia de la evidencia")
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
            fila = cursor.fetchone()
            return {**fila, "reporte": {**fila, "id_reporte_urbano": nuevo_id}}


@router.get("/api/mis-reportes")
def mis_reportes(usuario=Depends(perfil)):
    id_user = usuario["id_usuario"]
    with conexion() as db:
        with db.cursor() as cursor:
            cursor.execute(
                """SELECT r.id_reporte_urbano AS id, r.creado_en, r.codigo, r.descripcion, r.direccion_osm,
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


@router.patch("/api/reportes/{codigo_o_id}")
def actualizar_estado_reporte(codigo_o_id: str, datos: CambioEstadoReq, actor=Depends(personal)):
    with conexion() as db:
        with db.cursor() as cursor:
            cursor.execute(
                "SELECT id_reporte_urbano, id_estado FROM reporte_urbano WHERE codigo = %s OR id_reporte_urbano = %s FOR UPDATE",
                (codigo_o_id, codigo_o_id if codigo_o_id.isdigit() else -1),
            )
            rep = cursor.fetchone()
            if not rep:
                error_http(404, "no_existe", f"Reporte {codigo_o_id} no encontrado")

            cursor.execute("SELECT 1 FROM estado WHERE id_estado=%s AND id_tipo_entidad=%s", (datos.id_estado, 1))
            if not cursor.fetchone():
                raise HTTPException(422, "Estado incompatible")
            cursor.execute(
                "UPDATE reporte_urbano SET id_estado = %s, id_usuario_asignado = COALESCE(%s, id_usuario_asignado) WHERE id_reporte_urbano = %s",
                (datos.id_estado, datos.id_usuario_asignado, rep["id_reporte_urbano"]),
            )
            cursor.execute(
                """INSERT INTO historial_estado (id_reporte_urbano, id_usuario_actor, id_estado_anterior, id_estado_nuevo, observacion_constancia)
                   VALUES (%s, %s, %s, %s, %s)""",
                (rep["id_reporte_urbano"], actor["id_usuario"], rep["id_estado"], datos.id_estado, datos.observacion),
            )
            if datos.url_constancia:
                cursor.execute(
                    """INSERT INTO evidencia (id_reporte_urbano, id_usuario_subio, tipo_evidencia, url_archivo, descripcion)
                       VALUES (%s, %s, 'CONSTANCIA_MUNICIPAL', %s, %s)""",
                    (rep["id_reporte_urbano"], actor["id_usuario"], datos.url_constancia, datos.observacion),
                )
            return {"actualizado": True, "id": rep["id_reporte_urbano"], "id_estado": datos.id_estado}



@router.post("/api/reportes/{codigo_o_id}/evidencia", status_code=201)
def subir_evidencia(codigo_o_id: str, archivo: UploadFile = File(...),
                    descripcion: str = Form("Evidencia adjunta"), usuario=Depends(perfil)):
    ext = Path(archivo.filename or "").suffix.lower()
    if ext not in {".jpg", ".jpeg", ".png", ".webp", ".pdf"}:
        raise HTTPException(422, "Formato de archivo no admitido")
    destino = UPLOAD_DIR / (uuid.uuid4().hex + ext)
    url = "/api/integrados/archivos/" + destino.name
    try:
        with conexion() as db, db.cursor() as cur:
            cur.execute("""SELECT id_reporte_urbano FROM reporte_urbano
                           WHERE (codigo=%s OR id_reporte_urbano=%s) AND id_usuario=%s""",
                        (codigo_o_id, int(codigo_o_id) if codigo_o_id.isdigit() else -1, usuario["id_usuario"]))
            fila = cur.fetchone()
            if not fila:
                raise HTTPException(404, "Reporte propio no encontrado")
            with destino.open("xb") as salida:
                total = 0
                while bloque := archivo.file.read(65536):
                    total += len(bloque)
                    if total > 9 * 1024**2:
                        raise HTTPException(413, "Archivo mayor que 9 MiB")
                    salida.write(bloque)
                if not total:
                    raise HTTPException(422, "Archivo vacío")
            cur.execute("""INSERT INTO evidencia(id_reporte_urbano,id_usuario_subio,tipo_evidencia,url_archivo,descripcion)
                           VALUES(%s,%s,'REPORTE_CIUDADANO',%s,%s)""",
                        (fila["id_reporte_urbano"], usuario["id_usuario"], url, descripcion))
            return {"id_evidencia":cur.lastrowid,"url_archivo":url}
    except Exception:
        destino.unlink(missing_ok=True)
        raise

@router.get("/api/archivos/{nombre}")
def descargar(nombre: str, usuario=Depends(perfil)):
    import re
    if not re.fullmatch(r"[0-9a-f]{32}\.(?:jpe?g|png|webp|pdf)", nombre):
        raise HTTPException(404)
    with conexion() as db, db.cursor() as cur:
        cur.execute("SELECT id_usuario_subio FROM evidencia WHERE url_archivo=%s",
                    ("/api/integrados/archivos/"+nombre,))
        fila=cur.fetchone()
    if not fila or (usuario["rol"] not in ("operador","supervisor") and fila["id_usuario_subio"] != usuario["id_usuario"]):
        raise HTTPException(404)
    path = UPLOAD_DIR / nombre
    if not path.is_file():
        raise HTTPException(404)
    return FileResponse(path, filename=nombre, headers={"Cache-Control":"private, no-store"})

@router.get("/api/zonas-rojas")
def listar_zonas_rojas(solo_validadas: bool = False, usuario=Depends(perfil)):
    filtro = "WHERE zr.id_estado = 5" if solo_validadas else ""
    if usuario["rol"] not in ("operador","supervisor"):
        filtro = "WHERE zr.id_estado=5 OR zr.id_usuario=%s" if not solo_validadas else "WHERE zr.id_estado=5"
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
                    ORDER BY zr.id_zona_roja DESC""", (usuario["id_usuario"],) if "%s" in filtro else ()
            )
            return cursor.fetchall()


@router.post("/api/zonas-rojas", status_code=201)
@router.post("/api/zonas", status_code=201)
def crear_zona_roja(datos: ZonaRojaNuevaReq, usuario=Depends(perfil)):
    with conexion() as db:
        with db.cursor() as cursor:
            cursor.execute(
                """INSERT INTO zona_roja
                   (id_usuario, id_categoria, id_zona, id_estado, descripcion, latitud, longitud, direccion_osm, referencia_ubicacion, osm_place_id)
                   VALUES (%s, %s, %s, 4, %s, %s, %s, %s, %s, %s)""",
                (usuario["id_usuario"], datos.id_categoria, datos.id_zona, datos.descripcion, datos.latitud, datos.longitud, datos.direccion_osm, datos.referencia_ubicacion, datos.osm_place_id),
            )
            nuevo_id = cursor.lastrowid
            cursor.execute(
                """INSERT INTO historial_estado (id_zona_roja, id_usuario_actor, id_estado_anterior, id_estado_nuevo, observacion_constancia)
                   VALUES (%s, %s, NULL, 4, 'Alerta de zona roja reportada desde app móvil')""",
                (nuevo_id, usuario["id_usuario"]),
            )
            cursor.execute(
                "SELECT id_zona_roja AS id, codigo, descripcion, latitud, longitud, direccion_osm, id_estado FROM zona_roja WHERE id_zona_roja = %s",
                (nuevo_id,),
            )
            fila = cursor.fetchone()
            return {**fila, "zona_roja": {**fila, "id_zona_roja": nuevo_id}}


@router.patch("/api/zonas-rojas/{codigo_o_id}")
def validar_zona_roja(codigo_o_id: str, datos: CambioEstadoReq, actor=Depends(personal)):
    with conexion() as db:
        with db.cursor() as cursor:
            cursor.execute(
                "SELECT id_zona_roja, id_estado FROM zona_roja WHERE codigo = %s OR id_zona_roja = %s FOR UPDATE",
                (codigo_o_id, codigo_o_id if codigo_o_id.isdigit() else -1),
            )
            zr = cursor.fetchone()
            if not zr:
                error_http(404, "no_existe", f"Zona roja {codigo_o_id} no encontrada")

            cursor.execute("SELECT 1 FROM estado WHERE id_estado=%s AND id_tipo_entidad=%s", (datos.id_estado, 2))
            if not cursor.fetchone():
                raise HTTPException(422, "Estado incompatible")
            cursor.execute(
                "UPDATE zona_roja SET id_estado = %s, id_usuario_asignado = COALESCE(%s, id_usuario_asignado) WHERE id_zona_roja = %s",
                (datos.id_estado, datos.id_usuario_asignado, zr["id_zona_roja"]),
            )
            cursor.execute(
                """INSERT INTO historial_estado (id_zona_roja, id_usuario_actor, id_estado_anterior, id_estado_nuevo, observacion_constancia)
                   VALUES (%s, %s, %s, %s, %s)""",
                (zr["id_zona_roja"], actor["id_usuario"], zr["id_estado"], datos.id_estado, datos.observacion),
            )
            if datos.url_constancia:
                cursor.execute(
                    """INSERT INTO evidencia (id_zona_roja, id_usuario_subio, tipo_evidencia, url_archivo, descripcion)
                       VALUES (%s, %s, 'CONSTANCIA_MUNICIPAL', %s, %s)""",
                    (zr["id_zona_roja"], actor["id_usuario"], datos.url_constancia, datos.observacion),
                )
            return {"actualizado": True, "id": zr["id_zona_roja"], "id_estado": datos.id_estado}


@router.get("/api/dashboard/resumen")
def resumen_dashboard(actor=Depends(personal)):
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
@router.get("/api/geo/cercanos")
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


@router.get("/api/geo/reverse")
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


def incidencias(tabla, usuario_id=None, identificador=None, publicas=False):
    columna = "id_" + tabla
    filtros, parametros = [], []
    if usuario_id is not None:
        filtros.append("a.id_usuario=%s")
        parametros.append(usuario_id)
    if identificador is not None:
        filtros.append("a." + columna + "=%s")
        parametros.append(identificador)
    if publicas and tabla == "zona_roja":
        filtros.append("e.nombre='Validada'")
    condicion = " WHERE " + " AND ".join(filtros) if filtros else ""
    with conexion() as db, db.cursor() as cur:
        cur.execute(f"""SELECT a.{columna} AS id, a.codigo,a.descripcion,a.latitud,a.longitud,
                        a.direccion_osm,a.referencia_ubicacion,a.creado_en,c.nombre AS categoria,
                        z.nombre AS zona,m.nombre AS macrodistrito,e.nombre AS estado
                        FROM {tabla} a JOIN estado e USING(id_estado) JOIN categoria c USING(id_categoria)
                        JOIN zona z USING(id_zona) JOIN macrodistrito m USING(id_macrodistrito)
                        {condicion} ORDER BY a.{columna} DESC""", tuple(parametros))
        filas = cur.fetchall()
        if identificador is None:
            return list(filas)
        if not filas:
            raise HTTPException(404,"Incidencia no encontrada")
        fila = filas[0]
        cur.execute(f"""SELECT id_evidencia,tipo_evidencia,url_archivo,descripcion FROM evidencia
                        WHERE {columna}=%s ORDER BY id_evidencia""",(identificador,))
        fila["evidencias"] = cur.fetchall()
        cur.execute(f"""SELECT h.id_historial_estado,e.nombre AS estado_nuevo,u.nombre AS actor,
                        h.observacion_constancia,h.creado_en FROM historial_estado h
                        JOIN estado e ON e.id_estado=h.id_estado_nuevo
                        JOIN usuario u ON u.id_usuario=h.id_usuario_actor
                        WHERE h.{columna}=%s ORDER BY h.id_historial_estado""",(identificador,))
        fila["historial"] = cur.fetchall()
        return fila

@router.get("/api/mapa")
def mapa():
    return {"reportes":incidencias("reporte_urbano", publicas=True),
            "zonas_rojas":incidencias("zona_roja", publicas=True)}

@router.get("/api/zonas")
def mis_zonas(usuario=Depends(perfil)):
    return incidencias("zona_roja", usuario["id_usuario"])

@router.get("/api/zonas/{identificador}")
def detalle_zona(identificador: int, usuario=Depends(perfil)):
    return incidencias("zona_roja", usuario["id_usuario"], identificador)

@router.get("/api/reportes/{identificador}")
def detalle_reporte(identificador: int, usuario=Depends(perfil)):
    return incidencias("reporte_urbano", usuario["id_usuario"], identificador)
