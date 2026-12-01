-- ALMA: stored procedures
-- Lectura: OUT refcursor con nombre fijo, Flask hace CALL y FETCH ALL FROM cursor_...
-- Escritura: valida con SELECT ... INTO + IF y detiene con RAISE EXCEPTION

-- ------------------------------------------------------------
-- Inicio de sesion
-- ------------------------------------------------------------

-- Usuario, hash, rol y estado para el login
CREATE PROCEDURE sp_login(
   IN p_usuario VARCHAR(50),
   OUT p_login REFCURSOR
)
LANGUAGE plpgsql
AS $$
BEGIN
    p_login := 'cursor_login';

    OPEN p_login FOR
      SELECT u.id_usuario, u.contrasena_hash,
             r.nombre, u.id_terapeuta,
             u.activo
      FROM usuarios u
      INNER JOIN roles r ON r.id_rol = u.id_rol
      WHERE u.usuario = p_usuario;
END;
$$;


-- ------------------------------------------------------------
-- Pacientes
-- ------------------------------------------------------------

-- Lista de pacientes (p_id_terapeuta NULL = todos, p_busqueda por nombre o codigo)
CREATE PROCEDURE sp_obtenerpacientes(
   IN p_id_terapeuta BIGINT,
   IN p_busqueda VARCHAR(100),
   OUT p_pacientes REFCURSOR
)
LANGUAGE plpgsql
AS $$
BEGIN
    p_pacientes := 'cursor_pacientes';

    OPEN p_pacientes FOR
      SELECT p.id_paciente, p.codigo_paciente,
             p.nombres, p.apellidos,
             p.fecha_nacimiento, EXTRACT(YEAR FROM AGE(CURRENT_DATE, p.fecha_nacimiento))::INTEGER,
             g.texto, p.telefono, p.estado,
             t.nombres || ' ' || t.apellidos,
             e.texto
      FROM pacientes p
      LEFT JOIN asignaciones a ON a.id_paciente = p.id_paciente AND a.estado = 'activa'
      LEFT JOIN terapeutas t   ON t.id_terapeuta = a.id_terapeuta
      LEFT JOIN generos g      ON g.valor = p.genero
      INNER JOIN estados_paciente e ON e.valor = p.estado
      WHERE (p_id_terapeuta IS NULL OR a.id_terapeuta = p_id_terapeuta)
        AND (p_busqueda IS NULL
             OR p.nombres || ' ' || p.apellidos ILIKE '%' || p_busqueda || '%'
             OR p.codigo_paciente ILIKE '%' || p_busqueda || '%')
      ORDER BY p.id_paciente;
END;
$$;

-- Un paciente con su terapeuta y su consentimiento mas reciente
CREATE PROCEDURE sp_obtenerpaciente(
   IN p_id_paciente BIGINT,
   OUT p_paciente REFCURSOR
)
LANGUAGE plpgsql
AS $$
BEGIN
    p_paciente := 'cursor_paciente';

    OPEN p_paciente FOR
      SELECT p.id_paciente, p.nombres, p.apellidos, p.fecha_nacimiento, p.genero,
             p.email, p.telefono, p.direccion, p.contacto_emergencia, p.telefono_emergencia,
             p.estado, p.codigo_paciente,
             a.id_terapeuta, t.nombres || ' ' || t.apellidos,
             e.texto, EXTRACT(YEAR FROM AGE(CURRENT_DATE, p.fecha_nacimiento))::INTEGER,
             g.texto,
             (SELECT c.acepta_uso_anonimizado FROM consentimientos c
               WHERE c.id_paciente = p.id_paciente
               ORDER BY c.id_consentimiento DESC LIMIT 1),
             (SELECT to_char(c.fecha_aceptacion, 'DD/MM/YYYY') FROM consentimientos c
               WHERE c.id_paciente = p.id_paciente
               ORDER BY c.id_consentimiento DESC LIMIT 1)
      FROM pacientes p
      LEFT JOIN asignaciones a ON a.id_paciente = p.id_paciente AND a.estado = 'activa'
      LEFT JOIN terapeutas t   ON t.id_terapeuta = a.id_terapeuta
      LEFT JOIN generos g      ON g.valor = p.genero
      INNER JOIN estados_paciente e ON e.valor = p.estado
      WHERE p.id_paciente = p_id_paciente;
END;
$$;

