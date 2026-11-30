from pathlib import Path

from fastapi import APIRouter, Depends, HTTPException
from fastapi.staticfiles import StaticFiles
from pydantic import BaseModel, Field

from .auth_mobile import perfil
from .main import conexion


def personal(usuario=Depends(perfil)):
    if usuario["rol"] not in {"operador", "supervisor"}:
        raise HTTPException(403, "Se requiere una cuenta municipal")
    return usuario


router = APIRouter(prefix="/municipal/api", dependencies=[Depends(personal)])


class Cambio(BaseModel):
    estado: str = Field(min_length=1, max_length=40)
    nota: str = Field(default="", max_length=4000)


def listar(sql, filtros=()):
    condiciones = [(col, valor) for col, valor in filtros if valor]
    if condiciones:
        sql += " WHERE " + " AND ".join(col + "=%s" for col, _ in condiciones)
    with conexion() as db, db.cursor() as cur:
        cur.execute(sql + " ORDER BY a.creado_en DESC, a.codigo DESC",
                    tuple(valor for _, valor in condiciones))
        return list(cur.fetchall())


@router.get("/reportes")
def reportes(categoria: str = "", estado: str = "", zona: str = ""):
    return listar("""
        SELECT a.codigo AS id, c.nombre AS categoria, a.descripcion, COALESCE(z.nombre, 'Sin zona registrada') AS ubicacion,
               DATE_FORMAT(a.creado_en,'%%d / %%m / %%Y') AS fecha, e.nombre AS estado,
               CONCAT_WS(' · ',u.telefono,u.nombre) AS contacto,
               (SELECT ev.url_archivo FROM evidencia ev
                 WHERE ev.id_reporte_urbano=a.id_reporte_urbano
                   AND ev.tipo_evidencia='REPORTE_CIUDADANO'
                   AND ev.url_archivo REGEXP '^/api/integrados/archivos/[0-9a-f]{32}[.](jpe?g|png|webp)$'
                 ORDER BY ev.id_evidencia LIMIT 1) AS foto_url,
               (SELECT h.observacion_constancia FROM historial_estado h
                 WHERE h.id_reporte_urbano=a.id_reporte_urbano
                 ORDER BY h.id_historial_estado DESC LIMIT 1) AS nota
        FROM reporte_urbano a JOIN categoria c USING(id_categoria)
        JOIN estado e ON e.id_estado=a.id_estado
        JOIN usuario u ON u.id_usuario=a.id_usuario
        LEFT JOIN zona z ON z.id_zona=u.id_zona
    """, (("c.nombre", categoria), ("e.nombre", estado), ("z.nombre", zona)))


@router.get("/zonas")
def zonas(estado: str = "", zona: str = ""):
    filas = listar("""
        SELECT a.codigo AS id, z.nombre AS zona, e.nombre AS estado,
               a.latitud, a.longitud, a.descripcion,
               DATE_FORMAT(a.creado_en,'%%d/%%m/%%Y') AS fecha
        FROM zona_roja a JOIN zona z USING(id_zona) JOIN estado e USING(id_estado)
    """, (("e.nombre", estado), ("z.nombre", zona)))
    for fila in filas:
        fila["coords"] = [float(fila.pop("latitud")), float(fila.pop("longitud"))]
        fila["reportes"] = 1
        fila["detalles"] = [{"fecha": fila.pop("fecha"), "texto": fila.pop("descripcion")}]
    return filas


@router.get("/dashboard/resumen")
def resumen():
    with conexion() as db, db.cursor() as cur:
        cur.execute("""
            SELECT COUNT(*) AS reportes, COUNT(CASE WHEN e.es_inicial THEN 1 END) AS pendientes,
                   COUNT(CASE WHEN e.nombre='Atendido' THEN 1 END) AS atendidos,
                   (SELECT COUNT(*) FROM zona_roja) AS zonas
              FROM reporte_urbano r JOIN estado e USING(id_estado)
        """)
        kpis = cur.fetchone()
        cur.execute("""
            SELECT z.nombre AS zona, COALESCE(r.n,0) AS reportesUrbanos, COALESCE(a.n,0) AS zonasRojas
              FROM zona z LEFT JOIN (SELECT id_zona, COUNT(*) n FROM reporte_urbano GROUP BY id_zona) r
                ON r.id_zona=z.id_zona
              LEFT JOIN (SELECT id_zona, COUNT(*) n FROM zona_roja JOIN estado USING(id_estado)
                         WHERE nombre='Validada' GROUP BY id_zona) a ON a.id_zona=z.id_zona
             ORDER BY reportesUrbanos DESC, zona
        """)
        barrios = cur.fetchall()
        cur.execute("""
            SELECT latitud, longitud, descripcion AS titulo, 'urbano' AS tipo FROM reporte_urbano
            UNION ALL SELECT latitud, longitud, descripcion, 'roja' FROM zona_roja JOIN estado USING(id_estado)
            WHERE nombre='Validada'
        """)
        puntos = [{"coords": [float(p["latitud"]), float(p["longitud"])],
                   "titulo": p["titulo"], "tipo": p["tipo"]} for p in cur.fetchall()]
    return {"kpis": kpis, "porZona": barrios, "puntos": puntos}


def guardar(tabla, codigo, datos, actor):
    columna = "id_" + tabla
    with conexion() as db, db.cursor() as cur:
        db.begin()
        try:
            cur.execute(f"""SELECT a.{columna} AS id, a.id_estado, e.id_tipo_entidad
                             FROM {tabla} a JOIN estado e USING(id_estado)
                             WHERE a.codigo=%s FOR UPDATE""", (codigo,))
            actual = cur.fetchone()
            if not actual:
                raise HTTPException(404, "Registro inexistente")
            cur.execute("SELECT id_estado FROM estado WHERE id_tipo_entidad=%s AND nombre=%s",
                        (actual["id_tipo_entidad"], datos.estado))
            nuevo = cur.fetchone()
            if not nuevo:
                raise HTTPException(400, "Estado inválido")
            cur.execute(f"UPDATE {tabla} SET id_estado=%s WHERE {columna}=%s",
                        (nuevo["id_estado"], actual["id"]))
            cur.execute(f"""INSERT INTO historial_estado
                ({columna}, id_usuario_actor, id_estado_anterior, id_estado_nuevo, observacion_constancia)
                VALUES (%s,%s,%s,%s,%s)""", (actual["id"], actor["id_usuario"], actual["id_estado"],
                                               nuevo["id_estado"], datos.nota))
            db.commit()
        except Exception:
            db.rollback()
            raise
    return {"id": codigo, "estado": datos.estado, "nota": datos.nota}


@router.patch("/reportes/{codigo}")
def actualizar(codigo: str, datos: Cambio, actor=Depends(personal)):
    return guardar("reporte_urbano", codigo, datos, actor)


@router.patch("/zonas/{codigo}")
def dictaminar(codigo: str, datos: Cambio, actor=Depends(personal)):
    return guardar("zona_roja", codigo, datos, actor)


def instalar(app):
    app.include_router(router)
    app.mount("/municipal", StaticFiles(directory=Path(__file__).with_name("panel"), html=True))
