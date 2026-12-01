# Cambios de la entrega final

Este documento explica cada cambio hecho sobre la versión de `main` (Parcial 2) para la entrega final:
qué se cambió, en qué archivo, por qué y cómo se prueba. Al final está lo que todavía falta.

Los cambios se hicieron en tres rondas. La primera (secciones 1 a 5) cubre lo que pedía la rúbrica:
MongoDB, funciones, triggers, bitácora, tablero y reportes. La segunda agrega la creación y edición de
planes terapéuticos y objetivos (sección 6) y restringe al terapeuta a sus pacientes (sección 7), con la
referencia de clase de cada técnica. La sección 8 cambia o quita lo que no era de clase ni obligatorio, y la sección 9 deja la
contraseña de prueba en `12345`. La tercera ronda (sección 11) cumple la rúbrica final: acceso a datos
solo por SP, tablas temporales, ETL, triggers de auditoría, nota SOAP y los módulos que faltaban
(actividades y acuerdos, usuarios, consentimientos y reasignación).

**Criterio general.** Se usaron las técnicas vistas en clase: stored procedures con `OUT ... REFCURSOR`,
funciones con `RETURNS TABLE` (12/11), `SELECT ... INTO` e `IF` (Parcial 1), gráficas de Highcharts
con `tojson` y `.map` (09/11), `pg_dump` (09/11) y en MongoDB `insertOne`, `find` con filtro y
proyección y `updateOne` con `$set` (02/11). Lo que la rúbrica pide y no se vio en clase está en la
sección [Fuera de lo visto en clase](#fuera-de-lo-visto-en-clase), con la forma más simple que se
encontró.

## Resumen

| Requisito de la rúbrica | Antes | Ahora |
|---|---|---|
| ≥20 procedimientos almacenados | 15 | 69 (6 de la primera ronda, 10 de planes y objetivos y 38 de la tercera ronda, sección 11) |
| Acceso a datos exclusivo por SP | Flask leía vistas, catálogos y funciones con `SELECT` | `app.py` solo hace `CALL` y `FETCH` (sección 11.1) |
| Tablas temporales en ≥3 SP de reportes | 0 | 5 (secciones 11.2 y 11.11) |
| ETL (preprocesamiento y análisis) | no había | ETL de cuestionarios MongoDB → PostgreSQL (sección 11.7) |
| Funciones | 0 | 3 (`RETURNS TABLE`) |
| ≥5 triggers | 0 | 14: 5 de lógica y 9 de auditoría, uno por entidad crítica |
| ≥5 vistas y funciones de ventana | 15 vistas; ROW_NUMBER y RANK | 17 vistas; también DENSE_RANK, LAG, LEAD, SUM OVER y AVG OVER |
| ≥4 colecciones de MongoDB integradas con Flask | ninguna | 4 (`cuestionarios`, `aplicaciones`, `bitacoras`, `resumenes`) |
| Bitácora de operaciones | la tabla existía, pero nada escribía en ella | cada operación de PostgreSQL y MongoDB, más LOGIN y LOGOUT |
| Tableros con Highcharts | ninguno | tablero ejecutivo (4 gráficas) y 2 gráficas en el expediente |
| Reportes descargables | ninguno | página de reportes anonimizados (gráficas en PNG y PDF), reporte de sesión y reporte mensual en PDF (11.11) |
| Auditoría | no había pantalla | bitácora con filtro por tabla y operación, consultas registradas y cambios capturados por triggers |
| Flujo de sesión y nota SOAP | no había | actividades, acuerdos, cuestionarios y nota SOAP con transcripción e historial de versiones |
| Usuarios, consentimientos y reasignación | no había pantalla | módulo de usuarios, consentimiento en el alta y cambio de terapeuta |
| Respaldo y recuperación | no documentado | comandos en el README |
| Planes terapéuticos y objetivos | solo lectura | alta, edición, cambio de estado y baja lógica (sección 6) |
| Terapeuta solo consulta a sus pacientes | veía a todos | lista, expediente, sesiones y planes filtrados (sección 7) |
| Aviso de que no sustituye la atención profesional | no estaba | en todas las páginas |

## Archivos

| Archivo | Cambio |
|---|---|
| `sql/04_procedimientos.sql` | `sp_cambiaestadosesion` recibe el usuario y `sp_obtenerpacientes` recibe el terapeuta; 6 procedimientos nuevos y 10 de planes y objetivos al final |
| `sql/05_vistas.sql` | 2 vistas nuevas al final |
| `sql/06_funciones.sql` | **nuevo**: 3 funciones |
| `sql/07_triggers.sql` | **nuevo**: 5 triggers |
| `mongo/01_colecciones.js` | **nuevo**: script de `mongosh` con las 4 colecciones y sus datos de prueba |
| `app.py` | conexión a MongoDB, bitácora, rutas modificadas y rutas nuevas |
| `templates/index.html`, `expediente.html`, `sesion.html` | secciones nuevas |
| `templates/aplicar.html`, `tablero.html`, `reportes.html`, `auditoria.html` | **nuevas** |
| `templates/plan.html`, `insertar_plan.html`, `editar_plan.html`, `insertar_objetivo.html`, `editar_objetivo.html` | **nuevas** (sección 6) |
| `templates/registros.html` | Título "Mis pacientes" para el terapeuta (sección 7) |
| Las 15 plantillas anteriores | Aviso al pie en todas; en las 13 que tienen barra, 3 enlaces nuevos para el administrador (Tablero, Reportes y Auditoría) |
| `static/css/estilo.css` | estilos de gráficas, resumen y aviso al final del archivo |
| `alma.env.ejemplo` | `MONGO_HOST` y `MONGO_DB` |
| `.gitignore` | carpeta `respaldos/` |
| `README.md` | estructura, módulos, instalación, MongoDB, respaldo y nube |

En las rondas 1 y 2 no se cambió ninguna tabla y en `03_datos.sql` solo cambiaron los hashes de las
contraseñas (sección 9). Los archivos de la tercera ronda están en la sección 11.10: 3 tablas nuevas y
un `CHECK` ampliado.

---

## 1. PostgreSQL

### 1.1 Procedimiento modificado: `sp_cambiaestadosesion`

- **Qué:** recibe un tercer parámetro `p_id_usuario` y, si el estado de verdad cambió, inserta una fila
  en `historial_estados_sesion` (estado anterior, estado nuevo y usuario).
- **Por qué:** la tabla `historial_estados_sesion` existía y los datos de prueba la traían llena, pero
  ningún procedimiento la escribía. Se pasa el usuario como parámetro porque la base no sabe qué usuario
  de la aplicación está conectado: todos entran como `terapia_user`.
- **Efecto:** la llamada en `app.py` (`estado_sesion`) ahora manda `session['id_usuario']`.

### 1.2 Procedimientos nuevos (6)

| Procedimiento | Tipo | Para qué |
|---|---|---|
| `sp_registrabitacora` | escribe | Guarda una operación en `bitacora`. Lo llama Flask dentro de la misma transacción que la operación |
| `sp_obtenerbitacora(p_tabla)` | refcursor | Últimos 200 movimientos para la página de auditoría (`NULL` = todas las tablas) |
| `sp_registraavance(p_id_objetivo, p_id_terapeuta, p_valor)` | escribe | Registra el avance de un objetivo. Rechaza al terapeuta que no es del caso y los valores negativos |
| `sp_sesionesporestado` | refcursor | Gráfica de pastel del tablero (mismo patrón que `sp_pacientesporgenero` del 09/11) |
| `sp_pendientes(p_id_terapeuta)` | refcursor | Alertas administrativas: sesiones sin cerrar, pacientes sin sesión en 30 días, planes por revisar y acuerdos vencidos. Solo regresa el código del paciente |
| `sp_reporteareas` | refcursor | Reporte anonimizado por área: terapeutas, casos activos, sesiones cerradas en 90 días, sesiones asistidas y programadas, adherencia y objetivos logrados. La adherencia la calcula el mismo SP (sección 11.2) |

### 1.3 Funciones (`06_funciones.sql`)

Se usaron funciones y no procedimientos porque solo calculan y regresan datos. Así se llaman con un
`SELECT` y no necesitan cursor (la diferencia que se vio el 12/11).

| Función | Algoritmo |
|---|---|
| `fn_avanceobjetivos(p_id_paciente)` | **Avance de objetivos:** `(actual - inicial) / (meta - inicial) * 100`. Sirve igual si la meta es bajar (18 → 8), porque numerador y denominador salen negativos. No se recorta a 0–100: un valor negativo indica que el indicador empeoró. Sin avances, `COALESCE` usa el valor inicial y da 0 % |
| `fn_adherenciapaciente(p_id_paciente)` | **Adherencia:** `asistidas / programadas * 100`. Programadas son las que ya pasaron y no se cancelaron, igual que en `v_adherencia_terapeuta`. Si no hay sesiones pasadas regresa `NULL` en vez de dividir entre 0 (con `IF`) |
| `fn_sesionespormes(p_anio)` | Sesiones cerradas, inasistencias y cancelaciones de cada mes. Sale de la tabla `meses` para que los meses sin sesiones aparezcan en 0 |

### 1.4 Triggers (`07_triggers.sql`)

Cada trigger implementa una regla de negocio del análisis base. Se cargan después de los datos de
prueba para no afectar esos `INSERT`.

| Trigger | Cuándo | Regla |
|---|---|---|
| `trg_bloqueo_sesion_cerrada` | BEFORE UPDATE en `sesiones` | Una sesión cerrada no se modifica, aunque alguien haga un `UPDATE` directo desde psql |
| `trg_valida_avance` | BEFORE INSERT en `avances_objetivo` | No se registran avances de objetivos logrados o descartados ni de planes cerrados |
| `trg_actualiza_objetivo` | AFTER INSERT en `avances_objetivo` | El avance se vuelve el `valor_actual` del objetivo; si llega a la meta (subiendo o bajando), pasa a `logrado` |
| `trg_cierra_planes` | AFTER UPDATE en `asignaciones` | Cuando un caso pasa a `finalizada` (por ejemplo con `sp_bajapaciente`), sus planes se cierran |
| `trg_ultimo_acceso` | AFTER INSERT en `bitacora` | Un `LOGIN` actualiza `usuarios.ultimo_acceso` |

`BEFORE` sirve para validar y detener la operación (`RAISE EXCEPTION`). `AFTER` sirve para cambiar
otras tablas como consecuencia. Si un trigger falla, se deshace toda la operación.

Los triggers de auditoría se agregaron en la tercera ronda (sección 11.6). La bitácora se sigue
escribiendo desde Flask con `sp_registrabitacora` (sección 2.1), porque necesita al usuario de la
aplicación y un trigger no lo conoce.

### 1.5 Vistas nuevas (`05_vistas.sql`)

| Vista | Técnica | Qué muestra |
|---|---|---|
| `v_evolucion_objetivos` | LAG, LEAD, PARTITION BY | Cada avance contra el anterior del mismo objetivo, y la fecha del siguiente registro |
| `v_sesiones_mensuales` | SUM OVER, AVG OVER, DENSE_RANK | Sesiones cerradas por mes, acumulado, promedio de todos los meses y lugar del mes |

Las dos se agregaron a la lista `CONSULTAS` de `app.py`, así que aparecen en la página de consultas.

---

## 2. Flask (`app.py`)

### 2.1 Bitácora de operaciones

- `ejecutar()` recibe un parámetro opcional `bitacora = (tabla, operacion, id_registro, detalle)`. Si
  viene, llama `sp_registrabitacora` antes del `commit`. Como va en la misma transacción, si el SP
  principal falla (por ejemplo, un paciente duplicado) tampoco queda el registro en la bitácora.
- Todas las llamadas que modifican datos mandan su registro: altas, ediciones y bajas de pacientes y
  terapeutas, sesiones, cambios de estado y avances.
- `registrar_bitacora()` registra lo que no pasa por `ejecutar()`: LOGIN, LOGOUT y las escrituras en
  MongoDB (con `tabla = 'mongo.<coleccion>'`). Así la auditoría cubre las dos bases.
- Los detalles no llevan nombres de pacientes, solo el tipo de operación y el id.

### 2.2 Conexión a MongoDB

```python
def conectar_mongo():
  return MongoClient(MONGO_HOST, 27017, serverSelectionTimeoutMS=3000)
```

Se usa igual que `conectar()`: se abre, se consulta y se cierra en cada ruta. `serverSelectionTimeoutMS`
hace que, si MongoDB está apagado, la página falle en 3 segundos en lugar de 30. Un `errorhandler`
nuevo muestra "Sin conexión con MongoDB", igual que el que ya existía para PostgreSQL.

### 2.3 Permiso clínico

`es_su_paciente(id_terapeuta_caso)` regresa verdadero solo si el usuario es terapeuta y es el
terapeuta del caso activo. (Quién puede *abrir* el expediente, la sesión o el plan lo decide otra
función, `puede_consultar`; ver la sección 7.) El contenido clínico de MongoDB solo lo ve y lo escribe ese terapeuta. El
administrador y recepción siguen viendo los datos administrativos, pero no el contenido clínico,
como pide `REQUERIMIENTOS.md`.

### 2.4 Coordinación entre PostgreSQL y MongoDB

Entre las dos bases no hay llaves foráneas ni una transacción común. Por eso:

1. **Primero se valida en PostgreSQL.** `sesion_para_escribir(id_sesion)` usa `sp_obtenersesion` para
   revisar que la sesión exista, sea del terapeuta y esté **en curso**. Para la bitácora emocional, se
   revisa con `sp_obtenerpaciente` que el paciente esté activo y sea del terapeuta.
2. **Después se escribe en MongoDB.** El `id_paciente` del documento sale de PostgreSQL, no del
   formulario.
3. **Al final se registra en la bitácora** de PostgreSQL.

Si MongoDB falla en el paso 2, no se escribió nada en ninguna base. Si fallara el paso 3, el documento
ya estaría en MongoDB sin su registro en la bitácora. Es el caso que no se puede deshacer sin una
transacción entre las dos bases, y queda documentado como limitación.

### 2.5 Rutas modificadas

| Ruta | Cambio |
|---|---|
| `/` | Lista de pendientes (`sp_pendientes`). El terapeuta ve el detalle de sus pacientes; administrador y recepción ven el total |
| `/expediente/<id>` | Objetivos (`fn_avanceobjetivos`) con gráfica, adherencia (`fn_adherenciapaciente`) y, para el terapeuta asignado, seguimiento de cuestionarios con gráfica y bitácora emocional |
| `/sesion/<id>` | Para el terapeuta asignado: cuestionarios aplicados en la sesión y resumen |
| `/estado_sesion/<id>` | Manda el usuario a `sp_cambiaestadosesion` |
| `/login`, `/logout` | Registran LOGIN y LOGOUT |

### 2.6 Rutas nuevas

| Ruta | Rol | Base | Qué hace |
|---|---|---|---|
| `POST /registra_avance/<id_paciente>` | terapeuta | PostgreSQL | `sp_registraavance` (los triggers actualizan el objetivo) |
| `POST /registra_bitacora/<id_paciente>` | terapeuta | MongoDB | `insert_one` en `bitacoras` |
| `GET /aplicar/<id_sesion>?clave=` | terapeuta | MongoDB | Formulario armado con las preguntas del cuestionario |
| `POST /registra_aplicacion/<id_sesion>` | terapeuta | MongoDB | Califica y guarda la aplicación en `aplicaciones` |
| `POST /registra_resumen/<id_sesion>` | terapeuta | MongoDB | Genera el borrador del resumen (`insert_one`) |
| `POST /actualiza_resumen/<id_sesion>` | terapeuta | MongoDB | Corrige el borrador (`update_one` con `$set`) |
| `POST /aprueba_resumen/<id_sesion>` | terapeuta | MongoDB | Aprueba y bloquea el resumen (`update_one` con `$set`) |
| `GET /tablero` | administrador | las dos | Tablero ejecutivo |
| `GET /reportes` | administrador | las dos | Reportes anonimizados descargables |
| `GET /auditoria` | administrador | PostgreSQL | Bitácora de operaciones |

---

## 3. MongoDB

### 3.1 Colecciones (base `alma`)

| Colección | Documento | Se liga con PostgreSQL por |
|---|---|---|
| `cuestionarios` | clave, nombre, versión, escala, preguntas `p1`…`pN`, rangos de interpretación, umbral de cambio relevante, `mejor` (`bajar` o `subir`) | — |
| `aplicaciones` | respuestas `p1`…`pN`, puntuación, nivel, fecha y responsable | `id_paciente`, `id_sesion` |
| `bitacoras` | fecha, estado reportado, intensidad (1–10), situación, comentario, etiquetas | `id_paciente` |
| `resumenes` | campos de la sesión, `texto_generado`, `texto`, `editado`, estado (`borrador`/`aprobado`), autor y fechas | `id_sesion`, `id_paciente` |

**Por qué va en MongoDB:** cada cuestionario tiene distinto número de preguntas y escala, así que sus
documentos y los de sus aplicaciones tienen campos diferentes dentro de la misma colección. La
bitácora y el resumen son texto libre con campos opcionales. Un modelo relacional obligaría a una
tabla de preguntas y otra de respuestas por fila.

**Por qué campos planos (`p1`, `p2`, …) y no arreglos:** en clase solo se vieron documentos planos.
Con campos planos todo se hace con `insertOne`, `find` y `updateOne`, sin operadores de arreglos.

Los cuestionarios `ESC-ANIMO` y `ESC-ANSIEDAD` usan los mismos nombres que los indicadores de los
objetivos de `03_datos.sql` (por ejemplo "Puntuación ESC-ANSIEDAD", de 16 a 6). Son instrumentos
hechos para el proyecto: no copian pruebas clínicas reales y no incluyen preguntas sobre autolesiones, porque la
plataforma no debe responder emergencias.

### 3.2 Datos de prueba (`mongo/01_colecciones.js`)

- 3 cuestionarios, 130 aplicaciones de 19 pacientes, 27 registros de bitácora y 10 resúmenes aprobados.
- Los `id_paciente` e `id_sesion` son sesiones cerradas reales de `03_datos.sql`. Las puntuaciones van
  del valor inicial al valor actual de los objetivos de cada paciente.
- Solo usa `insertOne` (02/11) y, al inicio, `deleteMany({})` (práctica del 05/11) para poder correrlo
  otra vez sin duplicar. Se carga con `mongosh alma --file 01_colecciones.js`, porque dentro de un
  archivo `.js` no funciona `use alma`.
- Los datos no llevan acentos.

### 3.3 Algoritmos en Flask

| Algoritmo | Función | Entradas → salida | Casos excepcionales |
|---|---|---|---|
| **Puntuación** | `registra_aplicacion` | respuestas → suma y nivel (`interpretar`: bajo ≤ `rango_bajo` < medio ≤ `rango_medio` < alto) | Respuesta faltante o fuera de la escala: se rechaza. El mismo cuestionario dos veces en la misma sesión: se rechaza |
| **Cambio longitudinal** | `seguimiento_longitudinal` | aplicaciones del paciente → por cuestionario: primera, anterior, actual, cambio contra la anterior, cambio y % contra la primera, tendencia (mejora/empeora según `mejor`) y si es relevante (`abs(cambio) >= cambio_relevante`) | Una sola aplicación: no hay anterior. Primera puntuación en 0: no se calcula el % |
| **Resumen de sesión** | `generar_resumen` | objetivo, actividad, observación, avance, acuerdo y próxima acción → texto del borrador | Actividad u observación vacías: se rechaza. Ya existe resumen: se rechaza |
| **Agregados del tablero** | `tablero` | aplicaciones y bitácoras → conteo por nivel y por estado de ánimo | Sin datos: la gráfica sale vacía |

### 3.4 Flujo de una sesión

1. Recepción programa la sesión (PostgreSQL).
2. El terapeuta la cambia a **En curso**. Queda en `historial_estados_sesion` con su usuario.
3. Aplica cuestionarios: el formulario sale de `cuestionarios` y el resultado se guarda en `aplicaciones`.
4. Llena los campos del resumen: se genera el borrador en `resumenes`.
5. Corrige el borrador si hace falta (queda `editado: true`) y lo aprueba.
6. Cierra la sesión. A partir de ahí, la sesión (trigger) y su contenido en MongoDB (validación en
   Flask) ya no cambian.
7. El expediente muestra el seguimiento longitudinal y el tablero se actualiza.

La bitácora emocional y los avances de objetivos se registran desde el expediente, sin necesidad de
una sesión en curso.

---

## 4. Highcharts, tablero y reportes

Las gráficas siguen el patrón de la clase del 09/11: los scripts de Highcharts en el `<head>`, Flask
manda las filas con `{{ X | tojson }}` y `.map` las convierte para `Highcharts.chart(...)`. Como hay
varias gráficas por página, el `div` usa la clase `.grafica` en lugar del id `container`.

| Página | Gráficas |
|---|---|
| Expediente | Avance de objetivos (barras, PostgreSQL) y evolución de puntuaciones (líneas, MongoDB, solo el terapeuta) |
| Tablero | Sesiones por estado (pastel), sesiones por mes (columnas), resultados de cuestionarios (columnas, MongoDB) y estados de ánimo reportados (pastel, MongoDB) |
| Reportes | Casos, sesiones y objetivos por área; adherencia por área |

**Modo oscuro:** `code.highcharts.com/highcharts.js` (sin número de versión, como en clase) siempre
trae la última versión. Desde la versión 13, Highcharts cambia solo a colores oscuros si el sistema del
usuario está en modo oscuro, aunque la página sea clara. Como el sitio solo tiene modo claro, al final de
`estilo.css` se agregó `.grafica .highcharts-container { color-scheme: light; }`, que hace lo mismo que
la clase `.highcharts-light` que documenta Highcharts. Se probó con Highcharts 13.1.1 y el navegador en
modo oscuro.

**Descarga de reportes:** con `exporting.js` (el mismo de clase), el menú de cada gráfica (☰) permite
descargarla como PNG o PDF. Los reportes no llevan nombres ni códigos de pacientes. En el tablero, los
pendientes salen solo como conteo por tipo.

---

## 5. Aviso y seguridad

- Todas las páginas, incluido el login, tienen al pie: "ALMA es una herramienta académica… No sustituye
  la atención profesional ni responde emergencias: ante una emergencia llama al 911."
- Cada cuestionario avisa que es un instrumento con fines académicos y que no sirve para diagnosticar.
- El contenido clínico solo lo ve el terapeuta asignado (sección 2.3).
- Cada terapeuta solo consulta a sus pacientes asignados: lista, expediente, sesiones y planes (sección 7).
- Los permisos se revisan en dos lugares: en Flask (`revisar_acceso`, `es_su_paciente`) y en
  PostgreSQL (`sp_registraavance` vuelve a revisar al terapeuta; los triggers protegen las sesiones
  cerradas).

---

## 6. Planes terapéuticos y objetivos

Antes de este cambio, los planes y objetivos solo existían en los datos de prueba: se podían ver y
registrar avances, pero no crear ni modificar. Eso dejaba fuera los pasos 5 y 6 del flujo del análisis
base ("se crea el plan terapéutico", "se definen objetivos") y dos módulos obligatorios. No se cambió
ninguna tabla: `planes_terapeuticos` y `objetivos` ya existían en `02_tablas.sql`, con el `CHECK` de meta
distinta al valor inicial. La regla de un solo plan abierto por caso la revisa `sp_insertaplan`.

### 6.1 Qué se puede hacer

| Quién | Qué | Dónde |
|---|---|---|
| Administrador, recepción y el terapeuta del paciente (sección 7) | Ver los planes del paciente (actuales y anteriores) y el detalle de cada plan con sus objetivos | Expediente → Planes terapéuticos → plan |
| Terapeuta del caso activo | Crear un plan (si el caso no tiene uno abierto) | Expediente → Nuevo plan |
| Terapeuta del caso activo | Editar el plan, pasarlo a "En revisión" o de vuelta a "Vigente", y cerrarlo | Página del plan |
| Terapeuta del caso activo | Agregar, editar y descartar objetivos de un plan abierto | Página del plan |

Reglas de negocio (todas en los SP, que lanzan `RAISE EXCEPTION`; Flask muestra el mensaje):

- Un caso tiene un solo plan abierto (vigente o en revisión). Para crear otro hay que cerrar el anterior.
- Un plan cerrado no cambia: no se edita, no se reabre y no recibe objetivos. Su historial se conserva.
- La fecha de revisión debe ser futura. Un plan con la revisión vencida no vuelve a "Vigente" hasta que
  se le pone una fecha nueva; así se atiende el pendiente "Plan por revisar" de `sp_pendientes`.
- Un objetivo debe ser medible: indicador, valor inicial y meta distinta, sin negativos.
- El valor inicial no se edita, porque es la línea base contra la que se mide el avance.
- Un objetivo logrado o descartado ya no se edita. Descartar es la baja lógica: el objetivo se conserva
  y el trigger `trg_valida_avance` le rechaza nuevos avances.
- Solo el terapeuta del caso activo modifica. Flask lo revisa (`es_su_paciente`) y el SP lo vuelve a
  revisar con `p_id_terapeuta`, así la regla se cumple aunque alguien mande el formulario a mano.

### 6.2 Procedimientos nuevos (10)

| Procedimiento | Tipo | Patrón de clase |
|---|---|---|
| `sp_insertaplan` | alta | `sp_insertapaciente` (05/10) + validaciones de `sp_mayor_menor_edad` y `sp_citas` (Parcial 1) |
| `sp_actualizaplan` | edición | `sp_actualizapaciente` (08/10) + validaciones |
| `sp_cambiaestadoplan` | cambio de estado / baja lógica | `sp_actualizapaciente` (08/10) + validaciones; mismo criterio que `sp_cambiaestadosesion` del equipo |
| `sp_obtenerplan` | lectura de uno | `sp_obtenerpacientes` con `IN p_id_paciente` (08/10) |
| `sp_obtenerplanes` | lectura de una lista | `sp_obtenerpacientes` (24/09), con `IN` para filtrar por paciente |
| `sp_obtenerobjetivos` | lectura de una lista | `sp_obtenerpacientes` (24/09), con `IN` para filtrar por plan |
| `sp_obtenerobjetivo` | lectura de uno | `sp_obtenerpacientes` con `IN p_id_paciente` (08/10) |
| `sp_insertaobjetivo` | alta | `sp_insertapaciente` (05/10) + validaciones |
| `sp_actualizaobjetivo` | edición | `sp_actualizapaciente` (08/10) + validaciones |
| `sp_descartaobjetivo` | baja lógica | `UPDATE` de estado como `sp_bajapaciente` del equipo + validaciones |

### 6.3 Técnicas de PostgreSQL y de dónde salen

**1. Alta con parámetros `IN` e `INSERT ... VALUES`.** SP de clase del 05/10/2026 (Parcial 2,
Reporte 6):

```sql
CREATE PROCEDURE sp_insertapaciente(
   IN p_nombres VARCHAR(100),
   IN p_apellidos VARCHAR(100),
   IN p_fecha DATE,
   IN p_genero VARCHAR(100),
   IN p_mail VARCHAR(150),
   IN p_tel VARCHAR(100),
   IN p_dir TEXT
)
LANGUAGE plpgsql
AS $$
 BEGIN
    INSERT INTO pacientes (nombres, apellidos, fecha_nacimiento, genero, email, telefono, direccion)
    VALUES (p_nombres, p_apellidos, p_fecha, p_genero, p_mail, p_tel, p_dir);
 END;
$$;
```

En `sp_insertaplan` y `sp_insertaobjetivo` es igual: un `IN` por cada columna que llena el usuario y un
`INSERT ... VALUES`. El id y las columnas con `DEFAULT` (`fecha_inicio`, `estado`) no se mandan, como el
`id_paciente` y `fecha_registro` en el SP de clase.

**2. Lectura con `OUT ... REFCURSOR` y nombre de portal fijo.** SP de clase del 24/09/2026
(Parcial 2, Reporte 3):

```sql
CREATE PROCEDURE sp_obtenerpacientes(
   OUT p_pacientes REFCURSOR
)
LANGUAGE plpgsql
AS $$
BEGIN
    p_pacientes := 'cursor_pacientes';

    OPEN p_pacientes FOR
      SELECT id_paciente, nombres,
             apellidos, fecha_nacimiento,
             genero, email, telefono,
             direccion
      FROM pacientes;
END;
$$;

BEGIN;
CALL sp_obtenerpacientes(NULL);
FETCH ALL FROM cursor_pacientes;
COMMIT;
```

Los 4 SP de lectura nuevos usan esa misma estructura: `p_x := 'cursor_x';` y `OPEN p_x FOR SELECT ...`.
En psql se prueban igual: `BEGIN; CALL sp_obtenerplanes(3, NULL); FETCH ALL FROM cursor_planes; COMMIT;`.

**3. Lectura de un solo registro con `IN id` + `OUT REFCURSOR`.** Segunda versión de clase del
08/10/2026 (Parcial 2, Reporte 7), para el formulario de edición:

```sql
CREATE PROCEDURE sp_obtenerpacientes(
   IN p_id_paciente BIGINT,
   OUT p_pacientes REFCURSOR
)
LANGUAGE plpgsql
AS $$
BEGIN
    p_pacientes := 'cursor_pacientes';

    OPEN p_pacientes FOR
      SELECT id_paciente, nombres,
             apellidos, fecha_nacimiento,
             genero, email, telefono,
             direccion
      FROM pacientes
      WHERE id_paciente = p_id_paciente;
END;
$$;

BEGIN;
CALL sp_obtenerpacientes(31, NULL);
FETCH ALL FROM cursor_pacientes;
COMMIT;
```

`sp_obtenerplan` y `sp_obtenerobjetivo` son lo mismo con `WHERE id_plan = p_id_plan` y
`WHERE id_objetivo = p_id_objetivo`. En Flask se leen con `fetchone()`, como en la ruta `/editar` de esa
clase. `sp_obtenerplanes` y `sp_obtenerobjetivos` usan el `IN` para filtrar una lista (por paciente o
por plan) y se leen con `fetchall()`.

**4. Edición con `UPDATE ... SET ... WHERE id`.** `sp_actualizapaciente` de la clase del 08/10/2026
(Parcial 2, Reporte 7): recibe el id y los campos, y hace
`UPDATE pacientes SET nombres = p_nombres, ... WHERE id_paciente = p_id_paciente;`. Así están
`sp_actualizaplan`, `sp_actualizaobjetivo` y el `UPDATE` de estado de `sp_cambiaestadoplan` y
`sp_descartaobjetivo`.

**5. Validar con `SELECT ... INTO` + `IF`.** SP de clase de Parcial 1 (ejercicio guiado,
`sp_mayor_menor_edad`):

```sql
CREATE PROCEDURE sp_mayor_menor_edad(
    IN p_id_paciente BIGINT
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_edad INTEGER;
    v_nombre VARCHAR(100);
BEGIN
    SELECT EXTRACT(YEAR FROM AGE(CURRENT_DATE, fecha_nacimiento))::INTEGER,
           nombres || ' ' || apellidos
      INTO v_edad, v_nombre
      FROM pacientes WHERE id_paciente = p_id_paciente;

    IF v_edad IS NULL THEN
        RAISE NOTICE 'Paciente con id % no encontrado', p_id_paciente;
    ELSIF v_edad < 18 THEN
        ...
```

De ahí salen tres cosas que usan todos los SP de escritura nuevos:
- `DECLARE` de variables y `SELECT ... INTO` varias variables a la vez.
- `IF v_x IS NULL` para saber que el registro no existe. Si el `SELECT ... INTO` no encuentra nada,
  deja las variables en `NULL`, como en el ejemplo de clase.
- Concatenar con `||` para armar nombres completos (`sp_obtenerplan`).

La diferencia es que en el proyecto se usa `RAISE EXCEPTION` en vez de `RAISE NOTICE`, como en todos los
SP del equipo: la excepción detiene el SP y Flask hace `rollback`; un `NOTICE` solo mostraría el mensaje
y el `INSERT` se haría de todos modos.

**6. Contar con `SELECT COUNT(*) INTO` + `IF`.** SP de clase de Parcial 1 (`sp_citas`):

```sql
    SELECT COUNT(*)
      INTO numero_citas
      FROM citas
     WHERE fecha_hora BETWEEN p_fecha_inicio AND p_fecha_fin;

    IF numero_citas = 0 THEN
```

`sp_insertaplan` cuenta así los planes abiertos del caso (`v_abiertos`) para rechazar un segundo plan.

**7. Técnicas que ya usaba el proyecto (no son de clase, pero no son nuevas):**
- `INNER JOIN` para traer el nombre del paciente, del terapeuta y el texto del estado, como en
  `sp_obtenersesion`.
- `to_char(fecha, 'DD/MM/YYYY')` para mostrar fechas, como en `sp_obtenersesion`. Donde la fecha va a un
  `<input type="date">` se manda sin formato (`pl.fecha_revision`, `o.fecha_objetivo`), porque el campo
  necesita `AAAA-MM-DD`.
- Subconsultas `(SELECT COUNT(*) ...)` dentro del `SELECT` para contar objetivos, como en las vistas de
  `05_vistas.sql`.
- `COALESCE` en `sp_obtenerobjetivos` para el porcentaje de avance, con la misma fórmula de
  `fn_avanceobjetivos` (sección 1.3). `COALESCE` es de clase: lo usó el profesor en
  `sp_pacientesporgenero` (09/11).

### 6.4 Técnicas de Flask y de dónde salen

| Técnica | Dónde | Referencia |
|---|---|---|
| `request.form[...]`, `or None` para campos opcionales, `cur.execute("CALL ...")`, `commit`, `redirect(url_for(...))` | `registra_plan`, `registra_objetivo` | Ruta `/registra` de la clase del 05/10 |
| `@app.route('/editar_.../<int:id>')` + SP con `IN id` + `fetchone()` + `render_template` | `editar_plan`, `editar_objetivo` | Ruta `/editar/<int:id_paciente>` de la clase del 08/10 |
| Ruta `POST` que recibe el id en un `<input type="hidden">` | `actualizar_plan`, `actualizar_objetivo`, `descarta_objetivo` | Ruta `/actualizar` de la clase del 12/10 |
| `CALL sp_...(%s, NULL)` + `FETCH ALL FROM cursor_...` + `fetchall()` | `plan`, `expediente` | Ruta `/pacientes` de la clase del 24/09 |
| `revisar_acceso`, `validar_...` (lista de errores), `mostrar_errores`, `ejecutar` (con bitácora), `no_encontrado` | todas | Funciones que ya tenía `app.py` (`registra_terapeuta`, `editar_terapeuta`) |
| `es_su_paciente` | todas las que modifican | Función de la entrega final (sección 2.3) |
| `date.fromisoformat` y `float()` dentro de `try/except ValueError` | `validar_plan`, `validar_objetivo` | `validar_paciente` del equipo y `/registra_avance` |
| Números mandados como texto ya validado | `registra_objetivo`, `actualizar_objetivo` | Mismo motivo que en `/registra_avance`: psycopg manda un `float` como `double precision` y PostgreSQL no encuentra el SP con parámetros `NUMERIC` |
| Listas para los `<select>` con un `SELECT` simple | `obtener_enfoques`, `obtener_estados_plan` | `obtener_areas` y `obtener_estados_sesion` del equipo |

Los enfoques salen de los planes que ya existen (`SELECT DISTINCT enfoque`), porque no hay tabla de
catálogo y la columna es texto libre. Así las opciones son exactamente las que ya están en los datos.

### 6.5 Técnicas de HTML y Jinja (las que ya usa el proyecto)

| Técnica | Plantillas | Ya se usaba en |
|---|---|---|
| Formulario en `<table class="tabla-form">` con `<label for>` | `insertar_plan`, `editar_plan`, `insertar_objetivo`, `editar_objetivo` | `insertar_terapeuta.html`, `editar_terapeuta.html` |
| Campos precargados con `value="{{ Plan[1] }}"` y el texto del `<textarea>` entre las etiquetas | `editar_plan`, `editar_objetivo` | `actualizar.html` (clase del 08/10) |
| `<option ... {% if ... %}selected{% endif %}>` | `editar_plan`, `plan` | `actualizar.html` (clase del 08/10), `sesion.html` |
| `<input type="hidden">` con el id | todos los formularios de edición | `editar_terapeuta.html` (clase del 12/10) |
| `required`, `maxlength`, `min`, `step` y `type="date"` / `type="number"` | formularios | `insertar.html`, `insertar_sesion.html` |
| Botón de baja en un `<form class="en-linea">` con `onsubmit="return confirm(...)"` | `plan` (Cerrar plan, Descartar) | `terapeuta.html` (Dar de baja) |
| `<div class="acciones">` con botón secundario de edición | `plan` | `terapeuta.html` |
| `{% for %}` sobre tuplas con índice `[0]`, `[1]`…, comentario `{# ... #}` con el significado de cada índice | todas | `registros.html` (clase del 24/09) y todas las plantillas del equipo |
| `<span class="insignia {{ estado }}">` | `plan`, `expediente` | `expediente.html`, `sesion.html`; el CSS ya traía los colores de `vigente`, `en_revision`, `pendiente`, `en_progreso` y `logrado` |

No se agregó CSS ni JavaScript nuevo para esta parte.

### 6.6 Archivos

| Archivo | Cambio |
|---|---|
| `sql/04_procedimientos.sql` | 10 SP al final, en la sección "planes terapeuticos y objetivos" |
| `app.py` | `validar_plan`, `validar_objetivo`, `obtener_enfoques`, `obtener_estados_plan`, `obtener_plan`, `obtener_objetivo` y 10 rutas al final; el expediente lee `sp_obtenerplanes`; `planes_terapeuticos` y `objetivos` en el filtro de auditoría |
| `templates/plan.html` | **nueva**: detalle del plan con sus objetivos |
| `templates/insertar_plan.html`, `editar_plan.html` | **nuevas**: formularios del plan |
| `templates/insertar_objetivo.html`, `editar_objetivo.html` | **nuevas**: formularios de objetivos |
| `templates/expediente.html` | Panel "Planes terapéuticos" con el historial de planes y el botón "Nuevo plan" |

Rutas nuevas: `GET /plan/<id>`, `GET /insertar_plan/<id_paciente>`, `POST /registra_plan`,
`GET /editar_plan/<id>`, `POST /actualizar_plan`, `POST /estado_plan/<id>`,
`GET /insertar_objetivo/<id_plan>`, `POST /registra_objetivo`, `GET /editar_objetivo/<id>`,
`POST /actualizar_objetivo` y `POST /descarta_objetivo/<id>`.

### 6.7 Cómo probarlo en la VM

En psql (como `terapia_user`), cada SP se prueba igual que en clase:

```sql
BEGIN;
CALL sp_obtenerplanes(3, NULL);
FETCH ALL FROM cursor_planes;
COMMIT;

CALL sp_insertaplan(3, 1, 'Prueba', 'TCC', CURRENT_DATE + 60);
-- Debe fallar: el paciente 3 ya tiene un plan abierto
```

En la aplicación, como `preyes1`:
1. Abre el expediente de PAC-2026-000003 → Planes terapéuticos → el plan vigente.
2. Edita el plan: la fecha de revisión está vencida, así que pide una nueva.
3. Agrega un objetivo (por ejemplo, valor inicial 2 y meta 6) y regístrale un avance desde el
   expediente: el porcentaje aparece en la página del plan.
4. Descarta ese objetivo y comprueba que ya no aparecen los botones.
5. Cierra el plan y crea uno nuevo desde el expediente con "Nuevo plan".
6. Como `admin`, revisa Auditoría filtrando por `planes_terapeuticos` y por `objetivos`.

---

## 7. Permiso del terapeuta: solo sus pacientes

`REQUERIMIENTOS.md` dice "cada terapeuta únicamente podrá consultar los pacientes asignados", y lo
repite como regla de negocio en el análisis base. Antes, un terapeuta veía la lista completa de
pacientes y podía abrir el expediente, las sesiones y los planes de cualquiera. Solo la agenda filtraba
por terapeuta.

### 7.1 Qué cambia

| Página | Administrador y recepción | Terapeuta |
|---|---|---|
| Lista de pacientes (`/pacientes`) | todos | solo los de sus casos activos |
| Expediente, sesión y plan | cualquiera | solo los de sus pacientes; si no, regresa a la lista con "Solo puedes consultar a los pacientes que tienes asignados." |
| Agenda e inicio | sin cambio | sin cambio (ya filtraban por terapeuta) |

"Sus pacientes" son los que tienen un caso activo con él. Para la sesión cuenta el terapeuta del caso
al que pertenece esa sesión, así que también ve sus sesiones de casos que ya terminaron. Si un paciente
se da de baja o se reasigna, su terapeuta anterior deja de verlo.

### 7.2 Cómo se hizo

**Lista de pacientes, en el SP.** `sp_obtenerpacientes` recibe un parámetro más, `p_id_terapeuta`
(`NULL` = todos), con el mismo filtro que el equipo ya usaba en `sp_obtenersesiones` para la agenda:

```sql
CREATE PROCEDURE sp_obtenerpacientes(
   IN p_id_terapeuta BIGINT,
   OUT p_pacientes REFCURSOR
)
...
      WHERE p_id_terapeuta IS NULL OR a.id_terapeuta = p_id_terapeuta
```

La técnica es la de la clase del 08/10: un parámetro `IN` en el SP de lectura que filtra el `WHERE`
(`WHERE id_paciente = p_id_paciente`). (La sección 11.14 quitó la búsqueda por nombre o código y la
11.16 la regresó con un segundo parámetro.)

En Flask, `/pacientes` manda el terapeuta igual que `/sesiones`:

```python
terapeuta = None
if session['rol'] == 'terapeuta':
  terapeuta = session['id_terapeuta']
cur.execute("CALL sp_obtenerpacientes(%s, NULL)", (terapeuta,))
```

`/insertar_sesion` (administrador y recepción) llama al mismo SP con `NULL`, así que sigue viendo a todos.

**Páginas de detalle, en Flask.** Una función nueva junto a `es_su_paciente`:

```python
def puede_consultar(id_terapeuta_caso):
  return session['rol'] != 'terapeuta' or session['id_terapeuta'] == id_terapeuta_caso
```

`expediente`, `sesion` y `plan` la llaman justo después de revisar que el registro exista, con el
terapeuta que ya traía su SP (`Paciente[12]`, `Sesion[14]`, `Plan[10]`). Si no tiene permiso,
`sin_permiso()` deja el mensaje con `flash` y regresa a la lista, igual que `revisar_acceso`. No hizo
falta cambiar `sp_obtenerpaciente`, `sp_obtenersesion` ni `sp_obtenerplan`.

**Diferencia con `es_su_paciente`.** `puede_consultar` decide quién *ve* la página: el administrador y
recepción sí. `es_su_paciente` decide quién ve y escribe el *contenido clínico*: solo el terapeuta del
caso.

### 7.3 Archivos

| Archivo | Cambio |
|---|---|
| `sql/04_procedimientos.sql` | `sp_obtenerpacientes` recibe `p_id_terapeuta` |
| `app.py` | `puede_consultar` y `sin_permiso`; `/pacientes` y `/insertar_sesion` mandan el nuevo parámetro; `expediente`, `sesion` y `plan` revisan el permiso |
| `templates/registros.html` | Para el terapeuta, el título dice "Mis pacientes" |

### 7.4 Cómo probarlo en la VM

```sql
BEGIN;
CALL sp_obtenerpacientes(1, NULL);
FETCH ALL FROM cursor_pacientes;
COMMIT;
```

Debe traer solo los 5 pacientes de la terapeuta 1 (Paola Reyes). Con `NULL` en lugar de `1` trae a los
40. En la app, entra como `preyes1`: la lista muestra 5 pacientes. Abre a mano
`/expediente/9`, que es de otro terapeuta, y te debe regresar a la lista con el aviso. Como `admin`, ese
mismo expediente sí abre.

---

## 8. Revisión de técnicas: quitar lo que no hacía falta

Antes de probar en la VM se revisó todo el código nuevo contra `REQUERIMIENTOS.md` y contra lo visto en
clase. Algunas cosas fuera de clase son obligatorias y se quedan, porque `REQUERIMIENTOS.md` las pide
por nombre:
- `pymongo`, para la conexión con MongoDB y las consultas coordinadas.
- Los 5 triggers.
- Las funciones de ventana `DENSE_RANK`, `LAG`, `LEAD`, `SUM OVER` y `AVG OVER`.
- La bitácora.

Lo demás se cambió por una técnica de clase o se quitó:

| # | Antes | Ahora | Motivo |
|---|---|---|---|
| 1 | `CASE WHEN` para el porcentaje de avance (`fn_avanceobjetivos`, `sp_obtenerobjetivos`) | `COALESCE(o.valor_actual, o.valor_inicial)` | `COALESCE` lo usó el profesor en `sp_pacientesporgenero` (09/11). El resultado es el mismo: sin avances da 0 % |
| 2 | `sp_reporteareas` con CTE y `CASE` para no dividir entre 0 | SP con subconsultas que regresa asistidas y programadas; el % lo calcula `/reportes` en Flask con un `if` | Quita el último `CASE` del SQL |
| 3 | `export-data.js` (descarga CSV y XLS) | Solo `exporting.js` (PNG y PDF) | `exporting.js` es el de la clase del 09/11 y ya cumple "reportes descargables" |
| 4 | Columnas apiladas (`stacking`) en el tablero | Columnas normales | Opción de Highcharts que no se vio |
| 5 | Reporte "Cambio promedio por cuestionario" (con diccionarios de Python) | Se quitó | Ningún requisito lo pide. El seguimiento longitudinal por paciente (expediente) se queda |
| 6 | Conteo de pendientes por tipo con `range(len(...))` y reemplazo de tuplas | Mismo ciclo contador que los estados de ánimo, con la lista `TIPOS_PENDIENTE` | Más simple y consistente con el resto |
| 7 | `while` para armar el eje X de la gráfica de cuestionarios | `for` con `range`, como en `/aplicar` | Más simple |

Con esto, en el SQL nuevo no queda ninguna construcción que no sea de clase o del equipo, salvo las
obligatorias de arriba y el `UNION ALL` de `sp_pendientes`, que junta los 4 tipos de pendiente en una
sola lista. `HAVING` y CTE ya las usaba el equipo en `05_vistas.sql`.

Pruebas: las 3 baterías se volvieron a correr y pasan (47, 31 y 16). Se agregó una comprobación: la
adherencia que calcula Flask en el reporte coincide con la calculada en SQL.

---

## 9. Contraseña de los usuarios de prueba

Los 14 usuarios de `03_datos.sql` tenían el hash de una contraseña que el equipo compartía por
separado. Para que cualquiera pueda probar después de cargar la base, ahora todos tienen la contraseña
`12345`.

- **No se guarda en texto.** Se generaron 14 hashes nuevos con `generate_password_hash('12345')`, el
  mismo método que ya usaban (`pbkdf2:sha256` con 1,000,000 iteraciones). Cada uno tiene su propia sal,
  así que aunque la contraseña sea la misma, los 14 hashes son distintos. El login no cambió: sigue
  comparando con `check_password_hash`.
- **Solo cambió la columna `contrasena_hash`** de los `INSERT INTO usuarios`; el resto de los datos es
  igual.
- **Prueba:** en una base recién cargada, los 13 usuarios activos entran con `12345` y `mgarcia12`
  (desactivado) no.
- **Para el equipo:** la contraseña que compartían antes ya no funciona en una base cargada con esta
  versión.
- **Riesgo:** con la app pública, cualquiera que sepa la contraseña de prueba entra como `admin`. Antes
  de la demo conviene cambiar al menos esa.

---

## 10. Correcciones después de probar en la VM

- **Gráficas oscuras:** con el sistema en modo oscuro, las gráficas salían negras (ver la sección 4,
  "Modo oscuro"). Se corrigió con una regla al final de `estilo.css`.
- **Bitácoras repetidas en los datos de prueba:** el script que generó `mongo/01_colecciones.js` le
  creaba dos veces la bitácora a los pacientes que aparecían en dos de sus listas (por ejemplo,
  PAC-2026-000003 tenía 8 registros con fechas repetidas). Se regeneró el archivo: ahora son 27 registros
  sin repetidos. Los cuestionarios y sus 130 aplicaciones quedaron idénticos.

---

## 11. Tercera ronda: rúbrica final

La rúbrica final tiene reglas que el proyecto no cumplía aunque todo funcionara:

- **Acceso a datos exclusivo por SP.** Dice: *"Si se detecta SQL embebido en Flask (fuera de llamadas a
  SP), el criterio de Stored Procedures se califica como Deficiente"*. `app.py` tenía 16 `SELECT`
  directos; varios venían del Parcial 2.
