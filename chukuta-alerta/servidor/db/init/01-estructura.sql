SET NAMES utf8mb4;
-- ============================================================================
-- CHUKUTA ALERTA - BASE DE DATOS DEFINITIVA EN 3FN (MySQL 8.0)
-- Convención: Tablas en singular y llaves primarias explícitas (id_<tabla>)
-- ============================================================================

CREATE DATABASE IF NOT EXISTS chukuta_db
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;

USE chukuta_db;

-- ----------------------------------------------------------------------------
-- LIMPIEZA TOTAL (Elimina tablas anteriores en plural y recrea en singular)
-- ----------------------------------------------------------------------------
SET FOREIGN_KEY_CHECKS = 0;

-- Tablas anteriores en plural (basura de pruebas previas)












-- Tablas nuevas en singular (por si vuelves a ejecutar este script)












SET FOREIGN_KEY_CHECKS = 1;

-- ----------------------------------------------------------------------------
-- 1. CONTADOR PARA CÓDIGOS VISIBLES (CHA-00001 y ZRA-00001)
-- ----------------------------------------------------------------------------
CREATE TABLE secuencia_codigo (
    prefijo      VARCHAR(10) PRIMARY KEY,
    ultimo_valor INT NOT NULL DEFAULT 0
);


-- ----------------------------------------------------------------------------
-- 2. ROLES DEL SISTEMA (Ciudadano móvil vs. Trabajadores de la Alcaldía)
-- ----------------------------------------------------------------------------
CREATE TABLE rol (
    id_rol      INT AUTO_INCREMENT PRIMARY KEY,
    nombre      VARCHAR(30)  NOT NULL UNIQUE,
    descripcion VARCHAR(150) NOT NULL
);

-- ----------------------------------------------------------------------------
-- 3. MACRODISTRITOS DE LA PAZ (3FN: evita repetir el macrodistrito por zona)
-- ----------------------------------------------------------------------------
CREATE TABLE macrodistrito (
    id_macrodistrito INT AUTO_INCREMENT PRIMARY KEY,
    nombre           VARCHAR(60) NOT NULL UNIQUE
);

-- ----------------------------------------------------------------------------
-- 4. ZONAS / BARRIOS
-- ----------------------------------------------------------------------------
CREATE TABLE zona (
    id_zona          INT AUTO_INCREMENT PRIMARY KEY,
    id_macrodistrito INT         NOT NULL,
    nombre           VARCHAR(80) NOT NULL,
    FOREIGN KEY (id_macrodistrito) REFERENCES macrodistrito(id_macrodistrito),
    UNIQUE (id_macrodistrito, nombre)
);

-- ----------------------------------------------------------------------------
-- 5. TIPOS DE ENTIDAD (REPORTE vs ZONA_ROJA)
-- ----------------------------------------------------------------------------
CREATE TABLE tipo_entidad (
    id_tipo_entidad INT AUTO_INCREMENT PRIMARY KEY,
    codigo          VARCHAR(20) NOT NULL UNIQUE,
    nombre          VARCHAR(60) NOT NULL
);

-- ----------------------------------------------------------------------------
-- 6. CATEGORÍAS POR TIPO DE ENTIDAD
-- ----------------------------------------------------------------------------
CREATE TABLE categoria (
    id_categoria    INT AUTO_INCREMENT PRIMARY KEY,
    id_tipo_entidad INT         NOT NULL,
    nombre          VARCHAR(60) NOT NULL,
    FOREIGN KEY (id_tipo_entidad) REFERENCES tipo_entidad(id_tipo_entidad),
    UNIQUE (id_tipo_entidad, nombre)
);

-- ----------------------------------------------------------------------------
-- 7. ESTADOS POR TIPO DE ENTIDAD
-- ----------------------------------------------------------------------------
CREATE TABLE estado (
    id_estado       INT AUTO_INCREMENT PRIMARY KEY,
    id_tipo_entidad INT         NOT NULL,
    nombre          VARCHAR(40) NOT NULL,
    es_inicial      BOOLEAN     NOT NULL DEFAULT FALSE,
    FOREIGN KEY (id_tipo_entidad) REFERENCES tipo_entidad(id_tipo_entidad),
    UNIQUE (id_tipo_entidad, nombre)
);

-- ----------------------------------------------------------------------------
-- 8. USUARIO (Ciudadanos y personal municipal; listo para FreeIPA/PrivacyIDEA)
-- ----------------------------------------------------------------------------
CREATE TABLE usuario (
    id_usuario       INT AUTO_INCREMENT PRIMARY KEY,
    id_rol           INT          NOT NULL DEFAULT 1,
    id_zona          INT          NULL,
    auth_externo_uid VARCHAR(120) NULL UNIQUE,
    nombre           VARCHAR(120) NOT NULL,
    correo           VARCHAR(150) NOT NULL UNIQUE,
    password_hash    VARCHAR(255) NOT NULL,
    fecha_nacimiento DATE         NOT NULL,
    telefono         VARCHAR(20)  NULL,
    mfa_habilitado   BOOLEAN      NOT NULL DEFAULT FALSE,
    activo           BOOLEAN      NOT NULL DEFAULT TRUE,
    creado_en        TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (id_rol)  REFERENCES rol(id_rol),
    FOREIGN KEY (id_zona) REFERENCES zona(id_zona)
);

