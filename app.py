from flask import Flask, request, render_template, redirect, url_for, session, flash
from werkzeug.security import check_password_hash, generate_password_hash
from datetime import date, datetime
from pymongo import MongoClient
from pymongo.errors import PyMongoError
import os
import psycopg

app = Flask(__name__)


# ==========================================================================================
# 1. CONFIGURACION Y CONEXIONES
# ==========================================================================================

# Variables de entorno (ver alma.env.ejemplo)
DB_HOST = os.environ.get('DB_HOST', 'localhost')
DB_NAME = os.environ.get('DB_NAME', 'terapia_final')
DB_USER = os.environ.get('DB_USER', 'terapia_user')
DB_PASSWORD = os.environ['DB_PASSWORD']
app.secret_key = os.environ['SECRET_KEY']

MONGO_HOST = os.environ.get('MONGO_HOST', 'localhost')
MONGO_DB = os.environ.get('MONGO_DB', 'alma')


# Conexion nueva a PostgreSQL. Cada ruta abre la suya y la cierra al terminar
def conectar():
  return psycopg.connect(
    host=DB_HOST,
    dbname=DB_NAME,
    user=DB_USER,
    password=DB_PASSWORD
  )


# Conexion a MongoDB (falla a los 3 segundos si no responde)
def conectar_mongo():
  return MongoClient(MONGO_HOST, 27017, serverSelectionTimeoutMS=3000)


# ==========================================================================================
# 2. ACCESO, TRANSACCIONES Y ERRORES
# ==========================================================================================

# Revisa que haya sesion y que el rol este en la lista. Regresa la redireccion o None
def revisar_acceso(roles):
  if 'id_usuario' not in session:
    flash('Inicia sesión para continuar.', 'aviso')
    return redirect(url_for('login'))
  if roles and session['rol'] not in roles:
    flash('Tu usuario no tiene acceso a esa sección.', 'error')
    return redirect(url_for('principal'))
  return None


# Escritura: CALL al SP y registro en sp_registrabitacora (tabla bitacora) en la misma transaccion.
# Si algo falla hace rollback. bitacora: tabla[0], operacion[1], id_registro[2], detalle[3]
def ejecutar(sql, parametros, mensaje_exito, bitacora=None):
  conexion = conectar()
  cur = conexion.cursor()
  try:
    cur.execute(sql, parametros)
    if bitacora:
      cur.execute("CALL sp_registrabitacora(%s, %s, %s, %s, %s)",
                  (session.get('id_usuario'), bitacora[0], bitacora[1], bitacora[2], bitacora[3]))
    conexion.commit()
    flash(mensaje_exito, 'exito')
    exito = True
  except psycopg.Error as e:
    conexion.rollback()
    flash('No se guardó: ' + str(e.diag.message_primary), 'error')
    exito = False
  cur.close()
  conexion.close()
  return exito


# LOGIN, LOGOUT, consultas y escrituras en MongoDB con sp_registrabitacora (tabla bitacora)
def registrar_bitacora(tabla, operacion, id_registro, detalle):
  conexion = conectar()
  cur = conexion.cursor()
  cur.execute("CALL sp_registrabitacora(%s, %s, %s, %s, %s)",
              (session.get('id_usuario'), tabla, operacion, id_registro, detalle))
  conexion.commit()
  cur.close()
  conexion.close()


# Paginas de error: sin PostgreSQL, sin MongoDB y registro no encontrado
@app.errorhandler(psycopg.OperationalError)
def sin_conexion(error):
  return render_template('error.html', Titulo='Sin conexión con la base de datos',
                         Mensaje='Revisa que PostgreSQL esté encendido y que las variables DB_* sean correctas.'), 503


@app.errorhandler(PyMongoError)
def sin_conexion_mongo(error):
  return render_template('error.html', Titulo='Sin conexión con MongoDB',
                         Mensaje='Revisa que el servicio mongod esté encendido y que MONGO_HOST sea correcto.'), 503


def no_encontrado():
  return render_template('error.html', Titulo='Página no encontrada',
                         Mensaje='La dirección no existe o el registro fue eliminado.'), 404


# ==========================================================================================
# 3. LOGIN Y LOGOUT
# ==========================================================================================

# Formulario de login y su envio. sp_login (tabla usuarios): id[0], contrasena_hash[1], rol[2],
# id_terapeuta[3], activo[4]
@app.route('/login', methods=['GET', 'POST'])
def login():
  if request.method == 'GET':
    return render_template('login.html', Usuario='')

  usuario = request.form['usuario'].strip()
  contrasena = request.form['contrasena']

  conexion = conectar()
  cur = conexion.cursor()
  cur.execute("CALL sp_login(%s, NULL)", (usuario,))
  cur.execute("FETCH ALL FROM cursor_login")
  Datos = cur.fetchone()
  cur.close()
  conexion.close()

  # La contrasena se compara contra el hash
  if Datos is None or not Datos[4] or not check_password_hash(Datos[1], contrasena):
    flash('Usuario o contraseña incorrectos, o el usuario está desactivado.', 'error')
    return render_template('login.html', Usuario=usuario)

  session['id_usuario'] = Datos[0]
  session['usuario'] = usuario
  session['rol'] = Datos[2]
  session['id_terapeuta'] = Datos[3]
  registrar_bitacora('usuarios', 'LOGIN', Datos[0], 'Inicio de sesion')
  return redirect(url_for('principal'))


# Cierra la sesion y deja LOGOUT en la bitacora
@app.route('/logout', methods=['POST'])
def logout():
  if 'id_usuario' in session:
    registrar_bitacora('usuarios', 'LOGOUT', session['id_usuario'], 'Cierre de sesion')
  session.clear()
  flash('Sesión cerrada.', 'exito')
  return redirect(url_for('login'))


# ==========================================================================================
# 4. VALIDACIONES DEL SERVIDOR
# ==========================================================================================

# De 7 a 20 caracteres: digitos, espacios, +, - y parentesis
def telefono_valido(telefono):
  if len(telefono) < 7 or len(telefono) > 20:
    return False
  for caracter in telefono:
    if caracter not in '0123456789 +()-':
      return False
  return True


# Revisa los campos de insertar.html y actualizar.html. Regresa la lista de errores
def validar_paciente(formulario):
  errores = []
  if not formulario['nombres'].strip() or not formulario['apellidos'].strip():
    errores.append('Nombres y apellidos son obligatorios.')
  try:
    nacimiento = date.fromisoformat(formulario['fecha_nacimiento'])
    if nacimiento > date.today():
      errores.append('La fecha de nacimiento no puede ser futura.')
  except ValueError:
    errores.append('La fecha de nacimiento no es válida.')
  if formulario['telefono'] and not telefono_valido(formulario['telefono']):
    errores.append('El teléfono solo puede tener dígitos, espacios, +, - y paréntesis (7 a 20 caracteres).')
  if formulario['telefono_emergencia'] and not telefono_valido(formulario['telefono_emergencia']):
    errores.append('El teléfono de emergencia no tiene un formato válido.')
  return errores


# Revisa los campos de insertar_terapeuta.html y editar_terapeuta.html
def validar_terapeuta(formulario):
  errores = []
  if not formulario['nombres'].strip() or not formulario['apellidos'].strip():
    errores.append('Nombres y apellidos son obligatorios.')
  if not formulario['cedula_profesional'].strip():
    errores.append('La cédula profesional es obligatoria.')
  if formulario['telefono'] and not telefono_valido(formulario['telefono']):
    errores.append('El teléfono solo puede tener dígitos, espacios, +, - y paréntesis (7 a 20 caracteres).')
  return errores


# Revisa el objetivo general y que la fecha de revision sea posterior a hoy
def validar_plan(formulario):
  errores = []
  if not formulario['objetivo_general'].strip():
    errores.append('El objetivo general es obligatorio.')
  try:
    revision = date.fromisoformat(formulario['fecha_revision'])
    if revision <= date.today():
      errores.append('La fecha de revisión debe ser posterior a hoy.')
  except ValueError:
    errores.append('La fecha de revisión no es válida.')
  return errores


# Revisa descripcion, indicador y que la meta y el valor inicial sean numeros no negativos
def validar_objetivo(formulario):
  errores = []
  if not formulario['descripcion'].strip() or not formulario['indicador'].strip():
    errores.append('La descripción y el indicador son obligatorios.')
  try:
    meta = float(formulario['valor_meta'])
    if meta < 0:
      errores.append('La meta no puede ser negativa.')
  except ValueError:
    errores.append('La meta debe ser un número.')
  if 'valor_inicial' in formulario:
    try:
      if float(formulario['valor_inicial']) < 0:
        errores.append('El valor inicial no puede ser negativo.')
    except ValueError:
      errores.append('El valor inicial debe ser un número.')
  return errores


# Un flash por cada error de validacion
def mostrar_errores(errores):
  for error in errores:
    flash(error, 'error')


# ==========================================================================================
# 5. LISTAS PARA LOS FORMULARIOS
# ==========================================================================================

# Terapeutas activos para el <select>. sp_obtenerterapeutas (vista v_terapeutas)
def obtener_terapeutas_activos():
  conexion = conectar()
  cur = conexion.cursor()
  cur.execute("CALL sp_obtenerterapeutas(%s, NULL)", ('activo',))
  cur.execute("FETCH ALL FROM cursor_terapeutas")
  Terapeutas = cur.fetchall()
  cur.close()
  conexion.close()
  return Terapeutas


# Areas para el <select>. sp_obtenerareas (tabla areas)
def obtener_areas():
  conexion = conectar()
  cur = conexion.cursor()
  cur.execute("CALL sp_obtenerareas(NULL)")
  cur.execute("FETCH ALL FROM cursor_areas")
  Areas = cur.fetchall()
  cur.close()
  conexion.close()
  return Areas


# Enfoques ya usados para la lista de sugerencias. sp_obtenerenfoques (tabla planes_terapeuticos)
def obtener_enfoques():
  conexion = conectar()
  cur = conexion.cursor()
  cur.execute("CALL sp_obtenerenfoques(NULL)")
  cur.execute("FETCH ALL FROM cursor_enfoques")
  Enfoques = cur.fetchall()
  cur.close()
  conexion.close()
  return Enfoques


# Estados del plan para el <select>. sp_obtenerestadosplan (tabla estados_plan)
def obtener_estados_plan():
  conexion = conectar()
  cur = conexion.cursor()
  cur.execute("CALL sp_obtenerestadosplan(NULL)")
  cur.execute("FETCH ALL FROM cursor_estados_plan")
  Estados = cur.fetchall()
  cur.close()
  conexion.close()
  return Estados


# Modalidades para el <select>. sp_obtenermodalidades (tabla modalidades)
def obtener_modalidades():
  conexion = conectar()
  cur = conexion.cursor()
  cur.execute("CALL sp_obtenermodalidades(NULL)")
  cur.execute("FETCH ALL FROM cursor_modalidades")
  Modalidades = cur.fetchall()
  cur.close()
  conexion.close()
  return Modalidades


# Estados de la sesion para el <select>. sp_obtenerestadossesion (tabla estados_sesion)
def obtener_estados_sesion():
  conexion = conectar()
  cur = conexion.cursor()
  cur.execute("CALL sp_obtenerestadossesion(NULL)")
  cur.execute("FETCH ALL FROM cursor_estados_sesion")
  Estados = cur.fetchall()
  cur.close()
  conexion.close()
  return Estados


# ==========================================================================================
# 6. PERMISOS CLINICOS Y ALGORITMOS
# ==========================================================================================

TIPOS_PENDIENTE = ['Sesion sin cerrar', 'Sin sesion en 30 dias', 'Plan por revisar', 'Acuerdo vencido']

ESTADOS_ANIMO = ['tranquilo', 'contento', 'motivado', 'cansado', 'ansioso', 'triste', 'enojado', 'otro']


# Contenido clinico: solo el terapeuta del caso
def es_su_paciente(id_terapeuta_caso):
  return session['rol'] == 'terapeuta' and session['id_terapeuta'] == id_terapeuta_caso


# El terapeuta solo consulta a sus pacientes, los demas roles a todos
def puede_consultar(id_terapeuta_caso):
  return session['rol'] != 'terapeuta' or session['id_terapeuta'] == id_terapeuta_caso


# Mensaje y regreso cuando el terapeuta no puede ver al paciente
def sin_permiso():
  flash('Solo puedes consultar a los pacientes que tienes asignados.', 'error')
  return redirect(url_for('pacientes'))


