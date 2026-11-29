import os
import uuid
from pathlib import Path
import psycopg
from psycopg import errors
from psycopg.rows import dict_row
from dotenv import load_dotenv
from fastapi import FastAPI, File, Header, HTTPException, UploadFile
from pydantic import BaseModel

load_dotenv()
DB = os.environ["DATABASE_URL"]
UPLOAD_DIR = Path("/app/uploads")
UPLOAD_DIR.mkdir(parents=True, exist_ok=True)

app = FastAPI(title="Chukuta Alerta — API App Móvil", root_path="/api")

def conectar():
    return psycopg.connect(DB, row_factory=dict_row)

def error(codigo: int, nombre: str, mensaje: str):
    raise HTTPException(status_code=codigo, detail={"error": nombre, "mensaje": mensaje})

def obtener_id_desde_token(authorization: str | None) -> int:
    if not authorization or not authorization.startswith("Bearer token-ciudadano-"):
        error(401, "no_autenticado", "Token inválido o faltante. Inicia sesión en la app.")
    try:
        return int(authorization.replace("Bearer token-ciudadano-", "").strip())
    except ValueError:
        error(401, "token_invalido", "Formato de token incorrecto")

class LoginApp(BaseModel):
    correo: str
    password: str

class RegistroApp(BaseModel):
    nombre: str
    correo: str
    telefono: str
    zona_habitual: str = "Max Paredes"
    password: str

class ActualizarPerfil(BaseModel):
    nombre: str
    telefono: str
    zona_habitual: str

class ReporteMovilNuevo(BaseModel):
    categoria: str
    descripcion: str
    ubicacion: str
    lat: float | None = None
    lng: float | None = None

# 1. AUTH: LOGIN Y REGISTRO
@app.post("/auth/login")
def login_app(datos: LoginApp):
    with conectar() as con:
        user = con.execute(
            "SELECT id_ciudadano, nombre, correo, telefono, zona_habitual, password_hash FROM ciudadano WHERE correo = %s",
            (datos.correo.strip(),)
        ).fetchone()

    if user is None or user["password_hash"] != datos.password:
        error(401, "credenciales_invalidas", "Correo o contraseña incorrectos")

    return {
        "access_token": f"token-ciudadano-{user['id_ciudadano']}",
        "token_type": "bearer",
        "usuario": {
            "id": user["id_ciudadano"],
            "nombre": user["nombre"],
            "correo": user["correo"],
            "telefono": user["telefono"],
            "zona_habitual": user["zona_habitual"]
        }
    }

@app.post("/auth/registro", status_code=201)
def registro_app(datos: RegistroApp):
    try:
        with conectar() as con:
            nuevo = con.execute(
                """INSERT INTO ciudadano (nombre, correo, telefono, zona_habitual, password_hash)
                   VALUES (%s, %s, %s, %s, %s)
                   RETURNING id_ciudadano AS id, nombre, correo, telefono, zona_habitual""",
                (datos.nombre.strip(), datos.correo.strip(), datos.telefono.strip(), datos.zona_habitual, datos.password)
            ).fetchone()
    except errors.UniqueViolation:
        error(409, "correo_duplicado", "Ya existe una cuenta registrada con ese correo")
    return nuevo

# 2. PERFIL DEL CIUDADANO
@app.get("/perfil")
def obtener_perfil(authorization: str | None = Header(default=None)):
    id_user = obtener_id_desde_token(authorization)
    with conectar() as con:
        perfil = con.execute(
            """SELECT c.id_ciudadano AS id, c.nombre, c.correo, c.telefono, c.zona_habitual,
                      COUNT(r.id_reporte) AS total_reportes
                 FROM ciudadano c
                 LEFT JOIN reporte r ON r.id_ciudadano = c.id_ciudadano
                WHERE c.id_ciudadano = %s
                GROUP BY c.id_ciudadano""",
            (id_user,)
        ).fetchone()

    if perfil is None:
        error(404, "no_existe", "El usuario no existe")
    return perfil

@app.patch("/perfil")
def actualizar_perfil(datos: ActualizarPerfil, authorization: str | None = Header(default=None)):
    id_user = obtener_id_desde_token(authorization)
    with conectar() as con:
        fila = con.execute(
            """UPDATE ciudadano SET nombre = %s, telefono = %s, zona_habitual = %s
                WHERE id_ciudadano = %s
            RETURNING id_ciudadano AS id, nombre, correo, telefono, zona_habitual""",
            (datos.nombre.strip(), datos.telefono.strip(), datos.zona_habitual, id_user)
        ).fetchone()
    if fila is None:
        error(404, "no_existe", "El usuario no existe")
    return fila

