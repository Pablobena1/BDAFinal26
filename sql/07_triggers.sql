-- ALMA: triggers

-- 1. Una sesion cerrada no se modifica (BEFORE UPDATE en sesiones)
CREATE FUNCTION fn_trg_bloqueo_sesion_cerrada()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF OLD.estado = 'cerrada' THEN
        RAISE EXCEPTION 'La sesión % está cerrada y no se puede modificar', OLD.id_sesion;
    END IF;
    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_bloqueo_sesion_cerrada
BEFORE UPDATE ON sesiones
FOR EACH ROW
EXECUTE FUNCTION fn_trg_bloqueo_sesion_cerrada();


-- 2. Sin avances en objetivos logrados o descartados ni en planes cerrados (BEFORE INSERT)
CREATE FUNCTION fn_trg_valida_avance()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_estado_objetivo VARCHAR(20);
    v_estado_plan     VARCHAR(20);
BEGIN
    SELECT o.estado, pl.estado INTO v_estado_objetivo, v_estado_plan
      FROM objetivos o
      INNER JOIN planes_terapeuticos pl ON pl.id_plan = o.id_plan
     WHERE o.id_objetivo = NEW.id_objetivo;

    IF v_estado_objetivo IN ('logrado', 'descartado') THEN
        RAISE EXCEPTION 'El objetivo ya está % y no recibe más avances', v_estado_objetivo;
    END IF;

    IF v_estado_plan = 'cerrado' THEN
        RAISE EXCEPTION 'El plan terapéutico está cerrado';
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_valida_avance
BEFORE INSERT ON avances_objetivo
FOR EACH ROW
EXECUTE FUNCTION fn_trg_valida_avance();


-- 3. Cada avance actualiza el objetivo y lo marca logrado al llegar a la meta (AFTER INSERT)
CREATE FUNCTION fn_trg_actualiza_objetivo()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_inicial NUMERIC(8,2);
    v_meta    NUMERIC(8,2);
    v_estado  VARCHAR(20);
BEGIN
    SELECT valor_inicial, valor_meta INTO v_inicial, v_meta
      FROM objetivos WHERE id_objetivo = NEW.id_objetivo;

    v_estado := 'en_progreso';

    IF v_meta > v_inicial AND NEW.valor_observado >= v_meta THEN
        v_estado := 'logrado';
    END IF;

    IF v_meta < v_inicial AND NEW.valor_observado <= v_meta THEN
        v_estado := 'logrado';
    END IF;

    UPDATE objetivos SET
         valor_actual = NEW.valor_observado,
         fecha_actualizacion = NEW.fecha,
         estado = v_estado
     WHERE id_objetivo = NEW.id_objetivo;

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_actualiza_objetivo
AFTER INSERT ON avances_objetivo
FOR EACH ROW
EXECUTE FUNCTION fn_trg_actualiza_objetivo();


-- 4. Al finalizar un caso se cierran sus planes (AFTER UPDATE en asignaciones)
CREATE FUNCTION fn_trg_cierra_planes()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF NEW.estado = 'finalizada' AND OLD.estado <> 'finalizada' THEN
        UPDATE planes_terapeuticos SET estado = 'cerrado'
         WHERE id_asignacion = NEW.id_asignacion
           AND estado <> 'cerrado';
    END IF;
    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_cierra_planes
AFTER UPDATE ON asignaciones
FOR EACH ROW
EXECUTE FUNCTION fn_trg_cierra_planes();


-- 5. Un LOGIN en la bitacora actualiza usuarios.ultimo_acceso (AFTER INSERT)
CREATE FUNCTION fn_trg_ultimo_acceso()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF NEW.operacion = 'LOGIN' THEN
        UPDATE usuarios SET ultimo_acceso = NEW.fecha
         WHERE id_usuario = NEW.id_usuario;
    END IF;
    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_ultimo_acceso
AFTER INSERT ON bitacora
FOR EACH ROW
EXECUTE FUNCTION fn_trg_ultimo_acceso();


-- 6. Auditoria de las entidades criticas: fila antes y despues como JSON, sin el hash
CREATE FUNCTION fn_trg_auditoria()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF TG_OP = 'INSERT' THEN
        INSERT INTO auditoria (tabla, operacion, datos_nuevos)
        VALUES (TG_TABLE_NAME, TG_OP, (to_jsonb(NEW) - 'contrasena_hash')::TEXT);
        RETURN NEW;
    END IF;

    IF TG_OP = 'UPDATE' THEN
        INSERT INTO auditoria (tabla, operacion, datos_anteriores, datos_nuevos)
        VALUES (TG_TABLE_NAME, TG_OP, (to_jsonb(OLD) - 'contrasena_hash')::TEXT,
                (to_jsonb(NEW) - 'contrasena_hash')::TEXT);
        RETURN NEW;
    END IF;

    INSERT INTO auditoria (tabla, operacion, datos_anteriores)
    VALUES (TG_TABLE_NAME, TG_OP, (to_jsonb(OLD) - 'contrasena_hash')::TEXT);
    RETURN OLD;
END;
$$;


-- Un trigger de auditoria por entidad critica
CREATE TRIGGER trg_auditoria_pacientes
AFTER INSERT OR UPDATE OR DELETE ON pacientes
FOR EACH ROW
EXECUTE FUNCTION fn_trg_auditoria();

CREATE TRIGGER trg_auditoria_terapeutas
AFTER INSERT OR UPDATE OR DELETE ON terapeutas
FOR EACH ROW
EXECUTE FUNCTION fn_trg_auditoria();

-- En usuarios solo se auditan las columnas de la cuenta (no ultimo_acceso)
CREATE TRIGGER trg_auditoria_usuarios
AFTER INSERT OR UPDATE OF usuario, contrasena_hash, id_rol, id_terapeuta, activo OR DELETE ON usuarios
FOR EACH ROW
EXECUTE FUNCTION fn_trg_auditoria();

CREATE TRIGGER trg_auditoria_consentimientos
AFTER INSERT OR UPDATE OR DELETE ON consentimientos
FOR EACH ROW
EXECUTE FUNCTION fn_trg_auditoria();

CREATE TRIGGER trg_auditoria_asignaciones
AFTER INSERT OR UPDATE OR DELETE ON asignaciones
FOR EACH ROW
EXECUTE FUNCTION fn_trg_auditoria();

CREATE TRIGGER trg_auditoria_planes
AFTER INSERT OR UPDATE OR DELETE ON planes_terapeuticos
FOR EACH ROW
EXECUTE FUNCTION fn_trg_auditoria();

CREATE TRIGGER trg_auditoria_objetivos
AFTER INSERT OR UPDATE OR DELETE ON objetivos
FOR EACH ROW
EXECUTE FUNCTION fn_trg_auditoria();

CREATE TRIGGER trg_auditoria_sesiones
AFTER INSERT OR UPDATE OR DELETE ON sesiones
FOR EACH ROW
EXECUTE FUNCTION fn_trg_auditoria();

CREATE TRIGGER trg_auditoria_acuerdos
AFTER INSERT OR UPDATE OR DELETE ON acuerdos
FOR EACH ROW
EXECUTE FUNCTION fn_trg_auditoria();