# Antes de escribir en MongoDB: la sesion existe, es del terapeuta y esta en curso.
# sp_obtenersesion (tabla sesiones): estado[8], id_terapeuta[14]
def sesion_para_escribir(id_sesion):
  Sesion = obtener_sesion(id_sesion)
  if Sesion is None:
    flash('La sesión no existe.', 'error')
    return None
  if not es_su_paciente(Sesion[14]):
    flash('Solo el terapeuta asignado puede registrar contenido clínico.', 'error')
    return None
  if Sesion[8] != 'en_curso':
    flash('El contenido clínico solo se registra mientras la sesión está en curso.', 'error')
    return None
  return Sesion


# Nivel bajo, medio o alto segun los rangos del cuestionario
def interpretar(cuestionario, puntuacion):
  if puntuacion <= cuestionario['rango_bajo']:
    return 'bajo'
  if puntuacion <= cuestionario['rango_medio']:
    return 'medio'
  return 'alto'


# Cambio de cada cuestionario entre la primera, la anterior y la ultima aplicacion (coleccion aplicaciones).
# Regresa Seguimiento para la tabla y Series para la grafica: cuestionario[0], puntos[1], fechas[2]
def seguimiento_longitudinal(cuestionarios, aplicaciones):
  Seguimiento = []
  Series = []
  for cuestionario in cuestionarios:
    puntuaciones = []
    fechas = []
    for aplicacion in aplicaciones:
      if aplicacion['clave'] == cuestionario['clave']:
        puntuaciones.append(aplicacion['puntuacion'])
        fechas.append(aplicacion['fecha'][:10])
    if len(puntuaciones) == 0:
      continue

    primera = puntuaciones[0]
    actual = puntuaciones[-1]
    anterior = None
    cambio_anterior = None
    if len(puntuaciones) > 1:
      anterior = puntuaciones[-2]
      cambio_anterior = actual - anterior
    cambio_total = actual - primera
    porcentaje = None
    if primera != 0:
      porcentaje = round(cambio_total * 100 / primera, 1)

    if cambio_total == 0:
      tendencia = 'sin cambio'
    elif (cuestionario['mejor'] == 'bajar' and cambio_total < 0) or (cuestionario['mejor'] == 'subir' and cambio_total > 0):
      tendencia = 'mejora'
    else:
      tendencia = 'empeora'
    relevante = abs(cambio_total) >= cuestionario['cambio_relevante']

    Seguimiento.append((cuestionario['nombre'], len(puntuaciones), primera, anterior, actual,
                        cambio_anterior, cambio_total, porcentaje, tendencia, relevante,
                        interpretar(cuestionario, actual), fechas[-1]))
    Series.append((cuestionario['nombre'], puntuaciones, fechas))
  return Seguimiento, Series


# Borrador de la nota SOAP. El terapeuta lo revisa, lo puede corregir y despues lo aprueba.
# Sesion de sp_obtenersesion (tabla sesiones): numero[1], fecha[2], duracion[4], modalidad_texto[6]
# Actividades de sp_obteneractividades (tabla actividades_sesion): descripcion[1], id_objetivo[4]
# Objetivos de sp_avanceobjetivos (funcion fn_avanceobjetivos): id[0], descripcion[1], indicador[2], porcentaje[6]
# Acuerdos de sp_obteneracuerdos (tabla acuerdos): descripcion[1], fecha_limite[2]
# Aplicaciones y Bitacoras: colecciones de MongoDB
def generar_nota_soap(Sesion, transcripcion, observacion, proxima_accion, Actividades, Acuerdos,
                      Aplicaciones, Objetivos, Bitacoras):
  subjetivo = transcripcion
  if not subjetivo.endswith('.'):
    subjetivo = subjetivo + '.'
  ultima = None
  for bitacora in Bitacoras:
    if ultima is None or bitacora['fecha'] > ultima['fecha']:
      ultima = bitacora
  if ultima is not None:
    subjetivo = subjetivo + ' Ultimo registro de la bitacora emocional (' + ultima['fecha'] + '): ' + \
                ultima['estado'] + ', intensidad ' + str(ultima['intensidad']) + '/10.'

  objetivo = 'Sesion ' + str(Sesion[1]) + ' del ' + Sesion[2] + ' (' + Sesion[6] + ', ' + str(Sesion[4]) + ' min).'
  for actividad in Actividades:
    objetivo = objetivo + ' Actividad: ' + actividad[1] + '.'
  for aplicacion in Aplicaciones:
    objetivo = objetivo + ' ' + aplicacion['cuestionario'] + ': ' + str(aplicacion['puntuacion']) + \
               ' puntos (nivel ' + aplicacion['resultado'] + ').'

  analisis = observacion
  if not analisis.endswith('.'):
    analisis = analisis + '.'
  for obj in Objetivos:
    trabajado = False
    for actividad in Actividades:
      if actividad[4] == obj[0]:
        trabajado = True
    if trabajado:
      analisis = analisis + ' Objetivo trabajado: ' + obj[1] + ' (' + obj[2] + '), avance de ' + str(obj[6]) + '%.'

  plan = ''
  for acuerdo in Acuerdos:
    plan = plan + 'Acuerdo: ' + acuerdo[1]
    if acuerdo[2]:
      plan = plan + ' (fecha limite ' + acuerdo[2] + ')'
    plan = plan + '. '
  if proxima_accion:
    plan = plan + 'Proxima accion: ' + proxima_accion + '.'
  if plan == '':
    plan = 'Sin acuerdos registrados.'

  texto = 'S: ' + subjetivo + '\n\nO: ' + objetivo + '\n\nA: ' + analisis + '\n\nP: ' + plan.strip()
  return subjetivo, objetivo, analisis, plan.strip(), texto


# ==========================================================================================
# 7. INICIO
# ==========================================================================================

# Pagina de inicio. sp_obtenerindicadores (vista v_indicadores), sp_pendientes (tabla temporal tmp_pendientes)
# y sp_rankingterapeutas (tabla temporal tmp_carga_terapeutas). Muestra index.html
@app.route('/')
def principal():
  acceso = revisar_acceso([])
  if acceso:
    return acceso
  conexion = conectar()
  cur = conexion.cursor()

  cur.execute("CALL sp_obtenerindicadores(NULL)")
  cur.execute("FETCH ALL FROM cursor_indicadores")
  Indicadores = cur.fetchone()

  terapeuta = None
  if session['rol'] == 'terapeuta':
    terapeuta = session['id_terapeuta']
  cur.execute("CALL sp_pendientes(%s, NULL)", (terapeuta,))
  cur.execute("FETCH ALL FROM cursor_pendientes")
  Pendientes = cur.fetchall()

  Ranking = []
  if session['rol'] == 'administrador':
    cur.execute("CALL sp_rankingterapeutas(NULL)")
    cur.execute("FETCH ALL FROM cursor_ranking")
    Ranking = cur.fetchall()

  cur.close()
  conexion.close()

  return render_template('index.html', Indicadores=Indicadores, Pendientes=Pendientes, Ranking=Ranking)


# ==========================================================================================
# 8. PACIENTES
# ==========================================================================================

# Lista de pacientes con busqueda por nombre o codigo. sp_obtenerpacientes (tabla pacientes)
@app.route('/pacientes')
def pacientes():
  acceso = revisar_acceso([])
  if acceso:
    return acceso
  terapeuta = None
  if session['rol'] == 'terapeuta':
    terapeuta = session['id_terapeuta']
  busqueda = request.args.get('q', '').strip()

  conexion = conectar()
  cur = conexion.cursor()

  cur.execute("CALL sp_obtenerpacientes(%s, %s, NULL)", (terapeuta, busqueda or None))
  cur.execute("FETCH ALL FROM cursor_pacientes")
  Pacientes = cur.fetchall()

  cur.close()
  conexion.close()

  return render_template('registros.html', Pacientes=Pacientes, Busqueda=busqueda)


# Solo muestra el formulario para registrar un paciente (insertar.html)
@app.route('/insertar')
def insertar():
  acceso = revisar_acceso(['administrador', 'recepcion'])
  if acceso:
    return acceso
  return render_template('insertar.html', Terapeutas=obtener_terapeutas_activos())


# Solo inserta: recibe insertar.html y llama sp_insertapaciente (tablas pacientes, asignaciones y consentimientos)
@app.route('/registra', methods=['POST'])
def registra():
  acceso = revisar_acceso(['administrador', 'recepcion'])
  if acceso:
    return acceso
  errores = validar_paciente(request.form)
  if request.form['id_terapeuta'] == '':
    errores.append('Elige un terapeuta.')
  acepta_tratamiento = 'acepta_tratamiento' in request.form
  acepta_anonimizado = 'acepta_anonimizado' in request.form
  if not acepta_tratamiento:
    errores.append('Sin el consentimiento de tratamiento no se puede registrar al paciente.')
  if errores:
    mostrar_errores(errores)
    return redirect(url_for('insertar'))

  nombres = request.form['nombres'].strip()
  apellidos = request.form['apellidos'].strip()
  fecha_n = request.form['fecha_nacimiento']
  genero = request.form['genero'] or None
  mail = request.form['email'].strip() or None
  tel = request.form['telefono'].strip() or None
  dir = request.form['direccion'].strip() or None
  contacto = request.form['contacto_emergencia'].strip() or None
  tel_emerg = request.form['telefono_emergencia'].strip() or None
  terapeuta = request.form['id_terapeuta']

  if ejecutar("CALL sp_insertapaciente(%s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s)",
              (nombres, apellidos, fecha_n, genero, mail, tel, dir, contacto, tel_emerg, terapeuta,
               acepta_tratamiento, acepta_anonimizado),
              'Paciente registrado.', ('pacientes', 'INSERT', None, 'Alta de paciente')):
    return redirect(url_for('pacientes'))
  return redirect(url_for('insertar'))


# Formulario para editar un paciente (actualizar.html). sp_obtenerpaciente (tabla pacientes): estado[10]
@app.route('/editar/<int:id_paciente>', methods=['GET'])
def editar(id_paciente):
  acceso = revisar_acceso(['administrador', 'recepcion'])
  if acceso:
    return acceso
  conexion = conectar()
  cur = conexion.cursor()

  cur.execute("CALL sp_obtenerpaciente(%s, NULL)", (id_paciente,))
  cur.execute("FETCH ALL FROM cursor_paciente")
  Paciente = cur.fetchone()

  cur.close()
  conexion.close()

  if Paciente is None:
    return no_encontrado()
  if Paciente[10] != 'activo':
    flash('Solo se pueden editar pacientes activos.', 'error')
    return redirect(url_for('expediente', id_paciente=id_paciente))
  return render_template('actualizar.html', Paciente=Paciente)


# Solo actualiza: recibe actualizar.html y llama sp_actualizapaciente (tabla pacientes)
@app.route('/actualizar', methods=['POST'])
def actualizar():
  acceso = revisar_acceso(['administrador', 'recepcion'])
  if acceso:
    return acceso
  id_paciente = request.form['id_paciente']

  errores = validar_paciente(request.form)
  if errores:
    mostrar_errores(errores)
    return redirect(url_for('editar', id_paciente=id_paciente))

  nombres = request.form['nombres'].strip()
  apellidos = request.form['apellidos'].strip()
  fecha_n = request.form['fecha_nacimiento']
  genero = request.form['genero'] or None
  mail = request.form['email'].strip() or None
  tel = request.form['telefono'].strip() or None
  dir = request.form['direccion'].strip() or None
  contacto = request.form['contacto_emergencia'].strip() or None
  tel_emerg = request.form['telefono_emergencia'].strip() or None

  if ejecutar("CALL sp_actualizapaciente(%s, %s, %s, %s, %s, %s, %s, %s, %s, %s)",
              (id_paciente, nombres, apellidos, fecha_n, genero, mail, tel, dir, contacto, tel_emerg),
              'Datos del paciente actualizados.', ('pacientes', 'UPDATE', id_paciente, 'Edicion de datos')):
    return redirect(url_for('expediente', id_paciente=id_paciente))
  return redirect(url_for('editar', id_paciente=id_paciente))