# 3. REPORTES (CREAR, LISTAR, MIS REPORTES, DETALLE)
@app.post("/reportes", status_code=201)
def crear_reporte_movil(datos: ReporteMovilNuevo, authorization: str | None = Header(default=None)):
    id_user = obtener_id_desde_token(authorization)
    try:
        with conectar() as con:
            user = con.execute(
                "SELECT nombre, telefono FROM ciudadano WHERE id_ciudadano = %s",
                (id_user,)
            ).fetchone()
            if user is None:
                error(404, "no_existe", "Ciudadano no encontrado")

            nuevo_num = con.execute("SELECT COUNT(*) + 30 AS n FROM reporte").fetchone()["n"]
            id_rep = f"CHA-{nuevo_num:05d}"
            contacto = f"{user['telefono']} · {user['nombre']}"

            creado = con.execute(
                """INSERT INTO reporte (id_reporte, id_ciudadano, categoria, descripcion, ubicacion, lat, lng, contacto)
                   VALUES (%s, %s, %s, %s, %s, %s, %s, %s)
                   RETURNING id_reporte AS id, categoria, descripcion, ubicacion, lat, lng, estado, foto_url""",
                (id_rep, id_user, datos.categoria, datos.descripcion, datos.ubicacion, datos.lat, datos.lng, contacto)
            ).fetchone()
    except errors.CheckViolation:
        error(400, "categoria_invalida", "Categoría permitida: Alumbrado, Vías, Limpieza, Otros o Seguridad")
    return creado

@app.get("/reportes")
def listar_reportes_app(zona: str | None = None, estado: str | None = None):
    filtros, valores = [], []
    if zona:
        filtros.append("ubicacion = %s")
        valores.append(zona)
    if estado:
        filtros.append("estado = %s")
        valores.append(estado)
    where_sql = f"WHERE {' AND '.join(filtros)}" if filtros else ""
    with conectar() as con:
        return con.execute(
            f"""SELECT id_reporte AS id, categoria, descripcion, ubicacion, lat, lng,
                       TO_CHAR(fecha, 'DD/MM/YYYY') AS fecha, estado, foto_url
                  FROM reporte {where_sql}
                 ORDER BY id_reporte DESC""",
            tuple(valores)
        ).fetchall()

@app.get("/mis-reportes")
def mis_reportes(authorization: str | None = Header(default=None)):
    id_user = obtener_id_desde_token(authorization)
    with conectar() as con:
        return con.execute(
            """SELECT id_reporte AS id, categoria, descripcion, ubicacion, lat, lng,
                      TO_CHAR(fecha, 'DD/MM/YYYY') AS fecha, estado, nota, foto_url
                 FROM reporte
                WHERE id_ciudadano = %s
                ORDER BY id_reporte DESC""",
            (id_user,)
        ).fetchall()

@app.get("/reportes/{id}")
def detalle_reporte(id: str):
    with conectar() as con:
        rep = con.execute(
            """SELECT id_reporte AS id, categoria, descripcion, ubicacion, lat, lng,
                      TO_CHAR(fecha, 'DD/MM/YYYY') AS fecha, estado, contacto, nota, foto_url
                 FROM reporte WHERE id_reporte = %s""",
            (id,)
        ).fetchone()
    if rep is None:
        error(404, "no_existe", f"El reporte {id} no existe")
    return rep

# 4. SUBIDA DE ARCHIVOS / FOTO DE EVIDENCIA
@app.post("/reportes/{id}/foto")
async def subir_foto_reporte(
    id: str,
    archivo: UploadFile = File(...),
    authorization: str | None = Header(default=None)
):
    obtener_id_desde_token(authorization)
    ext = Path(archivo.filename or "").suffix.lower()
    if ext not in {".jpg", ".jpeg", ".png", ".webp", ".pdf"}:
        error(400, "archivo_invalido", "Solo se permiten imágenes (.jpg, .png, .webp) o .pdf")

    contenido = await archivo.read()
    if len(contenido) > 5 * 1024 * 1024:
        error(400, "archivo_grande", "El archivo no debe superar los 5 MB")

    nombre_guardado = f"{id}_{uuid.uuid4().hex[:8]}{ext}"
    destino = UPLOAD_DIR / nombre_guardado
    destino.write_bytes(contenido)
    url_publica = f"/uploads/{nombre_guardado}"

    with conectar() as con:
        fila = con.execute(
            """UPDATE reporte SET foto_url = %s
                WHERE id_reporte = %s
            RETURNING id_reporte AS id, foto_url""",
            (url_publica, id)
        ).fetchone()

    if fila is None:
        destino.unlink(missing_ok=True)
        error(404, "no_existe", f"El reporte {id} no existe")
    return fila

# 5. ZONAS DE RIESGO PARA EL MAPA MÓVIL
@app.get("/zonas")
def zonas_movil():
    with conectar() as con:
        return con.execute(
            "SELECT id_zona AS id, zona, estado, poligono FROM zona_riesgo WHERE estado = 'Validada'"
        ).fetchall()
