-- ALMA: vistas (Flask las lee a traves de un SP)

-- ------------------------------------------------------------
-- Vistas de la aplicacion
-- ------------------------------------------------------------

-- Indicadores de inicio y del tablero
CREATE VIEW v_indicadores AS
  SELECT (SELECT COUNT(*) FROM pacientes WHERE estado = 'activo') AS pacientes_activos,
         (SELECT COUNT(*) FROM terapeutas WHERE estado = 'activo') AS terapeutas_activos,
         (SELECT COUNT(*) FROM sesiones
           WHERE fecha_hora::DATE = CURRENT_DATE
             AND estado IN ('programada', 'confirmada', 'en_curso')) AS sesiones_hoy,
         (SELECT COUNT(*) FROM sesiones
           WHERE fecha_hora >= CURRENT_DATE AND fecha_hora < CURRENT_DATE + 7
             AND estado IN ('programada', 'confirmada', 'en_curso')) AS sesiones_semana,
         (SELECT COUNT(*) FROM sesiones
           WHERE fecha_hora < CURRENT_DATE
             AND estado IN ('programada', 'confirmada', 'en_curso')) AS sesiones_sin_cerrar;

-- Terapeutas con sus pacientes activos
CREATE VIEW v_terapeutas AS
  SELECT t.id_terapeuta, t.nombres,
         t.apellidos, t.cedula_profesional,
         t.email, t.telefono,
         ar.nombre AS area, t.estado,
         COUNT(a.id_asignacion) AS pacientes_activos,
         e.texto AS estado_texto,
         t.nombres || ' ' || t.apellidos AS nombre_completo
  FROM terapeutas t
  INNER JOIN areas ar             ON ar.id_area = t.id_area
  LEFT JOIN asignaciones a        ON a.id_terapeuta = t.id_terapeuta AND a.estado = 'activa'
  INNER JOIN estados_terapeuta e  ON e.valor = t.estado
  GROUP BY t.id_terapeuta, ar.nombre, e.texto
  ORDER BY t.id_terapeuta;

-- Pacientes activos de cada terapeuta
CREATE VIEW v_pacientes_terapeuta AS
  SELECT p.id_paciente, p.codigo_paciente,
         p.nombres || ' ' || p.apellidos AS paciente,
         to_char(a.fecha_inicio, 'DD/MM/YYYY') AS desde,
         COUNT(s.id_sesion) AS sesiones_cerradas,
         to_char(MAX(s.fecha_hora), 'DD/MM/YYYY') AS ultima_sesion,
         a.id_terapeuta
  FROM asignaciones a
  INNER JOIN pacientes p ON p.id_paciente = a.id_paciente
  LEFT JOIN sesiones s   ON s.id_asignacion = a.id_asignacion AND s.estado = 'cerrada'
  WHERE a.estado = 'activa'
  GROUP BY p.id_paciente, a.fecha_inicio, a.id_terapeuta
  ORDER BY a.fecha_inicio DESC;

-- Historial de sesiones de cada paciente
CREATE VIEW v_sesiones_paciente AS
  SELECT s.id_sesion, s.numero_sesion,
         to_char(s.fecha_hora, 'DD/MM/YYYY HH24:MI') AS fecha,
         m.texto AS modalidad,
         s.estado,
         t.nombres || ' ' || t.apellidos AS terapeuta,
         e.texto AS estado_texto,
         a.id_paciente
  FROM sesiones s
  INNER JOIN asignaciones a   ON a.id_asignacion = s.id_asignacion
  INNER JOIN terapeutas t     ON t.id_terapeuta = a.id_terapeuta
  INNER JOIN modalidades m    ON m.valor = s.modalidad
  INNER JOIN estados_sesion e ON e.valor = s.estado
  ORDER BY s.fecha_hora DESC, s.id_sesion DESC;


-- ------------------------------------------------------------
-- Vistas de consulta (/consultas)
-- ------------------------------------------------------------