# Baja logica con sp_bajapaciente (tablas pacientes, asignaciones y sesiones)
@app.route('/baja_paciente/<int:id_paciente>', methods=['POST'])
def baja_paciente(id_paciente):
  acceso = revisar_acceso(['administrador', 'recepcion'])
  if acceso:
    return acceso
  ejecutar("CALL sp_bajapaciente(%s)", (id_paciente,),
           'Paciente dado de baja: se cerró su caso y se cancelaron sus sesiones futuras.',
           ('pacientes', 'UPDATE', id_paciente, 'Baja logica del paciente'))
  return redirect(url_for('pacientes'))


# Expediente del paciente (expediente.html). sp_obtenerpaciente (tabla pacientes): id_terapeuta[12]
# Tambien sp_sesionespaciente, sp_avanceobjetivos, sp_adherenciapaciente, sp_obtenerplanes, sp_obteneracuerdos
# y las colecciones bitacoras, aplicaciones y cuestionarios de MongoDB
@app.route('/expediente/<int:id_paciente>')
def expediente(id_paciente):
  acceso = revisar_acceso([])
  if acceso:
    return acceso
  conexion = conectar()
  cur = conexion.cursor()

  cur.execute("CALL sp_obtenerpaciente(%s, NULL)", (id_paciente,))
  cur.execute("FETCH ALL FROM cursor_paciente")
  Paciente = cur.fetchone()

  if Paciente is None:
    cur.close()
    conexion.close()
    return no_encontrado()
  if not puede_consultar(Paciente[12]):
    cur.close()
    conexion.close()
    return sin_permiso()

  Clinico = es_su_paciente(Paciente[12])

  cur.execute("CALL sp_sesionespaciente(%s, NULL)", (id_paciente,))
  cur.execute("FETCH ALL FROM cursor_historial")
  Sesiones = cur.fetchall()

  cur.execute("CALL sp_avanceobjetivos(%s, NULL)", (id_paciente,))
  cur.execute("FETCH ALL FROM cursor_avance")
  Objetivos = cur.fetchall()
  cur.execute("CALL sp_adherenciapaciente(%s, NULL)", (id_paciente,))
  cur.execute("FETCH ALL FROM cursor_adherencia")
  Adherencia = cur.fetchone()
  cur.execute("CALL sp_obtenerplanes(%s, NULL)", (id_paciente,))
  cur.execute("FETCH ALL FROM cursor_planes")
  Planes = cur.fetchall()

  Acuerdos = []
  if Clinico:
    cur.execute("CALL sp_obteneracuerdos(%s, NULL, NULL)", (id_paciente,))
    cur.execute("FETCH ALL FROM cursor_acuerdos")
    Acuerdos = cur.fetchall()

  cur.close()
  conexion.close()

  registrar_bitacora('pacientes', 'CONSULTA', id_paciente, 'Consulta del expediente')

  Bitacoras = []
  Seguimiento = []
  Series = []
  if Clinico:
    cliente = conectar_mongo()
    db = cliente[MONGO_DB]
    Bitacoras = list(db.bitacoras.find({'id_paciente': id_paciente}, {'_id': 0}))
    Aplicaciones = list(db.aplicaciones.find({'id_paciente': id_paciente}, {'_id': 0}))
    Cuestionarios = list(db.cuestionarios.find({}, {'_id': 0}))
    cliente.close()
    Seguimiento, Series = seguimiento_longitudinal(Cuestionarios, Aplicaciones)

  maximo = 0
  for serie in Series:
    if len(serie[1]) > maximo:
      maximo = len(serie[1])
  Categorias = []
  for numero in range(1, maximo + 1):
    Categorias.append('Aplicación ' + str(numero))

  return render_template('expediente.html', Paciente=Paciente, Sesiones=Sesiones,
                         Objetivos=Objetivos, Adherencia=Adherencia, Clinico=Clinico, Planes=Planes,
                         Acuerdos=Acuerdos, Bitacoras=Bitacoras, Seguimiento=Seguimiento, Series=Series,
                         Categorias=Categorias, EstadosAnimo=ESTADOS_ANIMO, Hoy=date.today().isoformat())


# Formulario para cambiar de terapeuta (reasignar.html). sp_obtenerpaciente (tabla pacientes): estado[10]
@app.route('/reasignar/<int:id_paciente>')
def reasignar(id_paciente):
  acceso = revisar_acceso(['administrador', 'recepcion'])
  if acceso:
    return acceso
  conexion = conectar()
  cur = conexion.cursor()
  cur.execute("CALL sp_obtenerpaciente(%s, NULL)", (id_paciente,))
  cur.execute("FETCH ALL FROM cursor_paciente")
  Paciente = cur.fetchone()
  cur.close()
  conexion.close()

  if Paciente is None:
    return no_encontrado()
  if Paciente[10] != 'activo':
    flash('Solo se reasignan pacientes activos.', 'error')
    return redirect(url_for('expediente', id_paciente=id_paciente))
  return render_template('reasignar.html', Paciente=Paciente, Terapeutas=obtener_terapeutas_activos())


# Solo inserta: cierra el caso actual y abre otro con sp_reasignaterapeuta (tablas asignaciones y sesiones)
@app.route('/registra_reasignacion', methods=['POST'])
def registra_reasignacion():
  acceso = revisar_acceso(['administrador', 'recepcion'])
  if acceso:
    return acceso
  id_paciente = request.form['id_paciente']
  id_terapeuta = request.form['id_terapeuta']
  motivo = request.form['motivo'].strip()
  if not motivo or id_terapeuta == '':
    flash('Elige al terapeuta y escribe el motivo del cambio.', 'error')
    return redirect(url_for('reasignar', id_paciente=id_paciente))

  if ejecutar("CALL sp_reasignaterapeuta(%s, %s, %s)", (id_paciente, id_terapeuta, motivo),
              'Terapeuta reasignado. Las sesiones futuras del caso anterior se cancelaron y sus planes se cerraron.',
              ('asignaciones', 'INSERT', id_paciente, 'Reasignacion de terapeuta: ' + motivo[:200])):
    return redirect(url_for('expediente', id_paciente=id_paciente))
  return redirect(url_for('reasignar', id_paciente=id_paciente))


# Cambia el consentimiento de uso anonimizado con sp_actualizaconsentimiento (tabla consentimientos)
@app.route('/consentimiento/<int:id_paciente>', methods=['POST'])
def consentimiento(id_paciente):
  acceso = revisar_acceso(['administrador', 'recepcion'])
  if acceso:
    return acceso
  acepta = request.form['acepta_anonimizado'] == 'si'
  detalle = 'Uso anonimizado: no'
  if acepta:
    detalle = 'Uso anonimizado: si'
  ejecutar("CALL sp_actualizaconsentimiento(%s, %s)", (id_paciente, acepta),
           'Consentimiento actualizado.', ('consentimientos', 'INSERT', id_paciente, detalle))
  return redirect(url_for('expediente', id_paciente=id_paciente))


# ==========================================================================================
# 9. TERAPEUTAS
# ==========================================================================================

# Lista de terapeutas. sp_obtenerterapeutas (vista v_terapeutas)
@app.route('/terapeutas')
def terapeutas():
  acceso = revisar_acceso(['administrador', 'recepcion'])
  if acceso:
    return acceso
  conexion = conectar()
  cur = conexion.cursor()

  cur.execute("CALL sp_obtenerterapeutas(NULL, NULL)")
  cur.execute("FETCH ALL FROM cursor_terapeutas")
  Terapeutas = cur.fetchall()

  cur.close()
  conexion.close()

  return render_template('terapeutas.html', Terapeutas=Terapeutas)


# Ficha del terapeuta. sp_obtenerterapeuta (tabla terapeutas) y sp_pacientesterapeuta (vista v_pacientes_terapeuta)
@app.route('/terapeuta/<int:id_terapeuta>')
def terapeuta(id_terapeuta):
  acceso = revisar_acceso(['administrador', 'recepcion'])
  if acceso:
    return acceso
  conexion = conectar()
  cur = conexion.cursor()

  cur.execute("CALL sp_obtenerterapeuta(%s, NULL)", (id_terapeuta,))
  cur.execute("FETCH ALL FROM cursor_terapeuta")
  Terapeuta = cur.fetchone()

  cur.execute("CALL sp_pacientesterapeuta(%s, NULL)", (id_terapeuta,))
  cur.execute("FETCH ALL FROM cursor_pacientes_terapeuta")
  Pacientes = cur.fetchall()

  cur.close()
  conexion.close()

  if Terapeuta is None:
    return no_encontrado()
  return render_template('terapeuta.html', Terapeuta=Terapeuta, Pacientes=Pacientes)


# Solo muestra el formulario para registrar un terapeuta (insertar_terapeuta.html)
@app.route('/insertar_terapeuta')
def insertar_terapeuta():
  acceso = revisar_acceso(['administrador'])
  if acceso:
    return acceso
  return render_template('insertar_terapeuta.html', Areas=obtener_areas())


# Solo inserta: recibe insertar_terapeuta.html y llama sp_insertaterapeuta (tabla terapeutas)
@app.route('/registra_terapeuta', methods=['POST'])
def registra_terapeuta():
  acceso = revisar_acceso(['administrador'])
  if acceso:
    return acceso
  errores = validar_terapeuta(request.form)
  if errores:
    mostrar_errores(errores)
    return redirect(url_for('insertar_terapeuta'))

  nombres = request.form['nombres'].strip()
  apellidos = request.form['apellidos'].strip()
  cedula = request.form['cedula_profesional'].strip()
  mail = request.form['email'].strip() or None
  tel = request.form['telefono'].strip() or None
  area = request.form['id_area']

  if ejecutar("CALL sp_insertaterapeuta(%s, %s, %s, %s, %s, %s)",
              (nombres, apellidos, cedula, mail, tel, area),
              'Terapeuta registrado.', ('terapeutas', 'INSERT', None, 'Alta de terapeuta')):
    return redirect(url_for('terapeutas'))
  return redirect(url_for('insertar_terapeuta'))


# Formulario para editar un terapeuta. sp_obtenerterapeuta (tabla terapeutas)
@app.route('/editar_terapeuta/<int:id_terapeuta>')
def editar_terapeuta(id_terapeuta):
  acceso = revisar_acceso(['administrador'])
  if acceso:
    return acceso
  conexion = conectar()
  cur = conexion.cursor()

  cur.execute("CALL sp_obtenerterapeuta(%s, NULL)", (id_terapeuta,))
  cur.execute("FETCH ALL FROM cursor_terapeuta")
  Terapeuta = cur.fetchone()

  cur.close()
  conexion.close()

  if Terapeuta is None:
    return no_encontrado()
  return render_template('editar_terapeuta.html', Terapeuta=Terapeuta, Areas=obtener_areas())


# Solo actualiza: recibe editar_terapeuta.html y llama sp_actualizaterapeuta (tabla terapeutas)
@app.route('/actualizar_terapeuta', methods=['POST'])
def actualizar_terapeuta():
  acceso = revisar_acceso(['administrador'])
  if acceso:
    return acceso
  id_terapeuta = request.form['id_terapeuta']

  errores = validar_terapeuta(request.form)
  if errores:
    mostrar_errores(errores)
    return redirect(url_for('editar_terapeuta', id_terapeuta=id_terapeuta))

  nombres = request.form['nombres'].strip()
  apellidos = request.form['apellidos'].strip()
  cedula = request.form['cedula_profesional'].strip()
  mail = request.form['email'].strip() or None
  tel = request.form['telefono'].strip() or None
  area = request.form['id_area']

  if ejecutar("CALL sp_actualizaterapeuta(%s, %s, %s, %s, %s, %s, %s)",
              (id_terapeuta, nombres, apellidos, cedula, mail, tel, area),
              'Datos del terapeuta actualizados.', ('terapeutas', 'UPDATE', id_terapeuta, 'Edicion de datos')):
    return redirect(url_for('terapeuta', id_terapeuta=id_terapeuta))
  return redirect(url_for('editar_terapeuta', id_terapeuta=id_terapeuta))


# Baja logica con sp_bajaterapeuta (tablas terapeutas y usuarios)
@app.route('/baja_terapeuta/<int:id_terapeuta>', methods=['POST'])
def baja_terapeuta(id_terapeuta):
  acceso = revisar_acceso(['administrador'])
  if acceso:
    return acceso
  ejecutar("CALL sp_bajaterapeuta(%s)", (id_terapeuta,),
           'Terapeuta dado de baja. Su usuario quedó desactivado.',
           ('terapeutas', 'UPDATE', id_terapeuta, 'Baja logica del terapeuta'))
  return redirect(url_for('terapeuta', id_terapeuta=id_terapeuta))