- **Tablas temporales** en al menos 3 SP de reportes, rankings o agregaciones.
- **ETL** (preprocesamiento y análisis de datos). Sin ETL, "la entrega se considera no conforme".
- **Triggers de auditoría:** al menos uno por entidad crítica.
- **Flujo de transcripción y nota SOAP** (criterio 1).

Además se hicieron los 5 pendientes de código que quedaban de `REQUERIMIENTOS.md`.

### 11.1 Flask ya no tiene SQL

Cada `SELECT` de `app.py` pasó a un SP con el patrón de `sp_obtenerpacientes` (24/09): `OUT ... REFCURSOR`
con nombre fijo, y en Flask `CALL` + `FETCH ALL FROM`. Ahora todos los `cur.execute` de `app.py` son
`CALL` o `FETCH`; una prueba automática lo revisa.

| Antes en `app.py` | Ahora |
|---|---|
| `SELECT * FROM v_indicadores` (inicio y tablero) | `sp_obtenerindicadores` |
| `SELECT ... FROM v_terapeutas` (lista y `<select>`) | `sp_obtenerterapeutas(p_estado)`: `NULL` = todos, `'activo'` para los formularios |
| `SELECT * FROM v_pacientes_terapeuta WHERE ...` | `sp_pacientesterapeuta(p_id_terapeuta)` |
| `SELECT * FROM v_sesiones_paciente WHERE ...` | `sp_sesionespaciente(p_id_paciente)` |
| `SELECT ... FROM areas / modalidades / estados_sesion / estados_plan` | `sp_obtenerareas`, `sp_obtenermodalidades`, `sp_obtenerestadossesion`, `sp_obtenerestadosplan` |
| `SELECT DISTINCT enfoque FROM planes_terapeuticos` | `sp_obtenerenfoques` |
| `SELECT * FROM fn_avanceobjetivos(...)`, `fn_adherenciapaciente(...)`, `fn_sesionespormes(...)` | `sp_avanceobjetivos`, `sp_adherenciapaciente`, `sp_sesionespormes`: el SP abre el cursor sobre la función, así que la función se sigue pudiendo usar dentro de otras consultas |
| `"SELECT * FROM " + vista` (página de consultas) | `sp_consultavista(p_vista)`: revisa que el nombre esté en la lista (`NOT IN` + `RAISE EXCEPTION`) y abre el cursor con un `IF` por vista. El nombre ya no se pega en el SQL |

