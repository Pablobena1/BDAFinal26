-- Pruebas de la base de datos
-- Uso: psql -U terapia_user -d terapia_final -f pruebas/pruebas_sql.sql
-- Algunas pruebas fallan a proposito: el ERROR es el resultado esperado.
-- Las que modifican datos van dentro de BEGIN ... ROLLBACK.

\echo '=== 1. Transaccion con ROLLBACK: el paciente de prueba no se queda ==='
SELECT COUNT(*) AS pacientes_antes FROM pacientes;
BEGIN;
CALL sp_insertapaciente('Prueba', 'Transaccion', '1995-05-05', NULL, NULL, NULL, NULL, NULL, NULL, 1, true, false);
SELECT COUNT(*) AS pacientes_dentro FROM pacientes;
ROLLBACK;
SELECT COUNT(*) AS pacientes_despues FROM pacientes;

\echo '=== 2. Transaccion con COMMIT: el registro si se guarda ==='
BEGIN;
CALL sp_registrabitacora(1, 'pruebas', 'INSERT', NULL, 'Prueba de COMMIT desde psql');
COMMIT;
SELECT tabla, operacion, detalle FROM bitacora WHERE tabla = 'pruebas' ORDER BY id_bitacora DESC LIMIT 1;

\echo '=== 3. Si un paso falla, se deshace toda la transaccion ==='
BEGIN;
CALL sp_registrabitacora(1, 'pruebas', 'INSERT', NULL, 'Este registro no debe quedar');
CALL sp_insertapaciente('Sin', 'Consentimiento', '1990-01-01', NULL, NULL, NULL, NULL, NULL, NULL, 1, false, false);
ROLLBACK;
SELECT COUNT(*) AS debe_ser_0 FROM bitacora WHERE detalle = 'Este registro no debe quedar';

\echo '=== 4. Validaciones de los SP (RAISE EXCEPTION) ==='
CALL sp_insertapaciente('Futuro', 'Paciente', '2090-01-01', NULL, NULL, NULL, NULL, NULL, NULL, 1, true, false);
CALL sp_reasignaterapeuta(3, 1, 'Mismo terapeuta');
CALL sp_insertausuario('admin', 'hash', 1, NULL);
CALL sp_consultavista('pacientes; DROP TABLE pacientes', NULL);

\echo '=== 5. Trigger: una sesion cerrada no se modifica ==='
UPDATE sesiones SET duracion_min = 60
 WHERE id_sesion = (SELECT MIN(id_sesion) FROM sesiones WHERE estado = 'cerrada');

\echo '=== 6. Trigger de auditoria: un cambio hecho desde psql queda registrado ==='
BEGIN;
UPDATE pacientes SET telefono = '81 0000 0000' WHERE id_paciente = 1;
SELECT tabla, operacion, usuario_bd, datos_nuevos LIKE '%81 0000 0000%' AS trae_el_cambio
  FROM auditoria ORDER BY id_auditoria DESC LIMIT 1;
ROLLBACK;

\echo '=== 7. Tabla temporal: existe dentro de la transaccion y desaparece con el COMMIT ==='
BEGIN;
CALL sp_reporteareas(NULL);
FETCH ALL FROM cursor_reporte;
SELECT COUNT(*) AS filas_en_tmp FROM tmp_reporte_areas;
COMMIT;
SELECT COUNT(*) FROM tmp_reporte_areas;

\echo '=== 8. Ranking con tabla temporal y RANK ==='
BEGIN;
CALL sp_rankingterapeutas(NULL);
FETCH 5 FROM cursor_ranking;
COMMIT;

\echo '=== 9. Reporte anonimizado (solo pacientes con consentimiento, grupos de 3 o mas) ==='
BEGIN;
CALL sp_reporteanonimizado(NULL);
FETCH ALL FROM cursor_anonimizado;
COMMIT;

\echo '=== 10. Funciones ==='
SELECT * FROM fn_adherenciapaciente(4);
SELECT indicador, valor_inicial, valor_meta, valor_actual, porcentaje FROM fn_avanceobjetivos(4);

\echo '=== 11. Vistas con JOIN y funciones de ventana ==='
SELECT * FROM v_sin_pareja;
SELECT * FROM v_ranking_terapeutas LIMIT 5;
SELECT * FROM v_sesiones_mensuales;

\echo '=== 12. Conteo de objetos de la base ==='
SELECT (SELECT COUNT(*) FROM information_schema.tables WHERE table_schema = 'public' AND table_type = 'BASE TABLE') AS tablas,
       (SELECT COUNT(*) FROM information_schema.views WHERE table_schema = 'public') AS vistas,
       (SELECT COUNT(*) FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace
         WHERE n.nspname = 'public' AND p.prokind = 'p') AS procedimientos,
       (SELECT COUNT(*) FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace
         WHERE n.nspname = 'public' AND p.prokind = 'f' AND p.prorettype <> 'trigger'::regtype) AS funciones,
       (SELECT COUNT(*) FROM pg_trigger WHERE NOT tgisinternal) AS triggers;