# ==========================================================================================
# 10. SESIONES
# ==========================================================================================

# Agenda con filtro por estado. sp_obtenersesiones (tabla sesiones)
@app.route('/sesiones')
def sesiones():
  acceso = revisar_acceso([])
  if acceso:
    return acceso
  terapeuta = None
  if session['rol'] == 'terapeuta':
    terapeuta = session['id_terapeuta']
  estado = request.args.get('estado') or None

  conexion = conectar()
  cur = conexion.cursor()

  cur.execute("CALL sp_obtenersesiones(%s, %s, NULL)", (terapeuta, estado))
  cur.execute("FETCH ALL FROM cursor_sesiones")
  Sesiones = cur.fetchall()

  cur.close()
  conexion.close()

  return render_template('sesiones.html', Sesiones=Sesiones, Estados=obtener_estados_sesion(),
                         FiltroEstado=estado)


# Formulario para programar una sesion. sp_obtenerpacientes (tabla pacientes) para el <select>
@app.route('/insertar_sesion')
def insertar_sesion():
  acceso = revisar_acceso(['administrador', 'recepcion'])
  if acceso:
    return acceso
  conexion = conectar()
  cur = conexion.cursor()

  cur.execute("CALL sp_obtenerpacientes(NULL, NULL, NULL)")
  cur.execute("FETCH ALL FROM cursor_pacientes")
  Pacientes = cur.fetchall()

  cur.close()
  conexion.close()

  return render_template('insertar_sesion.html', Pacientes=Pacientes, Modalidades=obtener_modalidades())


# Solo inserta: recibe insertar_sesion.html y llama sp_insertasesion (tabla sesiones)
@app.route('/registra_sesion', methods=['POST'])
def registra_sesion():
  acceso = revisar_acceso(['administrador', 'recepcion'])
  if acceso:
    return acceso
  id_paciente = request.form['id_paciente']
  fecha_hora = request.form['fecha_hora']
  duracion = request.form['duracion_min']
  modalidad = request.form['modalidad']
  motivo = request.form['motivo'].strip() or None

  if ejecutar("CALL sp_insertasesion(%s, %s, %s, %s, %s)",
              (id_paciente, fecha_hora, duracion, modalidad, motivo), 'Sesión programada.',
              ('sesiones', 'INSERT', None, 'Sesion programada para el paciente ' + id_paciente)):
    return redirect(url_for('sesiones'))
  return redirect(url_for('insertar_sesion'))


# Una sesion con sp_obtenersesion (tabla sesiones). La usan la sesion, su estado y sus reportes
def obtener_sesion(id_sesion):
  conexion = conectar()
  cur = conexion.cursor()
  cur.execute("CALL sp_obtenersesion(%s, NULL)", (id_sesion,))
  cur.execute("FETCH ALL FROM cursor_sesion")
  Sesion = cur.fetchone()
  cur.close()
  conexion.close()
  return Sesion


# Detalle de la sesion (sesion.html). sp_obtenersesion (tabla sesiones): estado[8], id_paciente[10], id_terapeuta[14]
# Tambien sp_obteneractividades, sp_avanceobjetivos, sp_obteneracuerdos y las colecciones aplicaciones,
# cuestionarios y resumenes de MongoDB
@app.route('/sesion/<int:id_sesion>')
def sesion(id_sesion):
  acceso = revisar_acceso([])
  if acceso:
    return acceso
  Sesion = obtener_sesion(id_sesion)
  if Sesion is None:
    return no_encontrado()
  if not puede_consultar(Sesion[14]):
    return sin_permiso()

  Clinico = es_su_paciente(Sesion[14])
  PuedeEscribir = Clinico and Sesion[8] == 'en_curso'
  Aplicaciones = []
  Resumen = None
  Cuestionarios = []
  Objetivos = []
  Actividades = []
  Acuerdos = []
  if Clinico:
    cliente = conectar_mongo()
    db = cliente[MONGO_DB]
    Aplicaciones = list(db.aplicaciones.find({'id_sesion': id_sesion}, {'_id': 0}))
    Resumenes = list(db.resumenes.find({'id_sesion': id_sesion}, {'_id': 0}))
    Cuestionarios = list(db.cuestionarios.find({}, {'_id': 0, 'clave': 1, 'nombre': 1}))
    cliente.close()
    if Resumenes:
      Resumen = Resumenes[0]

    conexion = conectar()
    cur = conexion.cursor()
    cur.execute("CALL sp_avanceobjetivos(%s, NULL)", (Sesion[10],))
    cur.execute("FETCH ALL FROM cursor_avance")
    Objetivos = cur.fetchall()
    cur.execute("CALL sp_obteneractividades(%s, NULL)", (id_sesion,))
    cur.execute("FETCH ALL FROM cursor_actividades")
    Actividades = cur.fetchall()
    cur.execute("CALL sp_obteneracuerdos(%s, %s, NULL)", (Sesion[10], id_sesion))
    cur.execute("FETCH ALL FROM cursor_acuerdos")
    Acuerdos = cur.fetchall()
    cur.close()
    conexion.close()

  registrar_bitacora('sesiones', 'CONSULTA', id_sesion, 'Consulta de la sesion')

  return render_template('sesion.html', Sesion=Sesion, Estados=obtener_estados_sesion(),
                         Modalidades=obtener_modalidades(), Clinico=Clinico,
                         PuedeEscribir=PuedeEscribir, Aplicaciones=Aplicaciones, Resumen=Resumen,
                         Cuestionarios=Cuestionarios, Objetivos=Objetivos, Actividades=Actividades,
                         Acuerdos=Acuerdos, Hoy=date.today().isoformat())


# Solo actualiza: fecha, duracion, modalidad y motivo con sp_actualizasesion (tabla sesiones)
@app.route('/actualizar_sesion', methods=['POST'])
def actualizar_sesion():
  acceso = revisar_acceso(['administrador', 'recepcion'])
  if acceso:
    return acceso
  id_sesion = request.form['id_sesion']
  fecha_hora = request.form['fecha_hora']
  duracion = request.form['duracion_min']
  modalidad = request.form['modalidad']
  motivo = request.form['motivo'].strip() or None

  ejecutar("CALL sp_actualizasesion(%s, %s, %s, %s, %s)",
           (id_sesion, fecha_hora, duracion, modalidad, motivo), 'Sesión actualizada.',
           ('sesiones', 'UPDATE', id_sesion, 'Edicion de fecha, duracion, modalidad o motivo'))
  return redirect(url_for('sesion', id_sesion=id_sesion))


# Cambia el estado con sp_cambiaestadosesion (tablas sesiones e historial_estados_sesion).
# sp_obtenersesion (tabla sesiones): id_terapeuta[14]
@app.route('/estado_sesion/<int:id_sesion>', methods=['POST'])
def estado_sesion(id_sesion):
  acceso = revisar_acceso([])
  if acceso:
    return acceso
  estado = request.form['estado']

  Sesion = obtener_sesion(id_sesion)
  if Sesion is None:
    return no_encontrado()

  if session['rol'] == 'terapeuta' and Sesion[14] != session['id_terapeuta']:
    flash('Solo puedes cambiar el estado de tus propias sesiones.', 'error')
    return redirect(url_for('sesion', id_sesion=id_sesion))

  # Una sesion no se cierra sin su nota SOAP aprobada
  if estado == 'cerrada':
    cliente = conectar_mongo()
    db = cliente[MONGO_DB]
    Aprobadas = list(db.resumenes.find({'id_sesion': id_sesion, 'estado': 'aprobado'}, {'_id': 1}))
    cliente.close()
    if not Aprobadas:
      flash('La sesión no se puede cerrar sin su nota SOAP aprobada.', 'error')
      return redirect(url_for('sesion', id_sesion=id_sesion))

  ejecutar("CALL sp_cambiaestadosesion(%s, %s, %s)", (id_sesion, estado, session['id_usuario']),
           'Estado de la sesión actualizado.', ('sesiones', 'UPDATE', id_sesion, 'Cambio de estado a ' + estado))
  return redirect(url_for('sesion', id_sesion=id_sesion))


# ==========================================================================================
# 11. CONSULTAS
# ==========================================================================================

# Las 13 vistas de consulta: vista[0], tecnica[1], titulo[2], explicacion[3], columnas[4]
CONSULTAS = [
  ('v_sesiones_detalle', 'INNER JOIN (5 tablas)', 'Sesiones con su paciente, terapeuta y área',
   'Cada sesión con su número, estado, paciente, terapeuta y área.',
   ['Sesión', 'Fecha', 'Código', 'Paciente', 'Terapeuta', 'Área', 'Número', 'Estado']),
  ('v_pacientes_caso', 'LEFT JOIN', 'Pacientes y su caso activo',
   'Todos los pacientes con el terapeuta de su caso activo. Si no tienen caso, esas columnas quedan vacías.',
   ['Código', 'Paciente', 'Estado', 'Terapeuta', 'Caso desde']),
  ('v_carga_terapeutas', 'RIGHT JOIN', 'Carga de cada terapeuta',
   'Cuántos casos activos lleva cada terapeuta, incluidos los que no tienen ninguno.',
   ['Terapeuta', 'Estado', 'Casos activos']),
  ('v_sin_pareja', 'FULL OUTER JOIN', 'Pacientes sin terapeuta y terapeutas sin pacientes',
   'Pacientes que no tienen terapeuta asignado y terapeutas que no tienen pacientes.',
   ['Paciente sin terapeuta', 'Terapeuta sin pacientes']),
  ('v_sesiones_mes_terapeuta', 'CROSS JOIN', 'Sesiones por terapeuta en cada mes del año',
   'Sesiones cerradas de cada terapeuta en cada mes del año. Los meses sin sesiones aparecen con 0.',
   ['Terapeuta', 'Mes', 'Sesiones cerradas']),
  ('v_intervalo_sesiones', 'SELF JOIN', 'Días entre sesiones consecutivas',
   'Por paciente, cuántos días pasan en promedio entre una sesión y la siguiente, y la espera más larga.',
   ['Código', 'Paciente', 'Pares de sesiones', 'Promedio de días', 'Máximo de días']),
  ('v_resumen_areas', 'COUNT, SUM, AVG, MIN, MAX', 'Resumen por área',
   'Por área: terapeutas, sesiones cerradas, minutos de atención, duración promedio y fechas de la primera y la última sesión.',
   ['Área', 'Terapeutas', 'Sesiones cerradas', 'Minutos totales', 'Duración promedio', 'Primera sesión', 'Última sesión']),
  ('v_pacientes_sobre_promedio', 'Subconsulta', 'Pacientes por encima del promedio de sesiones',
   'Pacientes que tienen más sesiones cerradas que el promedio.',
   ['Código', 'Paciente', 'Sesiones cerradas']),
  ('v_terapeutas_sin_sesiones_mes', 'Subconsulta NOT IN', 'Terapeutas sin sesiones este mes',
   'Terapeutas activos que todavía no cierran ninguna sesión este mes.',
   ['Terapeuta', 'Área']),
  ('v_adherencia_terapeuta', 'CTE (WITH)', 'Adherencia por terapeuta',
   'Sesiones programadas, sesiones asistidas y porcentaje de asistencia de cada terapeuta.',
   ['Terapeuta', 'Programadas', 'Asistidas', 'Adherencia %']),
  ('v_ranking_terapeutas', 'ROW_NUMBER y RANK', 'Ranking de terapeutas (90 días)',
   'Terapeutas ordenados por sesiones cerradas en los últimos 90 días. Si dos empatan, comparten el lugar.',
   ['Número', 'Lugar', 'Terapeuta', 'Área', 'Sesiones cerradas']),
  ('v_evolucion_objetivos', 'LAG y LEAD', 'Evolución de los objetivos',
   'Cada registro de avance de un objetivo junto al valor anterior, cuánto cambió y la fecha del siguiente registro.',
   ['Código', 'Indicador', 'Fecha', 'Valor', 'Valor anterior', 'Cambio', 'Siguiente registro']),
  ('v_sesiones_mensuales', 'SUM OVER, AVG OVER y DENSE_RANK', 'Sesiones cerradas por mes',
   'Sesiones cerradas cada mes, el total acumulado, el promedio mensual y el lugar de cada mes (1 = el mes con más sesiones).',
   ['Mes', 'Cerradas', 'Acumuladas', 'Promedio mensual', 'Lugar']),
]


