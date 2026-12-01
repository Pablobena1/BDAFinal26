# ALMA - Seguimiento terapéutico (Proyecto Final)

Aplicación Flask + PostgreSQL + MongoDB que usa
stored procedures con refcursor, `conectar()`, plantillas Jinja, gráficas de Highcharts y estilos en
`static/css/estilo.css`.

> ALMA es un proyecto académico. No sustituye la atención profesional ni debe usarse para responder
> emergencias. Los cuestionarios son simulados y no sirven para diagnosticar.

Los cambios del proyecto, con el porqué de cada uno, están en [`docs/CAMBIOS.md`](docs/CAMBIOS.md).

## Estructura

```
ProyectoFinal/
├── app.py                     rutas de Flask, login, roles, bitácora, ETL y conexión a las dos bases (sin SQL: solo CALL)
├── alma.env.ejemplo           variables de entorno (copiar como alma.env)
├── sql/
│   ├── 01_crear_bd.sql        rol terapia_user y base terapia_final (como postgres)
│   ├── 02_tablas.sql          29 tablas: 17 principales, 10 catálogos y 2 de fechas en español
│   ├── 03_datos.sql           datos ficticios, incluidos los usuarios de prueba
│   ├── 04_procedimientos.sql  69 stored procedures (5 con tablas temporales)
│   ├── 05_vistas.sql          17 vistas: 4 que leen las páginas y 13 de consulta
│   ├── 06_funciones.sql       3 funciones (RETURNS TABLE)
│   └── 07_triggers.sql        14 triggers: 5 de reglas de negocio y 9 de auditoría
├── mongo/
│   └── 01_colecciones.js      4 colecciones de MongoDB con datos de prueba (se carga con mongosh)
├── pruebas/
│   └── pruebas_sql.sql        pruebas de la base para psql (transacciones, excepciones, triggers, temporales)
├── templates/                 28 plantillas (las de pantalla traen su barra, sus mensajes y el aviso;
│                              reporte_sesion y reporte_mes son hojas para imprimir, sin barra)
├── static/
│   ├── css/estilo.css
│   ├── css/reporte.css        estilo de los reportes para imprimir
│   └── js/validaciones.js
└── docs/
    ├── REQUERIMIENTOS.md      instrucciones del proyecto
    └── CAMBIOS.md             historial de cambios
```

## Módulos

- **Pacientes, terapeutas y sesiones:** el CRUD completo de cada uno (registrar, listar, ver detalle,
  editar y dar de baja). Ningún registro se borra: la baja es lógica (paciente o terapeuta
  `inactivo`, sesión `cancelada`), así el historial se conserva.
- **Planes terapéuticos y objetivos:** el terapeuta del caso crea el plan, le agrega objetivos medibles
  (indicador, valor inicial y meta), los edita o descarta, y pasa el plan a revisión o lo cierra. Un
  caso tiene un solo plan abierto a la vez y un plan cerrado ya no cambia. Administrador y recepción
  pueden ver todos los planes; el terapeuta, los de sus pacientes.
- **Avance de objetivos:** el expediente muestra el avance de cada objetivo (`fn_avanceobjetivos`) y la
  adherencia del paciente (`fn_adherenciapaciente`). El terapeuta asignado registra avances.
- **Sesión:** el terapeuta la pone en curso, registra actividades y acuerdos (PostgreSQL), aplica
  cuestionarios y genera la nota SOAP (MongoDB) con la transcripción y lo capturado. La corrige, la
  aprueba y solo entonces puede cerrar la sesión.
- **Contenido clínico (MongoDB):** cuestionarios simulados, bitácora emocional, seguimiento longitudinal
  de puntuaciones y nota SOAP de cada sesión con su historial de versiones. Solo lo ve y lo escribe el
  terapeuta asignado.
- **Usuarios** (administrador): alta, activar o desactivar y cambio de contraseña.
- **Consentimientos y reasignación:** el alta del paciente exige el consentimiento de tratamiento; el de
  uso anonimizado decide si entra a los reportes. Recepción y administrador pueden reasignar terapeuta.
- **Pendientes:** sesiones sin cerrar, pacientes sin sesión reciente, planes por revisar y acuerdos
  vencidos (`sp_pendientes`).
