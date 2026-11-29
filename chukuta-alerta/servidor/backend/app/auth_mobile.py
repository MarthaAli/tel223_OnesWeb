import os
from datetime import datetime, timedelta, timezone

import bcrypt
import jwt
from fastapi import APIRouter, Depends, HTTPException, Response
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer
from pydantic import BaseModel, Field

router = APIRouter()
bearer = HTTPBearer(auto_error=False)
issuer = "chukuta-login"
audience = "chukuta-perfil"
dummy = bcrypt.hashpw(os.urandom(32).hex().encode(), bcrypt.gensalt())
columns = """
    SELECT u.id_usuario, u.nombre, u.correo, u.password_hash, u.fecha_nacimiento,
           u.telefono, u.mfa_habilitado, r.nombre AS rol, z.nombre AS zona,
           m.nombre AS macrodistrito,
           (SELECT COUNT(*) FROM reporte_urbano WHERE id_usuario=u.id_usuario) AS total_reportes_urbanos,
           (SELECT COUNT(*) FROM zona_roja WHERE id_usuario=u.id_usuario) AS total_zonas_rojas
    FROM usuario u JOIN rol r ON r.id_rol=u.id_rol
    LEFT JOIN zona z ON z.id_zona=u.id_zona
    LEFT JOIN macrodistrito m ON m.id_macrodistrito=z.id_macrodistrito
    WHERE u.activo=1 AND u.mfa_habilitado=0 AND """

class LoginApp(BaseModel):
    correo: str = Field(min_length=1, max_length=150)
    password: str = Field(min_length=1, max_length=128)

def usuario(filtro, valor):
    from .main import conexion
    with conexion() as db, db.cursor() as cur:
        cur.execute(columns + filtro, (valor,))
        return cur.fetchone()

@router.post("/api/auth/login")
def login_app(datos: LoginApp, response: Response):
    fila = usuario("u.correo=%s", datos.correo.strip())
    clave = datos.password.encode()
    guardado = fila.pop("password_hash").encode() if fila else dummy
    try:
        coincide = len(clave) <= 72 and bcrypt.checkpw(clave, guardado)
    except ValueError:
        coincide = False
    if not coincide or not fila:
        raise HTTPException(401, "Correo o contraseña incorrectos")
    ahora = datetime.now(timezone.utc)
    token = jwt.encode({"sub": str(fila["id_usuario"]), "iss": issuer, "aud": audience,
                        "iat": ahora, "exp": ahora + timedelta(hours=1)},
                       os.environ["PERFIL_JWT_KEY"], algorithm="HS256")
    response.headers["Cache-Control"] = "no-store"
    return {
        "access_token": token,
        "token_type": "bearer",
        "usuario": {
            **fila,
            "id": fila["id_usuario"],
            "nombre": fila["nombre"],
            "correo": fila["correo"],
            "telefono": fila["telefono"],
            "zona_habitual": fila["zona"]
        }
    }

@router.get("/api/perfil")
def perfil(response: Response, cred: HTTPAuthorizationCredentials = Depends(bearer)):
    if cred is None:
        raise HTTPException(401, "Inicia sesión")
    try:
        datos = jwt.decode(cred.credentials, os.environ["PERFIL_JWT_KEY"],
                           algorithms=["HS256"], audience=audience, issuer=issuer,
                           options={"require": ["exp", "iat", "sub"]})
        identificador = int(datos["sub"])
    except (jwt.InvalidTokenError, ValueError, TypeError):
        raise HTTPException(401, "Sesión inválida o vencida")
    fila = usuario("u.id_usuario=%s", identificador)
    if not fila:
        raise HTTPException(401, "Sesión inválida")
    fila.pop("password_hash")
    response.headers["Cache-Control"] = "no-store"
    return fila
