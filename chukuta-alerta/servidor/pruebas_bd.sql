-- CHUKUTA ALERTA: comprobaciones de solo lectura (MySQL 8.0)
START TRANSACTION READ ONLY;
SELECT VERSION() AS version_mysql, DATABASE() AS base_actual;
SHOW TABLES;
SHOW CREATE TABLE reporte_urbano;
SELECT TABLE_NAME, CONSTRAINT_NAME, CONSTRAINT_TYPE FROM information_schema.TABLE_CONSTRAINTS WHERE TABLE_SCHEMA=DATABASE() ORDER BY TABLE_NAME, CONSTRAINT_TYPE;
SELECT TABLE_NAME, COLUMN_NAME, REFERENCED_TABLE_NAME, REFERENCED_COLUMN_NAME FROM information_schema.KEY_COLUMN_USAGE WHERE TABLE_SCHEMA=DATABASE() AND REFERENCED_TABLE_NAME IS NOT NULL ORDER BY TABLE_NAME, COLUMN_NAME;
SELECT TRIGGER_NAME, EVENT_MANIPULATION, EVENT_OBJECT_TABLE FROM information_schema.TRIGGERS WHERE TRIGGER_SCHEMA=DATABASE();
SELECT r.codigo, z.nombre AS zona, c.nombre AS categoria, e.nombre AS estado FROM reporte_urbano r JOIN zona z ON z.id_zona=r.id_zona JOIN categoria c ON c.id_categoria=r.id_categoria JOIN estado e ON e.id_estado=r.id_estado ORDER BY r.id_reporte_urbano LIMIT 20;
SELECT codigo, COUNT(*) AS repeticiones FROM reporte_urbano WHERE codigo IS NOT NULL GROUP BY codigo HAVING COUNT(*)>1;
SELECT COUNT(*) AS reportes_huerfanos FROM reporte_urbano r LEFT JOIN usuario u ON u.id_usuario=r.id_usuario WHERE u.id_usuario IS NULL;
SELECT COUNT(*) AS reportes_invalidos FROM reporte_urbano WHERE descripcion IS NULL OR CHAR_LENGTH(TRIM(descripcion))<10 OR latitud NOT BETWEEN -17 AND -16 OR longitud NOT BETWEEN -68.5 AND -67.8;
SELECT COUNT(*) AS evidencias_invalidas FROM evidencia WHERE (id_reporte_urbano IS NULL)=(id_zona_roja IS NULL) OR (id_zona_roja IS NOT NULL AND tipo_evidencia='REPORTE_CIUDADANO');
ROLLBACK;