-- Alta del paciente con su caso y su consentimiento
CREATE PROCEDURE sp_insertapaciente(
   IN p_nombres VARCHAR(100),
   IN p_apellidos VARCHAR(100),
   IN p_fecha DATE,
   IN p_genero VARCHAR(20),
   IN p_mail VARCHAR(150),
   IN p_tel VARCHAR(30),
   IN p_dir TEXT,
   IN p_contacto VARCHAR(150),
   IN p_tel_emergencia VARCHAR(30),
   IN p_id_terapeuta BIGINT,
   IN p_acepta_tratamiento BOOLEAN,
   IN p_acepta_anonimizado BOOLEAN
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_id_paciente BIGINT;
    v_duplicado   VARCHAR(20);
    v_terapeuta   VARCHAR(20);
BEGIN
    IF p_acepta_tratamiento IS NULL OR p_acepta_tratamiento = false THEN
        RAISE EXCEPTION 'Sin el consentimiento de tratamiento no se puede registrar al paciente';
    END IF;

    IF p_fecha > CURRENT_DATE THEN
        RAISE EXCEPTION 'La fecha de nacimiento no puede ser futura';
    END IF;

    SELECT codigo_paciente INTO v_duplicado
      FROM pacientes
     WHERE lower(nombres) = lower(p_nombres)
       AND lower(apellidos) = lower(p_apellidos)
       AND fecha_nacimiento = p_fecha;

    IF v_duplicado IS NOT NULL THEN
        RAISE EXCEPTION 'Ya existe un paciente con ese nombre y fecha de nacimiento (%)', v_duplicado;
    END IF;

    SELECT estado INTO v_terapeuta FROM terapeutas WHERE id_terapeuta = p_id_terapeuta;

    IF v_terapeuta IS NULL OR v_terapeuta <> 'activo' THEN
        RAISE EXCEPTION 'El terapeuta elegido no está activo';
    END IF;

    INSERT INTO pacientes (nombres, apellidos, fecha_nacimiento, genero, email, telefono,
                           direccion, contacto_emergencia, telefono_emergencia)
    VALUES (p_nombres, p_apellidos, p_fecha, p_genero, p_mail, p_tel,
            p_dir, p_contacto, p_tel_emergencia);

    SELECT id_paciente INTO v_id_paciente
      FROM pacientes
     WHERE nombres = p_nombres
       AND apellidos = p_apellidos
       AND fecha_nacimiento = p_fecha;

    INSERT INTO asignaciones (id_paciente, id_terapeuta)
    VALUES (v_id_paciente, p_id_terapeuta);

    INSERT INTO consentimientos (id_paciente, acepta_tratamiento, acepta_uso_anonimizado)
    VALUES (v_id_paciente, p_acepta_tratamiento, p_acepta_anonimizado);
END;
$$;

-- Edicion de datos personales
CREATE PROCEDURE sp_actualizapaciente(
  IN p_id_paciente BIGINT,
  IN p_nombres VARCHAR(100),
  IN p_apellidos VARCHAR(100),
  IN p_fecha_nacimiento DATE,
  IN p_genero VARCHAR(20),
  IN p_email VARCHAR(150),
  IN p_telefono VARCHAR(30),
  IN p_direccion TEXT,
  IN p_contacto VARCHAR(150),
  IN p_tel_emergencia VARCHAR(30)
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_estado VARCHAR(20);
BEGIN
    SELECT estado INTO v_estado FROM pacientes WHERE id_paciente = p_id_paciente;

    IF v_estado IS NULL OR v_estado <> 'activo' THEN
        RAISE EXCEPTION 'Solo se pueden editar pacientes activos';
    END IF;

    IF p_fecha_nacimiento > CURRENT_DATE THEN
        RAISE EXCEPTION 'La fecha de nacimiento no puede ser futura';
    END IF;

    UPDATE pacientes SET
         nombres = p_nombres,
         apellidos = p_apellidos,
         fecha_nacimiento = p_fecha_nacimiento,
         genero = p_genero,
         email = p_email,
         telefono = p_telefono,
         direccion = p_direccion,
         contacto_emergencia = p_contacto,
         telefono_emergencia = p_tel_emergencia
     WHERE id_paciente = p_id_paciente;
END;
$$;

-- Baja logica: paciente inactivo, caso finalizado y sesiones futuras canceladas
CREATE PROCEDURE sp_bajapaciente(
  IN p_id_paciente BIGINT
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_estado VARCHAR(20);
BEGIN
    SELECT estado INTO v_estado FROM pacientes WHERE id_paciente = p_id_paciente;

    IF v_estado IS NULL THEN
        RAISE EXCEPTION 'No existe el paciente %', p_id_paciente;
    END IF;

    IF v_estado <> 'activo' THEN
        RAISE EXCEPTION 'El paciente ya está dado de baja';
    END IF;

    UPDATE pacientes SET estado = 'inactivo' WHERE id_paciente = p_id_paciente;

    UPDATE sesiones SET estado = 'cancelada'
     WHERE id_asignacion IN (SELECT id_asignacion FROM asignaciones
                              WHERE id_paciente = p_id_paciente AND estado = 'activa')
       AND fecha_hora > CURRENT_TIMESTAMP
       AND estado IN ('programada', 'confirmada');

    UPDATE asignaciones SET
         estado = 'finalizada',
         fecha_fin = CURRENT_DATE
     WHERE id_paciente = p_id_paciente
       AND estado = 'activa';
END;
$$;


-- ------------------------------------------------------------
-- Terapeutas
-- ------------------------------------------------------------

-- Ficha del terapeuta
CREATE PROCEDURE sp_obtenerterapeuta(
   IN p_id_terapeuta BIGINT,
   OUT p_terapeuta REFCURSOR
)
LANGUAGE plpgsql
AS $$
BEGIN
    p_terapeuta := 'cursor_terapeuta';

    OPEN p_terapeuta FOR
      SELECT t.id_terapeuta, t.nombres, t.apellidos, t.cedula_profesional,
             t.email, t.telefono, t.id_area, ar.nombre,
             t.estado, e.texto,
             to_char(t.fecha_registro, 'DD/MM/YYYY'),
             (SELECT COUNT(*) FROM asignaciones a
               WHERE a.id_terapeuta = t.id_terapeuta AND a.estado = 'activa'),
             u.usuario
      FROM terapeutas t
      INNER JOIN areas ar            ON ar.id_area = t.id_area
      INNER JOIN estados_terapeuta e ON e.valor = t.estado
      LEFT JOIN usuarios u           ON u.id_terapeuta = t.id_terapeuta
      WHERE t.id_terapeuta = p_id_terapeuta;
END;
$$;

-- Alta de terapeuta (cedula y email unicos)
CREATE PROCEDURE sp_insertaterapeuta(
   IN p_nombres VARCHAR(100),
   IN p_apellidos VARCHAR(100),
   IN p_cedula VARCHAR(50),
   IN p_mail VARCHAR(150),
   IN p_tel VARCHAR(30),
   IN p_area BIGINT
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_repetidos BIGINT;
BEGIN
    SELECT COUNT(*) INTO v_repetidos FROM terapeutas WHERE cedula_profesional = p_cedula;

    IF v_repetidos > 0 THEN
        RAISE EXCEPTION 'Ya hay un terapeuta con la cédula %', p_cedula;
    END IF;

    SELECT COUNT(*) INTO v_repetidos FROM terapeutas WHERE email = p_mail;

    IF v_repetidos > 0 THEN
        RAISE EXCEPTION 'Ya hay un terapeuta con el email %', p_mail;
    END IF;

    INSERT INTO terapeutas (nombres, apellidos, cedula_profesional, email, telefono, id_area)
    VALUES (p_nombres, p_apellidos, p_cedula, p_mail, p_tel, p_area);
END;
$$;

-- Edicion de terapeuta
CREATE PROCEDURE sp_actualizaterapeuta(
   IN p_id_terapeuta BIGINT,
   IN p_nombres VARCHAR(100),
   IN p_apellidos VARCHAR(100),
   IN p_cedula VARCHAR(50),
   IN p_mail VARCHAR(150),
   IN p_tel VARCHAR(30),
   IN p_area BIGINT
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_repetidos BIGINT;
BEGIN
    SELECT COUNT(*) INTO v_repetidos FROM terapeutas
     WHERE cedula_profesional = p_cedula AND id_terapeuta <> p_id_terapeuta;

    IF v_repetidos > 0 THEN
        RAISE EXCEPTION 'Ya hay un terapeuta con la cédula %', p_cedula;
    END IF;

    SELECT COUNT(*) INTO v_repetidos FROM terapeutas
     WHERE email = p_mail AND id_terapeuta <> p_id_terapeuta;

    IF v_repetidos > 0 THEN
        RAISE EXCEPTION 'Ya hay un terapeuta con el email %', p_mail;
    END IF;

    UPDATE terapeutas SET
         nombres = p_nombres,
         apellidos = p_apellidos,
         cedula_profesional = p_cedula,
         email = p_mail,
         telefono = p_tel,
         id_area = p_area
     WHERE id_terapeuta = p_id_terapeuta;
END;
$$;

-- Baja logica del terapeuta y de su usuario
CREATE PROCEDURE sp_bajaterapeuta(
   IN p_id_terapeuta BIGINT
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_estado VARCHAR(20);
    v_casos  BIGINT;
BEGIN
    SELECT estado INTO v_estado FROM terapeutas WHERE id_terapeuta = p_id_terapeuta;

    IF v_estado IS NULL OR v_estado <> 'activo' THEN
        RAISE EXCEPTION 'El terapeuta ya está dado de baja';
    END IF;

    SELECT COUNT(*) INTO v_casos FROM asignaciones
     WHERE id_terapeuta = p_id_terapeuta AND estado = 'activa';

    IF v_casos > 0 THEN
        RAISE EXCEPTION 'El terapeuta tiene % pacientes activos y no se puede dar de baja', v_casos;
    END IF;

    UPDATE terapeutas SET estado = 'inactivo' WHERE id_terapeuta = p_id_terapeuta;
    UPDATE usuarios SET activo = false WHERE id_terapeuta = p_id_terapeuta;
END;
$$;


-- ------------------------------------------------------------
-- Sesiones
-- ------------------------------------------------------------

-- Agenda desde hace 90 dias (filtros NULL = sin filtro)
CREATE PROCEDURE sp_obtenersesiones(
   IN p_id_terapeuta BIGINT,
   IN p_estado VARCHAR(20),
   OUT p_sesiones REFCURSOR
)
LANGUAGE plpgsql
AS $$
BEGIN
    p_sesiones := 'cursor_sesiones';

    OPEN p_sesiones FOR
      SELECT s.id_sesion, to_char(s.fecha_hora, 'DD/MM/YYYY HH24:MI'),
             p.codigo_paciente, p.nombres || ' ' || p.apellidos,
             t.nombres || ' ' || t.apellidos,
             s.numero_sesion, m.texto,
             s.estado, p.id_paciente, e.texto
      FROM sesiones s
      INNER JOIN asignaciones a   ON a.id_asignacion = s.id_asignacion
      INNER JOIN pacientes p      ON p.id_paciente = a.id_paciente
      INNER JOIN terapeutas t     ON t.id_terapeuta = a.id_terapeuta
      INNER JOIN modalidades m    ON m.valor = s.modalidad
      INNER JOIN estados_sesion e ON e.valor = s.estado
      WHERE s.fecha_hora >= CURRENT_DATE - 90
        AND (p_id_terapeuta IS NULL OR a.id_terapeuta = p_id_terapeuta)
        AND (p_estado IS NULL OR s.estado = p_estado)
      ORDER BY s.fecha_hora, s.id_sesion;
END;
$$;

-- Detalle de una sesion
CREATE PROCEDURE sp_obtenersesion(
   IN p_id_sesion BIGINT,
   OUT p_sesion REFCURSOR
)
LANGUAGE plpgsql
AS $$
BEGIN
    p_sesion := 'cursor_sesion';

    OPEN p_sesion FOR
      SELECT s.id_sesion, s.numero_sesion,
             to_char(s.fecha_hora, 'DD/MM/YYYY HH24:MI'),
             to_char(s.fecha_hora, 'YYYY-MM-DD"T"HH24:MI'),
             s.duracion_min, s.modalidad, m.texto,
             s.motivo, s.estado, e.texto,
             p.id_paciente, p.nombres || ' ' || p.apellidos, p.codigo_paciente,
             t.nombres || ' ' || t.apellidos, a.id_terapeuta,
             s.observaciones, s.proxima_accion
      FROM sesiones s
      INNER JOIN asignaciones a   ON a.id_asignacion = s.id_asignacion
      INNER JOIN pacientes p      ON p.id_paciente = a.id_paciente
      INNER JOIN terapeutas t     ON t.id_terapeuta = a.id_terapeuta
      INNER JOIN modalidades m    ON m.valor = s.modalidad
      INNER JOIN estados_sesion e ON e.valor = s.estado
      WHERE s.id_sesion = p_id_sesion;
END;
$$;

-- Programa una sesion con el numero consecutivo del caso
CREATE PROCEDURE sp_insertasesion(
   IN p_id_paciente BIGINT,
   IN p_fecha_hora TIMESTAMP,
   IN p_duracion SMALLINT,
   IN p_modalidad VARCHAR(20),
   IN p_motivo VARCHAR(200)
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_caso   BIGINT;
    v_numero INTEGER;
BEGIN
    SELECT id_asignacion INTO v_caso FROM asignaciones
     WHERE id_paciente = p_id_paciente AND estado = 'activa';

    IF v_caso IS NULL THEN
        RAISE EXCEPTION 'El paciente no tiene un terapeuta asignado';
    END IF;

    IF p_fecha_hora < CURRENT_TIMESTAMP THEN
        RAISE EXCEPTION 'No se puede programar una sesión en el pasado';
    END IF;

    SELECT MAX(numero_sesion) INTO v_numero
      FROM sesiones WHERE id_asignacion = v_caso;

    IF v_numero IS NULL THEN
        v_numero := 0;
    END IF;

    INSERT INTO sesiones (id_asignacion, numero_sesion, fecha_hora, duracion_min, modalidad, motivo)
    VALUES (v_caso, v_numero + 1, p_fecha_hora, p_duracion, p_modalidad, p_motivo);
END;
$$;

-- Edicion de una sesion que no esta cerrada
CREATE PROCEDURE sp_actualizasesion(
   IN p_id_sesion BIGINT,
   IN p_fecha_hora TIMESTAMP,
   IN p_duracion SMALLINT,
   IN p_modalidad VARCHAR(20),
   IN p_motivo VARCHAR(200)
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_estado VARCHAR(20);
    v_fecha  TIMESTAMP;
BEGIN
    SELECT estado, fecha_hora INTO v_estado, v_fecha
      FROM sesiones WHERE id_sesion = p_id_sesion;

    IF v_estado IS NULL THEN
        RAISE EXCEPTION 'No existe la sesión %', p_id_sesion;
    END IF;

    IF v_estado = 'cerrada' THEN
        RAISE EXCEPTION 'La sesión ya está cerrada y no se puede modificar';
    END IF;

    IF p_fecha_hora <> v_fecha AND p_fecha_hora < CURRENT_TIMESTAMP THEN
        RAISE EXCEPTION 'No se puede mover una sesión al pasado';
    END IF;

    UPDATE sesiones SET
         fecha_hora = p_fecha_hora,
         duracion_min = p_duracion,
         modalidad = p_modalidad,
         motivo = p_motivo
     WHERE id_sesion = p_id_sesion;
END;
$$;

-- Cambio de estado con historial
CREATE PROCEDURE sp_cambiaestadosesion(
   IN p_id_sesion BIGINT,
   IN p_estado VARCHAR(20),
   IN p_id_usuario BIGINT
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_estado VARCHAR(20);
    v_fecha  TIMESTAMP;
BEGIN
    SELECT estado, fecha_hora INTO v_estado, v_fecha
      FROM sesiones WHERE id_sesion = p_id_sesion;

    IF v_estado IS NULL THEN
        RAISE EXCEPTION 'No existe la sesión %', p_id_sesion;
    END IF;

    IF v_estado = 'cerrada' THEN
        RAISE EXCEPTION 'La sesión ya está cerrada y no se puede modificar';
    END IF;

    IF p_estado IN ('cerrada', 'no_asistio', 'en_curso') AND v_fecha::DATE > CURRENT_DATE THEN
        RAISE EXCEPTION 'La sesión es de otro día. Solo puede quedar programada, confirmada o cancelada';
    END IF;

    UPDATE sesiones SET estado = p_estado WHERE id_sesion = p_id_sesion;

    IF p_estado <> v_estado THEN
        INSERT INTO historial_estados_sesion (id_sesion, estado_anterior, estado_nuevo, id_usuario)
        VALUES (p_id_sesion, v_estado, p_estado, p_id_usuario);
    END IF;
END;
$$;


-- ------------------------------------------------------------
-- Bitacora
-- ------------------------------------------------------------

-- Registra una operacion del usuario
CREATE PROCEDURE sp_registrabitacora(
   IN p_id_usuario BIGINT,
   IN p_tabla VARCHAR(50),
   IN p_operacion VARCHAR(10),
   IN p_id_registro BIGINT,
   IN p_detalle VARCHAR(300)
)
LANGUAGE plpgsql
AS $$
BEGIN
    INSERT INTO bitacora (id_usuario, tabla, operacion, id_registro, detalle)
    VALUES (p_id_usuario, p_tabla, p_operacion, p_id_registro, p_detalle);
END;
$$;

-- Ultimos 200 movimientos
CREATE PROCEDURE sp_obtenerbitacora(
   IN p_tabla VARCHAR(50),
   IN p_operacion VARCHAR(10),
   OUT p_bitacora REFCURSOR
)
LANGUAGE plpgsql
AS $$
BEGIN
    p_bitacora := 'cursor_bitacora';

    OPEN p_bitacora FOR
      SELECT b.id_bitacora, to_char(b.fecha, 'DD/MM/YYYY HH24:MI'),
             u.usuario, r.nombre,
             b.tabla, b.operacion, b.id_registro, b.detalle
      FROM bitacora b
      LEFT JOIN usuarios u ON u.id_usuario = b.id_usuario
      LEFT JOIN roles r    ON r.id_rol = u.id_rol
      WHERE (p_tabla IS NULL OR b.tabla = p_tabla)
        AND (p_operacion IS NULL OR b.operacion = p_operacion)
      ORDER BY b.fecha DESC, b.id_bitacora DESC
      LIMIT 200;
END;
$$;


-- ------------------------------------------------------------
-- Avance de objetivos y tablero
-- ------------------------------------------------------------

-- Avance de un objetivo (los triggers actualizan el objetivo)
CREATE PROCEDURE sp_registraavance(
   IN p_id_objetivo BIGINT,
   IN p_id_terapeuta BIGINT,
   IN p_valor NUMERIC(8,2)
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_terapeuta BIGINT;
BEGIN
    SELECT a.id_terapeuta INTO v_terapeuta
      FROM objetivos o
      INNER JOIN planes_terapeuticos pl ON pl.id_plan = o.id_plan
      INNER JOIN asignaciones a         ON a.id_asignacion = pl.id_asignacion
     WHERE o.id_objetivo = p_id_objetivo
       AND a.estado = 'activa';

    IF v_terapeuta IS NULL THEN
        RAISE EXCEPTION 'El objetivo no existe o su caso ya no está activo';
    END IF;

    IF v_terapeuta <> p_id_terapeuta THEN
        RAISE EXCEPTION 'Solo el terapeuta asignado puede registrar avances';
    END IF;

    IF p_valor < 0 THEN
        RAISE EXCEPTION 'El valor observado no puede ser negativo';
    END IF;

    INSERT INTO avances_objetivo (id_objetivo, valor_observado)
    VALUES (p_id_objetivo, p_valor);
END;
$$;

-- Sesiones por estado para la grafica de pastel
CREATE PROCEDURE sp_sesionesporestado(
   OUT p_estados REFCURSOR
)
LANGUAGE plpgsql
AS $$
BEGIN
    p_estados := 'cursor_estados';

    OPEN p_estados FOR
      SELECT e.texto, COUNT(s.id_sesion)::INTEGER
      FROM estados_sesion e
      LEFT JOIN sesiones s ON s.estado = e.valor
      GROUP BY e.valor, e.texto
      ORDER BY 2 DESC;
END;
$$;

-- Alertas de pendientes (tabla temporal)
CREATE PROCEDURE sp_pendientes(
   IN p_id_terapeuta BIGINT,
   OUT p_pendientes REFCURSOR
)
LANGUAGE plpgsql
AS $$
BEGIN
    p_pendientes := 'cursor_pendientes';

    CREATE TEMP TABLE tmp_pendientes (
      tipo         VARCHAR(30),
      codigo       VARCHAR(20),
      terapeuta    VARCHAR(201),
      fecha        DATE,
      id_paciente  BIGINT
    ) ON COMMIT DROP;

    -- 1. Sesiones pasadas sin cerrar
    INSERT INTO tmp_pendientes
      SELECT 'Sesion sin cerrar', p.codigo_paciente, t.nombres || ' ' || t.apellidos,
             s.fecha_hora::DATE, p.id_paciente
      FROM sesiones s
      INNER JOIN asignaciones a ON a.id_asignacion = s.id_asignacion
      INNER JOIN pacientes p    ON p.id_paciente = a.id_paciente
      INNER JOIN terapeutas t   ON t.id_terapeuta = a.id_terapeuta
      WHERE s.fecha_hora < CURRENT_DATE
        AND s.estado IN ('programada', 'confirmada', 'en_curso')
        AND (p_id_terapeuta IS NULL OR a.id_terapeuta = p_id_terapeuta);

    -- 2. Casos activos sin sesion cerrada en 30 dias
    INSERT INTO tmp_pendientes
      SELECT 'Sin sesion en 30 dias', p.codigo_paciente, t.nombres || ' ' || t.apellidos,
             MAX(s.fecha_hora)::DATE, p.id_paciente
      FROM asignaciones a
      INNER JOIN pacientes p  ON p.id_paciente = a.id_paciente
      INNER JOIN terapeutas t ON t.id_terapeuta = a.id_terapeuta
      LEFT JOIN sesiones s    ON s.id_asignacion = a.id_asignacion AND s.estado = 'cerrada'
      WHERE a.estado = 'activa'
        AND (p_id_terapeuta IS NULL OR a.id_terapeuta = p_id_terapeuta)
      GROUP BY p.id_paciente, p.codigo_paciente, t.nombres, t.apellidos
      HAVING MAX(s.fecha_hora) IS NULL OR MAX(s.fecha_hora) < CURRENT_DATE - 30;

    -- 3. Planes vigentes con la revision vencida
    INSERT INTO tmp_pendientes
      SELECT 'Plan por revisar', p.codigo_paciente, t.nombres || ' ' || t.apellidos,
             pl.fecha_revision, p.id_paciente
      FROM planes_terapeuticos pl
      INNER JOIN asignaciones a ON a.id_asignacion = pl.id_asignacion
      INNER JOIN pacientes p    ON p.id_paciente = a.id_paciente
      INNER JOIN terapeutas t   ON t.id_terapeuta = a.id_terapeuta
      WHERE pl.estado = 'vigente'
        AND a.estado = 'activa'
        AND pl.fecha_revision < CURRENT_DATE
        AND (p_id_terapeuta IS NULL OR a.id_terapeuta = p_id_terapeuta);

    -- 4. Acuerdos pendientes vencidos
    INSERT INTO tmp_pendientes
      SELECT 'Acuerdo vencido', p.codigo_paciente, t.nombres || ' ' || t.apellidos,
             ac.fecha_limite, p.id_paciente
      FROM acuerdos ac
      INNER JOIN sesiones s     ON s.id_sesion = ac.id_sesion
      INNER JOIN asignaciones a ON a.id_asignacion = s.id_asignacion
      INNER JOIN pacientes p    ON p.id_paciente = a.id_paciente
      INNER JOIN terapeutas t   ON t.id_terapeuta = a.id_terapeuta
      WHERE ac.estado = 'pendiente'
        AND ac.fecha_limite < CURRENT_DATE
        AND a.estado = 'activa'
        AND (p_id_terapeuta IS NULL OR a.id_terapeuta = p_id_terapeuta);

    OPEN p_pendientes FOR
      SELECT tipo, codigo, terapeuta, to_char(fecha, 'DD/MM/YYYY'), id_paciente
      FROM tmp_pendientes
      ORDER BY tipo, codigo;
END;
$$;

-- Reporte por area (tabla temporal + UPDATE de la adherencia)
CREATE PROCEDURE sp_reporteareas(
   OUT p_reporte REFCURSOR
)
LANGUAGE plpgsql
AS $$
BEGIN
    p_reporte := 'cursor_reporte';

    CREATE TEMP TABLE tmp_reporte_areas ON COMMIT DROP AS
      SELECT ar.nombre AS area,
             (SELECT COUNT(*) FROM terapeutas t
               WHERE t.id_area = ar.id_area AND t.estado = 'activo')::INTEGER AS terapeutas,
             (SELECT COUNT(*) FROM asignaciones a
               INNER JOIN terapeutas t ON t.id_terapeuta = a.id_terapeuta
               WHERE t.id_area = ar.id_area AND a.estado = 'activa')::INTEGER AS casos,
             (SELECT COUNT(*) FROM sesiones s
               INNER JOIN asignaciones a ON a.id_asignacion = s.id_asignacion
               INNER JOIN terapeutas t   ON t.id_terapeuta = a.id_terapeuta
               WHERE t.id_area = ar.id_area AND s.estado = 'cerrada'
                 AND s.fecha_hora >= CURRENT_DATE - 90)::INTEGER AS cerradas_90,
             (SELECT COUNT(*) FROM sesiones s
               INNER JOIN asignaciones a ON a.id_asignacion = s.id_asignacion
               INNER JOIN terapeutas t   ON t.id_terapeuta = a.id_terapeuta
               WHERE t.id_area = ar.id_area AND s.estado = 'cerrada')::INTEGER AS asistidas,
             (SELECT COUNT(*) FROM sesiones s
               INNER JOIN asignaciones a ON a.id_asignacion = s.id_asignacion
               INNER JOIN terapeutas t   ON t.id_terapeuta = a.id_terapeuta
               WHERE t.id_area = ar.id_area AND s.estado <> 'cancelada'
                 AND s.fecha_hora <= CURRENT_TIMESTAMP)::INTEGER AS programadas,
             (SELECT COUNT(*) FROM objetivos o
               INNER JOIN planes_terapeuticos pl ON pl.id_plan = o.id_plan
               INNER JOIN asignaciones a         ON a.id_asignacion = pl.id_asignacion
               INNER JOIN terapeutas t           ON t.id_terapeuta = a.id_terapeuta
               WHERE t.id_area = ar.id_area AND o.estado = 'logrado')::INTEGER AS logrados,
             NULL::NUMERIC(5,1) AS adherencia
      FROM areas ar;

    UPDATE tmp_reporte_areas
       SET adherencia = ROUND(asistidas * 100.0 / programadas, 1)
     WHERE programadas > 0;

    OPEN p_reporte FOR
      SELECT area, terapeutas, casos, cerradas_90, adherencia::FLOAT, logrados
      FROM tmp_reporte_areas
      ORDER BY area;
END;
$$;


-- ------------------------------------------------------------
-- Planes terapeuticos y objetivos
-- ------------------------------------------------------------

-- Alta de plan (un solo plan abierto por caso)
CREATE PROCEDURE sp_insertaplan(
   IN p_id_paciente BIGINT,
   IN p_id_terapeuta BIGINT,
   IN p_objetivo_general TEXT,
   IN p_enfoque VARCHAR(50),
   IN p_fecha_revision DATE
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_asignacion BIGINT;
    v_terapeuta  BIGINT;
    v_abiertos   BIGINT;
BEGIN
    SELECT id_asignacion, id_terapeuta INTO v_asignacion, v_terapeuta
      FROM asignaciones
     WHERE id_paciente = p_id_paciente AND estado = 'activa';

    IF v_asignacion IS NULL THEN
        RAISE EXCEPTION 'El paciente no tiene un caso activo';
    END IF;

    IF v_terapeuta <> p_id_terapeuta THEN
        RAISE EXCEPTION 'Solo el terapeuta asignado puede crear el plan';
    END IF;

    SELECT COUNT(*) INTO v_abiertos
      FROM planes_terapeuticos
     WHERE id_asignacion = v_asignacion AND estado <> 'cerrado';

    IF v_abiertos > 0 THEN
        RAISE EXCEPTION 'El paciente ya tiene un plan abierto. Ciérralo antes de crear otro';
    END IF;

    IF p_fecha_revision <= CURRENT_DATE THEN
        RAISE EXCEPTION 'La fecha de revisión debe ser posterior a hoy';
    END IF;

    INSERT INTO planes_terapeuticos (id_asignacion, objetivo_general, enfoque, fecha_revision)
    VALUES (v_asignacion, p_objetivo_general, p_enfoque, p_fecha_revision);
END;
$$;

-- Edicion de un plan abierto
CREATE PROCEDURE sp_actualizaplan(
   IN p_id_plan BIGINT,
   IN p_id_terapeuta BIGINT,
   IN p_objetivo_general TEXT,
   IN p_enfoque VARCHAR(50),
   IN p_fecha_revision DATE
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_estado    VARCHAR(20);
    v_terapeuta BIGINT;
BEGIN
    SELECT pl.estado, a.id_terapeuta INTO v_estado, v_terapeuta
      FROM planes_terapeuticos pl
      INNER JOIN asignaciones a ON a.id_asignacion = pl.id_asignacion
     WHERE pl.id_plan = p_id_plan;

    IF v_estado IS NULL THEN
        RAISE EXCEPTION 'El plan no existe';
    END IF;

    IF v_terapeuta <> p_id_terapeuta THEN
        RAISE EXCEPTION 'Solo el terapeuta asignado puede modificar el plan';
    END IF;

    IF v_estado = 'cerrado' THEN
        RAISE EXCEPTION 'El plan está cerrado y no se puede modificar';
    END IF;

    IF p_fecha_revision < CURRENT_DATE THEN
        RAISE EXCEPTION 'La fecha de revisión no puede estar en el pasado';
    END IF;

    UPDATE planes_terapeuticos SET
         objetivo_general = p_objetivo_general,
         enfoque = p_enfoque,
         fecha_revision = p_fecha_revision
     WHERE id_plan = p_id_plan;
END;
$$;

-- Vigente, en revision o cerrado
CREATE PROCEDURE sp_cambiaestadoplan(
   IN p_id_plan BIGINT,
   IN p_id_terapeuta BIGINT,
   IN p_estado VARCHAR(20)
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_estado    VARCHAR(20);
    v_terapeuta BIGINT;
    v_revision  DATE;
BEGIN
    SELECT pl.estado, a.id_terapeuta, pl.fecha_revision INTO v_estado, v_terapeuta, v_revision
      FROM planes_terapeuticos pl
      INNER JOIN asignaciones a ON a.id_asignacion = pl.id_asignacion
     WHERE pl.id_plan = p_id_plan;

    IF v_estado IS NULL THEN
        RAISE EXCEPTION 'El plan no existe';
    END IF;

    IF v_terapeuta <> p_id_terapeuta THEN
        RAISE EXCEPTION 'Solo el terapeuta asignado puede cambiar el estado del plan';
    END IF;

    IF v_estado = 'cerrado' THEN
        RAISE EXCEPTION 'El plan está cerrado y no se puede modificar';
    END IF;

    IF p_estado = 'vigente' AND v_revision < CURRENT_DATE THEN
        RAISE EXCEPTION 'Antes de volver a vigente, edita el plan y pon una nueva fecha de revisión';
    END IF;

    UPDATE planes_terapeuticos SET estado = p_estado WHERE id_plan = p_id_plan;
END;
$$;

-- Un plan con su paciente y terapeuta
CREATE PROCEDURE sp_obtenerplan(
   IN p_id_plan BIGINT,
   OUT p_plan REFCURSOR
)
LANGUAGE plpgsql
AS $$
BEGIN
    p_plan := 'cursor_plan';

    OPEN p_plan FOR
      SELECT pl.id_plan, pl.objetivo_general, pl.enfoque,
             to_char(pl.fecha_inicio, 'DD/MM/YYYY'), pl.fecha_revision,
             pl.estado, e.texto,
             a.id_paciente, p.codigo_paciente, p.nombres || ' ' || p.apellidos,
             a.id_terapeuta, t.nombres || ' ' || t.apellidos, a.estado,
             to_char(pl.fecha_revision, 'DD/MM/YYYY')
      FROM planes_terapeuticos pl
      INNER JOIN asignaciones a  ON a.id_asignacion = pl.id_asignacion
      INNER JOIN pacientes p     ON p.id_paciente = a.id_paciente
      INNER JOIN terapeutas t    ON t.id_terapeuta = a.id_terapeuta
      INNER JOIN estados_plan e  ON e.valor = pl.estado
      WHERE pl.id_plan = p_id_plan;
END;
$$;

-- Planes de un paciente
CREATE PROCEDURE sp_obtenerplanes(
   IN p_id_paciente BIGINT,
   OUT p_planes REFCURSOR
)
LANGUAGE plpgsql
AS $$
BEGIN
    p_planes := 'cursor_planes';

    OPEN p_planes FOR
      SELECT pl.id_plan, pl.objetivo_general, pl.enfoque,
             to_char(pl.fecha_inicio, 'DD/MM/YYYY'), to_char(pl.fecha_revision, 'DD/MM/YYYY'),
             pl.estado, e.texto, t.nombres || ' ' || t.apellidos,
             (SELECT COUNT(*) FROM objetivos o WHERE o.id_plan = pl.id_plan)::INTEGER,
             (SELECT COUNT(*) FROM objetivos o WHERE o.id_plan = pl.id_plan AND o.estado = 'logrado')::INTEGER
      FROM planes_terapeuticos pl
      INNER JOIN asignaciones a ON a.id_asignacion = pl.id_asignacion
      INNER JOIN terapeutas t   ON t.id_terapeuta = a.id_terapeuta
      INNER JOIN estados_plan e ON e.valor = pl.estado
      WHERE a.id_paciente = p_id_paciente
      ORDER BY pl.fecha_inicio DESC, pl.id_plan DESC;
END;
$$;

-- Objetivos de un plan con su porcentaje de avance
CREATE PROCEDURE sp_obtenerobjetivos(
   IN p_id_plan BIGINT,
   OUT p_objetivos REFCURSOR
)
LANGUAGE plpgsql
AS $$
BEGIN
    p_objetivos := 'cursor_objetivos';

    OPEN p_objetivos FOR
      SELECT o.id_objetivo, o.descripcion, o.indicador,
             o.valor_inicial, o.valor_meta, o.valor_actual,
             ROUND((COALESCE(o.valor_actual, o.valor_inicial) - o.valor_inicial) * 100.0
                   / (o.valor_meta - o.valor_inicial), 1),
             to_char(o.fecha_objetivo, 'DD/MM/YYYY'), o.estado, e.texto,
             (SELECT COUNT(*) FROM avances_objetivo av WHERE av.id_objetivo = o.id_objetivo)::INTEGER
      FROM objetivos o
      INNER JOIN estados_objetivo e ON e.valor = o.estado
      WHERE o.id_plan = p_id_plan
      ORDER BY o.id_objetivo;
END;
$$;

-- Un objetivo para el formulario de edicion
CREATE PROCEDURE sp_obtenerobjetivo(
   IN p_id_objetivo BIGINT,
   OUT p_objetivo REFCURSOR
)
LANGUAGE plpgsql
AS $$
BEGIN
    p_objetivo := 'cursor_objetivo';

    OPEN p_objetivo FOR
      SELECT o.id_objetivo, o.id_plan, o.descripcion, o.indicador,
             o.valor_inicial, o.valor_meta, o.valor_actual, o.fecha_objetivo, o.estado,
             a.id_paciente, p.codigo_paciente, p.nombres || ' ' || p.apellidos,
             a.id_terapeuta, pl.estado
      FROM objetivos o
      INNER JOIN planes_terapeuticos pl ON pl.id_plan = o.id_plan
      INNER JOIN asignaciones a         ON a.id_asignacion = pl.id_asignacion
      INNER JOIN pacientes p            ON p.id_paciente = a.id_paciente
      WHERE o.id_objetivo = p_id_objetivo;
END;
$$;

-- Alta de objetivo medible
CREATE PROCEDURE sp_insertaobjetivo(
   IN p_id_plan BIGINT,
   IN p_id_terapeuta BIGINT,
   IN p_descripcion VARCHAR(300),
   IN p_indicador VARCHAR(150),
   IN p_valor_inicial NUMERIC(8,2),
   IN p_valor_meta NUMERIC(8,2),
   IN p_fecha_objetivo DATE
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_estado    VARCHAR(20);
    v_terapeuta BIGINT;
BEGIN
    SELECT pl.estado, a.id_terapeuta INTO v_estado, v_terapeuta
      FROM planes_terapeuticos pl
      INNER JOIN asignaciones a ON a.id_asignacion = pl.id_asignacion
     WHERE pl.id_plan = p_id_plan;

    IF v_estado IS NULL THEN
        RAISE EXCEPTION 'El plan no existe';
    END IF;

    IF v_terapeuta <> p_id_terapeuta THEN
        RAISE EXCEPTION 'Solo el terapeuta asignado puede agregar objetivos';
    END IF;

    IF v_estado = 'cerrado' THEN
        RAISE EXCEPTION 'El plan está cerrado y no se le pueden agregar objetivos';
    END IF;

    IF p_valor_inicial < 0 OR p_valor_meta < 0 THEN
        RAISE EXCEPTION 'Los valores del indicador no pueden ser negativos';
    END IF;

    IF p_valor_meta = p_valor_inicial THEN
        RAISE EXCEPTION 'La meta debe ser distinta del valor inicial';
    END IF;

    IF p_fecha_objetivo <= CURRENT_DATE THEN
        RAISE EXCEPTION 'La fecha objetivo debe ser posterior a hoy';
    END IF;

    INSERT INTO objetivos (id_plan, descripcion, indicador, valor_inicial, valor_meta, fecha_objetivo)
    VALUES (p_id_plan, p_descripcion, p_indicador, p_valor_inicial, p_valor_meta, p_fecha_objetivo);
END;
$$;

-- Edicion de un objetivo abierto (el valor inicial no cambia)
CREATE PROCEDURE sp_actualizaobjetivo(
   IN p_id_objetivo BIGINT,
   IN p_id_terapeuta BIGINT,
   IN p_descripcion VARCHAR(300),
   IN p_indicador VARCHAR(150),
   IN p_valor_meta NUMERIC(8,2),
   IN p_fecha_objetivo DATE
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_estado      VARCHAR(20);
    v_estado_plan VARCHAR(20);
    v_terapeuta   BIGINT;
    v_inicial     NUMERIC(8,2);
BEGIN
    SELECT o.estado, pl.estado, a.id_terapeuta, o.valor_inicial
      INTO v_estado, v_estado_plan, v_terapeuta, v_inicial
      FROM objetivos o
      INNER JOIN planes_terapeuticos pl ON pl.id_plan = o.id_plan
      INNER JOIN asignaciones a         ON a.id_asignacion = pl.id_asignacion
     WHERE o.id_objetivo = p_id_objetivo;

    IF v_estado IS NULL THEN
        RAISE EXCEPTION 'El objetivo no existe';
    END IF;

    IF v_terapeuta <> p_id_terapeuta THEN
        RAISE EXCEPTION 'Solo el terapeuta asignado puede modificar el objetivo';
    END IF;

    IF v_estado_plan = 'cerrado' THEN
        RAISE EXCEPTION 'El plan está cerrado y no se puede modificar';
    END IF;

    IF v_estado IN ('logrado', 'descartado') THEN
        RAISE EXCEPTION 'El objetivo ya está % y no se puede modificar', v_estado;
    END IF;

    IF p_valor_meta < 0 THEN
        RAISE EXCEPTION 'La meta no puede ser negativa';
    END IF;

    IF p_valor_meta = v_inicial THEN
        RAISE EXCEPTION 'La meta debe ser distinta del valor inicial';
    END IF;

    UPDATE objetivos SET
         descripcion = p_descripcion,
         indicador = p_indicador,
         valor_meta = p_valor_meta,
         fecha_objetivo = p_fecha_objetivo
     WHERE id_objetivo = p_id_objetivo;
END;
$$;

-- Baja logica del objetivo
CREATE PROCEDURE sp_descartaobjetivo(
   IN p_id_objetivo BIGINT,
   IN p_id_terapeuta BIGINT
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_estado      VARCHAR(20);
    v_estado_plan VARCHAR(20);
    v_terapeuta   BIGINT;
BEGIN
    SELECT o.estado, pl.estado, a.id_terapeuta INTO v_estado, v_estado_plan, v_terapeuta
      FROM objetivos o
      INNER JOIN planes_terapeuticos pl ON pl.id_plan = o.id_plan
      INNER JOIN asignaciones a         ON a.id_asignacion = pl.id_asignacion
     WHERE o.id_objetivo = p_id_objetivo;

    IF v_estado IS NULL THEN
        RAISE EXCEPTION 'El objetivo no existe';
    END IF;

    IF v_terapeuta <> p_id_terapeuta THEN
        RAISE EXCEPTION 'Solo el terapeuta asignado puede descartar el objetivo';
    END IF;

    IF v_estado_plan = 'cerrado' THEN
        RAISE EXCEPTION 'El plan está cerrado y no se puede modificar';
    END IF;

    IF v_estado IN ('logrado', 'descartado') THEN
        RAISE EXCEPTION 'El objetivo ya está %', v_estado;
    END IF;

    UPDATE objetivos SET
         estado = 'descartado',
         fecha_actualizacion = CURRENT_TIMESTAMP
     WHERE id_objetivo = p_id_objetivo;
END;
$$;


-- ------------------------------------------------------------
-- Lectura de vistas, catalogos y funciones
-- ------------------------------------------------------------

-- Indicadores (v_indicadores)
CREATE PROCEDURE sp_obtenerindicadores(
   OUT p_indicadores REFCURSOR
)
LANGUAGE plpgsql
AS $$
BEGIN
    p_indicadores := 'cursor_indicadores';

    OPEN p_indicadores FOR
      SELECT pacientes_activos, terapeutas_activos, sesiones_hoy,
             sesiones_semana, sesiones_sin_cerrar
      FROM v_indicadores;
END;
$$;

-- Terapeutas (v_terapeutas), p_estado NULL = todos
CREATE PROCEDURE sp_obtenerterapeutas(
   IN p_estado VARCHAR(20),
   OUT p_terapeutas REFCURSOR
)
LANGUAGE plpgsql
AS $$
BEGIN
    p_terapeutas := 'cursor_terapeutas';

    OPEN p_terapeutas FOR
      SELECT id_terapeuta, nombres, apellidos, cedula_profesional, email, telefono,
             area, estado, pacientes_activos, estado_texto, nombre_completo
      FROM v_terapeutas
      WHERE p_estado IS NULL OR estado = p_estado;
END;
$$;

-- Pacientes activos de un terapeuta
CREATE PROCEDURE sp_pacientesterapeuta(
   IN p_id_terapeuta BIGINT,
   OUT p_pacientes REFCURSOR
)
LANGUAGE plpgsql
AS $$
BEGIN
    p_pacientes := 'cursor_pacientes_terapeuta';

    OPEN p_pacientes FOR
      SELECT id_paciente, codigo_paciente, paciente, desde, sesiones_cerradas,
             ultima_sesion, id_terapeuta
      FROM v_pacientes_terapeuta
      WHERE id_terapeuta = p_id_terapeuta;
END;
$$;

-- Historial de sesiones de un paciente
CREATE PROCEDURE sp_sesionespaciente(
   IN p_id_paciente BIGINT,
   OUT p_historial REFCURSOR
)
LANGUAGE plpgsql
AS $$
BEGIN
    p_historial := 'cursor_historial';

    OPEN p_historial FOR
      SELECT id_sesion, numero_sesion, fecha, modalidad, estado, terapeuta,
             estado_texto, id_paciente
      FROM v_sesiones_paciente
      WHERE id_paciente = p_id_paciente;
END;
$$;

-- Catalogos para los <select>
CREATE PROCEDURE sp_obtenerareas(
   OUT p_areas REFCURSOR
)
LANGUAGE plpgsql
AS $$
BEGIN
    p_areas := 'cursor_areas';

    OPEN p_areas FOR
      SELECT id_area, nombre FROM areas ORDER BY nombre;
END;
$$;

CREATE PROCEDURE sp_obtenermodalidades(
   OUT p_modalidades REFCURSOR
)
LANGUAGE plpgsql
AS $$
BEGIN
    p_modalidades := 'cursor_modalidades';

    OPEN p_modalidades FOR
      SELECT valor, texto FROM modalidades ORDER BY texto;
END;
$$;

CREATE PROCEDURE sp_obtenerestadossesion(
   OUT p_estados REFCURSOR
)
LANGUAGE plpgsql
AS $$
BEGIN
    p_estados := 'cursor_estados_sesion';

    OPEN p_estados FOR
      SELECT valor, texto FROM estados_sesion ORDER BY texto;
END;
$$;

CREATE PROCEDURE sp_obtenerestadosplan(
   OUT p_estados REFCURSOR
)
LANGUAGE plpgsql
AS $$
BEGIN
    p_estados := 'cursor_estados_plan';

    OPEN p_estados FOR
      SELECT valor, texto FROM estados_plan ORDER BY texto;
END;
$$;

-- Enfoques ya usados en los planes
CREATE PROCEDURE sp_obtenerenfoques(
   OUT p_enfoques REFCURSOR
)
LANGUAGE plpgsql
AS $$
BEGIN
    p_enfoques := 'cursor_enfoques';

    OPEN p_enfoques FOR
      SELECT DISTINCT enfoque FROM planes_terapeuticos
      WHERE enfoque IS NOT NULL
      ORDER BY enfoque;
END;
$$;

CREATE PROCEDURE sp_obtenerroles(
   OUT p_roles REFCURSOR
)
LANGUAGE plpgsql
AS $$
BEGIN
    p_roles := 'cursor_roles';

    OPEN p_roles FOR
      SELECT id_rol, nombre, descripcion FROM roles ORDER BY id_rol;
END;
$$;

-- Funciones de 06_funciones.sql leidas desde un SP
CREATE PROCEDURE sp_avanceobjetivos(
   IN p_id_paciente BIGINT,
   OUT p_avance REFCURSOR
)
LANGUAGE plpgsql
AS $$
BEGIN
    p_avance := 'cursor_avance';

    OPEN p_avance FOR
      SELECT id_objetivo, descripcion, indicador, valor_inicial, valor_meta,
             valor_actual, porcentaje, estado
      FROM fn_avanceobjetivos(p_id_paciente);
END;
$$;

CREATE PROCEDURE sp_adherenciapaciente(
   IN p_id_paciente BIGINT,
   OUT p_adherencia REFCURSOR
)
LANGUAGE plpgsql
AS $$
BEGIN
    p_adherencia := 'cursor_adherencia';

    OPEN p_adherencia FOR
      SELECT programadas, asistidas, canceladas, no_asistio, adherencia
      FROM fn_adherenciapaciente(p_id_paciente);
END;
$$;

CREATE PROCEDURE sp_sesionespormes(
   IN p_anio INTEGER,
   OUT p_meses REFCURSOR
)
LANGUAGE plpgsql
AS $$
BEGIN
    p_meses := 'cursor_meses';

    OPEN p_meses FOR
      SELECT mes, cerradas, no_asistio, canceladas
      FROM fn_sesionespormes(p_anio);
END;
$$;

-- Pagina de consultas: solo abre vistas de la lista
CREATE PROCEDURE sp_consultavista(
   IN p_vista VARCHAR(50),
   OUT p_consulta REFCURSOR
)
LANGUAGE plpgsql
AS $$
BEGIN
    p_consulta := 'cursor_consulta';

    IF p_vista NOT IN ('v_sesiones_detalle', 'v_pacientes_caso', 'v_carga_terapeutas', 'v_sin_pareja',
                       'v_sesiones_mes_terapeuta', 'v_intervalo_sesiones', 'v_resumen_areas',
                       'v_pacientes_sobre_promedio', 'v_terapeutas_sin_sesiones_mes',
                       'v_adherencia_terapeuta', 'v_ranking_terapeutas', 'v_evolucion_objetivos',
                       'v_sesiones_mensuales') THEN
        RAISE EXCEPTION 'La consulta % no existe', p_vista;
    END IF;

    IF p_vista = 'v_sesiones_detalle' THEN
        OPEN p_consulta FOR SELECT * FROM v_sesiones_detalle;
    END IF;
    IF p_vista = 'v_pacientes_caso' THEN
        OPEN p_consulta FOR SELECT * FROM v_pacientes_caso;
    END IF;
    IF p_vista = 'v_carga_terapeutas' THEN
        OPEN p_consulta FOR SELECT * FROM v_carga_terapeutas;
    END IF;
    IF p_vista = 'v_sin_pareja' THEN
        OPEN p_consulta FOR SELECT * FROM v_sin_pareja;
    END IF;
    IF p_vista = 'v_sesiones_mes_terapeuta' THEN
        OPEN p_consulta FOR SELECT * FROM v_sesiones_mes_terapeuta;
    END IF;
    IF p_vista = 'v_intervalo_sesiones' THEN
        OPEN p_consulta FOR SELECT * FROM v_intervalo_sesiones;
    END IF;
    IF p_vista = 'v_resumen_areas' THEN
        OPEN p_consulta FOR SELECT * FROM v_resumen_areas;
    END IF;
    IF p_vista = 'v_pacientes_sobre_promedio' THEN
        OPEN p_consulta FOR SELECT * FROM v_pacientes_sobre_promedio;
    END IF;
    IF p_vista = 'v_terapeutas_sin_sesiones_mes' THEN
        OPEN p_consulta FOR SELECT * FROM v_terapeutas_sin_sesiones_mes;
    END IF;
    IF p_vista = 'v_adherencia_terapeuta' THEN
        OPEN p_consulta FOR SELECT * FROM v_adherencia_terapeuta;
    END IF;
    IF p_vista = 'v_ranking_terapeutas' THEN
        OPEN p_consulta FOR SELECT * FROM v_ranking_terapeutas;
    END IF;
    IF p_vista = 'v_evolucion_objetivos' THEN
        OPEN p_consulta FOR SELECT * FROM v_evolucion_objetivos;
    END IF;
    IF p_vista = 'v_sesiones_mensuales' THEN
        OPEN p_consulta FOR SELECT * FROM v_sesiones_mensuales;
    END IF;
END;
$$;


-- ------------------------------------------------------------
-- Reportes con tablas temporales
-- ------------------------------------------------------------

-- Ranking por sesiones cerradas en 90 dias (RANK)
CREATE PROCEDURE sp_rankingterapeutas(
   OUT p_ranking REFCURSOR
)
LANGUAGE plpgsql
AS $$
BEGIN
    p_ranking := 'cursor_ranking';

    CREATE TEMP TABLE tmp_carga_terapeutas ON COMMIT DROP AS
      SELECT t.nombres || ' ' || t.apellidos AS terapeuta,
             ar.nombre AS area,
             (SELECT COUNT(*) FROM asignaciones a
               WHERE a.id_terapeuta = t.id_terapeuta AND a.estado = 'activa')::INTEGER AS casos,
             (SELECT COUNT(*) FROM sesiones s
               INNER JOIN asignaciones a ON a.id_asignacion = s.id_asignacion
               WHERE a.id_terapeuta = t.id_terapeuta AND s.estado = 'cerrada'
                 AND s.fecha_hora >= CURRENT_DATE - 90)::INTEGER AS cerradas,
             (SELECT COUNT(*) FROM objetivos o
               INNER JOIN planes_terapeuticos pl ON pl.id_plan = o.id_plan
               INNER JOIN asignaciones a         ON a.id_asignacion = pl.id_asignacion
               WHERE a.id_terapeuta = t.id_terapeuta AND o.estado = 'logrado')::INTEGER AS logrados
      FROM terapeutas t
      INNER JOIN areas ar ON ar.id_area = t.id_area
      WHERE t.estado = 'activo';

    OPEN p_ranking FOR
      SELECT RANK() OVER (ORDER BY cerradas DESC) AS lugar,
             terapeuta, area, casos, cerradas, logrados
      FROM tmp_carga_terapeutas
      ORDER BY lugar, terapeuta;
END;
$$;

-- Avance por enfoque, solo con consentimiento y grupos de 3 o mas
CREATE PROCEDURE sp_reporteanonimizado(
   OUT p_reporte REFCURSOR
)
LANGUAGE plpgsql
AS $$
BEGIN
    p_reporte := 'cursor_anonimizado';

    CREATE TEMP TABLE tmp_consentidos ON COMMIT DROP AS
      SELECT c.id_paciente
      FROM consentimientos c
      WHERE c.acepta_uso_anonimizado = true
        AND c.id_consentimiento = (SELECT MAX(c2.id_consentimiento) FROM consentimientos c2
                                    WHERE c2.id_paciente = c.id_paciente);

    CREATE TEMP TABLE tmp_objetivos_anonimos ON COMMIT DROP AS
      SELECT COALESCE(pl.enfoque, 'Sin enfoque') AS enfoque,
             a.id_paciente,
             o.estado,
             ROUND((COALESCE(o.valor_actual, o.valor_inicial) - o.valor_inicial) * 100.0
                   / (o.valor_meta - o.valor_inicial), 1) AS porcentaje
      FROM objetivos o
      INNER JOIN planes_terapeuticos pl ON pl.id_plan = o.id_plan
      INNER JOIN asignaciones a         ON a.id_asignacion = pl.id_asignacion
      INNER JOIN tmp_consentidos c      ON c.id_paciente = a.id_paciente
      WHERE o.estado <> 'descartado';

    OPEN p_reporte FOR
      SELECT x.enfoque,
             COUNT(DISTINCT x.id_paciente)::INTEGER AS pacientes,
             COUNT(*)::INTEGER AS objetivos,
             (SELECT COUNT(*) FROM tmp_objetivos_anonimos y
               WHERE y.enfoque = x.enfoque AND y.estado = 'logrado')::INTEGER AS logrados,
             ROUND(AVG(x.porcentaje), 1)::FLOAT AS avance_promedio
      FROM tmp_objetivos_anonimos x
      GROUP BY x.enfoque
      HAVING COUNT(DISTINCT x.id_paciente) >= 3
      ORDER BY pacientes DESC, x.enfoque;
END;
$$;


-- ------------------------------------------------------------
-- Actividades, acuerdos y nota de la sesion
-- ------------------------------------------------------------

-- Actividad de una sesion en curso
CREATE PROCEDURE sp_insertaactividad(
   IN p_id_sesion BIGINT,
   IN p_id_terapeuta BIGINT,
   IN p_id_objetivo BIGINT,
   IN p_descripcion VARCHAR(300)
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_terapeuta BIGINT;
    v_estado    VARCHAR(20);
    v_caso      BIGINT;
    v_caso_obj  BIGINT;
BEGIN
    SELECT a.id_terapeuta, s.estado, s.id_asignacion INTO v_terapeuta, v_estado, v_caso
      FROM sesiones s
      INNER JOIN asignaciones a ON a.id_asignacion = s.id_asignacion
     WHERE s.id_sesion = p_id_sesion;

    IF v_estado IS NULL THEN
        RAISE EXCEPTION 'No existe la sesión %', p_id_sesion;
    END IF;

    IF v_terapeuta <> p_id_terapeuta THEN
        RAISE EXCEPTION 'Solo el terapeuta asignado puede registrar actividades';
    END IF;

    IF v_estado <> 'en_curso' THEN
        RAISE EXCEPTION 'Las actividades se registran mientras la sesión está en curso';
    END IF;

    IF p_id_objetivo IS NOT NULL THEN
        SELECT pl.id_asignacion INTO v_caso_obj
          FROM objetivos o
          INNER JOIN planes_terapeuticos pl ON pl.id_plan = o.id_plan
         WHERE o.id_objetivo = p_id_objetivo;

        IF v_caso_obj IS NULL OR v_caso_obj <> v_caso THEN
            RAISE EXCEPTION 'El objetivo no pertenece al plan de este paciente';
        END IF;
    END IF;

    INSERT INTO actividades_sesion (id_sesion, id_objetivo, descripcion)
    VALUES (p_id_sesion, p_id_objetivo, p_descripcion);
END;
$$;

-- Actividades de una sesion
CREATE PROCEDURE sp_obteneractividades(
   IN p_id_sesion BIGINT,
   OUT p_actividades REFCURSOR
)
LANGUAGE plpgsql
AS $$
BEGIN
    p_actividades := 'cursor_actividades';

    OPEN p_actividades FOR
      SELECT ac.id_actividad, ac.descripcion, o.indicador,
             to_char(ac.fecha_registro, 'DD/MM/YYYY HH24:MI'), ac.id_objetivo
      FROM actividades_sesion ac
      LEFT JOIN objetivos o ON o.id_objetivo = ac.id_objetivo
      WHERE ac.id_sesion = p_id_sesion
      ORDER BY ac.id_actividad;
END;
$$;

-- Acuerdo de una sesion en curso
CREATE PROCEDURE sp_insertaacuerdo(
   IN p_id_sesion BIGINT,
   IN p_id_terapeuta BIGINT,
   IN p_descripcion VARCHAR(300),
   IN p_fecha_limite DATE
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_terapeuta BIGINT;
    v_estado    VARCHAR(20);
BEGIN
    SELECT a.id_terapeuta, s.estado INTO v_terapeuta, v_estado
      FROM sesiones s
      INNER JOIN asignaciones a ON a.id_asignacion = s.id_asignacion
     WHERE s.id_sesion = p_id_sesion;

    IF v_estado IS NULL THEN
        RAISE EXCEPTION 'No existe la sesión %', p_id_sesion;
    END IF;

    IF v_terapeuta <> p_id_terapeuta THEN
        RAISE EXCEPTION 'Solo el terapeuta asignado puede registrar acuerdos';
    END IF;

    IF v_estado <> 'en_curso' THEN
        RAISE EXCEPTION 'Los acuerdos se registran mientras la sesión está en curso';
    END IF;

    IF p_fecha_limite < CURRENT_DATE THEN
        RAISE EXCEPTION 'La fecha límite no puede estar en el pasado';
    END IF;

    INSERT INTO acuerdos (id_sesion, descripcion, fecha_limite)
    VALUES (p_id_sesion, p_descripcion, p_fecha_limite);
END;
$$;

-- Acuerdos de un paciente (p_id_sesion NULL = todos)
CREATE PROCEDURE sp_obteneracuerdos(
   IN p_id_paciente BIGINT,
   IN p_id_sesion BIGINT,
   OUT p_acuerdos REFCURSOR
)
LANGUAGE plpgsql
AS $$
BEGIN
    p_acuerdos := 'cursor_acuerdos';

    OPEN p_acuerdos FOR
      SELECT ac.id_acuerdo, ac.descripcion, to_char(ac.fecha_limite, 'DD/MM/YYYY'),
             ac.estado, e.texto, s.numero_sesion, s.id_sesion,
             ac.estado = 'pendiente' AND ac.fecha_limite < CURRENT_DATE
      FROM acuerdos ac
      INNER JOIN sesiones s        ON s.id_sesion = ac.id_sesion
      INNER JOIN asignaciones a    ON a.id_asignacion = s.id_asignacion
      INNER JOIN estados_acuerdo e ON e.valor = ac.estado
      WHERE a.id_paciente = p_id_paciente
        AND (p_id_sesion IS NULL OR ac.id_sesion = p_id_sesion)
      ORDER BY ac.estado DESC, ac.fecha_limite, ac.id_acuerdo;
END;
$$;

-- Acuerdo cumplido o cancelado
CREATE PROCEDURE sp_cambiaestadoacuerdo(
   IN p_id_acuerdo BIGINT,
   IN p_id_terapeuta BIGINT,
   IN p_estado VARCHAR(20)
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_terapeuta BIGINT;
    v_estado    VARCHAR(20);
BEGIN
    SELECT a.id_terapeuta, ac.estado INTO v_terapeuta, v_estado
      FROM acuerdos ac
      INNER JOIN sesiones s     ON s.id_sesion = ac.id_sesion
      INNER JOIN asignaciones a ON a.id_asignacion = s.id_asignacion
     WHERE ac.id_acuerdo = p_id_acuerdo
       AND a.estado = 'activa';

    IF v_estado IS NULL THEN
        RAISE EXCEPTION 'El acuerdo no existe o su caso ya no está activo';
    END IF;

    IF v_terapeuta <> p_id_terapeuta THEN
        RAISE EXCEPTION 'Solo el terapeuta asignado puede cambiar el acuerdo';
    END IF;

    IF v_estado <> 'pendiente' THEN
        RAISE EXCEPTION 'Solo se cambia un acuerdo pendiente';
    END IF;

    IF p_estado NOT IN ('cumplido', 'cancelado') THEN
        RAISE EXCEPTION 'Estado no válido para el acuerdo';
    END IF;

    UPDATE acuerdos SET estado = p_estado WHERE id_acuerdo = p_id_acuerdo;
END;
$$;

-- Observaciones y proxima accion de la sesion
CREATE PROCEDURE sp_actualizanotasesion(
   IN p_id_sesion BIGINT,
   IN p_id_terapeuta BIGINT,
   IN p_observaciones TEXT,
   IN p_proxima_accion VARCHAR(300)
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_terapeuta BIGINT;
    v_estado    VARCHAR(20);
BEGIN
    SELECT a.id_terapeuta, s.estado INTO v_terapeuta, v_estado
      FROM sesiones s
      INNER JOIN asignaciones a ON a.id_asignacion = s.id_asignacion
     WHERE s.id_sesion = p_id_sesion;

    IF v_estado IS NULL THEN
        RAISE EXCEPTION 'No existe la sesión %', p_id_sesion;
    END IF;

    IF v_terapeuta <> p_id_terapeuta THEN
        RAISE EXCEPTION 'Solo el terapeuta asignado puede escribir la nota';
    END IF;

    IF v_estado <> 'en_curso' THEN
        RAISE EXCEPTION 'La nota se escribe mientras la sesión está en curso';
    END IF;

    UPDATE sesiones SET
         observaciones = p_observaciones,
         proxima_accion = p_proxima_accion
     WHERE id_sesion = p_id_sesion;
END;
$$;


-- ------------------------------------------------------------
-- Usuarios
-- ------------------------------------------------------------

-- Lista de usuarios
CREATE PROCEDURE sp_obtenerusuarios(
   OUT p_usuarios REFCURSOR
)
LANGUAGE plpgsql
AS $$
BEGIN
    p_usuarios := 'cursor_usuarios';

    OPEN p_usuarios FOR
      SELECT u.id_usuario, u.usuario, r.nombre,
             t.nombres || ' ' || t.apellidos, u.activo,
             to_char(u.ultimo_acceso, 'DD/MM/YYYY HH24:MI'),
             to_char(u.fecha_registro, 'DD/MM/YYYY'), u.id_terapeuta
      FROM usuarios u
      INNER JOIN roles r     ON r.id_rol = u.id_rol
      LEFT JOIN terapeutas t ON t.id_terapeuta = u.id_terapeuta
      ORDER BY u.id_usuario;
END;
$$;

-- Terapeutas activos sin usuario
CREATE PROCEDURE sp_terapeutassinusuario(
   OUT p_terapeutas REFCURSOR
)
LANGUAGE plpgsql
AS $$
BEGIN
    p_terapeutas := 'cursor_sin_usuario';

    OPEN p_terapeutas FOR
      SELECT t.id_terapeuta, t.nombres || ' ' || t.apellidos
      FROM terapeutas t
      LEFT JOIN usuarios u ON u.id_terapeuta = t.id_terapeuta
      WHERE u.id_usuario IS NULL
        AND t.estado = 'activo'
      ORDER BY t.apellidos;
END;
$$;

-- Alta de usuario (recibe el hash)
CREATE PROCEDURE sp_insertausuario(
   IN p_usuario VARCHAR(50),
   IN p_hash VARCHAR(255),
   IN p_id_rol BIGINT,
   IN p_id_terapeuta BIGINT
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_repetidos BIGINT;
    v_rol       VARCHAR(30);
    v_estado    VARCHAR(20);
BEGIN
    SELECT COUNT(*) INTO v_repetidos FROM usuarios WHERE lower(usuario) = lower(p_usuario);

    IF v_repetidos > 0 THEN
        RAISE EXCEPTION 'Ya existe el usuario %', p_usuario;
    END IF;

    SELECT nombre INTO v_rol FROM roles WHERE id_rol = p_id_rol;

    IF v_rol IS NULL THEN
        RAISE EXCEPTION 'El rol no existe';
    END IF;

    IF v_rol = 'terapeuta' AND p_id_terapeuta IS NULL THEN
        RAISE EXCEPTION 'Un usuario con rol terapeuta debe ligarse a un terapeuta';
    END IF;

    IF v_rol <> 'terapeuta' AND p_id_terapeuta IS NOT NULL THEN
        RAISE EXCEPTION 'Solo los usuarios con rol terapeuta se ligan a un terapeuta';
    END IF;

    IF p_id_terapeuta IS NOT NULL THEN
        SELECT estado INTO v_estado FROM terapeutas WHERE id_terapeuta = p_id_terapeuta;

        IF v_estado IS NULL OR v_estado <> 'activo' THEN
            RAISE EXCEPTION 'El terapeuta no está activo';
        END IF;

        SELECT COUNT(*) INTO v_repetidos FROM usuarios WHERE id_terapeuta = p_id_terapeuta;

        IF v_repetidos > 0 THEN
            RAISE EXCEPTION 'Ese terapeuta ya tiene usuario';
        END IF;
    END IF;

    INSERT INTO usuarios (usuario, contrasena_hash, id_rol, id_terapeuta)
    VALUES (p_usuario, p_hash, p_id_rol, p_id_terapeuta);
END;
$$;

-- Activa o desactiva un usuario
CREATE PROCEDURE sp_cambiaestadousuario(
   IN p_id_usuario BIGINT,
   IN p_activo BOOLEAN,
   IN p_id_admin BIGINT
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_usuario  VARCHAR(50);
    v_estado   VARCHAR(20);
BEGIN
    SELECT u.usuario, t.estado INTO v_usuario, v_estado
      FROM usuarios u
      LEFT JOIN terapeutas t ON t.id_terapeuta = u.id_terapeuta
     WHERE u.id_usuario = p_id_usuario;

    IF v_usuario IS NULL THEN
        RAISE EXCEPTION 'No existe el usuario %', p_id_usuario;
    END IF;

    IF p_id_usuario = p_id_admin AND p_activo = false THEN
        RAISE EXCEPTION 'No puedes desactivar tu propio usuario';
    END IF;

    IF p_activo = true AND v_estado = 'inactivo' THEN
        RAISE EXCEPTION 'El terapeuta de este usuario está dado de baja';
    END IF;

    UPDATE usuarios SET activo = p_activo WHERE id_usuario = p_id_usuario;
END;
$$;

-- Cambio de contrasena (recibe el hash)
CREATE PROCEDURE sp_cambiacontrasena(
   IN p_id_usuario BIGINT,
   IN p_hash VARCHAR(255)
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_usuario VARCHAR(50);
BEGIN
    SELECT usuario INTO v_usuario FROM usuarios WHERE id_usuario = p_id_usuario;

    IF v_usuario IS NULL THEN
        RAISE EXCEPTION 'No existe el usuario %', p_id_usuario;
    END IF;

    UPDATE usuarios SET contrasena_hash = p_hash WHERE id_usuario = p_id_usuario;
END;
$$;


-- ------------------------------------------------------------
-- Consentimientos y asignaciones
-- ------------------------------------------------------------

-- Nuevo consentimiento de uso anonimizado (no edita el anterior)
CREATE PROCEDURE sp_actualizaconsentimiento(
   IN p_id_paciente BIGINT,
   IN p_acepta_anonimizado BOOLEAN
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_estado VARCHAR(20);
BEGIN
    SELECT estado INTO v_estado FROM pacientes WHERE id_paciente = p_id_paciente;

    IF v_estado IS NULL OR v_estado <> 'activo' THEN
        RAISE EXCEPTION 'Solo se actualiza el consentimiento de un paciente activo';
    END IF;

    INSERT INTO consentimientos (id_paciente, acepta_tratamiento, acepta_uso_anonimizado)
    VALUES (p_id_paciente, true, p_acepta_anonimizado);
END;
$$;

-- Cierra el caso activo y abre uno con otro terapeuta
CREATE PROCEDURE sp_reasignaterapeuta(
   IN p_id_paciente BIGINT,
   IN p_id_terapeuta BIGINT,
   IN p_motivo VARCHAR(200)
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_paciente  VARCHAR(20);
    v_terapeuta VARCHAR(20);
    v_caso      BIGINT;
    v_actual    BIGINT;
BEGIN
    SELECT estado INTO v_paciente FROM pacientes WHERE id_paciente = p_id_paciente;

    IF v_paciente IS NULL OR v_paciente <> 'activo' THEN
        RAISE EXCEPTION 'Solo se reasignan pacientes activos';
    END IF;

    SELECT estado INTO v_terapeuta FROM terapeutas WHERE id_terapeuta = p_id_terapeuta;

    IF v_terapeuta IS NULL OR v_terapeuta <> 'activo' THEN
        RAISE EXCEPTION 'El terapeuta elegido no está activo';
    END IF;

    IF p_motivo IS NULL OR p_motivo = '' THEN
        RAISE EXCEPTION 'Escribe el motivo del cambio';
    END IF;

    SELECT id_asignacion, id_terapeuta INTO v_caso, v_actual
      FROM asignaciones
     WHERE id_paciente = p_id_paciente AND estado = 'activa';

    IF v_actual = p_id_terapeuta THEN
        RAISE EXCEPTION 'El paciente ya está con ese terapeuta';
    END IF;

    IF v_caso IS NOT NULL THEN
        UPDATE sesiones SET estado = 'cancelada'
         WHERE id_asignacion = v_caso
           AND fecha_hora > CURRENT_TIMESTAMP
           AND estado IN ('programada', 'confirmada');

        UPDATE asignaciones SET
             estado = 'finalizada',
             fecha_fin = CURRENT_DATE
         WHERE id_asignacion = v_caso;
    END IF;

    INSERT INTO asignaciones (id_paciente, id_terapeuta, motivo)
    VALUES (p_id_paciente, p_id_terapeuta, p_motivo);
END;
$$;


-- ------------------------------------------------------------
-- Auditoria
-- ------------------------------------------------------------

-- Ultimos 200 cambios registrados por los triggers
CREATE PROCEDURE sp_obtenerauditoria(
   IN p_tabla VARCHAR(50),
   OUT p_auditoria REFCURSOR
)
LANGUAGE plpgsql
AS $$
BEGIN
    p_auditoria := 'cursor_auditoria';

    OPEN p_auditoria FOR
      SELECT id_auditoria, to_char(fecha, 'DD/MM/YYYY HH24:MI:SS'), tabla, operacion,
             usuario_bd, datos_anteriores, datos_nuevos
      FROM auditoria
      WHERE p_tabla IS NULL OR tabla = p_tabla
      ORDER BY id_auditoria DESC
      LIMIT 200;
END;
$$;


-- ------------------------------------------------------------
-- ETL de cuestionarios
-- ------------------------------------------------------------

-- Pacientes que aceptan el uso anonimizado
CREATE PROCEDURE sp_pacientesconsentidos(
   OUT p_pacientes REFCURSOR
)
LANGUAGE plpgsql
AS $$
BEGIN
    p_pacientes := 'cursor_consentidos';

    OPEN p_pacientes FOR
      SELECT c.id_paciente
      FROM consentimientos c
      WHERE c.acepta_uso_anonimizado = true
        AND c.id_consentimiento = (SELECT MAX(c2.id_consentimiento) FROM consentimientos c2
                                    WHERE c2.id_paciente = c.id_paciente)
      ORDER BY c.id_paciente;
END;
$$;

-- Borra la carga anterior
CREATE PROCEDURE sp_limpiaindicadoresetl()
LANGUAGE plpgsql
AS $$
BEGIN
    DELETE FROM indicadores_etl;
END;
$$;

-- Carga un indicador (grupos de 3 pacientes o mas)
CREATE PROCEDURE sp_cargaindicadoretl(
   IN p_clave VARCHAR(30),
   IN p_cuestionario VARCHAR(100),
   IN p_periodo VARCHAR(7),
   IN p_aplicaciones INTEGER,
   IN p_pacientes INTEGER,
   IN p_promedio NUMERIC(6,2),
   IN p_minimo INTEGER,
   IN p_maximo INTEGER,
   IN p_nivel_alto INTEGER
)
LANGUAGE plpgsql
AS $$
BEGIN
    IF p_aplicaciones <= 0 OR p_pacientes < 3 THEN
        RAISE EXCEPTION 'Indicador con menos de 3 pacientes para % %', p_clave, p_periodo;
    END IF;

    IF p_minimo > p_maximo OR p_promedio < p_minimo OR p_promedio > p_maximo THEN
        RAISE EXCEPTION 'Indicador inconsistente para % %', p_clave, p_periodo;
    END IF;

    INSERT INTO indicadores_etl (clave, cuestionario, periodo, aplicaciones, pacientes,
                                 promedio, minimo, maximo, nivel_alto)
    VALUES (p_clave, p_cuestionario, p_periodo, p_aplicaciones, p_pacientes,
            p_promedio, p_minimo, p_maximo, p_nivel_alto);
END;
$$;

-- Registro de cada corrida
CREATE PROCEDURE sp_registraejecucionetl(
   IN p_id_usuario BIGINT,
   IN p_leidos INTEGER,
   IN p_descartados INTEGER,
   IN p_cargados INTEGER,
   IN p_detalle VARCHAR(300)
)
LANGUAGE plpgsql
AS $$
BEGIN
    INSERT INTO ejecuciones_etl (id_usuario, leidos, descartados, cargados, detalle)
    VALUES (p_id_usuario, p_leidos, p_descartados, p_cargados, p_detalle);
END;
$$;

-- Indicadores cargados
CREATE PROCEDURE sp_obtenerindicadoresetl(
   OUT p_indicadores REFCURSOR
)
LANGUAGE plpgsql
AS $$
BEGIN
    p_indicadores := 'cursor_indicadores_etl';

    OPEN p_indicadores FOR
      SELECT clave, cuestionario, periodo, aplicaciones, pacientes, promedio,
             minimo, maximo, nivel_alto
      FROM indicadores_etl
      ORDER BY clave, periodo;
END;
$$;

-- Ultimas 5 corridas
CREATE PROCEDURE sp_obtenerejecucionesetl(
   OUT p_ejecuciones REFCURSOR
)
LANGUAGE plpgsql
AS $$
BEGIN
    p_ejecuciones := 'cursor_ejecuciones';

    OPEN p_ejecuciones FOR
      SELECT to_char(e.fecha, 'DD/MM/YYYY HH24:MI'), u.usuario,
             e.leidos, e.descartados, e.cargados, e.detalle
      FROM ejecuciones_etl e
      LEFT JOIN usuarios u ON u.id_usuario = e.id_usuario
      ORDER BY e.id_ejecucion DESC
      LIMIT 5;
END;
$$;


-- ------------------------------------------------------------
-- Reporte mensual
-- ------------------------------------------------------------

-- Totales del mes
CREATE PROCEDURE sp_resumenmes(
   IN p_anio INTEGER,
   IN p_mes INTEGER,
   OUT p_resumen REFCURSOR
)
LANGUAGE plpgsql
AS $$
BEGIN
    p_resumen := 'cursor_resumen_mes';

    OPEN p_resumen FOR
      SELECT m.nombre || ' ' || p_anio,
             (SELECT COUNT(*) FROM sesiones s
               WHERE EXTRACT(YEAR FROM s.fecha_hora) = p_anio
                 AND EXTRACT(MONTH FROM s.fecha_hora) = p_mes)::INTEGER,
             (SELECT COUNT(*) FROM sesiones s
               WHERE EXTRACT(YEAR FROM s.fecha_hora) = p_anio
                 AND EXTRACT(MONTH FROM s.fecha_hora) = p_mes AND s.estado = 'cerrada')::INTEGER,
             (SELECT COUNT(*) FROM sesiones s
               WHERE EXTRACT(YEAR FROM s.fecha_hora) = p_anio
                 AND EXTRACT(MONTH FROM s.fecha_hora) = p_mes AND s.estado = 'no_asistio')::INTEGER,
             (SELECT COUNT(*) FROM sesiones s
               WHERE EXTRACT(YEAR FROM s.fecha_hora) = p_anio
                 AND EXTRACT(MONTH FROM s.fecha_hora) = p_mes AND s.estado = 'cancelada')::INTEGER,
             (SELECT COUNT(DISTINCT a.id_paciente) FROM sesiones s
               INNER JOIN asignaciones a ON a.id_asignacion = s.id_asignacion
               WHERE EXTRACT(YEAR FROM s.fecha_hora) = p_anio
                 AND EXTRACT(MONTH FROM s.fecha_hora) = p_mes AND s.estado = 'cerrada')::INTEGER,
             (SELECT COUNT(*) FROM pacientes p
               WHERE EXTRACT(YEAR FROM p.fecha_registro) = p_anio
                 AND EXTRACT(MONTH FROM p.fecha_registro) = p_mes)::INTEGER,
             (SELECT COUNT(*) FROM objetivos o
               WHERE o.estado = 'logrado'
                 AND EXTRACT(YEAR FROM o.fecha_actualizacion) = p_anio
                 AND EXTRACT(MONTH FROM o.fecha_actualizacion) = p_mes)::INTEGER
      FROM meses m
      WHERE m.numero = p_mes;
END;
$$;

-- Sesiones del mes por terapeuta (tabla temporal)
CREATE PROCEDURE sp_reportemes(
   IN p_anio INTEGER,
   IN p_mes INTEGER,
   OUT p_reporte REFCURSOR
)
LANGUAGE plpgsql
AS $$
BEGIN
    p_reporte := 'cursor_reporte_mes';

    CREATE TEMP TABLE tmp_reporte_mes ON COMMIT DROP AS
      SELECT t.nombres || ' ' || t.apellidos AS terapeuta,
             ar.nombre AS area,
             (SELECT COUNT(*) FROM sesiones s
               INNER JOIN asignaciones a ON a.id_asignacion = s.id_asignacion
               WHERE a.id_terapeuta = t.id_terapeuta
                 AND EXTRACT(YEAR FROM s.fecha_hora) = p_anio
                 AND EXTRACT(MONTH FROM s.fecha_hora) = p_mes)::INTEGER AS sesiones,
             (SELECT COUNT(*) FROM sesiones s
               INNER JOIN asignaciones a ON a.id_asignacion = s.id_asignacion
               WHERE a.id_terapeuta = t.id_terapeuta AND s.estado = 'cerrada'
                 AND EXTRACT(YEAR FROM s.fecha_hora) = p_anio
                 AND EXTRACT(MONTH FROM s.fecha_hora) = p_mes)::INTEGER AS cerradas,
             (SELECT COUNT(*) FROM sesiones s
               INNER JOIN asignaciones a ON a.id_asignacion = s.id_asignacion
               WHERE a.id_terapeuta = t.id_terapeuta AND s.estado = 'no_asistio'
                 AND EXTRACT(YEAR FROM s.fecha_hora) = p_anio
                 AND EXTRACT(MONTH FROM s.fecha_hora) = p_mes)::INTEGER AS no_asistio,
             (SELECT COUNT(*) FROM sesiones s
               INNER JOIN asignaciones a ON a.id_asignacion = s.id_asignacion
               WHERE a.id_terapeuta = t.id_terapeuta AND s.estado = 'cancelada'
                 AND EXTRACT(YEAR FROM s.fecha_hora) = p_anio
                 AND EXTRACT(MONTH FROM s.fecha_hora) = p_mes)::INTEGER AS canceladas,
             (SELECT COUNT(*) FROM sesiones s
               INNER JOIN asignaciones a ON a.id_asignacion = s.id_asignacion
               WHERE a.id_terapeuta = t.id_terapeuta AND s.estado <> 'cancelada'
                 AND s.fecha_hora <= CURRENT_TIMESTAMP
                 AND EXTRACT(YEAR FROM s.fecha_hora) = p_anio
                 AND EXTRACT(MONTH FROM s.fecha_hora) = p_mes)::INTEGER AS programadas,
             NULL::NUMERIC(5,1) AS adherencia
      FROM terapeutas t
      INNER JOIN areas ar ON ar.id_area = t.id_area;

    DELETE FROM tmp_reporte_mes WHERE sesiones = 0;

    UPDATE tmp_reporte_mes
       SET adherencia = ROUND(cerradas * 100.0 / programadas, 1)
     WHERE programadas > 0;

    OPEN p_reporte FOR
      SELECT terapeuta, area, sesiones, cerradas, no_asistio, canceladas, adherencia::FLOAT
      FROM tmp_reporte_mes
      ORDER BY cerradas DESC, terapeuta;
END;
$$;