`sp_consultavista` usa un `IF` por vista en lugar de `ELSIF` o SQL dinámico (`EXECUTE`), que no se
vieron en clase.

### 11.2 Tablas temporales (5 SP)

`CREATE TEMP TABLE ... ON COMMIT DROP`: la tabla existe solo durante la transacción y se borra sola al
terminar. Cada conexión tiene sus propias tablas temporales, así que dos usuarios al mismo tiempo no se
estorban. En Flask el `CALL` y el `FETCH` van en la misma transacción, así que el cursor alcanza a leerla.

| SP | Cómo usa la tabla temporal |
|---|---|
| `sp_pendientes` | Cada regla de detección hace un `INSERT INTO tmp_pendientes SELECT ...` y el cursor lee la tabla llena. **Sustituye al `UNION ALL`**, que no era de clase |
| `sp_reporteareas` | Paso 1: `CREATE TEMP TABLE ... AS SELECT` con los conteos por área. Paso 2: `UPDATE` sobre la tabla temporal para calcular la adherencia solo donde hay programadas (no divide entre 0). Antes el porcentaje lo calculaba Flask |
| `sp_rankingterapeutas` (nuevo) | Conteos por terapeuta en `tmp_carga_terapeutas` y el cursor ordena con `RANK()` |
| `sp_reporteanonimizado` (nuevo) | `tmp_consentidos` (pacientes que aceptaron el uso anonimizado) → `tmp_objetivos_anonimos` (sus objetivos sin nombres) → el cursor agrupa por enfoque con `HAVING COUNT(DISTINCT id_paciente) >= 3`: un grupo de 1 o 2 pacientes podría identificar a alguien |

