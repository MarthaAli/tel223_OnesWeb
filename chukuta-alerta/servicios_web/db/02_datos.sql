INSERT INTO usuario_municipal (nombre, correo, password_hash, rol) VALUES
('Operador Municipal', 'operador@lapaz.bo', 'Chukuta2026', 'Operador / Supervisor');

INSERT INTO zona_riesgo (id_zona, zona, estado, poligono) VALUES
('ZR-001', 'Max Paredes', 'Validada', '[[-16.4892,-68.1515],[-16.4885,-68.1462],[-16.4928,-68.1450],[-16.4945,-68.1498],[-16.4922,-68.1525]]'),
('ZR-002', 'Villa Victoria', 'Validada', '[[-16.4842,-68.1455],[-16.4838,-68.1402],[-16.4878,-68.1395],[-16.4886,-68.1445]]'),
('ZR-003', 'Sopocachi', 'Rechazada', '[[-16.5090,-68.1305],[-16.5088,-68.1265],[-16.5120,-68.1262],[-16.5122,-68.1302]]'),
('ZR-004', 'San Antonio', 'En revisión', '[[-16.4942,-68.1205],[-16.4938,-68.1158],[-16.4975,-68.1152],[-16.4980,-68.1198]]'),
('ZR-005', 'Miraflores', 'Rechazada', '[[-16.5000,-68.1230],[-16.4998,-68.1190],[-16.5030,-68.1188],[-16.5032,-68.1228]]');

INSERT INTO reporte (id_reporte, categoria, descripcion, ubicacion, lat, lng, estado, contacto, nota, id_zona) VALUES
('CHA-00029', 'Alumbrado', 'Luminaria quemada', 'Miraflores', -16.5015, -68.1210, 'Pendiente', '70512345 · Juan Pérez', '', 'ZR-005'),
('CHA-00028', 'Vías', 'Bache en el pavimento', 'San Antonio', -16.4960, -68.1180, 'Pendiente', '71298765 · María Condori', '', 'ZR-004'),
('CHA-00027', 'Limpieza', 'Acumulación de basura en la plaza', 'Max Paredes', -16.4915, -68.1485, 'En atención', '68011223 · Carlos Mamani', 'Cuadrilla asignada', 'ZR-001'),
('CHA-00026', 'Otros', 'Semáforo sin funcionamiento', 'Villa Victoria', -16.4865, -68.1430, 'En atención', '76543210 · Ana Quispe', 'Revisión técnica en curso', 'ZR-002');
