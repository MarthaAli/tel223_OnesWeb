CREATE TABLE ciudadano (
    id_ciudadano SERIAL PRIMARY KEY,
    nombre VARCHAR(80) NOT NULL,
    correo VARCHAR(120) NOT NULL UNIQUE,
    telefono VARCHAR(20) NOT NULL,
    zona_habitual VARCHAR(60) DEFAULT 'Max Paredes',
    password_hash VARCHAR(255) NOT NULL
);

CREATE TABLE zona_riesgo (
    id_zona VARCHAR(15) PRIMARY KEY,
    zona VARCHAR(60) NOT NULL UNIQUE,
    estado VARCHAR(20) NOT NULL DEFAULT 'En revisión'
        CHECK (estado IN ('Validada', 'En revisión', 'Rechazada')),
    poligono JSONB NOT NULL
);

CREATE TABLE reporte (
    id_reporte VARCHAR(15) PRIMARY KEY,
    id_ciudadano INTEGER REFERENCES ciudadano(id_ciudadano),
    categoria VARCHAR(30) NOT NULL
        CHECK (categoria IN ('Alumbrado', 'Vías', 'Limpieza', 'Otros', 'Seguridad')),
    descripcion TEXT NOT NULL,
    ubicacion VARCHAR(60) NOT NULL,
    lat DOUBLE PRECISION,
    lng DOUBLE PRECISION,
    fecha DATE NOT NULL DEFAULT CURRENT_DATE,
    estado VARCHAR(20) NOT NULL DEFAULT 'Pendiente'
        CHECK (estado IN ('Pendiente', 'En atención', 'Atendido')),
    contacto VARCHAR(100),
    nota TEXT DEFAULT '',
    foto_url TEXT DEFAULT '',
    id_zona VARCHAR(15) REFERENCES zona_riesgo(id_zona)
);
