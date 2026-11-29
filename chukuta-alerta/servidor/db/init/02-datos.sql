SET NAMES utf8mb4;
USE chukuta_db;
-- ============================================================================
-- DATOS INICIALES DE PRUEBA (LA PAZ)
-- ============================================================================

INSERT INTO secuencia_codigo (prefijo, ultimo_valor) VALUES
('CHA', 0),
('ZRA', 0);
-- ============================================================================
-- DATOS INICIALES DE PRUEBA (LA PAZ - INDISPENSABLES PARA QUE FUNCIONEN LOS TRIGGERS)
-- ============================================================================
INSERT INTO rol (nombre, descripcion) VALUES
('ciudadano', 'Usuario de la app móvil'),
('operador', 'Trabajador de la Alcaldía'),
('supervisor', 'Administrador municipal');

INSERT INTO macrodistrito (nombre) VALUES
('Sur'), ('Centro'), ('Cotahuma'), ('Max Paredes'), ('Periférica'), ('San Antonio'), ('Mallasa');

INSERT INTO zona (id_macrodistrito, nombre) VALUES
(1, 'Obrajes'), (1, 'Calacoto'), (2, 'San Jorge'), (2, 'Miraflores'), (3, 'Sopocachi'), (3, 'San Pedro');

INSERT INTO tipo_entidad (codigo, nombre) VALUES
('REPORTE', 'Problema urbano'),
('ZONA_ROJA', 'Zona peligrosa');

INSERT INTO categoria (id_tipo_entidad, nombre) VALUES
(1, 'Baches'), (1, 'Alumbrado público'), (1, 'Basura acumulada'), (1, 'Semáforos dañados'),
(2, 'Asaltos frecuentes'), (2, 'Calle sin iluminación'), (2, 'Pandillas / Disturbios'), (2, 'Punto ciego');

INSERT INTO estado (id_tipo_entidad, nombre, es_inicial) VALUES
(1, 'Recibido', TRUE), (1, 'En revisión', FALSE), (1, 'Atendido', FALSE),
(2, 'Pendiente', TRUE), (2, 'Validada', FALSE), (2, 'Rechazada', FALSE);

INSERT INTO usuario (id_rol, id_zona, nombre, correo, password_hash, fecha_nacimiento, telefono) VALUES
(1, 1, 'Rafaela Córdova', 'rafaela@onesweb.test', '$2b$12$KIXQ4/9y2gE1vH8zL3mN5uO7pQ9rS1tU3vW5xY7zA9bC1dE3fG5hI', '2003-05-14', '71234567'),
(1, 5, 'Carlos Mamani', 'carlos@onesweb.test', '$2b$12$KIXQ4/9y2gE1vH8zL3mN5uO7pQ9rS1tU3vW5xY7zA9bC1dE3fG5hI', '1999-08-22', '76543210'),
(2, 3, 'Operador GAMLP', 'operador@onesweb.test', '$2b$12$KIXQ4/9y2gE1vH8zL3mN5uO7pQ9rS1tU3vW5xY7zA9bC1dE3fG5hI', '1990-02-10', '22650000');

INSERT INTO reporte_urbano (id_usuario, id_usuario_asignado, id_categoria, id_zona, id_estado, descripcion, latitud, longitud, direccion_osm, referencia_ubicacion) VALUES
(1, 3, 1, 1, 2, 'Hundimiento profundo en el carril de bajada de la Av. Hernando Siles', -16.5264, -68.1089, 'Avenida Hernando Siles, Obrajes, La Paz', 'Altura Calle 14'),
(2, NULL, 2, 5, 1, 'Dos luminarias públicas apagadas desde hace tres noches seguidas', -16.5105, -68.1258, 'Plaza Abaroa, Sopocachi, La Paz', 'Esquina Belisario Salinas');

INSERT INTO zona_roja (id_usuario, id_usuario_asignado, id_categoria, id_zona, id_estado, descripcion, latitud, longitud, direccion_osm, referencia_ubicacion) VALUES
(1, 3, 6, 1, 5, 'Callejón lateral sin iluminación peatonal ni patrullaje nocturno', -16.5241, -68.1102, 'Calle 11 de Obrajes, La Paz', 'Pasaje hacia el río'),
(2, NULL, 5, 6, 4, 'Reportes recurrentes de arrebato de teléfonos en parada nocturna', -16.5008, -68.1339, 'Calle Colombia, San Pedro, La Paz', 'A media cuadra de la plaza');

INSERT INTO evidencia (id_reporte_urbano, id_usuario_subio, tipo_evidencia, url_archivo, descripcion) VALUES
(1, 1, 'REPORTE_CIUDADANO', '/uploads/reportes/cha-00001-bache.jpg', 'Vista del hundimiento en carril derecho');

INSERT INTO historial_estado (id_reporte_urbano, id_usuario_actor, id_estado_anterior, id_estado_nuevo, observacion_constancia) VALUES
(1, 1, NULL, 1, 'Reporte creado desde aplicación móvil ciudadana'),
(1, 3, 1, 2, 'Caso asignado a cuadrilla de mantenimiento vial Subalcaldía Sur');