En psql se ve así (también está en `pruebas/pruebas_sql.sql`):

```sql
BEGIN;
CALL sp_reporteareas(NULL);
FETCH ALL FROM cursor_reporte;
SELECT COUNT(*) FROM tmp_reporte_areas;   -- 10: existe dentro de la transaccion
COMMIT;
SELECT COUNT(*) FROM tmp_reporte_areas;   -- ERROR: ya no existe
```

El quinto SP con tabla temporal, `sp_reportemes`, se agregó después (sección 11.11).

### 11.3 Actividades, acuerdos y nota SOAP

La sesión ahora sigue los pasos 9 a 17 de la secuencia del análisis base: abrir la sesión, registrar
actividades, aplicar instrumentos, registrar notas, establecer acuerdos y cerrar.

**PostgreSQL** (las tablas `actividades_sesion` y `acuerdos` ya existían, sin pantalla):

| SP | Qué hace | Patrón |
|---|---|---|
| `sp_insertaactividad` | Actividad de la sesión, ligada (opcional) a un objetivo del plan del mismo caso | `SELECT ... INTO` + `IF` + `RAISE`, como `sp_registraavance` |
| `sp_obteneractividades` | Actividades de una sesión | refcursor |
| `sp_insertaacuerdo` | Tarea o acuerdo con fecha límite (no en el pasado) | igual que `sp_insertaactividad` |
| `sp_obteneracuerdos(p_id_paciente, p_id_sesion)` | Acuerdos del paciente; `p_id_sesion` `NULL` = de todas sus sesiones. Trae una columna `vencido` | refcursor con filtro opcional, como `sp_obtenersesiones` |
| `sp_cambiaestadoacuerdo` | Pendiente → cumplido o cancelado | `UPDATE ... SET ... WHERE id` |
| `sp_actualizanotasesion` | Llena `sesiones.observaciones` y `proxima_accion`, que existían vacías | `UPDATE` |