# Muestra la vista elegida con sp_consultavista, que solo acepta las vistas de CONSULTAS
@app.route('/consultas')
def consultas():
  acceso = revisar_acceso(['administrador'])
  if acceso:
    return acceso
  vista = request.args.get('v', CONSULTAS[0][0])

  Consulta = None
  for consulta in CONSULTAS:
    if consulta[0] == vista:
      Consulta = consulta
  if Consulta is None:
    return no_encontrado()

  conexion = conectar()
  cur = conexion.cursor()

  cur.execute("CALL sp_consultavista(%s, NULL)", (vista,))
  cur.execute("FETCH ALL FROM cursor_consulta")
  Filas = cur.fetchall()

  cur.close()
  conexion.close()

  return render_template('consultas.html', Consultas=CONSULTAS, Consulta=Consulta, Filas=Filas)


# ==========================================================================================
# 12. CONTENIDO CLINICO DE LA SESION
# ==========================================================================================

# Solo inserta: avance de un objetivo con sp_registraavance (tabla avances_objetivo)
@app.route('/registra_avance/<int:id_paciente>', methods=['POST'])
def registra_avance(id_paciente):
  acceso = revisar_acceso(['terapeuta'])
  if acceso:
    return acceso
  id_objetivo = request.form['id_objetivo']
  valor = request.form['valor'].strip()
  # Se valida como numero pero se manda como texto (el parametro del SP es NUMERIC)
  try:
    float(valor)
  except ValueError:
    flash('El valor observado debe ser un número.', 'error')
    return redirect(url_for('expediente', id_paciente=id_paciente))

  ejecutar("CALL sp_registraavance(%s, %s, %s)", (id_objetivo, session['id_terapeuta'], valor),
           'Avance registrado.', ('avances_objetivo', 'INSERT', id_objetivo, 'Avance del objetivo'))
  return redirect(url_for('expediente', id_paciente=id_paciente))


# Solo inserta: registro emocional en la coleccion bitacoras de MongoDB.
# sp_obtenerpaciente (tabla pacientes): estado[10], id_terapeuta[12]
@app.route('/registra_bitacora/<int:id_paciente>', methods=['POST'])
def registra_bitacora(id_paciente):
  acceso = revisar_acceso(['terapeuta'])
  if acceso:
    return acceso
  conexion = conectar()
  cur = conexion.cursor()
  cur.execute("CALL sp_obtenerpaciente(%s, NULL)", (id_paciente,))
  cur.execute("FETCH ALL FROM cursor_paciente")
  Paciente = cur.fetchone()
  cur.close()
  conexion.close()

  if Paciente is None:
    return no_encontrado()
  if not es_su_paciente(Paciente[12]) or Paciente[10] != 'activo':
    flash('Solo el terapeuta asignado registra la bitácora de un paciente activo.', 'error')
    return redirect(url_for('expediente', id_paciente=id_paciente))

  fecha = request.form['fecha']
  estado = request.form['estado']
  situacion = request.form['situacion'].strip()
  comentario = request.form['comentario'].strip()
  etiquetas = request.form['etiquetas'].strip()
  errores = []
  try:
    intensidad = int(request.form['intensidad'])
    if intensidad < 1 or intensidad > 10:
      errores.append('La intensidad va de 1 a 10.')
  except ValueError:
    errores.append('La intensidad debe ser un número del 1 al 10.')
  if fecha > date.today().isoformat():
    errores.append('La fecha no puede ser futura.')
  if estado not in ESTADOS_ANIMO:
    errores.append('Elige un estado de la lista.')
  if errores:
    mostrar_errores(errores)
    return redirect(url_for('expediente', id_paciente=id_paciente))

  cliente = conectar_mongo()
  db = cliente[MONGO_DB]
  db.bitacoras.insert_one({
    'id_paciente': id_paciente,
    'fecha': fecha,
    'estado': estado,
    'intensidad': intensidad,
    'situacion': situacion,
    'comentario': comentario,
    'etiquetas': etiquetas,
    'registrado_por': session['usuario'],
    'fecha_registro': datetime.now().strftime('%Y-%m-%d %H:%M')
  })
  cliente.close()

  registrar_bitacora('mongo.bitacoras', 'INSERT', id_paciente, 'Registro de bitacora emocional')
  flash('Bitácora emocional registrada.', 'exito')
  return redirect(url_for('expediente', id_paciente=id_paciente))


# Formulario del cuestionario elegido (aplicar.html). Lee la coleccion cuestionarios
@app.route('/aplicar/<int:id_sesion>')
def aplicar(id_sesion):
  acceso = revisar_acceso(['terapeuta'])
  if acceso:
    return acceso
  Sesion = sesion_para_escribir(id_sesion)
  if Sesion is None:
    return redirect(url_for('sesion', id_sesion=id_sesion))

  cliente = conectar_mongo()
  db = cliente[MONGO_DB]
  Encontrados = list(db.cuestionarios.find({'clave': request.args.get('clave', '')}, {'_id': 0}))
  cliente.close()
  if not Encontrados:
    return no_encontrado()
  Cuestionario = Encontrados[0]

  Preguntas = []
  for numero in range(1, Cuestionario['num_preguntas'] + 1):
    Preguntas.append((numero, Cuestionario['p' + str(numero)]))
  Opciones = []
  for valor in range(Cuestionario['escala_min'], Cuestionario['escala_max'] + 1):
    Opciones.append(valor)

  return render_template('aplicar.html', Sesion=Sesion, Cuestionario=Cuestionario,
                         Preguntas=Preguntas, Opciones=Opciones)


# Solo inserta: califica las respuestas y las guarda en la coleccion aplicaciones
@app.route('/registra_aplicacion/<int:id_sesion>', methods=['POST'])
def registra_aplicacion(id_sesion):
  acceso = revisar_acceso(['terapeuta'])
  if acceso:
    return acceso
  Sesion = sesion_para_escribir(id_sesion)
  if Sesion is None:
    return redirect(url_for('sesion', id_sesion=id_sesion))

  clave = request.form['clave']
  cliente = conectar_mongo()
  db = cliente[MONGO_DB]
  Encontrados = list(db.cuestionarios.find({'clave': clave}, {'_id': 0}))
  Repetidos = list(db.aplicaciones.find({'id_sesion': id_sesion, 'clave': clave}, {'_id': 1}))
  if not Encontrados:
    cliente.close()
    return no_encontrado()
  if Repetidos:
    cliente.close()
    flash('Ese cuestionario ya se aplicó en esta sesión.', 'error')
    return redirect(url_for('sesion', id_sesion=id_sesion))
  Cuestionario = Encontrados[0]

  aplicacion = {
    'id_paciente': Sesion[10],
    'id_sesion': id_sesion,
    'clave': clave,
    'cuestionario': Cuestionario['nombre'],
    'version': Cuestionario['version'],
    'fecha': datetime.now().strftime('%Y-%m-%d %H:%M'),
    'responsable': session['usuario']
  }
  puntuacion = 0
  for numero in range(1, Cuestionario['num_preguntas'] + 1):
    campo = 'p' + str(numero)
    try:
      valor = int(request.form[campo])
    except (KeyError, ValueError):
      cliente.close()
      flash('Falta contestar la pregunta ' + str(numero) + '.', 'error')
      return redirect(url_for('aplicar', id_sesion=id_sesion, clave=clave))
    if valor < Cuestionario['escala_min'] or valor > Cuestionario['escala_max']:
      cliente.close()
      flash('La respuesta de la pregunta ' + str(numero) + ' está fuera de la escala.', 'error')
      return redirect(url_for('aplicar', id_sesion=id_sesion, clave=clave))
    aplicacion[campo] = valor
    puntuacion = puntuacion + valor
  aplicacion['puntuacion'] = puntuacion
  aplicacion['resultado'] = interpretar(Cuestionario, puntuacion)

  db.aplicaciones.insert_one(aplicacion)
  cliente.close()

  registrar_bitacora('mongo.aplicaciones', 'INSERT', id_sesion, 'Aplicacion de ' + clave)
  flash('Cuestionario guardado: ' + str(puntuacion) + ' puntos (nivel ' + aplicacion['resultado'] + ').', 'exito')
  return redirect(url_for('sesion', id_sesion=id_sesion))


# Solo inserta: actividad de la sesion con sp_insertaactividad (tabla actividades_sesion)
@app.route('/registra_actividad/<int:id_sesion>', methods=['POST'])
def registra_actividad(id_sesion):
  acceso = revisar_acceso(['terapeuta'])
  if acceso:
    return acceso
  descripcion = request.form['descripcion'].strip()
  id_objetivo = request.form['id_objetivo'] or None
  if not descripcion:
    flash('Describe la actividad.', 'error')
    return redirect(url_for('sesion', id_sesion=id_sesion))
  ejecutar("CALL sp_insertaactividad(%s, %s, %s, %s)",
           (id_sesion, session['id_terapeuta'], id_objetivo, descripcion),
           'Actividad registrada.', ('actividades_sesion', 'INSERT', id_sesion, 'Actividad de la sesion'))
  return redirect(url_for('sesion', id_sesion=id_sesion))


# Solo inserta: acuerdo de la sesion con sp_insertaacuerdo (tabla acuerdos)
@app.route('/registra_acuerdo/<int:id_sesion>', methods=['POST'])
def registra_acuerdo(id_sesion):
  acceso = revisar_acceso(['terapeuta'])
  if acceso:
    return acceso
  descripcion = request.form['descripcion'].strip()
  fecha_limite = request.form['fecha_limite'] or None
  if not descripcion:
    flash('Describe el acuerdo.', 'error')
    return redirect(url_for('sesion', id_sesion=id_sesion))
  ejecutar("CALL sp_insertaacuerdo(%s, %s, %s, %s)",
           (id_sesion, session['id_terapeuta'], descripcion, fecha_limite),
           'Acuerdo registrado.', ('acuerdos', 'INSERT', id_sesion, 'Acuerdo de la sesion'))
  return redirect(url_for('sesion', id_sesion=id_sesion))


# Cambia el estado del acuerdo con sp_cambiaestadoacuerdo (tabla acuerdos)
@app.route('/estado_acuerdo/<int:id_acuerdo>', methods=['POST'])
def estado_acuerdo(id_acuerdo):
  acceso = revisar_acceso(['terapeuta'])
  if acceso:
    return acceso
  estado = request.form['estado']
  id_paciente = request.form['id_paciente']
  ejecutar("CALL sp_cambiaestadoacuerdo(%s, %s, %s)", (id_acuerdo, session['id_terapeuta'], estado),
           'Acuerdo actualizado.', ('acuerdos', 'UPDATE', id_acuerdo, 'Acuerdo marcado como ' + estado))
  return redirect(url_for('expediente', id_paciente=id_paciente))