-- INNER JOIN de 5 tablas
CREATE VIEW v_sesiones_detalle AS
  SELECT s.id_sesion,
         to_char(s.fecha_hora, 'DD/MM/YYYY HH24:MI') AS fecha,
         p.codigo_paciente,
         p.nombres || ' ' || p.apellidos AS paciente,
         t.nombres || ' ' || t.apellidos AS terapeuta,
         ar.nombre AS area,
         s.numero_sesion, s.estado
  FROM sesiones s
  INNER JOIN asignaciones a ON a.id_asignacion = s.id_asignacion
  INNER JOIN pacientes p    ON p.id_paciente = a.id_paciente
  INNER JOIN terapeutas t   ON t.id_terapeuta = a.id_terapeuta
  INNER JOIN areas ar       ON ar.id_area = t.id_area
  ORDER BY s.fecha_hora DESC;

-- LEFT JOIN
CREATE VIEW v_pacientes_caso AS
  SELECT p.codigo_paciente,
         p.nombres || ' ' || p.apellidos AS paciente,
         p.estado,
         t.nombres || ' ' || t.apellidos AS terapeuta,
         to_char(a.fecha_inicio, 'DD/MM/YYYY') AS caso_desde
  FROM pacientes p
  LEFT JOIN asignaciones a ON a.id_paciente = p.id_paciente AND a.estado = 'activa'
  LEFT JOIN terapeutas t   ON t.id_terapeuta = a.id_terapeuta
  ORDER BY p.codigo_paciente;

-- RIGHT JOIN
CREATE VIEW v_carga_terapeutas AS
  SELECT t.nombres || ' ' || t.apellidos AS terapeuta,
         t.estado,
         COUNT(a.id_asignacion) AS casos_activos
  FROM asignaciones a
  RIGHT JOIN terapeutas t ON t.id_terapeuta = a.id_terapeuta AND a.estado = 'activa'
  GROUP BY t.id_terapeuta, t.nombres, t.apellidos, t.estado
  ORDER BY casos_activos DESC, terapeuta;

-- FULL OUTER JOIN
CREATE VIEW v_sin_pareja AS
  SELECT p.nombres || ' ' || p.apellidos AS paciente_sin_terapeuta,
         t.nombres || ' ' || t.apellidos AS terapeuta_sin_pacientes
  FROM pacientes p
  LEFT JOIN asignaciones a ON a.id_paciente = p.id_paciente AND a.estado = 'activa'
  FULL OUTER JOIN terapeutas t ON t.id_terapeuta = a.id_terapeuta
  WHERE a.id_asignacion IS NULL
    AND (p.estado = 'activo' OR t.estado = 'activo')
  ORDER BY p.apellidos, t.apellidos;

-- CROSS JOIN
CREATE VIEW v_sesiones_mes_terapeuta AS
  SELECT t.nombres || ' ' || t.apellidos AS terapeuta,
         m.nombre AS mes,
         COUNT(s.id_sesion) AS sesiones_cerradas
  FROM terapeutas t
  CROSS JOIN meses m
  LEFT JOIN asignaciones a  ON a.id_terapeuta = t.id_terapeuta
  LEFT JOIN sesiones s      ON s.id_asignacion = a.id_asignacion
                           AND s.estado = 'cerrada'
                           AND EXTRACT(MONTH FROM s.fecha_hora) = m.numero
                           AND EXTRACT(YEAR FROM s.fecha_hora) = EXTRACT(YEAR FROM CURRENT_DATE)
  WHERE t.estado = 'activo'
    AND m.numero <= EXTRACT(MONTH FROM CURRENT_DATE)
  GROUP BY t.id_terapeuta, t.nombres, t.apellidos, m.numero, m.nombre
  ORDER BY terapeuta, m.numero;