- **Tablero** (administrador): gráficas de las dos bases, solo con indicadores agregados.
- **Inicio:** indicadores para todos, pendientes para el terapeuta y, para el administrador, los 5
  terapeutas con más sesiones cerradas en 90 días.
- **Reportes** (administrador): por área, ranking de terapeutas, avance por enfoque (solo pacientes con
  consentimiento) e indicadores del ETL. Se descargan desde el menú de cada gráfica (PNG o PDF).
- **Reportes para imprimir:** reporte de una sesión (el terapeuta del caso, con la nota aprobada) y
  reporte mensual (administrador y recepción). El botón "Descargar PDF" abre la impresión del navegador.
- **ETL** (administrador, botón en Reportes): lee las aplicaciones de MongoDB, las limpia, calcula
  indicadores por trimestre y los carga en PostgreSQL.
- **Auditoría** (administrador): bitácora de operaciones y consultas de PostgreSQL y MongoDB, y los
  cambios que registran los triggers en las entidades críticas.
- **Consultas** (administrador): los 7 tipos de JOIN, agregaciones, 2 subconsultas, una CTE y
  funciones de ventana (ROW_NUMBER, RANK, DENSE_RANK, LAG, LEAD, SUM OVER y AVG OVER). Cada una es una vista.

## Cómo se reparte la lógica

- **Modificar datos en PostgreSQL:** siempre con un stored procedure (`CALL` + `commit`). Las reglas de
  negocio están en el SP y, si no se cumplen, el SP lanza `RAISE EXCEPTION`; Flask hace `rollback` y
  muestra el mensaje. Todo pasa por la función `ejecutar()` de `app.py`, que en la misma transacción
  registra la operación en la bitácora (`sp_registrabitacora`).
- **Reglas automáticas:** los triggers de `07_triggers.sql` (bloquear sesiones cerradas, validar avances,
  actualizar el objetivo, cerrar planes de casos terminados y guardar el último acceso).
- **Leer:** siempre con un stored procedure con refcursor
  (`CALL sp_obtenerpaciente(%s, NULL)` + `FETCH ALL FROM cursor_paciente`). Las vistas y las funciones
  también se leen a través de un SP (`sp_obtenerindicadores`, `sp_avanceobjetivos`, ...). Flask no tiene
  ningún `SELECT`: la rúbrica exige acceso a datos exclusivo por SP.
- **MongoDB:** `insert_one`, `find` (con filtro y proyección) y `update_one` con `$set`, los mismos
  comandos de `mongosh` con su nombre en Python. Como entre las dos bases no hay llaves foráneas, antes de
  escribir en MongoDB Flask revisa en PostgreSQL que la sesión o el paciente existan, que sean del
  terapeuta y que la sesión esté en curso.

### Qué va en cada base

| PostgreSQL (relaciones claras, integridad) | MongoDB (estructura variable, texto largo) |
|---|---|
| Usuarios, roles, terapeutas, pacientes, consentimientos | `cuestionarios`: cada uno con distinto número de preguntas y su escala |
| Asignaciones, planes, objetivos y avances | `aplicaciones`: respuestas, puntuación y nivel de cada aplicación |
| Sesiones, acuerdos, actividades, historial de estados | `bitacoras`: bitácora emocional (texto libre y campos opcionales) |
| Bitácora de operaciones y auditoría por triggers | `resumenes`: nota SOAP con transcripción, borrador, texto final, versiones y aprobación |
| Indicadores del ETL | |

## Usuarios y roles

| Rol | Usuario de prueba | Puede |
|---|---|---|
| administrador | `admin` | todo lo administrativo, usuarios, tablero, reportes, ETL, auditoría y consultas; no ve el contenido clínico |
| recepcion | `recepcion` | pacientes (con su consentimiento y reasignación), sesiones y reporte mensual; ve a los terapeutas pero no los modifica |
| terapeuta | `preyes1`, `sgarcia2`, ... | solo consulta a sus pacientes asignados (lista, expediente, sesiones y planes); en la agenda solo ve sus sesiones y solo cambia el estado de las suyas; crea y modifica los planes y objetivos, registra el contenido clínico y los avances de sus pacientes, y descarga el reporte de sus sesiones |