Los SP revisan que sea el terapeuta del caso y que la sesión esté en curso, aunque Flask ya lo revise.
Con esto, `sp_pendientes` ya detecta los acuerdos nuevos que se vencen, y el expediente responde "¿qué
acuerdos siguen pendientes?" con botones de Cumplido y Cancelar.

**Nota SOAP (MongoDB, colección `resumenes`).** El algoritmo de resumen del análisis base pide armar un
borrador con objetivo trabajado, actividad, observación, avance, acuerdo y próxima acción. Ahora ese
borrador sale en formato SOAP, y la mayoría de los datos ya no se teclea: se toman de lo capturado.

| Parte | De dónde sale |
|---|---|
| **S** (Subjetivo) | La transcripción o notas que escribe el terapeuta, más el último registro de la bitácora emocional |
| **O** (Objetivo) | Datos de la sesión, actividades (PostgreSQL) y cuestionarios aplicados con su puntuación (MongoDB) |
| **A** (Análisis) | Observación del terapeuta y avance (%) de los objetivos que se trabajaron en las actividades |
| **P** (Plan) | Acuerdos de la sesión (PostgreSQL) y próxima acción |

- **Transcripción:** el terapeuta escribe o pega lo que se habló. No se graba audio ni se usa IA: un
  audio de terapia es el dato más sensible del sistema y transcribirlo fuera del servidor no cumpliría
  el aviso de privacidad. Se guarda en el documento (`transcripcion`).