-- SELF JOIN
CREATE VIEW v_intervalo_sesiones AS
  SELECT p.codigo_paciente,
         p.nombres || ' ' || p.apellidos AS paciente,
         COUNT(*) AS pares_de_sesiones,
         ROUND(AVG(s2.fecha_hora::DATE - s1.fecha_hora::DATE), 1) AS promedio_dias,
         MAX(s2.fecha_hora::DATE - s1.fecha_hora::DATE) AS maximo_dias
  FROM sesiones s1
  INNER JOIN sesiones s2    ON s2.id_asignacion = s1.id_asignacion
                           AND s2.numero_sesion = s1.numero_sesion + 1
  INNER JOIN asignaciones a ON a.id_asignacion = s1.id_asignacion
  INNER JOIN pacientes p    ON p.id_paciente = a.id_paciente
  WHERE s1.estado = 'cerrada'
    AND s2.estado = 'cerrada'
  GROUP BY p.id_paciente, p.codigo_paciente, p.nombres, p.apellidos
  ORDER BY promedio_dias DESC;

-- COUNT, SUM, AVG, MIN y MAX
CREATE VIEW v_resumen_areas AS
  SELECT ar.nombre AS area,
         COUNT(DISTINCT t.id_terapeuta) AS terapeutas,
         COUNT(s.id_sesion) AS sesiones_cerradas,
         SUM(s.duracion_min) AS minutos_totales,
         ROUND(AVG(s.duracion_min), 1) AS duracion_promedio,
         to_char(MIN(s.fecha_hora), 'DD/MM/YYYY') AS primera_sesion,
         to_char(MAX(s.fecha_hora), 'DD/MM/YYYY') AS ultima_sesion
  FROM areas ar
  LEFT JOIN terapeutas t   ON t.id_area = ar.id_area
  LEFT JOIN asignaciones a ON a.id_terapeuta = t.id_terapeuta
  LEFT JOIN sesiones s     ON s.id_asignacion = a.id_asignacion AND s.estado = 'cerrada'
  GROUP BY ar.id_area, ar.nombre
  ORDER BY sesiones_cerradas DESC;

-- Subconsulta en HAVING
CREATE VIEW v_pacientes_sobre_promedio AS
  SELECT p.codigo_paciente,
         p.nombres || ' ' || p.apellidos AS paciente,
         COUNT(s.id_sesion) AS sesiones_cerradas
  FROM pacientes p
  INNER JOIN asignaciones a ON a.id_paciente = p.id_paciente
  INNER JOIN sesiones s     ON s.id_asignacion = a.id_asignacion AND s.estado = 'cerrada'
  GROUP BY p.id_paciente, p.codigo_paciente, p.nombres, p.apellidos
  HAVING COUNT(s.id_sesion) > (SELECT COUNT(*) * 1.0 / COUNT(DISTINCT a2.id_paciente)
                                 FROM sesiones s2
                                 INNER JOIN asignaciones a2 ON a2.id_asignacion = s2.id_asignacion
                                WHERE s2.estado = 'cerrada')
  ORDER BY sesiones_cerradas DESC;

-- Subconsulta con NOT IN
CREATE VIEW v_terapeutas_sin_sesiones_mes AS
  SELECT t.nombres || ' ' || t.apellidos AS terapeuta,
         ar.nombre AS area
  FROM terapeutas t
  INNER JOIN areas ar ON ar.id_area = t.id_area
  WHERE t.estado = 'activo'
    AND t.id_terapeuta NOT IN (SELECT a.id_terapeuta
                                 FROM sesiones s
                                 INNER JOIN asignaciones a ON a.id_asignacion = s.id_asignacion
                                WHERE s.estado = 'cerrada'
                                  AND EXTRACT(MONTH FROM s.fecha_hora) = EXTRACT(MONTH FROM CURRENT_DATE)
                                  AND EXTRACT(YEAR FROM s.fecha_hora) = EXTRACT(YEAR FROM CURRENT_DATE))
  ORDER BY terapeuta;