# Guarda la nota en la sesion con sp_actualizanotasesion (tabla sesiones) y el borrador SOAP en la coleccion
# resumenes. Lee sp_obteneractividades, sp_obteneracuerdos y sp_avanceobjetivos para generar_nota_soap
@app.route('/registra_resumen/<int:id_sesion>', methods=['POST'])
def registra_resumen(id_sesion):
  acceso = revisar_acceso(['terapeuta'])
  if acceso:
    return acceso
  Sesion = sesion_para_escribir(id_sesion)
  if Sesion is None:
    return redirect(url_for('sesion', id_sesion=id_sesion))

  transcripcion = request.form['transcripcion'].strip()
  observacion = request.form['observacion'].strip()
  proxima_accion = request.form['proxima_accion'].strip()
  if not transcripcion or not observacion:
    flash('La transcripción y la observación son obligatorias.', 'error')
    return redirect(url_for('sesion', id_sesion=id_sesion))

  cliente = conectar_mongo()
  db = cliente[MONGO_DB]
  if list(db.resumenes.find({'id_sesion': id_sesion}, {'_id': 1})):
    cliente.close()
    flash('La sesión ya tiene una nota.', 'error')
    return redirect(url_for('sesion', id_sesion=id_sesion))
  Aplicaciones = list(db.aplicaciones.find({'id_sesion': id_sesion}, {'_id': 0}))
  Bitacoras = list(db.bitacoras.find({'id_paciente': Sesion[10]}, {'_id': 0}))

  conexion = conectar()
  cur = conexion.cursor()
  cur.execute("CALL sp_obteneractividades(%s, NULL)", (id_sesion,))
  cur.execute("FETCH ALL FROM cursor_actividades")
  Actividades = cur.fetchall()
  cur.execute("CALL sp_obteneracuerdos(%s, %s, NULL)", (Sesion[10], id_sesion))
  cur.execute("FETCH ALL FROM cursor_acuerdos")
  Acuerdos = cur.fetchall()
  cur.execute("CALL sp_avanceobjetivos(%s, NULL)", (Sesion[10],))
  cur.execute("FETCH ALL FROM cursor_avance")
  Objetivos = cur.fetchall()
  cur.close()
  conexion.close()

  if not Actividades:
    cliente.close()
    flash('Registra al menos una actividad antes de generar la nota.', 'error')
    return redirect(url_for('sesion', id_sesion=id_sesion))

  # Primero PostgreSQL: si falla no se escribe en MongoDB
  if not ejecutar("CALL sp_actualizanotasesion(%s, %s, %s, %s)",
                  (id_sesion, session['id_terapeuta'], observacion, proxima_accion or None),
                  'Borrador de la nota SOAP generado. Revísalo y apruébalo antes de cerrar la sesión.',
                  ('sesiones', 'UPDATE', id_sesion, 'Observaciones y proxima accion')):
    cliente.close()
    return redirect(url_for('sesion', id_sesion=id_sesion))

  subjetivo, objetivo, analisis, plan, texto = generar_nota_soap(
    Sesion, transcripcion, observacion, proxima_accion, Actividades, Acuerdos, Aplicaciones, Objetivos, Bitacoras)
  ahora = datetime.now().strftime('%Y-%m-%d %H:%M')
  db.resumenes.insert_one({
    'id_sesion': id_sesion,
    'id_paciente': Sesion[10],
    'transcripcion': transcripcion,
    'observacion': observacion,
    'proxima_accion': proxima_accion,
    'subjetivo': subjetivo,
    'objetivo': objetivo,
    'analisis': analisis,
    'plan': plan,
    'texto_generado': texto,
    'texto': texto,
    'editado': False,
    'versiones': [],
    'estado': 'borrador',
    'autor': session['usuario'],
    'fecha_creacion': ahora,
    'fecha_modificacion': None,
    'fecha_aprobacion': None
  })
  cliente.close()

  registrar_bitacora('mongo.resumenes', 'INSERT', id_sesion, 'Borrador de nota SOAP generado')
  return redirect(url_for('sesion', id_sesion=id_sesion))


# La nota de la sesion si sigue en borrador (coleccion resumenes). Si no, None
def resumen_en_borrador(db, id_sesion):
  Resumenes = list(db.resumenes.find({'id_sesion': id_sesion}, {'_id': 0}))
  if not Resumenes:
    flash('La sesión todavía no tiene nota.', 'error')
    return None
  if Resumenes[0]['estado'] != 'borrador':
    flash('La nota ya está aprobada y no se puede modificar.', 'error')
    return None
  return Resumenes[0]


# Corrige el borrador y guarda la version anterior en versiones (coleccion resumenes)
@app.route('/actualiza_resumen/<int:id_sesion>', methods=['POST'])
def actualiza_resumen(id_sesion):
  acceso = revisar_acceso(['terapeuta'])
  if acceso:
    return acceso
  Sesion = sesion_para_escribir(id_sesion)
  if Sesion is None:
    return redirect(url_for('sesion', id_sesion=id_sesion))
  texto = request.form['texto'].strip()
  if not texto:
    flash('La nota no puede quedar vacía.', 'error')
    return redirect(url_for('sesion', id_sesion=id_sesion))

  cliente = conectar_mongo()
  db = cliente[MONGO_DB]
  Resumen = resumen_en_borrador(db, id_sesion)
  if Resumen is not None:
    ahora = datetime.now().strftime('%Y-%m-%d %H:%M')
    db.resumenes.update_one(
      {'id_sesion': id_sesion},
      {'$set': {'texto': texto,
                'editado': texto != Resumen['texto_generado'].strip(),
                'fecha_modificacion': ahora},
       '$push': {'versiones': {'texto': Resumen['texto'], 'fecha': ahora, 'usuario': session['usuario']}}}
    )
    registrar_bitacora('mongo.resumenes', 'UPDATE', id_sesion, 'Correccion de la nota SOAP')
    flash('Nota actualizada. La versión anterior quedó en el historial.', 'exito')
  cliente.close()
  return redirect(url_for('sesion', id_sesion=id_sesion))


# Aprueba la nota. Despues ya no cambia (coleccion resumenes)
@app.route('/aprueba_resumen/<int:id_sesion>', methods=['POST'])
def aprueba_resumen(id_sesion):
  acceso = revisar_acceso(['terapeuta'])
  if acceso:
    return acceso
  Sesion = sesion_para_escribir(id_sesion)
  if Sesion is None:
    return redirect(url_for('sesion', id_sesion=id_sesion))

  cliente = conectar_mongo()
  db = cliente[MONGO_DB]
  Resumen = resumen_en_borrador(db, id_sesion)
  if Resumen is not None:
    db.resumenes.update_one(
      {'id_sesion': id_sesion},
      {'$set': {'estado': 'aprobado',
                'fecha_aprobacion': datetime.now().strftime('%Y-%m-%d %H:%M')}}
    )
    registrar_bitacora('mongo.resumenes', 'UPDATE', id_sesion, 'Nota SOAP aprobada')
    flash('Nota aprobada. Ya no se puede modificar y la sesión se puede cerrar.', 'exito')
  cliente.close()
  return redirect(url_for('sesion', id_sesion=id_sesion))


# ==========================================================================================
# 13. TABLERO
# ==========================================================================================

# Tablero ejecutivo. sp_obtenerindicadores, sp_sesionesporestado, sp_sesionespormes y las colecciones
# aplicaciones y bitacoras. sp_pendientes (tabla temporal tmp_pendientes): tipo[0]
@app.route('/tablero')
def tablero():
  acceso = revisar_acceso(['administrador'])
  if acceso:
    return acceso
  anio = date.today().year

  conexion = conectar()
  cur = conexion.cursor()
  cur.execute("CALL sp_obtenerindicadores(NULL)")
  cur.execute("FETCH ALL FROM cursor_indicadores")
  Indicadores = cur.fetchone()
  cur.execute("CALL sp_sesionesporestado(NULL)")
  cur.execute("FETCH ALL FROM cursor_estados")
  Estados = cur.fetchall()
  cur.execute("CALL sp_sesionespormes(%s, NULL)", (anio,))
  cur.execute("FETCH ALL FROM cursor_meses")
  Meses = cur.fetchall()
  cur.execute("CALL sp_pendientes(NULL, NULL)")
  cur.execute("FETCH ALL FROM cursor_pendientes")
  Pendientes = cur.fetchall()
  cur.close()
  conexion.close()

  cliente = conectar_mongo()
  db = cliente[MONGO_DB]
  Cuestionarios = list(db.cuestionarios.find({}, {'_id': 0, 'clave': 1, 'nombre': 1}))
  Aplicaciones = list(db.aplicaciones.find({}, {'_id': 0, 'clave': 1, 'resultado': 1}))
  Bitacoras = list(db.bitacoras.find({}, {'_id': 0, 'estado': 1}))
  cliente.close()

  Resultados = []
  for cuestionario in Cuestionarios:
    bajo = 0
    medio = 0
    alto = 0
    for aplicacion in Aplicaciones:
      if aplicacion['clave'] == cuestionario['clave']:
        if aplicacion['resultado'] == 'bajo':
          bajo = bajo + 1
        elif aplicacion['resultado'] == 'medio':
          medio = medio + 1
        else:
          alto = alto + 1
    Resultados.append((cuestionario['nombre'], bajo, medio, alto))

  Animo = []
  for estado in ESTADOS_ANIMO:
    cantidad = 0
    for bitacora in Bitacoras:
      if bitacora['estado'] == estado:
        cantidad = cantidad + 1
    if cantidad > 0:
      Animo.append((estado, cantidad))

  ResumenPendientes = []
  for tipo in TIPOS_PENDIENTE:
    cantidad = 0
    for pendiente in Pendientes:
      if pendiente[0] == tipo:
        cantidad = cantidad + 1
    ResumenPendientes.append((tipo, cantidad))

  return render_template('tablero.html', Indicadores=Indicadores, Estados=Estados, Meses=Meses,
                         Anio=anio, Pendientes=Pendientes, ResumenPendientes=ResumenPendientes,
                         Resultados=Resultados, Animo=Animo,
                         TotalAplicaciones=len(Aplicaciones), TotalBitacoras=len(Bitacoras))


# ==========================================================================================
# 14. REPORTES Y ETL
# ==========================================================================================

# Reportes anonimizados y ETL. sp_reporteareas, sp_rankingterapeutas y sp_reporteanonimizado (tablas temporales).
# sp_obtenerindicadoresetl (tabla indicadores_etl): clave[0], cuestionario[1], periodo[2], promedio[5]
@app.route('/reportes')
def reportes():
  acceso = revisar_acceso(['administrador'])
  if acceso:
    return acceso
  conexion = conectar()
  cur = conexion.cursor()
  cur.execute("CALL sp_reporteareas(NULL)")
  cur.execute("FETCH ALL FROM cursor_reporte")
  Areas = cur.fetchall()
  cur.execute("CALL sp_rankingterapeutas(NULL)")
  cur.execute("FETCH ALL FROM cursor_ranking")
  Ranking = cur.fetchall()
  cur.execute("CALL sp_reporteanonimizado(NULL)")
  cur.execute("FETCH ALL FROM cursor_anonimizado")
  Anonimizado = cur.fetchall()
  cur.execute("CALL sp_obtenerindicadoresetl(NULL)")
  cur.execute("FETCH ALL FROM cursor_indicadores_etl")
  Indicadores = cur.fetchall()
  cur.execute("CALL sp_obtenerejecucionesetl(NULL)")
  cur.execute("FETCH ALL FROM cursor_ejecuciones")
  Ejecuciones = cur.fetchall()
  cur.close()
  conexion.close()

  Periodos = []
  for indicador in Indicadores:
    if indicador[2] not in Periodos:
      Periodos.append(indicador[2])
  Periodos.sort()
  SeriesEtl = []
  Claves = []
  for indicador in Indicadores:
    if indicador[0] not in Claves:
      Claves.append(indicador[0])
  for clave in Claves:
    nombre = ''
    datos = []
    for periodo in Periodos:
      valor = None
      for indicador in Indicadores:
        if indicador[0] == clave and indicador[2] == periodo:
          valor = float(indicador[5])
          nombre = indicador[1]
      datos.append(valor)
    SeriesEtl.append((nombre, datos))

  return render_template('reportes.html', Areas=Areas, Ranking=Ranking, Anonimizado=Anonimizado,
                         Indicadores=Indicadores, Ejecuciones=Ejecuciones, Periodos=Periodos, SeriesEtl=SeriesEtl)