- **Orden de escritura:** primero `sp_actualizanotasesion` en PostgreSQL; si falla (por ejemplo, la
  sesión ya no está en curso) no se escribe nada en MongoDB.
- **Historial de versiones:** cada corrección guarda el texto anterior en el arreglo `versiones` con
  `$push` en el mismo `update_one` que el `$set`. El análisis base pone "historiales de edición" y
  "versiones" en MongoDB.
- **Regla nueva:** una sesión no se cierra sin su nota aprobada. Flask busca la nota aprobada en MongoDB
  antes de llamar a `sp_cambiaestadosesion`. Antes solo se pedía en un mensaje.
- **Datos de prueba:** los 10 resúmenes de `mongo/01_colecciones.js` se regeneraron en formato SOAP con
  las actividades y acuerdos reales de `03_datos.sql`. Las aplicaciones y bitácoras quedaron idénticas.

### 11.4 Usuarios

Módulo obligatorio que no tenía pantalla. Antes, un terapeuta dado de alta no podía entrar porque nadie
le creaba usuario.

- `/usuarios` (solo administrador): lista de cuentas, alta, activar o desactivar, y cambio de contraseña.
  La ficha de un terapeuta sin usuario tiene un enlace "Crear su usuario" que llega al formulario con
  ese terapeuta elegido.
- La contraseña se convierte en hash en Flask con `generate_password_hash`, del mismo paquete que el
  `check_password_hash` del login. El SP solo recibe el hash. Mínimo 8 caracteres y confirmación.
- `sp_insertausuario`: usuario sin repetir (sin importar mayúsculas); un usuario con rol terapeuta se
  liga a un terapeuta activo sin cuenta; los demás roles no se ligan.
- `sp_cambiaestadousuario`: baja lógica (la bitácora referencia al usuario, por eso no se borra). Nadie
  se desactiva a sí mismo y no se activa a un usuario cuyo terapeuta está dado de baja.
- `sp_cambiacontrasena`, `sp_obtenerusuarios`, `sp_obtenerroles`, `sp_terapeutassinusuario` (`LEFT JOIN`
  + `IS NULL`, como `v_sin_pareja`).

### 11.5 Consentimientos y reasignación

- **Alta del paciente:** dos casillas. El consentimiento de tratamiento es obligatorio en tres niveles:
  `required` en el navegador, validación en Flask y `RAISE EXCEPTION` en `sp_insertapaciente`. Además ya
  existía `CHECK (acepta_tratamiento = true)` en la tabla. El de uso anonimizado es opcional.
  `sp_insertapaciente` guarda el consentimiento en la misma transacción que el paciente y su caso.
- **Expediente:** muestra el consentimiento vigente. Recepción y administrador lo pueden cambiar;
  `sp_actualizaconsentimiento` agrega un registro nuevo en lugar de editar, así queda la historia.
  `sp_obtenerpaciente` trae el más reciente con una subconsulta `ORDER BY id DESC LIMIT 1`.
- **Reportes anonimizados:** solo cuentan a quien aceptó (11.2 y 11.7).
- **Reasignar terapeuta** (`/reasignar/<id>`, administrador y recepción): `sp_reasignaterapeuta` cancela
  las sesiones futuras del caso actual, lo finaliza (el trigger `trg_cierra_planes` cierra sus planes) y
  abre el caso nuevo con el motivo, todo en una transacción. El terapeuta anterior pierde el acceso y el
  nuevo lo gana. El historial se conserva.

### 11.6 Auditoría

**Consultas en la bitácora.** El `CHECK` de `bitacora.operacion` acepta `CONSULTA`. Abrir un expediente
o una sesión queda registrado con el usuario: responde "¿qué usuario consultó la información?". Un
intento sin permiso no se registra como consulta. La página de auditoría filtra por tabla y operación.

**Triggers de auditoría** (`07_triggers.sql`, sección 6). Una sola función, `fn_trg_auditoria`, y 9
triggers `AFTER INSERT OR UPDATE OR DELETE`, uno por entidad crítica: pacientes, terapeutas, usuarios,
consentimientos, asignaciones, planes, objetivos, sesiones y acuerdos. Guardan la fila antes y después
en la tabla nueva `auditoria`.

| Elemento | Para qué |
|---|---|
| `TG_TABLE_NAME`, `TG_OP` | Variables que PostgreSQL da dentro de un trigger: la tabla y la operación. Permiten una sola función para todas las tablas |
| `to_jsonb(NEW) - 'contrasena_hash'` | Convierte la fila a JSON y le quita el hash de la contraseña, para que no se copie a la auditoría |
| `UPDATE OF usuario, contrasena_hash, ...` | En usuarios solo se audita cuando cambian las columnas de la cuenta; el `ultimo_acceso` de cada LOGIN no |
| `usuario_bd DEFAULT CURRENT_USER` | Qué rol de la base hizo el cambio |

Bitácora y auditoría no son lo mismo: la bitácora la escribe Flask (qué usuario de ALMA hizo qué); la
auditoría la escribe la base y registra el cambio aunque se haga desde psql, fuera de la aplicación.

### 11.7 ETL de cuestionarios

Función `correr_etl()` en `app.py`, que se ejecuta con el botón "Ejecutar ETL" en Reportes:

1. **Extracción:** cuestionarios y aplicaciones de MongoDB, y de PostgreSQL los pacientes que aceptaron
   el uso anonimizado (`sp_pacientesconsentidos`).
2. **Preprocesamiento:** descarta aplicaciones de un cuestionario que no existe, sin fecha válida,
   incompletas o con respuestas fuera de escala, repetidas (misma sesión y cuestionario) y de pacientes
   sin consentimiento. La puntuación se vuelve a calcular con las respuestas. Cada descarte se cuenta.
3. **Análisis:** por cuestionario y trimestre (`2026-T1`): aplicaciones, pacientes distintos, promedio,
   mínimo, máximo y cuántas quedaron en nivel alto. Un grupo de menos de 3 pacientes no se carga (por
   mes casi todos eran de 1 o 2 pacientes, así que se usa trimestre).
4. **Carga:** `sp_limpiaindicadoresetl` + `sp_cargaindicadoretl` por indicador + `sp_registraejecucionetl`,
   todo en una transacción: `commit` al final o `rollback` si falla cualquier `CALL`. El SP de carga
   rechaza un grupo de menos de 3 pacientes o un promedio fuera del mínimo y máximo.

Tablas nuevas: `indicadores_etl` (resultado) y `ejecuciones_etl` (cada corrida con leídas, descartadas,
cargadas y el detalle). En Reportes se ven las corridas, la tabla y una gráfica de líneas. Con los datos
de prueba: 130 aplicaciones leídas, 40 descartadas por consentimiento, 9 indicadores y 7 grupos
suprimidos.

El código es Python sencillo (ciclos `for`, listas y `if`), con el mismo estilo que
`seguimiento_longitudinal`. No se usó pandas.

### 11.8 Reportes

La página de reportes tiene 4 secciones: por área, ranking de terapeutas, avance por enfoque (solo con
consentimiento) e indicadores del ETL. Cada una tiene tabla y gráfica, y se descarga con `exporting.js`.
Los porcentajes salen del SP con `::FLOAT` para que lleguen a Highcharts como número.

### 11.9 Pruebas

- `pruebas/pruebas_sql.sql` (**nuevo**): se corre con `psql -f` y deja evidencia de `BEGIN`/`COMMIT`/`ROLLBACK`,
  excepciones de los SP, los triggers (bloqueo y auditoría), las tablas temporales, las funciones, las
  vistas y el conteo de objetos. Los errores que aparecen son los esperados.
- Las 3 baterías anteriores se adaptaron a la nota SOAP y al consentimiento (55, 31 y 16 comprobaciones)
  y una nueva de 65 cubre esta ronda: que `app.py` solo tenga `CALL` y `FETCH`, las 13 consultas por SP,
  que las tablas temporales desaparezcan al terminar, usuarios, auditoría desde psql, consultas en la
  bitácora, consentimiento, acuerdos, reasignación y el ETL contra un cálculo independiente (incluidos
  datos sucios y el rollback). Las 167 pasan.

### 11.10 Archivos

| Archivo | Cambio |
|---|---|
| `sql/02_tablas.sql` | `CONSULTA` en el `CHECK` de bitácora; tablas `auditoria`, `indicadores_etl` y `ejecuciones_etl` (29 tablas) |
| `sql/04_procedimientos.sql` | `sp_insertapaciente`, `sp_obtenerpaciente`, `sp_obtenersesion`, `sp_obtenerbitacora`, `sp_pendientes` y `sp_reporteareas` modificados; 38 SP nuevos al final (69 en total) |
| `sql/07_triggers.sql` | `fn_trg_auditoria` y 9 triggers de auditoría (14 en total) |
| `mongo/01_colecciones.js` | resúmenes en formato SOAP |
| `app.py` | sin SQL; rutas de actividades, acuerdos, nota SOAP, usuarios, consentimiento, reasignación y ETL |
| `templates/usuarios.html`, `reasignar.html` | **nuevas** |
| `templates/reporte_sesion.html`, `reporte_mes.html` | **nuevas** (11.11; 28 plantillas en total) |
| `static/css/reporte.css` | **nuevo**: estilo de los dos reportes para imprimir (11.11) |
| `templates/sesion.html`, `expediente.html`, `reportes.html`, `auditoria.html`, `insertar.html`, `terapeuta.html` | secciones nuevas |
| 22 plantillas con barra | enlace "Usuarios" para el administrador |
| `pruebas/pruebas_sql.sql` | **nuevo** |

### 11.11 Ranking en el inicio y reportes para imprimir

- **Ranking en el inicio** (solo administrador): los 5 terapeutas con más sesiones cerradas en los
  últimos 90 días. Reutiliza `sp_rankingterapeutas` (tabla temporal + `RANK`), el mismo de Reportes; no
  hizo falta un SP nuevo.
