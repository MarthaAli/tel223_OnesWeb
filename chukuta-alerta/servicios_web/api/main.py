import os
import psycopg
from psycopg import errors
from psycopg.rows import dict_row
from dotenv import load_dotenv
from fastapi import FastAPI, HTTPException
from pydantic import BaseModel

load_dotenv()
DB = os.environ["DATABASE_URL"]

app = FastAPI(title="Chukuta Alerta — API Municipal", root_path="/api")

def conectar():
    return psycopg.connect(DB, row_factory=dict_row)

def error(codigo: int, nombre: str, mensaje: str):
    raise HTTPException(status_code=codigo, detail={"error": nombre, "mensaje": mensaje})

class LoginRequest(BaseModel):
    correo: str
    password: str

class ActualizarReporte(BaseModel):
    estado: str
    nota: str = ""

class DictamenZona(BaseModel):
    estado: str

@app.post("/auth/login")
def login(datos: LoginRequest):
    with conectar() as con:
        user = con.execute(
            "SELECT id_usuario, nombre, correo, password_hash, rol FROM usuario_municipal WHERE correo = %s",
            (datos.correo.strip(),)
        ).fetchone()

    if user is None or user["password_hash"] != datos.password:
        error(401, "credenciales_invalidas", "Correo institucional o contraseña incorrectos")

    return {
        "access_token": f"token-municipal-{user['id_usuario']}",
        "usuario": {
            "nombre": user["nombre"],
            "correo": user["correo"],
            "rol": user["rol"]
        }
    }

@app.get("/dashboard/resumen")
def resumen_dashboard():
    with conectar() as con:
        totales = con.execute("""
            SELECT
                COUNT(*) AS reportes,
                COUNT(*) FILTER (WHERE estado = 'Pendiente') AS pendientes,
                COUNT(*) FILTER (WHERE estado = 'Atendido') AS atendidos
            FROM reporte
        """).fetchone()

        zonas_count = con.execute("SELECT COUNT(*) AS total FROM zona_riesgo").fetchone()["total"]

        por_zona = con.execute("""
            SELECT
                z.zona,
                COUNT(r.id_reporte) FILTER (WHERE z.estado = 'Validada') AS "zonasRojas",
                COUNT(r.id_reporte) AS "reportesUrbanos"
            FROM zona_riesgo z
            LEFT JOIN reporte r ON r.id_zona = z.id_zona
            GROUP BY z.zona
            ORDER BY "reportesUrbanos" DESC
        """).fetchall()

        puntos = con.execute("""
            SELECT
                ARRAY[lat, lng] AS coords,
                CASE WHEN z.estado = 'Validada' THEN 'roja' ELSE 'urbano' END AS tipo,
                r.ubicacion || ' · ' || r.descripcion AS titulo
            FROM reporte r
            LEFT JOIN zona_riesgo z ON z.id_zona = r.id_zona
            WHERE r.lat IS NOT NULL AND r.lng IS NOT NULL
        """).fetchall()

    return {
        "kpis": {
            "reportes": totales["reportes"],
            "zonas": zonas_count,
            "pendientes": totales["pendientes"],
            "atendidos": totales["atendidos"]
        },
        "porZona": por_zona,
        "puntos": puntos
    }

@app.get("/reportes")
def listar_reportes(categoria: str | None = None, estado: str | None = None, zona: str | None = None):
    filtros = []
    valores = []
    if categoria:
        filtros.append("categoria = %s")
        valores.append(categoria)
    if estado:
        filtros.append("estado = %s")
        valores.append(estado)
    if zona:
        filtros.append("ubicacion = %s")
        valores.append(zona)

    where_sql = f"WHERE {' AND '.join(filtros)}" if filtros else ""
    with conectar() as con:
        return con.execute(
            f"""SELECT id_reporte AS id, categoria, descripcion, ubicacion,
                       TO_CHAR(fecha, 'DD / MM / YYYY') AS fecha, estado, contacto, nota
                  FROM reporte {where_sql}
                 ORDER BY id_reporte DESC""",
            tuple(valores)
        ).fetchall()

@app.patch("/reportes/{id}")
def actualizar_reporte(id: str, datos: ActualizarReporte):
    try:
        with conectar() as con:
            fila = con.execute(
                """UPDATE reporte SET estado = %s, nota = %s
                    WHERE id_reporte = %s
                RETURNING id_reporte AS id, estado, nota""",
                (datos.estado, datos.nota, id)
            ).fetchone()
    except errors.CheckViolation:
        error(400, "estado_invalido", "El estado debe ser Pendiente, En atención o Atendido")

    if fila is None:
        error(404, "no_existe", f"El reporte {id} no existe")
    return fila

@app.get("/zonas")
def listar_zonas(estado: str | None = None, zona: str | None = None):
    filtros = []
    valores = []
    if estado:
        filtros.append("z.estado = %s")
        valores.append(estado)
    if zona:
        filtros.append("z.zona = %s")
        valores.append(zona)

    where_sql = f"WHERE {' AND '.join(filtros)}" if filtros else ""
    with conectar() as con:
        zonas = con.execute(
            f"""SELECT z.id_zona AS id, z.zona, z.estado, z.poligono,
                       COUNT(r.id_reporte) AS reportes
                  FROM zona_riesgo z
                  LEFT JOIN reporte r ON r.id_zona = z.id_zona
                  {where_sql}
                 GROUP BY z.id_zona, z.zona, z.estado, z.poligono
                 ORDER BY z.id_zona""",
            tuple(valores)
        ).fetchall()

        for z in zonas:
            z["detalles"] = con.execute(
                """SELECT TO_CHAR(fecha, 'DD/MM/YYYY') AS fecha, descripcion AS texto
                     FROM reporte WHERE id_zona = %s ORDER BY fecha DESC""",
                (z["id"],)
            ).fetchall()
    return zonas

@app.patch("/zonas/{id}")
def dictaminar_zona(id: str, datos: DictamenZona):
    try:
        with conectar() as con:
            fila = con.execute(
                """UPDATE zona_riesgo SET estado = %s
                    WHERE id_zona = %s
                RETURNING id_zona AS id, zona, estado""",
                (datos.estado, id)
            ).fetchone()
    except errors.CheckViolation:
        error(400, "estado_invalido", "El estado debe ser Validada, En revisión o Rechazada")

    if fila is None:
        error(404, "no_existe", f"La zona {id} no existe")
    return fila