Los permisos se revisan en el servidor (`revisar_acceso`, `puede_consultar` y `es_su_paciente` en cada
ruta, y `p_id_terapeuta` en los SP de la lista de pacientes y de la agenda), no solo en los menús.

Todos los usuarios de prueba tienen la contraseña `12345`. En `03_datos.sql` no está escrita: cada
usuario tiene su propio hash `pbkdf2:sha256` (con sal distinta), que es lo que compara
`check_password_hash` al iniciar sesión. `mgarcia12` está desactivado a propósito y no puede entrar.
Como la aplicación queda pública, antes de la demo cambia al menos la de `admin` en Usuarios (las
contraseñas nuevas piden 8 caracteres). Para probar el contenido clínico usa `preyes1`: sus pacientes (por ejemplo PAC-2026-000004)
ya tienen cuestionarios, bitácoras y resúmenes.

## Instalación en la VM

1. Sube `ProyectoFinal.tar.gz` con UPLOAD FILE del SSH-in-browser y extráelo en `~/Proyectos`:

   ```bash
   mv ~/ProyectoFinal.tar.gz ~/Proyectos/
   cd ~/Proyectos
   tar -xzf ProyectoFinal.tar.gz
   ```

2. Instala la librería de MongoDB para Python (Flask y psycopg ya estaban instalados):

   ```bash
   pip3 install --user pymongo
   ```

3. Crea tu archivo de variables y cárgalo. Elige una contraseña nueva para la base
   (`terapia2026` ya quedó publicada en el historial de git) y genera la `SECRET_KEY`:

   ```bash
   cd ~/Proyectos/ProyectoFinal
   cp alma.env.ejemplo alma.env
   python3 -c "import secrets; print(secrets.token_hex(32))"
   nano alma.env
   source alma.env
   ```

   `source alma.env` se repite cada vez que abres una terminal nueva.

4. Crea el rol y la base. La contraseña sale de la variable, no está escrita en ningún archivo:

   ```bash
   cd ~/Proyectos/ProyectoFinal/sql
   sudo -u postgres psql -v clave="$DB_PASSWORD" < 01_crear_bd.sql
   ```

5. Carga los scripts en este orden:

   ```bash
   export PGPASSWORD=$DB_PASSWORD
   psql -U terapia_user -d terapia_final -f 02_tablas.sql
   psql -U terapia_user -d terapia_final -f 03_datos.sql
   psql -U terapia_user -d terapia_final -f 04_procedimientos.sql
   psql -U terapia_user -d terapia_final -f 05_vistas.sql
   psql -U terapia_user -d terapia_final -f 06_funciones.sql
   psql -U terapia_user -d terapia_final -f 07_triggers.sql
   ```

   Los triggers van al final, después de los datos de prueba, para que no se activen con esos INSERT.
   Para revisar la base (y sacar evidencia), corre las pruebas desde la carpeta del proyecto:

   ```bash
   cd ~/Proyectos/ProyectoFinal
   psql -U terapia_user -d terapia_final -f pruebas/pruebas_sql.sql
   ```

   Algunas pruebas terminan en `ERROR` a propósito: es la validación, el trigger o la excepción que se
   está probando.

6. Carga MongoDB (el servicio `mongod` ya tiene que estar instalado y corriendo):

   ```bash
   sudo systemctl status mongod --no-pager
   cd ~/Proyectos/ProyectoFinal/mongo
   mongosh alma --file 01_colecciones.js
   ```

   Para revisar, entra con `mongosh alma` y corre `show collections`. Deben salir `aplicaciones`,
   `bitacoras`, `cuestionarios` y `resumenes`. El script se puede volver a correr: primero vacía las
   colecciones.

7. Arranca la aplicación:

   ```bash
   cd ~/Proyectos/ProyectoFinal
   export FLASK_APP=app.py
   flask run --host=0.0.0.0
   ```

   y abre `http://<IP externa de la VM>:5000`. Si falta `DB_PASSWORD` o `SECRET_KEY`, Flask no
   arranca (`KeyError`): te faltó `source alma.env`. Si MongoDB está apagado, las páginas con contenido
   clínico muestran "Sin conexión con MongoDB" y el resto sigue funcionando.