-- ----------------------------------------------------------------------------
-- 9. REPORTE URBANO (Problemas de infraestructura + datos OpenStreetMap)
-- ----------------------------------------------------------------------------
CREATE TABLE reporte_urbano (
    id_reporte_urbano    INT AUTO_INCREMENT PRIMARY KEY,
    codigo               VARCHAR(15)    NULL UNIQUE,
    id_usuario           INT            NOT NULL,
    id_usuario_asignado  INT            NULL,
    id_categoria         INT            NOT NULL,
    id_zona              INT            NOT NULL,
    id_estado            INT            NOT NULL,
    descripcion          TEXT           NOT NULL,
    latitud              DECIMAL(10, 8) NOT NULL,
    longitud             DECIMAL(11, 8) NOT NULL,
    direccion_osm        VARCHAR(255)   NOT NULL,
    referencia_ubicacion VARCHAR(200)   NULL,
    osm_place_id         VARCHAR(60)    NULL,
    creado_en            TIMESTAMP      NOT NULL DEFAULT CURRENT_TIMESTAMP,
    actualizado_en       TIMESTAMP      NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    FOREIGN KEY (id_usuario)          REFERENCES usuario(id_usuario),
    FOREIGN KEY (id_usuario_asignado) REFERENCES usuario(id_usuario),
    FOREIGN KEY (id_categoria)        REFERENCES categoria(id_categoria),
    FOREIGN KEY (id_zona)             REFERENCES zona(id_zona),
    FOREIGN KEY (id_estado)           REFERENCES estado(id_estado),
    CHECK (latitud BETWEEN -17.0 AND -16.0),
    CHECK (longitud BETWEEN -68.5 AND -67.8),
    CHECK (CHAR_LENGTH(TRIM(descripcion)) >= 10)
);

-- ----------------------------------------------------------------------------
-- 10. ZONA ROJA (Alertas de seguridad ciudadana + datos OpenStreetMap)
-- ----------------------------------------------------------------------------
CREATE TABLE zona_roja (
    id_zona_roja         INT AUTO_INCREMENT PRIMARY KEY,
    codigo               VARCHAR(15)    NULL UNIQUE,
    id_usuario           INT            NOT NULL,
    id_usuario_asignado  INT            NULL,
    id_categoria         INT            NOT NULL,
    id_zona              INT            NOT NULL,
    id_estado            INT            NOT NULL,
    descripcion          TEXT           NOT NULL,
    latitud              DECIMAL(10, 8) NOT NULL,
    longitud             DECIMAL(11, 8) NOT NULL,
    direccion_osm        VARCHAR(255)   NOT NULL,
    referencia_ubicacion VARCHAR(200)   NULL,
    osm_place_id         VARCHAR(60)    NULL,
    creado_en            TIMESTAMP      NOT NULL DEFAULT CURRENT_TIMESTAMP,
    actualizado_en       TIMESTAMP      NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    FOREIGN KEY (id_usuario)          REFERENCES usuario(id_usuario),
    FOREIGN KEY (id_usuario_asignado) REFERENCES usuario(id_usuario),
    FOREIGN KEY (id_categoria)        REFERENCES categoria(id_categoria),
    FOREIGN KEY (id_zona)             REFERENCES zona(id_zona),
    FOREIGN KEY (id_estado)           REFERENCES estado(id_estado),
    CHECK (latitud BETWEEN -17.0 AND -16.0),
    CHECK (longitud BETWEEN -68.5 AND -67.8),
    CHECK (CHAR_LENGTH(TRIM(descripcion)) >= 10)
);

-- ----------------------------------------------------------------------------
-- 11. EVIDENCIA (Fotos del ciudadano o constancias de la Alcaldía)
-- ----------------------------------------------------------------------------
CREATE TABLE evidencia (
    id_evidencia      INT AUTO_INCREMENT PRIMARY KEY,
    id_reporte_urbano INT          NULL,
    id_zona_roja      INT          NULL,
    id_usuario_subio  INT          NOT NULL,
    tipo_evidencia    ENUM('REPORTE_CIUDADANO', 'CONSTANCIA_MUNICIPAL') NOT NULL DEFAULT 'REPORTE_CIUDADANO',
    url_archivo       VARCHAR(500) NOT NULL,
    descripcion       VARCHAR(200) NULL,
    creado_en         TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (id_reporte_urbano) REFERENCES reporte_urbano(id_reporte_urbano) ON DELETE CASCADE,
    FOREIGN KEY (id_zona_roja)      REFERENCES zona_roja(id_zona_roja) ON DELETE CASCADE,
    FOREIGN KEY (id_usuario_subio)  REFERENCES usuario(id_usuario),
    CHECK (
        (id_reporte_urbano IS NOT NULL AND id_zona_roja IS NULL) OR
        (id_reporte_urbano IS NULL AND id_zona_roja IS NOT NULL)
    )
);