- **Reporte de sesión** (`/reporte_sesion/<id>`): solo el terapeuta del caso y solo con la nota SOAP
  aprobada. Muestra los datos de la sesión (`sp_obtenersesion`), la nota aprobada (MongoDB) y el avance
  de objetivos (`sp_avanceobjetivos`). Las actividades, acuerdos y cuestionarios no se repiten aparte
  porque ya están en la nota. Queda en la bitácora como `CONSULTA`. Se abre desde la sesión ("Reporte de
  la sesión (PDF)").
- **Reporte mensual** (`/reporte_mes`, administrador y recepción): totales del mes (`sp_resumenmes`,
  con el nombre del mes de la tabla `meses`) y sesiones por terapeuta (`sp_reportemes`). Este último es
  el quinto SP con tabla temporal: crea la tabla con los conteos, borra con `DELETE` a los terapeutas sin
  sesiones ese mes y calcula la adherencia con `UPDATE`. Sin datos de pacientes. El mes se elige con un
  `<input type="month">` ('YYYY-MM'); sin mes se muestra el anterior, que es el último completo. El
  filtro usa `EXTRACT(YEAR ...)` y `EXTRACT(MONTH ...)`, como el cálculo de edad de clase. Se abre desde
  la Agenda y desde Reportes.
- **Descarga en PDF:** las dos páginas de reporte no llevan barra de navegación; el botón "Descargar PDF"
  llama a `window.print()` y en la ventana de impresión se elige "Guardar como PDF".
- **Diseño de los reportes:** usan su propia hoja de estilo, `static/css/reporte.css`, no `estilo.css`:
  una sola letra (Arial 13 px), títulos apenas más grandes, sin recuadros ni colores, y tablas con solo
  una línea entre filas. Los totales del mes van en una tabla de dos columnas, no en tarjetas. Un bloque
  `@media print` oculta los botones y el menú de Highcharts, y escala la gráfica al ancho de la hoja (sin
  eso se cortaba la última barra). Cada reporte cabe en una hoja carta.
- **Etiquetas de la nota:** la nota se arma con `S:`, `O:`, `A:` y `P:`, sin el nombre de cada parte
  entre paréntesis; quien lee una nota SOAP ya sabe qué es cada letra.

Pruebas: 18 comprobaciones nuevas (ranking solo para el administrador, permisos del reporte de sesión,
totales del mes contra SQL directo, mes inválido y tabla temporal). Las 5 baterías pasan: 185
comprobaciones.

### 11.12 Cómo probarlo en la VM

La base se carga de cero (cambiaron tablas). Los pasos completos están en el README.

1. Como `recepcion`: registra un paciente sin marcar el consentimiento (lo rechaza) y después marcándolo.
2. Como `preyes1`: abre una sesión pasada que siga programada, pásala a "En curso", agrega una actividad
   ligada a un objetivo y un acuerdo, aplica un cuestionario, genera la nota SOAP, corrígela, intenta
   cerrar la sesión (no deja), aprueba la nota y ciérrala.
3. En el expediente, marca un acuerdo como cumplido.
4. Como `admin`: crea el usuario de un terapeuta nuevo, corre el ETL en Reportes y revisa Auditoría
   (filtra por `CONSULTA` y mira los cambios de los triggers).
5. Como `recepcion`: reasigna un paciente y comprueba que el terapeuta anterior ya no lo ve.
6. `psql -U terapia_user -d terapia_final -f pruebas/pruebas_sql.sql`
7. Como `admin`: revisa el ranking del inicio. Como `preyes1`: abre el reporte de la sesión del paso 2 y
   guárdalo en PDF. Como `recepcion`: Agenda, Reporte del mes, octubre de 2026.

### 11.13 Nombre de la base: `terapia_final`

En la VM la app usa la base `terapia_final` (`DB_NAME` de `alma.env`), y así aparece también en las
pruebas y en el Excel de normalización. Pero `01_crear_bd.sql`, el README, `alma.env.ejemplo` y el valor
por defecto de `DB_NAME` en `app.py` decían `terapia`, que es la base de una versión anterior. Ahora todo
dice `terapia_final`. No cambia ningún SP, tabla ni dato.

La sección "Pasar de la versión anterior" del README ya no borra el rol `terapia_user`. No se podía:
ese rol también es dueño de las bases de los parciales. La sección también decía que se borrara la
carpeta vieja, y con ella se perdía `alma.env`. Ahora la carpeta anterior se guarda, se copia el
`alma.env` y la base se recrea con los mismos comandos de `01_crear_bd.sql` (sin `CREATE ROLE`).

### 11.14 Datos sin acentos, lista de pacientes, apertura de sesión, alta e índices

**Datos sin acentos.** Los valores de `03_datos.sql` ya no llevan acentos: textos de los catálogos
(`En revision`, `No asistio`, `Telefonica`), días, meses, áreas y datos de prueba. Los tipos que
inserta `sp_pendientes` en su tabla temporal (`Sesion sin cerrar`, `Sin sesion en 30 dias`) y la lista
`TIPOS_PENDIENTE` de `app.py` se cambiaron igual, para que el conteo del tablero coincida. Los mensajes de
`RAISE EXCEPTION` y el texto de las plantillas no son datos y conservan sus acentos.

**Lista de pacientes sin búsqueda.** `sp_obtenerpacientes` queda con un solo `IN`, `p_id_terapeuta`
(`NULL` = todos), con el patrón de la clase del 08/10. La búsqueda por nombre o código no la pide
`REQUERIMIENTOS.md`, y la lista ya se filtra por terapeuta. En `app.py`, `/pacientes` llama
`CALL sp_obtenerpacientes(%s, NULL)` e `/insertar_sesion` `CALL sp_obtenerpacientes(NULL, NULL)`.
`registros.html` ya no tiene el formulario de búsqueda.

**Apertura de una sesión.** `sp_cambiaestadosesion` permitía poner en curso, cerrar o marcar
inasistencia hasta 30 minutos antes de la hora. Ahora se permite desde el día de la sesión:

```sql
IF p_estado IN ('cerrada', 'no_asistio', 'en_curso') AND v_fecha::DATE > CURRENT_DATE THEN
    RAISE EXCEPTION 'La sesión es de otro día. Solo puede quedar programada, confirmada o cancelada';
END IF;
```

Es la misma comparación contra `CURRENT_DATE` del cálculo de edad del Parcial 1. La regla se queda:
sin ella se podría cerrar una sesión futura y la adherencia contaría una sesión que no ha pasado.

**Alta del paciente.** `sp_insertapaciente` necesita el id del paciente nuevo para crear su asignación y
su consentimiento en la misma transacción. Ahora lo lee después del `INSERT` con `SELECT ... INTO`, como
en `sp_mayor_menor_edad` (Parcial 1):

```sql
SELECT id_paciente INTO v_id_paciente
  FROM pacientes
 WHERE nombres = p_nombres
   AND apellidos = p_apellidos
   AND fecha_nacimiento = p_fecha;
```

La validación de duplicados que corre antes del `INSERT` garantiza que solo hay un paciente con ese
nombre y esa fecha de nacimiento.

**Índices `uq_asignacion_activa` y `uq_plan_vigente`.** Se quitaron de `02_tablas.sql`. Las dos reglas
las cumplen los SP:

- Un solo caso activo por paciente: `sp_insertapaciente` crea el caso de un paciente nuevo, y
  `sp_reasignaterapeuta` y `sp_bajapaciente` finalizan el caso activo antes de abrir otro o de dar de baja.
- Un solo plan abierto por caso: `sp_insertaplan` cuenta los planes vigentes o en revisión con
  `SELECT COUNT(*) INTO` (patrón de `sp_citas`, Parcial 1) y rechaza el segundo.

Quedan 18 índices, todos `CREATE INDEX` sobre llaves foráneas y columnas de filtro.

**Cloud SQL.** No se implementa. PostgreSQL y MongoDB quedan en la VM y la aplicación se conecta a los
dos con `localhost`. Se quitó la sección "Cloud SQL (pendiente)" del README.

**Pruebas.** Con los scripts 02 a 07 en una base vacía de PostgreSQL 16, `pruebas/pruebas_sql.sql` da la
misma salida que antes del cambio (siguen 29 tablas, 69 SP, 17 vistas, 3 funciones y 14 triggers).
Además:

| Prueba | Resultado |
|---|---|
| `CALL sp_obtenerpacientes(NULL, NULL)` y `(1, NULL)` | 40 y 5 pacientes |
| Alta de paciente | El paciente, su caso y su consentimiento quedan con el mismo id; el mismo nombre en mayúsculas se rechaza como duplicado |
| Sesión de mañana a `en_curso` | Se rechaza; a `confirmada` sí se acepta |
| Sesión de hoy más tarde a `en_curso` | Se acepta |
| Reasignación | El paciente queda con 1 caso activo |
| Segundo plan en el mismo caso | Se rechaza |
| `/pacientes` como `admin`, `recepcion` y `preyes1` | 40, 40 y 5 pacientes, sin buscador |

### 11.15 Comentarios del código

Los comentarios de los archivos de código se reescribieron. Ahora marcan las secciones de cada archivo
y dicen en una línea qué hace cada procedimiento, vista, función, trigger y ruta. Cuando el código lee
columnas de una fila, el comentario dice de qué SP y tabla salen con el formato
`sp_obtenerpaciente (tabla pacientes): id[0], nombres[1], codigo[11]`. No cambió ninguna instrucción. Se comprobó quitando los comentarios: `app.py` produce el mismo árbol de Python y
los archivos SQL, JavaScript, CSS y las plantillas tienen exactamente las mismas instrucciones que antes.
Después se cargó la base desde cero y `pruebas/pruebas_sql.sql` dio la misma salida.

| Archivo | Comentarios |
|---|---|
| `sql/*.sql` | Secciones y una línea por procedimiento, vista, función y trigger |
| `app.py` | 18 secciones numeradas. En cada ruta y función: qué hace (lista, formulario, solo inserta...), qué SP llama, su tabla y las columnas que lee |
| `mongo/01_colecciones.js`, `static/` | Uso del archivo y secciones |
| `templates/*.html` | Un comentario HTML por cada SP o colección que usa la plantilla, con su tabla, el rol que lo ve y las columnas que usa |

También se limpiaron los textos de pantalla que hablaban de la implementación y no le sirven al
usuario: subtítulos con nombres de SP, vistas o bases (Inicio, Pacientes, Terapeutas, Consultas,
Usuarios, Tablero y Auditoría), las notas "PostgreSQL" o "MongoDB" junto a los títulos del expediente,
la sesión y los reportes, y dos notas de Inicio que repetían lo que ya se ve. La agenda ahora se llama
"Mi agenda" para el terapeuta y avisa junto al filtro que empieza hace 90 días. La nota del ETL se
reescribió sin términos técnicos. El aviso del pie se queda en todas las páginas (lo pide el proyecto).
En la página de Consultas ya no salen el nombre de la técnica ni el de la vista. Las 13 explicaciones
dicen qué muestra cada reporte y no cómo se calcula, y las columnas "ROW_NUMBER" y "RANK" del ranking
ahora se llaman "Número" y "Lugar". La técnica de cada vista sigue en la lista `CONSULTAS` de `app.py`
y en la sección 9 del documento técnico. En el README se reescribieron 7 frases de contexto. No cambió
ninguna regla ni consulta.

### 11.16 Búsqueda en la lista de pacientes

La lista de pacientes vuelve a tener búsqueda por nombre o código. `sp_obtenerpacientes` recibe un
segundo `IN`, `p_busqueda` (`NULL` = sin búsqueda), con el mismo patrón de la clase del 08/10 que ya
usaba `p_id_terapeuta`:

```sql
WHERE (p_id_terapeuta IS NULL OR a.id_terapeuta = p_id_terapeuta)
  AND (p_busqueda IS NULL
       OR p.nombres || ' ' || p.apellidos ILIKE '%' || p_busqueda || '%'
       OR p.codigo_paciente ILIKE '%' || p_busqueda || '%')
```

`ILIKE` es `LIKE` sin distinguir mayúsculas y no se vio en clase (tabla de abajo). En `app.py`,
`/pacientes` lee `?q=` y llama `CALL sp_obtenerpacientes(%s, %s, NULL)`. `/insertar_sesion` llama
`CALL sp_obtenerpacientes(NULL, NULL, NULL)`. `registros.html` tiene el formulario `GET /pacientes` con
el botón Buscar y el enlace Limpiar. Se probó en psql: `'reyes'` regresa 3 pacientes y el terapeuta 1
con `'0000'` solo ve a los suyos.

### 11.17 Nombres de los cuestionarios, agenda y mensajes

- Los cuestionarios se llaman "Escala de animo", "Escala de ansiedad" y "Bienestar semanal". Se quitó
  "(simulada)" de los nombres y "-SIM" de las claves, que ahora son `ESC-ANIMO`, `ESC-ANSIEDAD` y
  `BIENESTAR`. El cambio está en `mongo/01_colecciones.js` (cuestionarios, aplicaciones y notas) y en
  los indicadores de los objetivos de `03_datos.sql`. La actividad de los datos de prueba ahora dice
  "Aplicacion de un cuestionario". El aviso de cada cuestionario sigue diciendo que no sirve para
  diagnosticar.
- La agenda muestra las sesiones desde hace 90 días. `sp_obtenersesiones` usa `CURRENT_DATE - 90` en
  lugar de `CURRENT_DATE - 14`, y `sesiones.html` dice "Desde hace 90 días". Con 14 días la agenda
  quedaba vacía porque los datos de prueba llegan al 28/10/2026.
- Los mensajes de pantalla ya no usan punto y coma. Cambiaron los mensajes de `sp_bajaterapeuta`,
  `sp_cambiaestadosesion`, `sp_insertaplan` y `sp_insertaobjetivo`, dos avisos de `app.py` y una nota
  de `sesion.html`. El ETL ahora dice "N descartadas (motivos), N grupos suprimidos por tener menos de 3
  pacientes, N indicadores cargados". El detalle que se guarda en `ejecuciones_etl` termina con
  ". Grupos suprimidos por tener menos de 3 pacientes: N".

No cambió ninguna regla. Se cargó la base desde cero y `pruebas/pruebas_sql.sql` dio la misma salida,
salvo el texto de los mensajes que cambiaron.

---

## Fuera de lo visto en clase

Lo que se usó y no se vio en clase, en la forma más simple posible:

| Qué | Dónde | Por qué hizo falta |
|---|---|---|
| `pymongo` (`MongoClient`, `insert_one`, `find`, `update_one`) | `app.py` | La rúbrica pide integrar MongoDB con la aplicación. En clase solo se usó `mongosh`. Son los mismos comandos con nombres de Python y las llaves entre comillas |
| Triggers (`RETURNS TRIGGER`, `CREATE TRIGGER`, `OLD`/`NEW`) | `07_triggers.sql` | La rúbrica pide al menos 5 |
| LAG, LEAD, DENSE_RANK, SUM OVER, AVG OVER, PARTITION BY | `05_vistas.sql` | La rúbrica los lista; el equipo ya usaba ROW_NUMBER y RANK |
| Tablas temporales (`CREATE TEMP TABLE ... ON COMMIT DROP`) | 5 SP de reportes (11.2 y 11.11) | La rúbrica final las pide en al menos 3 SP. Sustituyeron al `UNION ALL` de `sp_pendientes` |
| `TG_TABLE_NAME`, `TG_OP`, `to_jsonb(...) - 'llave'`, `UPDATE OF columnas` | `fn_trg_auditoria` (11.6) | La rúbrica pide un trigger de auditoría por entidad crítica; así es una sola función |
| ETL en Python (`dict.get`, `isinstance`, `sum`, `min`, `max`) | `correr_etl()` (11.7) | La rúbrica final lo pide; sin ETL la entrega "no es conforme" |
| `$push` | `/actualiza_resumen` (11.3) | Historial de versiones de la nota; el análisis base pone las versiones en MongoDB |
| `generate_password_hash` | `/registra_usuario` (11.4) | Mismo paquete que `check_password_hash` del login (Parcial 2) |
| `<details>`/`<summary>` | `auditoria.html`, `sesion.html` | Esconder el JSON de la auditoría y la transcripción; es HTML sin JavaScript |
| `window.print()` y `@media print` | reportes de sesión y mensual (11.11) | Descargar el reporte en PDF desde el navegador sin instalar nada |
| `deleteMany({})` | `mongo/01_colecciones.js` | Se usó en la práctica del 05/11, no en clase |
| `mongodump` / `mongorestore` | README | Respaldo de MongoDB; vienen con `mongodb-org` |
| Filtros de Jinja `\|length` y `is not none` | plantillas | Contar pendientes y no mostrar `None` |
| `ILIKE` con `'%' \|\| texto \|\| '%'` | `sp_obtenerpacientes` (11.16) | Buscar un paciente por nombre o código sin importar mayúsculas. Es un solo operador en el `WHERE` |

---

## Pruebas

Se probó con PostgreSQL 16, cargando los scripts 02 a 07 en una base vacía. MongoDB se simuló con
`mongomock` (la misma interfaz de `pymongo`, en memoria), con los documentos del script de `mongosh`.
El script se ejecutó con Node y un `db` simulado para comprobar que corre completo y que cada
puntuación coincide con la suma de sus respuestas. Las pruebas que hay que repetir en la VM con
MongoDB real están abajo.

**Primera ronda:** 46 comprobaciones, todas correctas:

- **Rutas por rol:** las 19 rutas para administrador, recepción y terapeuta, con el código esperado
  (200, redirección o 404).
- **Contenido clínico:** lo ve el terapeuta asignado; no lo ven el administrador ni otro terapeuta, y
  ninguno de ellos puede escribirlo.
- **Bitácora emocional:** se guarda. Se rechazan la fecha futura y la intensidad fuera de 1–10.
- **Sesión:** no se aplican cuestionarios si la sesión no está en curso. Al pasarla a en curso queda el
  historial con usuario. El cuestionario se califica bien (8 puntos, nivel medio) y se rechazan el
  duplicado, las respuestas incompletas y los valores fuera de escala.
- **Resumen:** borrador → corrección (`editado`) → aprobación → ya no cambia. Con la sesión cerrada ya
  no se puede escribir en MongoDB.
- **Avances:** se registran y el trigger actualiza el objetivo. Otro terapeuta y un valor no numérico
  se rechazan.
- **Bitácora:** el alta queda registrada; un alta rechazada no deja registro (rollback); aparecen LOGIN,
  LOGOUT y las escrituras en MongoDB. El trigger actualiza `ultimo_acceso`.
- **Tablero y reportes:** cargan con datos de las dos bases; los reportes no muestran códigos.
- **Aviso:** está en todas las páginas.
- **MongoDB apagado:** se muestra la página de error.

En psql también se probaron los triggers directamente: el `UPDATE` a una sesión cerrada, el avance a un
objetivo logrado y el cierre del plan al dar de baja al paciente. Las páginas se abrieron en Chromium
con Highcharts y no hubo errores de JavaScript.

**Segunda ronda (planes y objetivos):** 31 comprobaciones, todas correctas. Las 46 de la primera ronda se
volvieron a correr con los cambios nuevos y siguen pasando.

- **Rutas por rol:** el terapeuta del caso abre los 4 formularios; administrador, recepción y otro
  terapeuta ven el plan pero los formularios los regresan. Un plan inexistente da 404.
- **Planes:** no se crea un segundo plan abierto (mensaje del SP). La validación de Flask rechaza el
  objetivo general vacío y la fecha de hoy. La edición funciona y otro terapeuta no puede editar (lo
  rechaza el SP). El formulario de edición sale precargado, con el enfoque `selected` y la fecha.
- **Objetivos:** el alta guarda los decimales como `NUMERIC`. Se rechazan la meta igual al valor
  inicial (SP) y un valor no numérico (Flask). La edición funciona y el formulario no trae el valor
  inicial. Un avance pasa el objetivo a "En progreso" y el plan muestra 40 % (4 en un objetivo de 2 a 7).
  Al descartarlo ya no se puede editar.
- **Estados:** vigente → en revisión → cerrado. Un plan cerrado no muestra acciones y no se reabre.
  Después de cerrarlo se puede crear uno nuevo, y el expediente muestra los dos.
- **Bitácora:** cada operación aceptada deja su registro; las rechazadas no. La auditoría filtra por
  `objetivos`.

**Permiso del terapeuta:** 16 comprobaciones, todas correctas. Las otras dos baterías se volvieron a
correr y siguen pasando; solo se cambió lo que se esperaba en dos rutas donde un terapeuta abría una
sesión y un plan ajenos, que ahora lo regresan a la lista.

- **Lista:** el terapeuta ve solo a sus 5 pacientes, también al buscar. El título dice "Mis pacientes".
  Administrador y recepción ven a los 40.
- **Detalle:** el expediente, la sesión y el plan de un paciente ajeno regresan a la lista con el aviso.
  Los propios abren. Administrador y recepción abren los de cualquier paciente. Un paciente
  inexistente sigue dando 404.
- **Agenda:** sigue sin sesiones ajenas.

### Para probar en la VM

1. Carga todo como dice el README (pasos 4 a 6).
2. Entra como `preyes1` y abre el expediente de PAC-2026-000004: deben salir objetivos, adherencia,
   seguimiento con "Cambio relevante: mejora" y la bitácora.
3. En la agenda, abre una sesión pasada que siga programada o confirmada y cámbiala a "En curso".
   Aplica un cuestionario, genera el resumen, corrígelo y apruébalo. Después cierra la sesión.
4. En `mongosh alma`, revisa `db.aplicaciones.find({ id_sesion: <id> })` y `db.resumenes.find({ id_sesion: <id> })`.
5. Entra como `admin`: revisa el tablero, descarga una gráfica en PDF desde Reportes y busca los movimientos en Auditoría.

---

## Pendiente y decisiones abiertas

**Código:** los 5 pendientes de la ronda anterior quedaron hechos en la sección 11 (actividades y
acuerdos, usuarios, consentimientos, reasignación y consultas en la auditoría). También se resolvieron
dos observaciones anteriores: la sesión ya no se cierra sin la nota aprobada, y los acuerdos ya están en
su tabla, así que `sp_pendientes` detecta los vencidos.

**Falta para la entrega** (no es código):

- Despliegue: la aplicación ya es pública en la VM, con PostgreSQL y MongoDB en la misma VM. Cloud SQL
  no se implementa (sección 11.14). Confirmar qué se publica en ubiquitous.
- Documento técnico (individual y editable), manual de usuario, video de YouTube, Excel de
  normalización, dump SQL y el paquete `.zip`/`.tar.gz`.
- La nota SOAP cubre el criterio 1 de la rúbrica con transcripción escrita, sin audio (sección 11.3).
  Conviene mencionarlo en la presentación.

**Limitaciones que se dejan documentadas:**

- **No hay recordatorios de sesiones** (correo o mensaje). Las alertas solo se ven dentro de la app.
- **No hay cifrado de campos.** Se protege con roles, hash de contraseñas y auditoría.
- **MongoDB no tiene índices.** Con este volumen no hace falta; `createIndex` no se vio en clase.
- **`03_datos.sql` tiene fechas del 18/10/2026.** Por eso salen tantos pendientes; es esperado.