-- CTE (WITH)
CREATE VIEW v_adherencia_terapeuta AS
  WITH programadas AS (
      SELECT a.id_terapeuta, COUNT(*) AS total
        FROM sesiones s
        INNER JOIN asignaciones a ON a.id_asignacion = s.id_asignacion
       WHERE s.fecha_hora <= CURRENT_TIMESTAMP
         AND s.estado <> 'cancelada'
       GROUP BY a.id_terapeuta
  ),
  asistidas AS (
      SELECT a.id_terapeuta, COUNT(*) AS total
        FROM sesiones s
        INNER JOIN asignaciones a ON a.id_asignacion = s.id_asignacion
       WHERE s.estado = 'cerrada'
       GROUP BY a.id_terapeuta
  )
  SELECT t.nombres || ' ' || t.apellidos AS terapeuta,
         p.total AS programadas,
         x.total AS asistidas,
         ROUND(x.total * 100.0 / p.total, 1) AS adherencia_pct
  FROM programadas p
  INNER JOIN asistidas x  ON x.id_terapeuta = p.id_terapeuta
  INNER JOIN terapeutas t ON t.id_terapeuta = p.id_terapeuta
  ORDER BY adherencia_pct DESC;

-- ROW_NUMBER y RANK
CREATE VIEW v_ranking_terapeutas AS
  SELECT ROW_NUMBER() OVER (ORDER BY COUNT(s.id_sesion) DESC, t.apellidos) AS fila,
         RANK()       OVER (ORDER BY COUNT(s.id_sesion) DESC) AS lugar,
         t.nombres || ' ' || t.apellidos AS terapeuta,
         ar.nombre AS area,
         COUNT(s.id_sesion) AS sesiones
  FROM terapeutas t
  INNER JOIN areas ar      ON ar.id_area = t.id_area
  LEFT JOIN asignaciones a ON a.id_terapeuta = t.id_terapeuta
  LEFT JOIN sesiones s     ON s.id_asignacion = a.id_asignacion
                          AND s.estado = 'cerrada'
                          AND s.fecha_hora >= CURRENT_DATE - 90
  GROUP BY t.id_terapeuta, t.nombres, t.apellidos, ar.nombre
  ORDER BY fila;


-- LAG y LEAD con PARTITION BY
CREATE VIEW v_evolucion_objetivos AS
  SELECT p.codigo_paciente,
         o.indicador,
         to_char(av.fecha, 'DD/MM/YYYY') AS fecha,
         av.valor_observado,
         LAG(av.valor_observado) OVER (PARTITION BY av.id_objetivo ORDER BY av.fecha) AS valor_anterior,
         av.valor_observado - LAG(av.valor_observado) OVER (PARTITION BY av.id_objetivo ORDER BY av.fecha) AS cambio,
         to_char(LEAD(av.fecha) OVER (PARTITION BY av.id_objetivo ORDER BY av.fecha), 'DD/MM/YYYY') AS siguiente_registro
  FROM avances_objetivo av
  INNER JOIN objetivos o            ON o.id_objetivo = av.id_objetivo
  INNER JOIN planes_terapeuticos pl ON pl.id_plan = o.id_plan
  INNER JOIN asignaciones a         ON a.id_asignacion = pl.id_asignacion
  INNER JOIN pacientes p            ON p.id_paciente = a.id_paciente
  ORDER BY p.codigo_paciente, o.id_objetivo, av.fecha;

-- SUM OVER, AVG OVER y DENSE_RANK
CREATE VIEW v_sesiones_mensuales AS
  SELECT to_char(s.fecha_hora, 'YYYY-MM') AS mes,
         COUNT(*) AS cerradas,
         SUM(COUNT(*)) OVER (ORDER BY to_char(s.fecha_hora, 'YYYY-MM')) AS acumuladas,
         ROUND(AVG(COUNT(*)) OVER (), 1) AS promedio_mensual,
         DENSE_RANK() OVER (ORDER BY COUNT(*) DESC) AS lugar
  FROM sesiones s
  WHERE s.estado = 'cerrada'
  GROUP BY to_char(s.fecha_hora, 'YYYY-MM')
  ORDER BY mes;