-- ----------------------------------------------------------------------------
-- 12. HISTORIAL DE ESTADO Y CONSTANCIAS MUNICIPALES
-- ----------------------------------------------------------------------------
CREATE TABLE historial_estado (
    id_historial_estado    INT AUTO_INCREMENT PRIMARY KEY,
    id_reporte_urbano      INT       NULL,
    id_zona_roja           INT       NULL,
    id_usuario_actor       INT       NOT NULL,
    id_estado_anterior     INT       NULL,
    id_estado_nuevo        INT       NOT NULL,
    observacion_constancia TEXT      NULL,
    creado_en              TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (id_reporte_urbano)  REFERENCES reporte_urbano(id_reporte_urbano) ON DELETE CASCADE,
    FOREIGN KEY (id_zona_roja)       REFERENCES zona_roja(id_zona_roja) ON DELETE CASCADE,
    FOREIGN KEY (id_usuario_actor)   REFERENCES usuario(id_usuario),
    FOREIGN KEY (id_estado_anterior) REFERENCES estado(id_estado),
    FOREIGN KEY (id_estado_nuevo)    REFERENCES estado(id_estado),
    CHECK (
        (id_reporte_urbano IS NOT NULL AND id_zona_roja IS NULL) OR
        (id_reporte_urbano IS NULL AND id_zona_roja IS NOT NULL)
    )
);

-- ============================================================================
-- REGLAS AUTOMÁTICAS (TRIGGERS)
-- ============================================================================
DELIMITER //

-- 1. Impide registrar usuarios menores de 18 años
CREATE TRIGGER trg_usuario_edad
BEFORE INSERT ON usuario
FOR EACH ROW
BEGIN
    IF NEW.fecha_nacimiento > DATE_SUB(CURDATE(), INTERVAL 18 YEAR) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El usuario debe ser mayor de 18 años.';
    END IF;
END//

-- 2. Genera código CHA-00001 y verifica que la categoría/estado sean de reporte urbano
CREATE TRIGGER trg_reporte_urbano_nuevo
BEFORE INSERT ON reporte_urbano
FOR EACH ROW
BEGIN
    DECLARE v_siguiente INT;
    IF (SELECT id_tipo_entidad FROM categoria WHERE id_categoria = NEW.id_categoria) <> 1 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Categoría inválida para reporte urbano.';
    END IF;
    IF (SELECT id_tipo_entidad FROM estado WHERE id_estado = NEW.id_estado) <> 1 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Estado inválido para reporte urbano.';
    END IF;
    UPDATE secuencia_codigo SET ultimo_valor = ultimo_valor + 1 WHERE prefijo = 'CHA';
    SELECT ultimo_valor INTO v_siguiente FROM secuencia_codigo WHERE prefijo = 'CHA';
    SET NEW.codigo = CONCAT('CHA-', LPAD(v_siguiente, 5, '0'));
END//

-- 3. Genera código ZRA-00001 y verifica que la categoría/estado sean de zona roja
CREATE TRIGGER trg_zona_roja_nueva
BEFORE INSERT ON zona_roja
FOR EACH ROW
BEGIN
    DECLARE v_siguiente INT;
    IF (SELECT id_tipo_entidad FROM categoria WHERE id_categoria = NEW.id_categoria) <> 2 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Categoría inválida para zona roja.';
    END IF;
    IF (SELECT id_tipo_entidad FROM estado WHERE id_estado = NEW.id_estado) <> 2 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Estado inválido para zona roja.';
    END IF;
    UPDATE secuencia_codigo SET ultimo_valor = ultimo_valor + 1 WHERE prefijo = 'ZRA';
    SELECT ultimo_valor INTO v_siguiente FROM secuencia_codigo WHERE prefijo = 'ZRA';
    SET NEW.codigo = CONCAT('ZRA-', LPAD(v_siguiente, 5, '0'));
END//

-- 4. Impide subir fotos ciudadanas en zonas rojas por seguridad
CREATE TRIGGER trg_evidencia_seguridad
BEFORE INSERT ON evidencia
FOR EACH ROW
BEGIN
    IF NEW.id_zona_roja IS NOT NULL AND NEW.tipo_evidencia = 'REPORTE_CIUDADANO' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Las zonas rojas no permiten fotos ciudadanas.';
    END IF;
END//

DELIMITER ;

USE chukuta_db;