# ETL de cuestionarios: extraccion de MongoDB, preprocesamiento, analisis por trimestre y carga en
# indicadores_etl y ejecuciones_etl. sp_pacientesconsentidos (tabla consentimientos): id_paciente[0]
def correr_etl():
  # 1. Extraccion
  cliente = conectar_mongo()
  db = cliente[MONGO_DB]
  Cuestionarios = list(db.cuestionarios.find({}, {'_id': 0}))
  Aplicaciones = list(db.aplicaciones.find({}, {'_id': 0}))
  cliente.close()

  conexion = conectar()
  cur = conexion.cursor()
  cur.execute("CALL sp_pacientesconsentidos(NULL)")
  cur.execute("FETCH ALL FROM cursor_consentidos")
  consentidos = []
  for fila in cur.fetchall():
    consentidos.append(fila[0])

  # 2. Preprocesamiento
  sin_cuestionario = 0
  sin_fecha = 0
  incompletas = 0
  repetidas = 0
  sin_consentimiento = 0
  procesadas = []
  limpias = []
  for aplicacion in Aplicaciones:
    cuestionario = None
    for c in Cuestionarios:
      if c['clave'] == aplicacion.get('clave'):
        cuestionario = c
    if cuestionario is None:
      sin_cuestionario = sin_cuestionario + 1
      continue

    fecha = aplicacion.get('fecha') or ''
    if len(fecha) < 7 or fecha[4] != '-':
      sin_fecha = sin_fecha + 1
      continue

    puntuacion = 0
    completa = True
    for numero in range(1, cuestionario['num_preguntas'] + 1):
      valor = aplicacion.get('p' + str(numero))
      if not isinstance(valor, int) or valor < cuestionario['escala_min'] or valor > cuestionario['escala_max']:
        completa = False
      else:
        puntuacion = puntuacion + valor
    if not completa:
      incompletas = incompletas + 1
      continue

    llave = (aplicacion.get('id_sesion'), cuestionario['clave'])
    if llave in procesadas:
      repetidas = repetidas + 1
      continue
    procesadas.append(llave)

    if aplicacion.get('id_paciente') not in consentidos:
      sin_consentimiento = sin_consentimiento + 1
      continue

    trimestre = (int(fecha[5:7]) - 1) // 3 + 1
    periodo = fecha[:4] + '-T' + str(trimestre)
    limpias.append((cuestionario['clave'], periodo, aplicacion['id_paciente'], puntuacion,
                    interpretar(cuestionario, puntuacion)))

  # 3. Analisis por cuestionario y trimestre (grupos de 3 pacientes o mas)
  Indicadores = []
  suprimidos = 0
  for cuestionario in Cuestionarios:
    periodos = []
    for fila in limpias:
      if fila[0] == cuestionario['clave'] and fila[1] not in periodos:
        periodos.append(fila[1])
    periodos.sort()
    for periodo in periodos:
      puntuaciones = []
      pacientes = []
      altos = 0
      for fila in limpias:
        if fila[0] == cuestionario['clave'] and fila[1] == periodo:
          puntuaciones.append(fila[3])
          if fila[2] not in pacientes:
            pacientes.append(fila[2])
          if fila[4] == 'alto':
            altos = altos + 1
      if len(pacientes) < 3:
        suprimidos = suprimidos + 1
        continue
      promedio = round(sum(puntuaciones) / len(puntuaciones), 2)
      Indicadores.append((cuestionario['clave'], cuestionario['nombre'], periodo, len(puntuaciones),
                          len(pacientes), str(promedio), min(puntuaciones), max(puntuaciones), altos))

  descartadas = sin_cuestionario + sin_fecha + incompletas + repetidas + sin_consentimiento
  motivos = ('sin cuestionario ' + str(sin_cuestionario) + ', sin fecha ' + str(sin_fecha) +
             ', incompletas ' + str(incompletas) + ', repetidas ' + str(repetidas) +
             ', sin consentimiento ' + str(sin_consentimiento))
  detalle = motivos + '. Grupos suprimidos por tener menos de 3 pacientes: ' + str(suprimidos)

  # 4. Carga en una sola transaccion
  try:
    cur.execute("CALL sp_limpiaindicadoresetl()")
    for indicador in Indicadores:
      cur.execute("CALL sp_cargaindicadoretl(%s, %s, %s, %s, %s, %s, %s, %s, %s)", indicador)
    cur.execute("CALL sp_registraejecucionetl(%s, %s, %s, %s, %s)",
                (session['id_usuario'], len(Aplicaciones), descartadas, len(Indicadores), detalle))
    cur.execute("CALL sp_registrabitacora(%s, %s, %s, %s, %s)",
                (session['id_usuario'], 'indicadores_etl', 'INSERT', None, 'Corrida del ETL'))
    conexion.commit()
    mensaje = ('ETL terminado: ' + str(len(Aplicaciones)) + ' aplicaciones leídas, ' + str(descartadas) +
               ' descartadas (' + motivos + '), ' + str(suprimidos) + ' grupos suprimidos por tener menos de 3 pacientes, ' +
               str(len(Indicadores)) + ' indicadores cargados.')
  except psycopg.Error as e:
    conexion.rollback()
    flash('El ETL no se cargó: ' + str(e.diag.message_primary), 'error')
    mensaje = None
  cur.close()
  conexion.close()
  return mensaje


# Boton Ejecutar ETL de reportes.html: corre correr_etl y regresa a /reportes
@app.route('/etl', methods=['POST'])
def etl():
  acceso = revisar_acceso(['administrador'])
  if acceso:
    return acceso
  mensaje = correr_etl()
  if mensaje:
    flash(mensaje, 'exito')
  return redirect(url_for('reportes'))


# ==========================================================================================
# 15. AUDITORIA
# ==========================================================================================

# Opciones de los filtros de auditoria.html
TABLAS_BITACORA = ['usuarios', 'pacientes', 'consentimientos', 'asignaciones', 'terapeutas', 'sesiones',
                   'actividades_sesion', 'acuerdos', 'planes_terapeuticos', 'objetivos', 'avances_objetivo',
                   'indicadores_etl', 'mongo.aplicaciones', 'mongo.bitacoras', 'mongo.resumenes']
OPERACIONES_BITACORA = ['INSERT', 'UPDATE', 'DELETE', 'LOGIN', 'LOGOUT', 'CONSULTA']
TABLAS_AUDITORIA = ['pacientes', 'terapeutas', 'usuarios', 'consentimientos', 'asignaciones',
                    'planes_terapeuticos', 'objetivos', 'sesiones', 'acuerdos']


# Bitacora y auditoria. sp_obtenerbitacora (tabla bitacora) y sp_obtenerauditoria (tabla auditoria)
@app.route('/auditoria')
def auditoria():
  acceso = revisar_acceso(['administrador'])
  if acceso:
    return acceso
  tabla = request.args.get('tabla') or None
  operacion = request.args.get('operacion') or None
  tabla_auditoria = request.args.get('tabla_auditoria') or None

  conexion = conectar()
  cur = conexion.cursor()
  cur.execute("CALL sp_obtenerbitacora(%s, %s, NULL)", (tabla, operacion))
  cur.execute("FETCH ALL FROM cursor_bitacora")
  Movimientos = cur.fetchall()
  cur.execute("CALL sp_obtenerauditoria(%s, NULL)", (tabla_auditoria,))
  cur.execute("FETCH ALL FROM cursor_auditoria")
  Cambios = cur.fetchall()
  cur.close()
  conexion.close()

  return render_template('auditoria.html', Movimientos=Movimientos, Tablas=TABLAS_BITACORA,
                         Operaciones=OPERACIONES_BITACORA, FiltroTabla=tabla, FiltroOperacion=operacion,
                         Cambios=Cambios, TablasAuditoria=TABLAS_AUDITORIA, FiltroAuditoria=tabla_auditoria)


# ==========================================================================================
# 16. USUARIOS
# ==========================================================================================

# Una contrasena nueva tiene al menos 8 caracteres y coincide con su confirmacion
def validar_contrasena(contrasena, confirmacion):
  errores = []
  if len(contrasena) < 8:
    errores.append('La contraseña debe tener al menos 8 caracteres.')
  if contrasena != confirmacion:
    errores.append('Las contraseñas no coinciden.')
  return errores


# Usuarios. sp_obtenerusuarios (tabla usuarios), sp_obtenerroles (tabla roles) y sp_terapeutassinusuario
@app.route('/usuarios')
def usuarios():
  acceso = revisar_acceso(['administrador'])
  if acceso:
    return acceso
  conexion = conectar()
  cur = conexion.cursor()
  cur.execute("CALL sp_obtenerusuarios(NULL)")
  cur.execute("FETCH ALL FROM cursor_usuarios")
  Usuarios = cur.fetchall()
  cur.execute("CALL sp_obtenerroles(NULL)")
  cur.execute("FETCH ALL FROM cursor_roles")
  Roles = cur.fetchall()
  cur.execute("CALL sp_terapeutassinusuario(NULL)")
  cur.execute("FETCH ALL FROM cursor_sin_usuario")
  SinUsuario = cur.fetchall()
  cur.close()
  conexion.close()
  return render_template('usuarios.html', Usuarios=Usuarios, Roles=Roles, SinUsuario=SinUsuario,
                         Seleccionado=request.args.get('terapeuta', ''))


# Solo inserta: usuario con su hash con sp_insertausuario (tabla usuarios)
@app.route('/registra_usuario', methods=['POST'])
def registra_usuario():
  acceso = revisar_acceso(['administrador'])
  if acceso:
    return acceso
  usuario = request.form['usuario'].strip()
  contrasena = request.form['contrasena']
  id_rol = request.form['id_rol']
  id_terapeuta = request.form['id_terapeuta'] or None

  errores = validar_contrasena(contrasena, request.form['confirmacion'])
  if len(usuario) < 3 or ' ' in usuario:
    errores.append('El usuario debe tener al menos 3 caracteres y no llevar espacios.')
  if errores:
    mostrar_errores(errores)
    return redirect(url_for('usuarios'))

  ejecutar("CALL sp_insertausuario(%s, %s, %s, %s)",
           (usuario, generate_password_hash(contrasena), id_rol, id_terapeuta),
           'Usuario ' + usuario + ' creado.', ('usuarios', 'INSERT', None, 'Alta del usuario ' + usuario))
  return redirect(url_for('usuarios'))


# Activa o desactiva con sp_cambiaestadousuario (tabla usuarios)
@app.route('/estado_usuario/<int:id_usuario>', methods=['POST'])
def estado_usuario(id_usuario):
  acceso = revisar_acceso(['administrador'])
  if acceso:
    return acceso
  activo = request.form['activo'] == 'si'
  detalle = 'Usuario desactivado'
  if activo:
    detalle = 'Usuario activado'
  ejecutar("CALL sp_cambiaestadousuario(%s, %s, %s)", (id_usuario, activo, session['id_usuario']),
           detalle + '.', ('usuarios', 'UPDATE', id_usuario, detalle))
  return redirect(url_for('usuarios'))


# Cambia la contrasena (hash) con sp_cambiacontrasena (tabla usuarios)
@app.route('/contrasena_usuario', methods=['POST'])
def contrasena_usuario():
  acceso = revisar_acceso(['administrador'])
  if acceso:
    return acceso
  id_usuario = request.form['id_usuario']
  contrasena = request.form['contrasena']
  errores = validar_contrasena(contrasena, request.form['confirmacion'])
  if errores:
    mostrar_errores(errores)
    return redirect(url_for('usuarios'))
  ejecutar("CALL sp_cambiacontrasena(%s, %s)", (id_usuario, generate_password_hash(contrasena)),
           'Contraseña cambiada.', ('usuarios', 'UPDATE', id_usuario, 'Cambio de contrasena'))
  return redirect(url_for('usuarios'))


# ==========================================================================================
# 17. PLANES TERAPEUTICOS Y OBJETIVOS
# ==========================================================================================

# Un plan con sp_obtenerplan (tabla planes_terapeuticos)
def obtener_plan(id_plan):
  conexion = conectar()
  cur = conexion.cursor()
  cur.execute("CALL sp_obtenerplan(%s, NULL)", (id_plan,))
  cur.execute("FETCH ALL FROM cursor_plan")
  Plan = cur.fetchone()
  cur.close()
  conexion.close()
  return Plan


# Un objetivo con sp_obtenerobjetivo (tabla objetivos)
def obtener_objetivo(id_objetivo):
  conexion = conectar()
  cur = conexion.cursor()
  cur.execute("CALL sp_obtenerobjetivo(%s, NULL)", (id_objetivo,))
  cur.execute("FETCH ALL FROM cursor_objetivo")
  Objetivo = cur.fetchone()
  cur.close()
  conexion.close()
  return Objetivo


# Plan y sus objetivos (plan.html). sp_obtenerobjetivos (tabla objetivos).
# sp_obtenerplan (tabla planes_terapeuticos): estado[5], id_terapeuta[10], estado_caso[12]
@app.route('/plan/<int:id_plan>')
def plan(id_plan):
  acceso = revisar_acceso(['administrador', 'recepcion', 'terapeuta'])
  if acceso:
    return acceso
  Plan = obtener_plan(id_plan)
  if Plan is None:
    return no_encontrado()
  if not puede_consultar(Plan[10]):
    return sin_permiso()

  conexion = conectar()
  cur = conexion.cursor()
  cur.execute("CALL sp_obtenerobjetivos(%s, NULL)", (id_plan,))
  cur.execute("FETCH ALL FROM cursor_objetivos")
  Objetivos = cur.fetchall()
  cur.close()
  conexion.close()

  PuedeEditar = es_su_paciente(Plan[10]) and Plan[12] == 'activa' and Plan[5] != 'cerrado'
  return render_template('plan.html', Plan=Plan, Objetivos=Objetivos, PuedeEditar=PuedeEditar,
                         Estados=obtener_estados_plan())


