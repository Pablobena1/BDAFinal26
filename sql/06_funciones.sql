-- ALMA: funciones RETURNS TABLE (solo calculan, no modifican)

-- Avance: (actual - inicial) / (meta - inicial) * 100
CREATE FUNCTION fn_avanceobjetivos(
    p_id_paciente BIGINT
)
RETURNS TABLE (id_objetivo BIGINT, descripcion TEXT, indicador TEXT,
               valor_inicial NUMERIC, valor_meta NUMERIC, valor_actual NUMERIC,
               porcentaje NUMERIC, estado TEXT)
LANGUAGE plpgsql
AS $$
BEGIN
    RETURN QUERY
        SELECT o.id_objetivo, o.descripcion::TEXT, o.indicador::TEXT,
               o.valor_inicial::NUMERIC, o.valor_meta::NUMERIC, o.valor_actual::NUMERIC,
               ROUND((COALESCE(o.valor_actual, o.valor_inicial) - o.valor_inicial) * 100.0
                     / (o.valor_meta - o.valor_inicial), 1),
               e.texto::TEXT
          FROM objetivos o
          INNER JOIN planes_terapeuticos pl ON pl.id_plan = o.id_plan
          INNER JOIN asignaciones a         ON a.id_asignacion = pl.id_asignacion
          INNER JOIN estados_objetivo e     ON e.valor = o.estado
         WHERE a.id_paciente = p_id_paciente
           AND a.estado = 'activa'
           AND pl.estado <> 'cerrado'
         ORDER BY o.id_objetivo;
END;
$$;


-- Adherencia: asistidas / programadas * 100
CREATE FUNCTION fn_adherenciapaciente(
    p_id_paciente BIGINT
)
RETURNS TABLE (programadas BIGINT, asistidas BIGINT, canceladas BIGINT,
               no_asistio BIGINT, adherencia NUMERIC)
LANGUAGE plpgsql
AS $$
DECLARE
    v_programadas BIGINT;
    v_asistidas   BIGINT;
    v_canceladas  BIGINT;
    v_no_asistio  BIGINT;
    v_adherencia  NUMERIC;
BEGIN
    SELECT COUNT(*) INTO v_programadas
      FROM sesiones s
      INNER JOIN asignaciones a ON a.id_asignacion = s.id_asignacion
     WHERE a.id_paciente = p_id_paciente
       AND s.fecha_hora <= CURRENT_TIMESTAMP
       AND s.estado <> 'cancelada';

    SELECT COUNT(*) INTO v_asistidas
      FROM sesiones s
      INNER JOIN asignaciones a ON a.id_asignacion = s.id_asignacion
     WHERE a.id_paciente = p_id_paciente
       AND s.estado = 'cerrada';

    SELECT COUNT(*) INTO v_canceladas
      FROM sesiones s
      INNER JOIN asignaciones a ON a.id_asignacion = s.id_asignacion
     WHERE a.id_paciente = p_id_paciente
       AND s.estado = 'cancelada';

    SELECT COUNT(*) INTO v_no_asistio
      FROM sesiones s
      INNER JOIN asignaciones a ON a.id_asignacion = s.id_asignacion
     WHERE a.id_paciente = p_id_paciente
       AND s.estado = 'no_asistio';

    IF v_programadas > 0 THEN
        v_adherencia := ROUND(v_asistidas * 100.0 / v_programadas, 1);
    END IF;

    RETURN QUERY
        SELECT v_programadas, v_asistidas, v_canceladas, v_no_asistio, v_adherencia;
END;
$$;


-- Sesiones de cada mes por estado
CREATE FUNCTION fn_sesionespormes(
    p_anio INTEGER
)
RETURNS TABLE (numero INTEGER, mes TEXT, cerradas BIGINT, no_asistio BIGINT, canceladas BIGINT)
LANGUAGE plpgsql
AS $$
BEGIN
    RETURN QUERY
        SELECT m.numero, m.nombre::TEXT,
               (SELECT COUNT(*) FROM sesiones s
                 WHERE EXTRACT(MONTH FROM s.fecha_hora) = m.numero
                   AND EXTRACT(YEAR FROM s.fecha_hora) = p_anio
                   AND s.estado = 'cerrada'),
               (SELECT COUNT(*) FROM sesiones s
                 WHERE EXTRACT(MONTH FROM s.fecha_hora) = m.numero
                   AND EXTRACT(YEAR FROM s.fecha_hora) = p_anio
                   AND s.estado = 'no_asistio'),
               (SELECT COUNT(*) FROM sesiones s
                 WHERE EXTRACT(MONTH FROM s.fecha_hora) = m.numero
                   AND EXTRACT(YEAR FROM s.fecha_hora) = p_anio
                   AND s.estado = 'cancelada')
          FROM meses m
         ORDER BY m.numero;
END;
$$;
