import os
import logging
from contextlib import contextmanager

import pymysql
from fastapi import FastAPI
from fastapi.responses import JSONResponse

app = FastAPI(title="Chukuta Alerta API")
logger = logging.getLogger("uvicorn.error")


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
        autocommit=True,
    )
    try:
        yield db
    finally:
        db.close()


@app.exception_handler(pymysql.MySQLError)
async def error_base_datos(request, error):
    logger.error("Fallo de MySQL: %s", type(error).__name__)
    return JSONResponse(
        status_code=503,
        content={"error": "base_de_datos_no_disponible"},
    )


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
            cursor.execute("""
                SELECT id_macrodistrito, nombre
                FROM macrodistrito ORDER BY id_macrodistrito
            """)
            macrodistritos = cursor.fetchall()

            cursor.execute("""
                SELECT id_zona, id_macrodistrito, nombre
                FROM zona ORDER BY id_zona
            """)
            zonas = cursor.fetchall()

            cursor.execute("""
                SELECT c.id_categoria, c.nombre, t.codigo AS tipo
                FROM categoria c
                JOIN tipo_entidad t
                  ON t.id_tipo_entidad = c.id_tipo_entidad
                ORDER BY c.id_categoria
            """)
            categorias = cursor.fetchall()

            cursor.execute("""
                SELECT e.id_estado, e.nombre, e.es_inicial,
                       t.codigo AS tipo
                FROM estado e
                JOIN tipo_entidad t
                  ON t.id_tipo_entidad = e.id_tipo_entidad
                ORDER BY e.id_estado
            """)
            estados = cursor.fetchall()

    def por_tipo(filas, tipo):
        return [
            {clave: valor for clave, valor in fila.items() if clave != "tipo"}
            for fila in filas if fila["tipo"] == tipo
        ]

    return {
        "macrodistritos": macrodistritos,
        "zonas": zonas,
        "categorias_reporte": por_tipo(categorias, "REPORTE"),
        "categorias_zona_roja": por_tipo(categorias, "ZONA_ROJA"),
        "estados_reporte": por_tipo(estados, "REPORTE"),
        "estados_zona_roja": por_tipo(estados, "ZONA_ROJA"),
    }

from .auth_mobile import router as auth_mobile_router
app.include_router(auth_mobile_router)

from .municipal import instalar as instalar_panel_municipal
instalar_panel_municipal(app)

from .integrados import router as router_integrados
app.include_router(router_integrados)