## Pasar de la versión anterior

Las tablas, los procedimientos y los datos cambiaron, así que hay que recrear la base. La tercera
ronda agregó 3 tablas y cambió parámetros de varios SP, así que no se puede cargar encima de la base
anterior. El rol `terapia_user` se conserva (también es dueño de otras bases de la VM), por eso
aquí no se usa `01_crear_bd.sql`.

1. Detén Flask (Ctrl+C) para que no haya conexiones abiertas a la base.
2. Respalda la base actual, con la `DB_PASSWORD` del `alma.env` anterior ya cargada:

   ```bash
   mkdir -p ~/respaldos
   export PGPASSWORD=$DB_PASSWORD
   pg_dump -U terapia_user -d terapia_final > ~/respaldos/terapia_final_antes.sql
   ```

3. Guarda la carpeta anterior, extrae la nueva y copia tu `alma.env` (no viene en el tar):

   ```bash
   mv ~/Proyectos/ProyectoFinal ~/Proyectos/ProyectoFinal_anterior
   cd ~/Proyectos
   tar -xzf ProyectoFinal.tar.gz
   cp ~/Proyectos/ProyectoFinal_anterior/alma.env ~/Proyectos/ProyectoFinal/
   ```

4. Recrea la base con lo mismo que hace `01_crear_bd.sql`, sin crear el rol:

   ```bash
   sudo -u postgres psql -c "DROP DATABASE terapia_final"
   sudo -u postgres psql -c "CREATE DATABASE terapia_final OWNER terapia_user"
   sudo -u postgres psql -c "ALTER DATABASE terapia_final SET timezone TO 'America/Monterrey'"
   sudo -u postgres psql -d terapia_final -c "ALTER SCHEMA public OWNER TO terapia_user"
   ```

5. Repite los pasos 5 a 7. MongoDB sí se recarga encima: el script vacía las colecciones primero.

## Cambiar la contraseña de la base

Si la base ya existe y solo quieres cambiar la contraseña publicada:

```bash
sudo -u postgres psql -c "ALTER ROLE terapia_user WITH PASSWORD 'nueva-contrasena'"
```

y pon la misma en `DB_PASSWORD` dentro de `alma.env`. Borrar la contraseña del historial de git
no basta: cualquiera que ya clonó el repositorio la tiene, por eso hay que cambiarla.

## Respaldo y recuperación

Respaldo de PostgreSQL con `pg_dump`:

```bash
mkdir -p ~/respaldos
pg_dump -U terapia_user -d terapia_final > ~/respaldos/terapia_backup.sql
ls -lh ~/respaldos/terapia_backup.sql
```

El archivo trae las tablas, los datos, los procedimientos, las funciones, las vistas y los triggers.
Recuperación en una base nueva:

```bash
sudo -u postgres psql -c "CREATE DATABASE terapia_restaurada OWNER terapia_user"
psql -U terapia_user -d terapia_restaurada -f ~/respaldos/terapia_backup.sql
```

Respaldo y recuperación de MongoDB con `mongodump` y `mongorestore`, que vienen con el paquete
`mongodb-org`:

```bash
mongodump --db=alma --out=$HOME/respaldos/mongo
mongorestore --nsInclude="alma.*" --drop $HOME/respaldos/mongo
```

`--drop` reemplaza las colecciones que ya existan por las del respaldo.

## Datos de prueba

`03_datos.sql` no trae los id: los asigna `IDENTITY`, así que solo funciona en una base vacía.
`mongo/01_colecciones.js` usa esos mismos id (`id_paciente`, `id_sesion`), así que también depende de
cargar `03_datos.sql` en una base vacía.
Las fechas de las sesiones se generaron el 18/10/2026: las de "hoy" y "próximas" se van quedando
en el pasado conforme pasan los días. Por eso salen muchos pendientes.
Para probar el flujo clínico, entra como `preyes1`, abre una sesión pasada que siga programada o
confirmada y cámbiala a "En curso": desde ahí se registran actividades y acuerdos, se aplican
cuestionarios y se genera la nota SOAP.