# Formulario para un plan nuevo (insertar_plan.html). sp_obtenerpaciente (tabla pacientes): id_terapeuta[12]
@app.route('/insertar_plan/<int:id_paciente>')
def insertar_plan(id_paciente):
  acceso = revisar_acceso(['terapeuta'])
  if acceso:
    return acceso
  conexion = conectar()
  cur = conexion.cursor()
  cur.execute("CALL sp_obtenerpaciente(%s, NULL)", (id_paciente,))
  cur.execute("FETCH ALL FROM cursor_paciente")
  Paciente = cur.fetchone()
  cur.close()
  conexion.close()

  if Paciente is None:
    return no_encontrado()
  if not es_su_paciente(Paciente[12]):
    flash('Solo el terapeuta asignado puede crear el plan.', 'error')
    return redirect(url_for('expediente', id_paciente=id_paciente))
  return render_template('insertar_plan.html', Paciente=Paciente, Enfoques=obtener_enfoques(),
                         Hoy=date.today().isoformat())


# Solo inserta: recibe insertar_plan.html y llama sp_insertaplan (tabla planes_terapeuticos)
@app.route('/registra_plan', methods=['POST'])
def registra_plan():
  acceso = revisar_acceso(['terapeuta'])
  if acceso:
    return acceso
  id_paciente = request.form['id_paciente']
  errores = validar_plan(request.form)
  if errores:
    mostrar_errores(errores)
    return redirect(url_for('insertar_plan', id_paciente=id_paciente))

  objetivo_general = request.form['objetivo_general'].strip()
  enfoque = request.form['enfoque'] or None
  fecha_revision = request.form['fecha_revision']

  if ejecutar("CALL sp_insertaplan(%s, %s, %s, %s, %s)",
              (id_paciente, session['id_terapeuta'], objetivo_general, enfoque, fecha_revision),
              'Plan terapéutico creado. Ahora agrega sus objetivos.',
              ('planes_terapeuticos', 'INSERT', None, 'Plan creado para el paciente ' + id_paciente)):
    return redirect(url_for('expediente', id_paciente=id_paciente))
  return redirect(url_for('insertar_plan', id_paciente=id_paciente))


# Formulario para editar un plan abierto. sp_obtenerplan (tabla planes_terapeuticos): estado[5], id_terapeuta[10]
@app.route('/editar_plan/<int:id_plan>')
def editar_plan(id_plan):
  acceso = revisar_acceso(['terapeuta'])
  if acceso:
    return acceso
  Plan = obtener_plan(id_plan)
  if Plan is None:
    return no_encontrado()
  if not es_su_paciente(Plan[10]) or Plan[5] == 'cerrado':
    flash('Solo el terapeuta asignado puede editar un plan abierto.', 'error')
    return redirect(url_for('plan', id_plan=id_plan))
  return render_template('editar_plan.html', Plan=Plan, Enfoques=obtener_enfoques(),
                         Hoy=date.today().isoformat())


# Solo actualiza: recibe editar_plan.html y llama sp_actualizaplan (tabla planes_terapeuticos)
@app.route('/actualizar_plan', methods=['POST'])
def actualizar_plan():
  acceso = revisar_acceso(['terapeuta'])
  if acceso:
    return acceso
  id_plan = request.form['id_plan']
  errores = validar_plan(request.form)
  if errores:
    mostrar_errores(errores)
    return redirect(url_for('editar_plan', id_plan=id_plan))

  objetivo_general = request.form['objetivo_general'].strip()
  enfoque = request.form['enfoque'] or None
  fecha_revision = request.form['fecha_revision']

  if ejecutar("CALL sp_actualizaplan(%s, %s, %s, %s, %s)",
              (id_plan, session['id_terapeuta'], objetivo_general, enfoque, fecha_revision),
              'Plan actualizado.', ('planes_terapeuticos', 'UPDATE', id_plan, 'Edicion del plan')):
    return redirect(url_for('plan', id_plan=id_plan))
  return redirect(url_for('editar_plan', id_plan=id_plan))


# Cambia el estado del plan con sp_cambiaestadoplan (tabla planes_terapeuticos)
@app.route('/estado_plan/<int:id_plan>', methods=['POST'])
def estado_plan(id_plan):
  acceso = revisar_acceso(['terapeuta'])
  if acceso:
    return acceso
  estado = request.form['estado']
  ejecutar("CALL sp_cambiaestadoplan(%s, %s, %s)", (id_plan, session['id_terapeuta'], estado),
           'Estado del plan actualizado.',
           ('planes_terapeuticos', 'UPDATE', id_plan, 'Cambio de estado a ' + estado))
  return redirect(url_for('plan', id_plan=id_plan))


# Formulario para un objetivo nuevo. sp_obtenerplan (tabla planes_terapeuticos): estado[5], id_terapeuta[10]
@app.route('/insertar_objetivo/<int:id_plan>')
def insertar_objetivo(id_plan):
  acceso = revisar_acceso(['terapeuta'])
  if acceso:
    return acceso
  Plan = obtener_plan(id_plan)
  if Plan is None:
    return no_encontrado()
  if not es_su_paciente(Plan[10]) or Plan[5] == 'cerrado':
    flash('Solo el terapeuta asignado puede agregar objetivos a un plan abierto.', 'error')
    return redirect(url_for('plan', id_plan=id_plan))
  return render_template('insertar_objetivo.html', Plan=Plan,
                         Hoy=date.today().isoformat())


# Solo inserta: recibe insertar_objetivo.html y llama sp_insertaobjetivo (tabla objetivos)
@app.route('/registra_objetivo', methods=['POST'])
def registra_objetivo():
  acceso = revisar_acceso(['terapeuta'])
  if acceso:
    return acceso
  id_plan = request.form['id_plan']
  errores = validar_objetivo(request.form)
  if errores:
    mostrar_errores(errores)
    return redirect(url_for('insertar_objetivo', id_plan=id_plan))

  descripcion = request.form['descripcion'].strip()
  indicador = request.form['indicador'].strip()
  valor_inicial = request.form['valor_inicial'].strip()
  valor_meta = request.form['valor_meta'].strip()
  fecha_objetivo = request.form['fecha_objetivo'] or None

  if ejecutar("CALL sp_insertaobjetivo(%s, %s, %s, %s, %s, %s, %s)",
              (id_plan, session['id_terapeuta'], descripcion, indicador, valor_inicial, valor_meta, fecha_objetivo),
              'Objetivo agregado.', ('objetivos', 'INSERT', None, 'Objetivo agregado al plan ' + id_plan)):
    return redirect(url_for('plan', id_plan=id_plan))
  return redirect(url_for('insertar_objetivo', id_plan=id_plan))


# Formulario para editar un objetivo. sp_obtenerobjetivo (tabla objetivos): id_plan[1], estado[8],
# id_terapeuta[12], estado_plan[13]
@app.route('/editar_objetivo/<int:id_objetivo>')
def editar_objetivo(id_objetivo):
  acceso = revisar_acceso(['terapeuta'])
  if acceso:
    return acceso
  Objetivo = obtener_objetivo(id_objetivo)
  if Objetivo is None:
    return no_encontrado()
  if not es_su_paciente(Objetivo[12]) or Objetivo[13] == 'cerrado' or Objetivo[8] in ('logrado', 'descartado'):
    flash('Este objetivo ya no se puede editar.', 'error')
    return redirect(url_for('plan', id_plan=Objetivo[1]))
  return render_template('editar_objetivo.html', Objetivo=Objetivo)


# Solo actualiza: recibe editar_objetivo.html y llama sp_actualizaobjetivo (tabla objetivos)
@app.route('/actualizar_objetivo', methods=['POST'])
def actualizar_objetivo():
  acceso = revisar_acceso(['terapeuta'])
  if acceso:
    return acceso
  id_objetivo = request.form['id_objetivo']
  id_plan = request.form['id_plan']
  errores = validar_objetivo(request.form)
  if errores:
    mostrar_errores(errores)
    return redirect(url_for('editar_objetivo', id_objetivo=id_objetivo))

  descripcion = request.form['descripcion'].strip()
  indicador = request.form['indicador'].strip()
  valor_meta = request.form['valor_meta'].strip()
  fecha_objetivo = request.form['fecha_objetivo'] or None

  if ejecutar("CALL sp_actualizaobjetivo(%s, %s, %s, %s, %s, %s)",
              (id_objetivo, session['id_terapeuta'], descripcion, indicador, valor_meta, fecha_objetivo),
              'Objetivo actualizado.', ('objetivos', 'UPDATE', id_objetivo, 'Edicion del objetivo')):
    return redirect(url_for('plan', id_plan=id_plan))
  return redirect(url_for('editar_objetivo', id_objetivo=id_objetivo))


# Descarta el objetivo con sp_descartaobjetivo (tabla objetivos)
@app.route('/descarta_objetivo/<int:id_objetivo>', methods=['POST'])
def descarta_objetivo(id_objetivo):
  acceso = revisar_acceso(['terapeuta'])
  if acceso:
    return acceso
  id_plan = request.form['id_plan']
  ejecutar("CALL sp_descartaobjetivo(%s, %s)", (id_objetivo, session['id_terapeuta']),
           'Objetivo descartado.', ('objetivos', 'UPDATE', id_objetivo, 'Baja logica del objetivo'))
  return redirect(url_for('plan', id_plan=id_plan))


# ==========================================================================================
# 18. REPORTES PARA IMPRIMIR
# ==========================================================================================

# Reporte de la sesion para imprimir. sp_avanceobjetivos y la nota aprobada de la coleccion resumenes.
# sp_obtenersesion (tabla sesiones): id_paciente[10], id_terapeuta[14]
@app.route('/reporte_sesion/<int:id_sesion>')
def reporte_sesion(id_sesion):
  acceso = revisar_acceso(['terapeuta'])
  if acceso:
    return acceso
  Sesion = obtener_sesion(id_sesion)
  if Sesion is None:
    return no_encontrado()
  if not es_su_paciente(Sesion[14]):
    return sin_permiso()

  cliente = conectar_mongo()
  db = cliente[MONGO_DB]
  Resumenes = list(db.resumenes.find({'id_sesion': id_sesion, 'estado': 'aprobado'}, {'_id': 0}))
  cliente.close()
  if not Resumenes:
    flash('El reporte se genera cuando la nota SOAP está aprobada.', 'error')
    return redirect(url_for('sesion', id_sesion=id_sesion))

  conexion = conectar()
  cur = conexion.cursor()
  cur.execute("CALL sp_avanceobjetivos(%s, NULL)", (Sesion[10],))
  cur.execute("FETCH ALL FROM cursor_avance")
  Objetivos = cur.fetchall()
  cur.close()
  conexion.close()

  registrar_bitacora('sesiones', 'CONSULTA', id_sesion, 'Reporte de la sesion')
  return render_template('reporte_sesion.html', Sesion=Sesion, Resumen=Resumenes[0], Objetivos=Objetivos,
                         Generado=datetime.now().strftime('%d/%m/%Y %H:%M'))


# Reporte mensual para imprimir. sp_resumenmes y sp_reportemes (tabla temporal tmp_reporte_mes)
@app.route('/reporte_mes')
def reporte_mes():
  acceso = revisar_acceso(['administrador', 'recepcion'])
  if acceso:
    return acceso
  hoy = date.today()
  anio = hoy.year
  mes = hoy.month - 1
  if mes == 0:
    anio = anio - 1
    mes = 12

  periodo = request.args.get('periodo', '')
  if periodo:
    if len(periodo) == 7 and periodo[4] == '-' and periodo[:4].isdigit() and periodo[5:].isdigit() \
       and 1 <= int(periodo[5:]) <= 12:
      anio = int(periodo[:4])
      mes = int(periodo[5:])
    else:
      flash('Elige un mes válido.', 'error')
  periodo = str(anio) + '-' + str(mes)
  if mes < 10:
    periodo = str(anio) + '-0' + str(mes)

  conexion = conectar()
  cur = conexion.cursor()
  cur.execute("CALL sp_resumenmes(%s, %s, NULL)", (anio, mes))
  cur.execute("FETCH ALL FROM cursor_resumen_mes")
  Resumen = cur.fetchone()
  cur.execute("CALL sp_reportemes(%s, %s, NULL)", (anio, mes))
  cur.execute("FETCH ALL FROM cursor_reporte_mes")
  Terapeutas = cur.fetchall()
  cur.close()
  conexion.close()

  return render_template('reporte_mes.html', Periodo=periodo, Resumen=Resumen, Terapeutas=Terapeutas,
                         Generado=datetime.now().strftime('%d/%m/%Y %H:%M'))
