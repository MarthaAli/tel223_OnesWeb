INSERT INTO ciudadano (nombre, correo, telefono, zona_habitual, password_hash) VALUES
('Juan Pérez', 'juan.perez@gmail.com', '70512345', 'Miraflores', '123456'),
('María Condori', 'maria.condori@gmail.com', '71298765', 'San Antonio', '123456');

INSERT INTO zona_riesgo (id_zona, zona, estado, poligono) VALUES
('ZR-001', 'Max Paredes', 'Validada', '[[-16.4892,-68.1515],[-16.4885,-68.1462],[-16.4928,-68.1450],[-16.4945,-68.1498],[-16.4922,-68.1525]]'),
('ZR-002', 'Villa Victoria', 'Validada', '[[-16.4842,-68.1455],[-16.4838,-68.1402],[-16.4878,-68.1395],[-16.4886,-68.1445]]'),
('ZR-004', 'San Antonio', 'En revisión', '[[-16.4942,-68.1205],[-16.4938,-68.1158],[-16.4975,-68.1152],[-16.4980,-68.1198]]');

INSERT INTO reporte (id_reporte, id_ciudadano, categoria, descripcion, ubicacion, lat, lng, estado, contacto, id_zona) VALUES
('CHA-00029', 1, 'Alumbrado', 'Luminaria quemada', 'Miraflores', -16.5015, -68.1210, 'Pendiente', '70512345 · Juan Pérez', NULL),
('CHA-00028', 2, 'Vías', 'Bache en el pavimento', 'San Antonio', -16.4960, -68.1180, 'Pendiente', '71298765 · María Condori', 'ZR-004');
