// ALMA: datos de MongoDB (base alma)
// Colecciones: cuestionarios, aplicaciones, bitacoras y resumenes
// Uso: mongosh alma --file 01_colecciones.js
// Los deleteMany({}) vacian las colecciones para poder correr el script otra vez.

db.cuestionarios.deleteMany({})
db.aplicaciones.deleteMany({})
db.bitacoras.deleteMany({})
db.resumenes.deleteMany({})

// Cuestionarios
db.cuestionarios.insertOne({
  clave: "ESC-ANIMO",
  nombre: "Escala de animo",
  version: "1.0",
  mejor: "bajar",
  escala_min: 0,
  escala_max: 3,
  etiquetas: "0 = nunca, 1 = algunos dias, 2 = mas de la mitad de los dias, 3 = casi todos los dias",
  rango_bajo: 9,
  rango_medio: 18,
  cambio_relevante: 5,
  num_preguntas: 9,
  p1: "Poco interes o gusto por las actividades de la semana",
  p2: "Sentirse triste o sin esperanza",
  p3: "Dificultad para dormir o dormir de mas",
  p4: "Sentirse cansado o con poca energia",
  p5: "Cambios en el apetito",
  p6: "Sentirse mal consigo mismo",
  p7: "Dificultad para concentrarse",
  p8: "Moverse o hablar mas lento o mas inquieto de lo habitual",
  p9: "Sentirse abrumado por las tareas del dia",
  aviso: "Instrumento con fines academicos. No sirve para diagnosticar."
})

db.cuestionarios.insertOne({
  clave: "ESC-ANSIEDAD",
  nombre: "Escala de ansiedad",
  version: "1.0",
  mejor: "bajar",
  escala_min: 0,
  escala_max: 3,
  etiquetas: "0 = nunca, 1 = algunos dias, 2 = mas de la mitad de los dias, 3 = casi todos los dias",
  rango_bajo: 7,
  rango_medio: 14,
  cambio_relevante: 4,
  num_preguntas: 7,
  p1: "Sentirse nervioso o tenso",
  p2: "No poder dejar de preocuparse",
  p3: "Preocuparse demasiado por distintas cosas",
  p4: "Dificultad para relajarse",
  p5: "Estar tan inquieto que cuesta quedarse quieto",
  p6: "Molestarse o irritarse con facilidad",
  p7: "Sentir miedo de que algo malo vaya a pasar",
  aviso: "Instrumento con fines academicos. No sirve para diagnosticar."
})

db.cuestionarios.insertOne({
  clave: "BIENESTAR",
  nombre: "Bienestar semanal",
  version: "1.0",
  mejor: "subir",
  escala_min: 1,
  escala_max: 5,
  etiquetas: "1 = nunca, 2 = pocas veces, 3 = la mitad del tiempo, 4 = casi siempre, 5 = siempre",
  rango_bajo: 11,
  rango_medio: 18,
  cambio_relevante: 4,
  num_preguntas: 5,
  p1: "Me senti con buen animo",
  p2: "Me senti tranquilo y relajado",
  p3: "Me senti activo y con energia",
  p4: "Desperte sintiendome descansado",
  p5: "Mis dias tuvieron cosas que me interesan",
  aviso: "Instrumento con fines academicos. No sirve para diagnosticar."
})

// Aplicaciones de cuestionarios
db.aplicaciones.insertOne({
  id_paciente: 1,
  id_sesion: 1,
  clave: "ESC-ANIMO",
  cuestionario: "Escala de animo",
  version: "1.0",
  fecha: "2026-07-01 16:00",
  responsable: "rrodriguez6",
  p1: 2,
  p2: 0,
  p3: 2,
  p4: 0,
  p5: 3,
  p6: 2,
  p7: 3,
  p8: 3,
  p9: 3,
  puntuacion: 18,
  resultado: "medio"
})

db.aplicaciones.insertOne({
  id_paciente: 1,
  id_sesion: 2,
  clave: "ESC-ANIMO",
  cuestionario: "Escala de animo",
  version: "1.0",
  fecha: "2026-07-15 16:00",
  responsable: "rrodriguez6",
  p1: 2,
  p2: 2,
  p3: 1,
  p4: 2,
  p5: 1,
  p6: 2,
  p7: 2,
  p8: 3,
  p9: 2,
  puntuacion: 17,
  resultado: "medio"
})

db.aplicaciones.insertOne({
  id_paciente: 1,
  id_sesion: 3,
  clave: "ESC-ANIMO",
  cuestionario: "Escala de animo",
  version: "1.0",
  fecha: "2026-07-22 16:00",
  responsable: "rrodriguez6",
  p1: 3,
  p2: 3,
  p3: 2,
  p4: 1,
  p5: 1,
  p6: 2,
  p7: 1,
  p8: 2,
  p9: 1,
  puntuacion: 16,
  resultado: "medio"
})

db.aplicaciones.insertOne({
  id_paciente: 1,
  id_sesion: 5,
  clave: "ESC-ANIMO",
  cuestionario: "Escala de animo",
  version: "1.0",
  fecha: "2026-08-12 16:00",
  responsable: "rrodriguez6",
  p1: 3,
  p2: 1,
  p3: 3,
  p4: 3,
  p5: 2,
  p6: 3,
  p7: 3,
  p8: 0,
  p9: 0,
  puntuacion: 18,
  resultado: "medio"
})

db.aplicaciones.insertOne({
  id_paciente: 1,
  id_sesion: 7,
  clave: "ESC-ANIMO",
  cuestionario: "Escala de animo",
  version: "1.0",
  fecha: "2026-09-02 16:00",
  responsable: "rrodriguez6",
  p1: 3,
  p2: 2,
  p3: 3,
  p4: 0,
  p5: 1,
  p6: 0,
  p7: 1,
  p8: 3,
  p9: 3,
  puntuacion: 16,
  resultado: "medio"
})

db.aplicaciones.insertOne({
  id_paciente: 1,
  id_sesion: 1,
  clave: "BIENESTAR",
  cuestionario: "Bienestar semanal",
  version: "1.0",
  fecha: "2026-07-01 16:00",
  responsable: "rrodriguez6",
  p1: 3,
  p2: 2,
  p3: 2,
  p4: 2,
  p5: 3,
  puntuacion: 12,
  resultado: "medio"
})

db.aplicaciones.insertOne({
  id_paciente: 1,
  id_sesion: 2,
  clave: "BIENESTAR",
  cuestionario: "Bienestar semanal",
  version: "1.0",
  fecha: "2026-07-15 16:00",
  responsable: "rrodriguez6",
  p1: 3,
  p2: 3,
  p3: 1,
  p4: 3,
  p5: 3,
  puntuacion: 13,
  resultado: "medio"
})

db.aplicaciones.insertOne({
  id_paciente: 1,
  id_sesion: 3,
  clave: "BIENESTAR",
  cuestionario: "Bienestar semanal",
  version: "1.0",
  fecha: "2026-07-22 16:00",
  responsable: "rrodriguez6",
  p1: 5,
  p2: 3,
  p3: 1,
  p4: 5,
  p5: 2,
  puntuacion: 16,
  resultado: "medio"
})

db.aplicaciones.insertOne({
  id_paciente: 1,
  id_sesion: 5,
  clave: "BIENESTAR",
  cuestionario: "Bienestar semanal",
  version: "1.0",
  fecha: "2026-08-12 16:00",
  responsable: "rrodriguez6",
  p1: 2,
  p2: 2,
  p3: 3,
  p4: 4,
  p5: 4,
  puntuacion: 15,
  resultado: "medio"
})

db.aplicaciones.insertOne({
  id_paciente: 1,
  id_sesion: 7,
  clave: "BIENESTAR",
  cuestionario: "Bienestar semanal",
  version: "1.0",
  fecha: "2026-09-02 16:00",
  responsable: "rrodriguez6",
  p1: 3,
  p2: 5,
  p3: 1,
  p4: 5,
  p5: 2,
  puntuacion: 16,
  resultado: "medio"
})

db.aplicaciones.insertOne({
  id_paciente: 2,
  id_sesion: 14,
  clave: "ESC-ANIMO",
  cuestionario: "Escala de animo",
  version: "1.0",
  fecha: "2025-11-28 16:00",
  responsable: "hgarza7",
  p1: 3,
  p2: 3,
  p3: 2,
  p4: 3,
  p5: 1,
  p6: 3,
  p7: 2,
  p8: 0,
  p9: 1,
  puntuacion: 18,
  resultado: "medio"
})

db.aplicaciones.insertOne({
  id_paciente: 2,
  id_sesion: 21,
  clave: "ESC-ANIMO",
  cuestionario: "Escala de animo",
  version: "1.0",
  fecha: "2026-01-30 16:00",
  responsable: "hgarza7",
  p1: 2,
  p2: 1,
  p3: 2,
  p4: 2,
  p5: 1,
  p6: 2,
  p7: 3,
  p8: 2,
  p9: 1,
  puntuacion: 16,
  resultado: "medio"
})

db.aplicaciones.insertOne({
  id_paciente: 2,
  id_sesion: 27,
  clave: "ESC-ANIMO",
  cuestionario: "Escala de animo",
  version: "1.0",
  fecha: "2026-04-03 16:00",
  responsable: "hgarza7",
  p1: 3,
  p2: 3,
  p3: 1,
  p4: 2,
  p5: 1,
  p6: 0,
  p7: 1,
  p8: 2,
  p9: 3,
  puntuacion: 16,
  resultado: "medio"
})

db.aplicaciones.insertOne({
  id_paciente: 2,
  id_sesion: 34,
  clave: "ESC-ANIMO",
  cuestionario: "Escala de animo",
  version: "1.0",
  fecha: "2026-05-29 16:00",
  responsable: "hgarza7",
  p1: 3,
  p2: 0,
  p3: 1,
  p4: 1,
  p5: 1,
  p6: 3,
  p7: 3,
  p8: 1,
  p9: 2,
  puntuacion: 15,
  resultado: "medio"
})

db.aplicaciones.insertOne({
  id_paciente: 2,
  id_sesion: 41,
  clave: "ESC-ANIMO",
  cuestionario: "Escala de animo",
  version: "1.0",
  fecha: "2026-07-17 16:00",
  responsable: "hgarza7",
  p1: 2,
  p2: 3,
  p3: 0,
  p4: 2,
  p5: 0,
  p6: 2,
  p7: 2,
  p8: 2,
  p9: 0,
  puntuacion: 13,
  resultado: "medio"
})

db.aplicaciones.insertOne({
  id_paciente: 2,
  id_sesion: 14,
  clave: "BIENESTAR",
  cuestionario: "Bienestar semanal",
  version: "1.0",
  fecha: "2025-11-28 16:00",
  responsable: "hgarza7",
  p1: 1,
  p2: 2,
  p3: 4,
  p4: 3,
  p5: 1,
  puntuacion: 11,
  resultado: "bajo"
})

db.aplicaciones.insertOne({
  id_paciente: 2,
  id_sesion: 21,
  clave: "BIENESTAR",
  cuestionario: "Bienestar semanal",
  version: "1.0",
  fecha: "2026-01-30 16:00",
  responsable: "hgarza7",
  p1: 3,
  p2: 3,
  p3: 1,
  p4: 4,
  p5: 1,
  puntuacion: 12,
  resultado: "medio"
})

db.aplicaciones.insertOne({
  id_paciente: 2,
  id_sesion: 27,
  clave: "BIENESTAR",
  cuestionario: "Bienestar semanal",
  version: "1.0",
  fecha: "2026-04-03 16:00",
  responsable: "hgarza7",
  p1: 2,
  p2: 2,
  p3: 4,
  p4: 2,
  p5: 3,
  puntuacion: 13,
  resultado: "medio"
})

db.aplicaciones.insertOne({
  id_paciente: 2,
  id_sesion: 34,
  clave: "BIENESTAR",
  cuestionario: "Bienestar semanal",
  version: "1.0",
  fecha: "2026-05-29 16:00",
  responsable: "hgarza7",
  p1: 3,
  p2: 1,
  p3: 2,
  p4: 5,
  p5: 3,
  puntuacion: 14,
  resultado: "medio"
})

db.aplicaciones.insertOne({
  id_paciente: 2,
  id_sesion: 41,
  clave: "BIENESTAR",
  cuestionario: "Bienestar semanal",
  version: "1.0",
  fecha: "2026-07-17 16:00",
  responsable: "hgarza7",
  p1: 2,
  p2: 2,
  p3: 4,
  p4: 4,
  p5: 2,
  puntuacion: 14,
  resultado: "medio"
})

db.aplicaciones.insertOne({
  id_paciente: 3,
  id_sesion: 55,
  clave: "BIENESTAR",
  cuestionario: "Bienestar semanal",
  version: "1.0",
  fecha: "2026-08-11 10:00",
  responsable: "preyes1",
  p1: 1,
  p2: 3,
  p3: 3,
  p4: 3,
  p5: 1,
  puntuacion: 11,
  resultado: "bajo"
})

db.aplicaciones.insertOne({
  id_paciente: 3,
  id_sesion: 57,
  clave: "BIENESTAR",
  cuestionario: "Bienestar semanal",
  version: "1.0",
  fecha: "2026-08-25 10:00",
  responsable: "preyes1",
  p1: 2,
  p2: 3,
  p3: 2,
  p4: 3,
  p5: 2,
  puntuacion: 12,
  resultado: "medio"
})

db.aplicaciones.insertOne({
  id_paciente: 3,
  id_sesion: 58,
  clave: "BIENESTAR",
  cuestionario: "Bienestar semanal",
  version: "1.0",
  fecha: "2026-09-01 10:00",
  responsable: "preyes1",
  p1: 4,
  p2: 2,
  p3: 3,
  p4: 2,
  p5: 4,
  puntuacion: 15,
  resultado: "medio"
})

db.aplicaciones.insertOne({
  id_paciente: 3,
  id_sesion: 59,
  clave: "BIENESTAR",
  cuestionario: "Bienestar semanal",
  version: "1.0",
  fecha: "2026-09-08 10:00",
  responsable: "preyes1",
  p1: 5,
  p2: 2,
  p3: 2,
  p4: 5,
  p5: 3,
  puntuacion: 17,
  resultado: "medio"
})

db.aplicaciones.insertOne({
  id_paciente: 4,
  id_sesion: 65,
  clave: "ESC-ANSIEDAD",
  cuestionario: "Escala de ansiedad",
  version: "1.0",
  fecha: "2025-09-09 17:00",
  responsable: "preyes1",
  p1: 2,
  p2: 3,
  p3: 3,
  p4: 3,
  p5: 0,
  p6: 3,
  p7: 2,
  puntuacion: 16,
  resultado: "alto"
})

db.aplicaciones.insertOne({
  id_paciente: 4,
  id_sesion: 73,
  clave: "ESC-ANSIEDAD",
  cuestionario: "Escala de ansiedad",
  version: "1.0",
  fecha: "2025-11-18 17:00",
  responsable: "preyes1",
  p1: 0,
  p2: 3,
  p3: 2,
  p4: 3,
  p5: 3,
  p6: 3,
  p7: 1,
  puntuacion: 15,
  resultado: "alto"
})

db.aplicaciones.insertOne({
  id_paciente: 4,
  id_sesion: 81,
  clave: "ESC-ANSIEDAD",
  cuestionario: "Escala de ansiedad",
  version: "1.0",
  fecha: "2026-01-27 17:00",
  responsable: "preyes1",
  p1: 3,
  p2: 2,
  p3: 3,
  p4: 3,
  p5: 1,
  p6: 0,
  p7: 2,
  puntuacion: 14,
  resultado: "medio"
})

db.aplicaciones.insertOne({
  id_paciente: 4,
  id_sesion: 89,
  clave: "ESC-ANSIEDAD",
  cuestionario: "Escala de ansiedad",
  version: "1.0",
  fecha: "2026-04-07 17:00",
  responsable: "preyes1",
  p1: 3,
  p2: 1,
  p3: 1,
  p4: 3,
  p5: 0,
  p6: 1,
  p7: 1,
  puntuacion: 10,
  resultado: "medio"
})

db.aplicaciones.insertOne({
  id_paciente: 4,
  id_sesion: 97,
  clave: "ESC-ANSIEDAD",
  cuestionario: "Escala de ansiedad",
  version: "1.0",
  fecha: "2026-06-16 17:00",
  responsable: "preyes1",
  p1: 1,
  p2: 2,
  p3: 1,
  p4: 0,
  p5: 1,
  p6: 2,
  p7: 2,
  puntuacion: 9,
  resultado: "medio"
})

db.aplicaciones.insertOne({
  id_paciente: 4,
  id_sesion: 65,
  clave: "BIENESTAR",
  cuestionario: "Bienestar semanal",
  version: "1.0",
  fecha: "2025-09-09 17:00",
  responsable: "preyes1",
  p1: 2,
  p2: 2,
  p3: 2,
  p4: 2,
  p5: 4,
  puntuacion: 12,
  resultado: "medio"
})

db.aplicaciones.insertOne({
  id_paciente: 4,
  id_sesion: 73,
  clave: "BIENESTAR",
  cuestionario: "Bienestar semanal",
  version: "1.0",
  fecha: "2025-11-18 17:00",
  responsable: "preyes1",
  p1: 3,
  p2: 5,
  p3: 2,
  p4: 3,
  p5: 2,
  puntuacion: 15,
  resultado: "medio"
})

db.aplicaciones.insertOne({
  id_paciente: 4,
  id_sesion: 81,
  clave: "BIENESTAR",
  cuestionario: "Bienestar semanal",
  version: "1.0",
  fecha: "2026-01-27 17:00",
  responsable: "preyes1",
  p1: 2,
  p2: 5,
  p3: 3,
  p4: 3,
  p5: 3,
  puntuacion: 16,
  resultado: "medio"
})

db.aplicaciones.insertOne({
  id_paciente: 4,
  id_sesion: 89,
  clave: "BIENESTAR",
  cuestionario: "Bienestar semanal",
  version: "1.0",
  fecha: "2026-04-07 17:00",
  responsable: "preyes1",
  p1: 4,
  p2: 5,
  p3: 2,
  p4: 2,
  p5: 5,
  puntuacion: 18,
  resultado: "medio"
})

db.aplicaciones.insertOne({
  id_paciente: 4,
  id_sesion: 97,
  clave: "BIENESTAR",
  cuestionario: "Bienestar semanal",
  version: "1.0",
  fecha: "2026-06-16 17:00",
  responsable: "preyes1",
  p1: 4,
  p2: 5,
  p3: 3,
  p4: 3,
  p5: 4,
  puntuacion: 19,
  resultado: "alto"
})

db.aplicaciones.insertOne({
  id_paciente: 5,
  id_sesion: 111,
  clave: "ESC-ANSIEDAD",
  cuestionario: "Escala de ansiedad",
  version: "1.0",
  fecha: "2025-11-01 16:00",
  responsable: "rrivera3",
  p1: 3,
  p2: 2,
  p3: 0,
  p4: 3,
  p5: 2,
  p6: 2,
  p7: 3,
  puntuacion: 15,
  resultado: "alto"
})

db.aplicaciones.insertOne({
  id_paciente: 5,
  id_sesion: 121,
  clave: "ESC-ANSIEDAD",
  cuestionario: "Escala de ansiedad",
  version: "1.0",
  fecha: "2026-01-31 16:00",
  responsable: "rrivera3",
  p1: 3,
  p2: 3,
  p3: 0,
  p4: 2,
  p5: 2,
  p6: 2,
  p7: 2,
  puntuacion: 14,
  resultado: "medio"
})

db.aplicaciones.insertOne({
  id_paciente: 5,
  id_sesion: 128,
  clave: "ESC-ANSIEDAD",
  cuestionario: "Escala de ansiedad",
  version: "1.0",
  fecha: "2026-03-21 16:00",
  responsable: "rrivera3",
  p1: 2,
  p2: 3,
  p3: 2,
  p4: 1,
  p5: 2,
  p6: 2,
  p7: 2,
  puntuacion: 14,
  resultado: "medio"
})

db.aplicaciones.insertOne({
  id_paciente: 5,
  id_sesion: 137,
  clave: "ESC-ANSIEDAD",
  cuestionario: "Escala de ansiedad",
  version: "1.0",
  fecha: "2026-05-30 16:00",
  responsable: "rrivera3",
  p1: 1,
  p2: 3,
  p3: 2,
  p4: 1,
  p5: 1,
  p6: 3,
  p7: 3,
  puntuacion: 14,
  resultado: "medio"
})

db.aplicaciones.insertOne({
  id_paciente: 5,
  id_sesion: 145,
  clave: "ESC-ANSIEDAD",
  cuestionario: "Escala de ansiedad",
  version: "1.0",
  fecha: "2026-08-15 16:00",
  responsable: "rrivera3",
  p1: 1,
  p2: 3,
  p3: 2,
  p4: 1,
  p5: 2,
  p6: 3,
  p7: 1,
  puntuacion: 13,
  resultado: "medio"
})

db.aplicaciones.insertOne({
  id_paciente: 5,
  id_sesion: 111,
  clave: "BIENESTAR",
  cuestionario: "Bienestar semanal",
  version: "1.0",
  fecha: "2025-11-01 16:00",
  responsable: "rrivera3",
  p1: 1,
  p2: 1,
  p3: 1,
  p4: 3,
  p5: 4,
  puntuacion: 10,
  resultado: "bajo"
})

db.aplicaciones.insertOne({
  id_paciente: 5,
  id_sesion: 121,
  clave: "BIENESTAR",
  cuestionario: "Bienestar semanal",
  version: "1.0",
  fecha: "2026-01-31 16:00",
  responsable: "rrivera3",
  p1: 2,
  p2: 4,
  p3: 1,
  p4: 2,
  p5: 3,
  puntuacion: 12,
  resultado: "medio"
})

db.aplicaciones.insertOne({
  id_paciente: 5,
  id_sesion: 128,
  clave: "BIENESTAR",
  cuestionario: "Bienestar semanal",
  version: "1.0",
  fecha: "2026-03-21 16:00",
  responsable: "rrivera3",
  p1: 2,
  p2: 4,
  p3: 3,
  p4: 5,
  p5: 1,
  puntuacion: 15,
  resultado: "medio"
})

db.aplicaciones.insertOne({
  id_paciente: 5,
  id_sesion: 137,
  clave: "BIENESTAR",
  cuestionario: "Bienestar semanal",
  version: "1.0",
  fecha: "2026-05-30 16:00",
  responsable: "rrivera3",
  p1: 4,
  p2: 2,
  p3: 3,
  p4: 3,
  p5: 3,
  puntuacion: 15,
  resultado: "medio"
})

db.aplicaciones.insertOne({
  id_paciente: 5,
  id_sesion: 145,
  clave: "BIENESTAR",
  cuestionario: "Bienestar semanal",
  version: "1.0",
  fecha: "2026-08-15 16:00",
  responsable: "rrivera3",
  p1: 4,
  p2: 3,
  p3: 3,
  p4: 4,
  p5: 4,
  puntuacion: 18,
  resultado: "medio"
})

db.aplicaciones.insertOne({
  id_paciente: 7,
  id_sesion: 193,
  clave: "ESC-ANIMO",
  cuestionario: "Escala de animo",
  version: "1.0",
  fecha: "2026-02-03 10:00",
  responsable: "agarza9",
  p1: 2,
  p2: 2,
  p3: 1,
  p4: 0,
  p5: 3,
  p6: 3,
  p7: 3,
  p8: 0,
  p9: 2,
  puntuacion: 16,
  resultado: "medio"
})

db.aplicaciones.insertOne({
  id_paciente: 7,
  id_sesion: 198,
  clave: "ESC-ANIMO",
  cuestionario: "Escala de animo",
  version: "1.0",
  fecha: "2026-03-17 10:00",
  responsable: "agarza9",
  p1: 1,
  p2: 1,
  p3: 3,
  p4: 1,
  p5: 3,
  p6: 0,
  p7: 3,
  p8: 3,
  p9: 0,
  puntuacion: 15,
  resultado: "medio"
})

db.aplicaciones.insertOne({
  id_paciente: 7,
  id_sesion: 202,
  clave: "ESC-ANIMO",
  cuestionario: "Escala de animo",
  version: "1.0",
  fecha: "2026-04-28 10:00",
  responsable: "agarza9",
  p1: 3,
  p2: 2,
  p3: 1,
  p4: 2,
  p5: 0,
  p6: 3,
  p7: 0,
  p8: 3,
  p9: 0,
  puntuacion: 14,
  resultado: "medio"
})

db.aplicaciones.insertOne({
  id_paciente: 7,
  id_sesion: 206,
  clave: "ESC-ANIMO",
  cuestionario: "Escala de animo",
  version: "1.0",
  fecha: "2026-06-09 10:00",
  responsable: "agarza9",
  p1: 2,
  p2: 1,
  p3: 2,
  p4: 2,
  p5: 2,
  p6: 2,
  p7: 1,
  p8: 0,
  p9: 1,
  puntuacion: 13,
  resultado: "medio"
})

db.aplicaciones.insertOne({
  id_paciente: 7,
  id_sesion: 210,
  clave: "ESC-ANIMO",
  cuestionario: "Escala de animo",
  version: "1.0",
  fecha: "2026-07-07 10:00",
  responsable: "agarza9",
  p1: 2,
  p2: 0,
  p3: 3,
  p4: 0,
  p5: 1,
  p6: 0,
  p7: 2,
  p8: 3,
  p9: 1,
  puntuacion: 12,
  resultado: "medio"
})

db.aplicaciones.insertOne({
  id_paciente: 7,
  id_sesion: 193,
  clave: "BIENESTAR",
  cuestionario: "Bienestar semanal",
  version: "1.0",
  fecha: "2026-02-03 10:00",
  responsable: "agarza9",
  p1: 1,
  p2: 2,
  p3: 2,
  p4: 2,
  p5: 2,
  puntuacion: 9,
  resultado: "bajo"
})

db.aplicaciones.insertOne({
  id_paciente: 7,
  id_sesion: 198,
  clave: "BIENESTAR",
  cuestionario: "Bienestar semanal",
  version: "1.0",
  fecha: "2026-03-17 10:00",
  responsable: "agarza9",
  p1: 1,
  p2: 3,
  p3: 1,
  p4: 1,
  p5: 4,
  puntuacion: 10,
  resultado: "bajo"
})

db.aplicaciones.insertOne({
  id_paciente: 7,
  id_sesion: 202,
  clave: "BIENESTAR",
  cuestionario: "Bienestar semanal",
  version: "1.0",
  fecha: "2026-04-28 10:00",
  responsable: "agarza9",
  p1: 1,
  p2: 4,
  p3: 3,
  p4: 1,
  p5: 3,
  puntuacion: 12,
  resultado: "medio"
})

db.aplicaciones.insertOne({
  id_paciente: 7,
  id_sesion: 206,
  clave: "BIENESTAR",
  cuestionario: "Bienestar semanal",
  version: "1.0",
  fecha: "2026-06-09 10:00",
  responsable: "agarza9",
  p1: 2,
  p2: 1,
  p3: 5,
  p4: 1,
  p5: 4,
  puntuacion: 13,
  resultado: "medio"
})

db.aplicaciones.insertOne({
  id_paciente: 7,
  id_sesion: 210,
  clave: "BIENESTAR",
  cuestionario: "Bienestar semanal",
  version: "1.0",
  fecha: "2026-07-07 10:00",
  responsable: "agarza9",
  p1: 5,
  p2: 4,
  p3: 2,
  p4: 2,
  p5: 1,
  puntuacion: 14,
  resultado: "medio"
})

db.aplicaciones.insertOne({
  id_paciente: 8,
  id_sesion: 222,
  clave: "ESC-ANSIEDAD",
  cuestionario: "Escala de ansiedad",
  version: "1.0",
  fecha: "2026-04-10 11:00",
  responsable: "preyes1",
  p1: 3,
  p2: 1,
  p3: 2,
  p4: 3,
  p5: 3,
  p6: 2,
  p7: 3,
  puntuacion: 17,
  resultado: "alto"
})

db.aplicaciones.insertOne({
  id_paciente: 8,
  id_sesion: 225,
  clave: "ESC-ANSIEDAD",
  cuestionario: "Escala de ansiedad",
  version: "1.0",
  fecha: "2026-05-08 11:00",
  responsable: "preyes1",
  p1: 1,
  p2: 3,
  p3: 3,
  p4: 3,
  p5: 2,
  p6: 2,
  p7: 2,
  puntuacion: 16,
  resultado: "alto"
})

db.aplicaciones.insertOne({
  id_paciente: 8,
  id_sesion: 228,
  clave: "ESC-ANSIEDAD",
  cuestionario: "Escala de ansiedad",
  version: "1.0",
  fecha: "2026-05-29 11:00",
  responsable: "preyes1",
  p1: 1,
  p2: 3,
  p3: 3,
  p4: 3,
  p5: 2,
  p6: 3,
  p7: 1,
  puntuacion: 16,
  resultado: "alto"
})

db.aplicaciones.insertOne({
  id_paciente: 8,
  id_sesion: 231,
  clave: "ESC-ANSIEDAD",
  cuestionario: "Escala de ansiedad",
  version: "1.0",
  fecha: "2026-06-26 11:00",
  responsable: "preyes1",
  p1: 0,
  p2: 3,
  p3: 3,
  p4: 2,
  p5: 3,
  p6: 2,
  p7: 1,
  puntuacion: 14,
  resultado: "medio"
})

db.aplicaciones.insertOne({
  id_paciente: 8,
  id_sesion: 235,
  clave: "ESC-ANSIEDAD",
  cuestionario: "Escala de ansiedad",
  version: "1.0",
  fecha: "2026-08-14 11:00",
  responsable: "preyes1",
  p1: 2,
  p2: 2,
  p3: 1,
  p4: 3,
  p5: 3,
  p6: 3,
  p7: 1,
  puntuacion: 15,
  resultado: "alto"
})

db.aplicaciones.insertOne({
  id_paciente: 8,
  id_sesion: 222,
  clave: "BIENESTAR",
  cuestionario: "Bienestar semanal",
  version: "1.0",
  fecha: "2026-04-10 11:00",
  responsable: "preyes1",
  p1: 2,
  p2: 2,
  p3: 3,
  p4: 3,
  p5: 2,
  puntuacion: 12,
  resultado: "medio"
})

db.aplicaciones.insertOne({
  id_paciente: 8,
  id_sesion: 225,
  clave: "BIENESTAR",
  cuestionario: "Bienestar semanal",
  version: "1.0",
  fecha: "2026-05-08 11:00",
  responsable: "preyes1",
  p1: 2,
  p2: 1,
  p3: 5,
  p4: 4,
  p5: 2,
  puntuacion: 14,
  resultado: "medio"
})

db.aplicaciones.insertOne({
  id_paciente: 8,
  id_sesion: 228,
  clave: "BIENESTAR",
  cuestionario: "Bienestar semanal",
  version: "1.0",
  fecha: "2026-05-29 11:00",
  responsable: "preyes1",
  p1: 2,
  p2: 5,
  p3: 3,
  p4: 2,
  p5: 3,
  puntuacion: 15,
  resultado: "medio"
})

db.aplicaciones.insertOne({
  id_paciente: 8,
  id_sesion: 231,
  clave: "BIENESTAR",
  cuestionario: "Bienestar semanal",
  version: "1.0",
  fecha: "2026-06-26 11:00",
  responsable: "preyes1",
  p1: 3,
  p2: 2,
  p3: 4,
  p4: 2,
  p5: 5,
  puntuacion: 16,
  resultado: "medio"
})

db.aplicaciones.insertOne({
  id_paciente: 8,
  id_sesion: 235,
  clave: "BIENESTAR",
  cuestionario: "Bienestar semanal",
  version: "1.0",
  fecha: "2026-08-14 11:00",
  responsable: "preyes1",
  p1: 5,
  p2: 3,
  p3: 3,
  p4: 4,
  p5: 3,
  puntuacion: 18,
  resultado: "medio"
})

db.aplicaciones.insertOne({
  id_paciente: 11,
  id_sesion: 315,
  clave: "ESC-ANIMO",
  cuestionario: "Escala de animo",
  version: "1.0",
  fecha: "2026-06-01 09:00",
  responsable: "sgarcia2",
  p1: 1,
  p2: 1,
  p3: 3,
  p4: 3,
  p5: 2,
  p6: 1,
  p7: 3,
  p8: 2,
  p9: 2,
  puntuacion: 18,
  resultado: "medio"
})

db.aplicaciones.insertOne({
  id_paciente: 11,
  id_sesion: 317,
  clave: "ESC-ANIMO",
  cuestionario: "Escala de animo",
  version: "1.0",
  fecha: "2026-06-22 09:00",
  responsable: "sgarcia2",
  p1: 0,
  p2: 2,
  p3: 2,
  p4: 1,
  p5: 2,
  p6: 3,
  p7: 3,
  p8: 3,
  p9: 0,
  puntuacion: 16,
  resultado: "medio"
})

db.aplicaciones.insertOne({
  id_paciente: 11,
  id_sesion: 319,
  clave: "ESC-ANIMO",
  cuestionario: "Escala de animo",
  version: "1.0",
  fecha: "2026-07-06 09:00",
  responsable: "sgarcia2",
  p1: 3,
  p2: 3,
  p3: 0,
  p4: 2,
  p5: 2,
  p6: 1,
  p7: 1,
  p8: 1,
  p9: 1,
  puntuacion: 14,
  resultado: "medio"
})

db.aplicaciones.insertOne({
  id_paciente: 11,
  id_sesion: 321,
  clave: "ESC-ANIMO",
  cuestionario: "Escala de animo",
  version: "1.0",
  fecha: "2026-07-20 09:00",
  responsable: "sgarcia2",
  p1: 2,
  p2: 1,
  p3: 1,
  p4: 3,
  p5: 1,
  p6: 1,
  p7: 0,
  p8: 3,
  p9: 1,
  puntuacion: 13,
  resultado: "medio"
})

db.aplicaciones.insertOne({
  id_paciente: 11,
  id_sesion: 324,
  clave: "ESC-ANIMO",
  cuestionario: "Escala de animo",
  version: "1.0",
  fecha: "2026-08-24 09:00",
  responsable: "sgarcia2",
  p1: 2,
  p2: 0,
  p3: 3,
  p4: 0,
  p5: 2,
  p6: 2,
  p7: 2,
  p8: 1,
  p9: 0,
  puntuacion: 12,
  resultado: "medio"
})

db.aplicaciones.insertOne({
  id_paciente: 12,
  id_sesion: 332,
  clave: "ESC-ANIMO",
  cuestionario: "Escala de animo",
  version: "1.0",
  fecha: "2026-09-16 17:00",
  responsable: "preyes1",
  p1: 3,
  p2: 0,
  p3: 3,
  p4: 1,
  p5: 3,
  p6: 3,
  p7: 2,
  p8: 3,
  p9: 1,
  puntuacion: 19,
  resultado: "alto"
})

db.aplicaciones.insertOne({
  id_paciente: 12,
  id_sesion: 333,
  clave: "ESC-ANIMO",
  cuestionario: "Escala de animo",
  version: "1.0",
  fecha: "2026-09-30 17:00",
  responsable: "preyes1",
  p1: 1,
  p2: 3,
  p3: 1,
  p4: 3,
  p5: 1,
  p6: 0,
  p7: 3,
  p8: 3,
  p9: 2,
  puntuacion: 17,
  resultado: "medio"
})

db.aplicaciones.insertOne({
  id_paciente: 12,
  id_sesion: 334,
  clave: "ESC-ANIMO",
  cuestionario: "Escala de animo",
  version: "1.0",
  fecha: "2026-10-14 17:00",
  responsable: "preyes1",
  p1: 2,
  p2: 2,
  p3: 1,
  p4: 1,
  p5: 3,
  p6: 1,
  p7: 2,
  p8: 2,
  p9: 2,
  puntuacion: 16,
  resultado: "medio"
})

db.aplicaciones.insertOne({
  id_paciente: 12,
  id_sesion: 332,
  clave: "BIENESTAR",
  cuestionario: "Bienestar semanal",
  version: "1.0",
  fecha: "2026-09-16 17:00",
  responsable: "preyes1",
  p1: 2,
  p2: 1,
  p3: 3,
  p4: 3,
  p5: 1,
  puntuacion: 10,
  resultado: "bajo"
})

db.aplicaciones.insertOne({
  id_paciente: 12,
  id_sesion: 333,
  clave: "BIENESTAR",
  cuestionario: "Bienestar semanal",
  version: "1.0",
  fecha: "2026-09-30 17:00",
  responsable: "preyes1",
  p1: 1,
  p2: 3,
  p3: 2,
  p4: 2,
  p5: 3,
  puntuacion: 11,
  resultado: "bajo"
})

db.aplicaciones.insertOne({
  id_paciente: 12,
  id_sesion: 334,
  clave: "BIENESTAR",
  cuestionario: "Bienestar semanal",
  version: "1.0",
  fecha: "2026-10-14 17:00",
  responsable: "preyes1",
  p1: 3,
  p2: 2,
  p3: 2,
  p4: 2,
  p5: 1,
  puntuacion: 10,
  resultado: "bajo"
})

db.aplicaciones.insertOne({
  id_paciente: 13,
  id_sesion: 338,
  clave: "ESC-ANIMO",
  cuestionario: "Escala de animo",
  version: "1.0",
  fecha: "2026-02-01 18:00",
  responsable: "agarza9",
  p1: 2,
  p2: 2,
  p3: 1,
  p4: 3,
  p5: 2,
  p6: 3,
  p7: 1,
  p8: 2,
  p9: 3,
  puntuacion: 19,
  resultado: "alto"
})

db.aplicaciones.insertOne({
  id_paciente: 13,
  id_sesion: 345,
  clave: "ESC-ANIMO",
  cuestionario: "Escala de animo",
  version: "1.0",
  fecha: "2026-04-05 18:00",
  responsable: "agarza9",
  p1: 1,
  p2: 2,
  p3: 3,
  p4: 1,
  p5: 3,
  p6: 1,
  p7: 1,
  p8: 3,
  p9: 3,
  puntuacion: 18,
  resultado: "medio"
})

db.aplicaciones.insertOne({
  id_paciente: 13,
  id_sesion: 352,
  clave: "ESC-ANIMO",
  cuestionario: "Escala de animo",
  version: "1.0",
  fecha: "2026-06-07 18:00",
  responsable: "agarza9",
  p1: 1,
  p2: 2,
  p3: 2,
  p4: 1,
  p5: 3,
  p6: 0,
  p7: 1,
  p8: 3,
  p9: 2,
  puntuacion: 15,
  resultado: "medio"
})

db.aplicaciones.insertOne({
  id_paciente: 13,
  id_sesion: 357,
  clave: "ESC-ANIMO",
  cuestionario: "Escala de animo",
  version: "1.0",
  fecha: "2026-07-19 18:00",
  responsable: "agarza9",
  p1: 2,
  p2: 3,
  p3: 1,
  p4: 1,
  p5: 0,
  p6: 2,
  p7: 0,
  p8: 3,
  p9: 2,
  puntuacion: 14,
  resultado: "medio"
})

db.aplicaciones.insertOne({
  id_paciente: 13,
  id_sesion: 362,
  clave: "ESC-ANIMO",
  cuestionario: "Escala de animo",
  version: "1.0",
  fecha: "2026-08-23 18:00",
  responsable: "agarza9",
  p1: 0,
  p2: 0,
  p3: 3,
  p4: 1,
  p5: 1,
  p6: 2,
  p7: 0,
  p8: 1,
  p9: 3,
  puntuacion: 11,
  resultado: "medio"
})

db.aplicaciones.insertOne({
  id_paciente: 15,
  id_sesion: 389,
  clave: "ESC-ANIMO",
  cuestionario: "Escala de animo",
  version: "1.0",
  fecha: "2026-06-22 16:00",
  responsable: "lmartinez8",
  p1: 3,
  p2: 0,
  p3: 0,
  p4: 3,
  p5: 1,
  p6: 3,
  p7: 3,
  p8: 3,
  p9: 2,
  puntuacion: 18,
  resultado: "medio"
})

db.aplicaciones.insertOne({
  id_paciente: 15,
  id_sesion: 390,
  clave: "ESC-ANIMO",
  cuestionario: "Escala de animo",
  version: "1.0",
  fecha: "2026-07-06 16:00",
  responsable: "lmartinez8",
  p1: 3,
  p2: 1,
  p3: 1,
  p4: 3,
  p5: 3,
  p6: 2,
  p7: 1,
  p8: 1,
  p9: 0,
  puntuacion: 15,
  resultado: "medio"
})

db.aplicaciones.insertOne({
  id_paciente: 15,
  id_sesion: 392,
  clave: "ESC-ANIMO",
  cuestionario: "Escala de animo",
  version: "1.0",
  fecha: "2026-07-27 16:00",
  responsable: "lmartinez8",
  p1: 3,
  p2: 1,
  p3: 0,
  p4: 0,
  p5: 3,
  p6: 2,
  p7: 1,
  p8: 1,
  p9: 3,
  puntuacion: 14,
  resultado: "medio"
})

db.aplicaciones.insertOne({
  id_paciente: 15,
  id_sesion: 393,
  clave: "ESC-ANIMO",
  cuestionario: "Escala de animo",
  version: "1.0",
  fecha: "2026-08-03 16:00",
  responsable: "lmartinez8",
  p1: 1,
  p2: 3,
  p3: 2,
  p4: 0,
  p5: 1,
  p6: 2,
  p7: 0,
  p8: 2,
  p9: 0,
  puntuacion: 11,
  resultado: "medio"
})

db.aplicaciones.insertOne({
  id_paciente: 15,
  id_sesion: 396,
  clave: "ESC-ANIMO",
  cuestionario: "Escala de animo",
  version: "1.0",
  fecha: "2026-08-24 16:00",
  responsable: "lmartinez8",
  p1: 0,
  p2: 1,
  p3: 1,
  p4: 0,
  p5: 0,
  p6: 1,
  p7: 2,
  p8: 0,
  p9: 2,
  puntuacion: 7,
  resultado: "bajo"
})

db.aplicaciones.insertOne({
  id_paciente: 20,
  id_sesion: 515,
  clave: "ESC-ANIMO",
  cuestionario: "Escala de animo",
  version: "1.0",
  fecha: "2025-12-30 11:00",
  responsable: "lmartinez8",
  p1: 2,
  p2: 1,
  p3: 1,
  p4: 1,
  p5: 3,
  p6: 0,
  p7: 2,
  p8: 3,
  p9: 3,
  puntuacion: 16,
  resultado: "medio"
})

db.aplicaciones.insertOne({
  id_paciente: 20,
  id_sesion: 520,
  clave: "ESC-ANIMO",
  cuestionario: "Escala de animo",
  version: "1.0",
  fecha: "2026-02-10 11:00",
  responsable: "lmartinez8",
  p1: 1,
  p2: 1,
  p3: 1,
  p4: 3,
  p5: 3,
  p6: 2,
  p7: 2,
  p8: 0,
  p9: 2,
  puntuacion: 15,
  resultado: "medio"
})

db.aplicaciones.insertOne({
  id_paciente: 20,
  id_sesion: 524,
  clave: "ESC-ANIMO",
  cuestionario: "Escala de animo",
  version: "1.0",
  fecha: "2026-03-17 11:00",
  responsable: "lmartinez8",
  p1: 1,
  p2: 1,
  p3: 1,
  p4: 2,
  p5: 3,
  p6: 1,
  p7: 2,
  p8: 0,
  p9: 3,
  puntuacion: 14,
  resultado: "medio"
})

db.aplicaciones.insertOne({
  id_paciente: 20,
  id_sesion: 532,
  clave: "ESC-ANIMO",
  cuestionario: "Escala de animo",
  version: "1.0",
  fecha: "2026-06-09 11:00",
  responsable: "lmartinez8",
  p1: 1,
  p2: 2,
  p3: 3,
  p4: 1,
  p5: 0,
  p6: 3,
  p7: 1,
  p8: 1,
  p9: 0,
  puntuacion: 12,
  resultado: "medio"
})

db.aplicaciones.insertOne({
  id_paciente: 20,
  id_sesion: 536,
  clave: "ESC-ANIMO",
  cuestionario: "Escala de animo",
  version: "1.0",
  fecha: "2026-07-14 11:00",
  responsable: "lmartinez8",
  p1: 1,
  p2: 1,
  p3: 0,
  p4: 1,
  p5: 1,
  p6: 0,
  p7: 2,
  p8: 1,
  p9: 3,
  puntuacion: 10,
  resultado: "medio"
})

db.aplicaciones.insertOne({
  id_paciente: 20,
  id_sesion: 515,
  clave: "ESC-ANSIEDAD",
  cuestionario: "Escala de ansiedad",
  version: "1.0",
  fecha: "2025-12-30 11:00",
  responsable: "lmartinez8",
  p1: 3,
  p2: 2,
  p3: 3,
  p4: 0,
  p5: 3,
  p6: 1,
  p7: 3,
  puntuacion: 15,
  resultado: "alto"
})

db.aplicaciones.insertOne({
  id_paciente: 20,
  id_sesion: 520,
  clave: "ESC-ANSIEDAD",
  cuestionario: "Escala de ansiedad",
  version: "1.0",
  fecha: "2026-02-10 11:00",
  responsable: "lmartinez8",
  p1: 2,
  p2: 2,
  p3: 2,
  p4: 3,
  p5: 3,
  p6: 3,
  p7: 1,
  puntuacion: 16,
  resultado: "alto"
})

db.aplicaciones.insertOne({
  id_paciente: 20,
  id_sesion: 524,
  clave: "ESC-ANSIEDAD",
  cuestionario: "Escala de ansiedad",
  version: "1.0",
  fecha: "2026-03-17 11:00",
  responsable: "lmartinez8",
  p1: 3,
  p2: 3,
  p3: 3,
  p4: 0,
  p5: 3,
  p6: 3,
  p7: 1,
  puntuacion: 16,
  resultado: "alto"
})

db.aplicaciones.insertOne({
  id_paciente: 20,
  id_sesion: 532,
  clave: "ESC-ANSIEDAD",
  cuestionario: "Escala de ansiedad",
  version: "1.0",
  fecha: "2026-06-09 11:00",
  responsable: "lmartinez8",
  p1: 2,
  p2: 1,
  p3: 3,
  p4: 3,
  p5: 2,
  p6: 2,
  p7: 3,
  puntuacion: 16,
  resultado: "alto"
})

db.aplicaciones.insertOne({
  id_paciente: 20,
  id_sesion: 536,
  clave: "ESC-ANSIEDAD",
  cuestionario: "Escala de ansiedad",
  version: "1.0",
  fecha: "2026-07-14 11:00",
  responsable: "lmartinez8",
  p1: 2,
  p2: 3,
  p3: 1,
  p4: 3,
  p5: 1,
  p6: 1,
  p7: 3,
  puntuacion: 14,
  resultado: "medio"
})

db.aplicaciones.insertOne({
  id_paciente: 21,
  id_sesion: 550,
  clave: "BIENESTAR",
  cuestionario: "Bienestar semanal",
  version: "1.0",
  fecha: "2025-11-30 17:00",
  responsable: "preyes1",
  p1: 1,
  p2: 3,
  p3: 1,
  p4: 3,
  p5: 4,
  puntuacion: 12,
  resultado: "medio"
})

db.aplicaciones.insertOne({
  id_paciente: 21,
  id_sesion: 557,
  clave: "BIENESTAR",
  cuestionario: "Bienestar semanal",
  version: "1.0",
  fecha: "2026-02-08 17:00",
  responsable: "preyes1",
  p1: 3,
  p2: 5,
  p3: 1,
  p4: 1,
  p5: 3,
  puntuacion: 13,
  resultado: "medio"
})

db.aplicaciones.insertOne({
  id_paciente: 21,
  id_sesion: 562,
  clave: "BIENESTAR",
  cuestionario: "Bienestar semanal",
  version: "1.0",
  fecha: "2026-03-29 17:00",
  responsable: "preyes1",
  p1: 1,
  p2: 3,
  p3: 2,
  p4: 5,
  p5: 1,
  puntuacion: 12,
  resultado: "medio"
})

db.aplicaciones.insertOne({
  id_paciente: 21,
  id_sesion: 567,
  clave: "BIENESTAR",
  cuestionario: "Bienestar semanal",
  version: "1.0",
  fecha: "2026-05-10 17:00",
  responsable: "preyes1",
  p1: 1,
  p2: 3,
  p3: 4,
  p4: 2,
  p5: 3,
  puntuacion: 13,
  resultado: "medio"
})

db.aplicaciones.insertOne({
  id_paciente: 21,
  id_sesion: 574,
  clave: "BIENESTAR",
  cuestionario: "Bienestar semanal",
  version: "1.0",
  fecha: "2026-07-19 17:00",
  responsable: "preyes1",
  p1: 4,
  p2: 3,
  p3: 4,
  p4: 2,
  p5: 2,
  puntuacion: 15,
  resultado: "medio"
})

db.aplicaciones.insertOne({
  id_paciente: 22,
  id_sesion: 587,
  clave: "ESC-ANSIEDAD",
  cuestionario: "Escala de ansiedad",
  version: "1.0",
  fecha: "2026-05-08 16:00",
  responsable: "rrivera3",
  p1: 3,
  p2: 1,
  p3: 3,
  p4: 1,
  p5: 3,
  p6: 1,
  p7: 3,
  puntuacion: 15,
  resultado: "alto"
})

db.aplicaciones.insertOne({
  id_paciente: 22,
  id_sesion: 590,
  clave: "ESC-ANSIEDAD",
  cuestionario: "Escala de ansiedad",
  version: "1.0",
  fecha: "2026-05-29 16:00",
  responsable: "rrivera3",
  p1: 3,
  p2: 3,
  p3: 2,
  p4: 1,
  p5: 0,
  p6: 3,
  p7: 3,
  puntuacion: 15,
  resultado: "alto"
})

db.aplicaciones.insertOne({
  id_paciente: 22,
  id_sesion: 593,
  clave: "ESC-ANSIEDAD",
  cuestionario: "Escala de ansiedad",
  version: "1.0",
  fecha: "2026-06-26 16:00",
  responsable: "rrivera3",
  p1: 1,
  p2: 2,
  p3: 3,
  p4: 3,
  p5: 3,
  p6: 2,
  p7: 2,
  puntuacion: 16,
  resultado: "alto"
})

db.aplicaciones.insertOne({
  id_paciente: 22,
  id_sesion: 596,
  clave: "ESC-ANSIEDAD",
  cuestionario: "Escala de ansiedad",
  version: "1.0",
  fecha: "2026-07-24 16:00",
  responsable: "rrivera3",
  p1: 2,
  p2: 2,
  p3: 1,
  p4: 3,
  p5: 2,
  p6: 2,
  p7: 3,
  puntuacion: 15,
  resultado: "alto"
})

db.aplicaciones.insertOne({
  id_paciente: 22,
  id_sesion: 600,
  clave: "ESC-ANSIEDAD",
  cuestionario: "Escala de ansiedad",
  version: "1.0",
  fecha: "2026-08-21 16:00",
  responsable: "rrivera3",
  p1: 3,
  p2: 3,
  p3: 1,
  p4: 2,
  p5: 0,
  p6: 3,
  p7: 2,
  puntuacion: 14,
  resultado: "medio"
})

db.aplicaciones.insertOne({
  id_paciente: 23,
  id_sesion: 609,
  clave: "ESC-ANIMO",
  cuestionario: "Escala de animo",
  version: "1.0",
  fecha: "2026-09-06 18:00",
  responsable: "jdiaz5",
  p1: 1,
  p2: 1,
  p3: 3,
  p4: 3,
  p5: 2,
  p6: 2,
  p7: 2,
  p8: 1,
  p9: 2,
  puntuacion: 17,
  resultado: "medio"
})

db.aplicaciones.insertOne({
  id_paciente: 23,
  id_sesion: 610,
  clave: "ESC-ANIMO",
  cuestionario: "Escala de animo",
  version: "1.0",
  fecha: "2026-09-13 18:00",
  responsable: "jdiaz5",
  p1: 1,
  p2: 0,
  p3: 2,
  p4: 3,
  p5: 2,
  p6: 1,
  p7: 3,
  p8: 2,
  p9: 2,
  puntuacion: 16,
  resultado: "medio"
})

db.aplicaciones.insertOne({
  id_paciente: 23,
  id_sesion: 611,
  clave: "ESC-ANIMO",
  cuestionario: "Escala de animo",
  version: "1.0",
  fecha: "2026-09-20 18:00",
  responsable: "jdiaz5",
  p1: 1,
  p2: 3,
  p3: 1,
  p4: 3,
  p5: 3,
  p6: 2,
  p7: 0,
  p8: 2,
  p9: 3,
  puntuacion: 18,
  resultado: "medio"
})

db.aplicaciones.insertOne({
  id_paciente: 23,
  id_sesion: 612,
  clave: "ESC-ANIMO",
  cuestionario: "Escala de animo",
  version: "1.0",
  fecha: "2026-09-27 18:00",
  responsable: "jdiaz5",
  p1: 3,
  p2: 1,
  p3: 0,
  p4: 3,
  p5: 3,
  p6: 2,
  p7: 1,
  p8: 1,
  p9: 3,
  puntuacion: 17,
  resultado: "medio"
})

db.aplicaciones.insertOne({
  id_paciente: 23,
  id_sesion: 613,
  clave: "ESC-ANIMO",
  cuestionario: "Escala de animo",
  version: "1.0",
  fecha: "2026-10-11 18:00",
  responsable: "jdiaz5",
  p1: 1,
  p2: 1,
  p3: 2,
  p4: 3,
  p5: 0,
  p6: 3,
  p7: 3,
  p8: 1,
  p9: 3,
  puntuacion: 17,
  resultado: "medio"
})

db.aplicaciones.insertOne({
  id_paciente: 25,
  id_sesion: 639,
  clave: "ESC-ANIMO",
  cuestionario: "Escala de animo",
  version: "1.0",
  fecha: "2026-06-14 17:00",
  responsable: "rrivera3",
  p1: 3,
  p2: 2,
  p3: 3,
  p4: 1,
  p5: 3,
  p6: 1,
  p7: 2,
  p8: 1,
  p9: 2,
  puntuacion: 18,
  resultado: "medio"
})

db.aplicaciones.insertOne({
  id_paciente: 25,
  id_sesion: 641,
  clave: "ESC-ANIMO",
  cuestionario: "Escala de animo",
  version: "1.0",
  fecha: "2026-07-05 17:00",
  responsable: "rrivera3",
  p1: 3,
  p2: 2,
  p3: 2,
  p4: 0,
  p5: 3,
  p6: 2,
  p7: 1,
  p8: 3,
  p9: 0,
  puntuacion: 16,
  resultado: "medio"
})

db.aplicaciones.insertOne({
  id_paciente: 25,
  id_sesion: 643,
  clave: "ESC-ANIMO",
  cuestionario: "Escala de animo",
  version: "1.0",
  fecha: "2026-07-26 17:00",
  responsable: "rrivera3",
  p1: 0,
  p2: 3,
  p3: 3,
  p4: 1,
  p5: 0,
  p6: 1,
  p7: 1,
  p8: 1,
  p9: 3,
  puntuacion: 13,
  resultado: "medio"
})

db.aplicaciones.insertOne({
  id_paciente: 25,
  id_sesion: 646,
  clave: "ESC-ANIMO",
  cuestionario: "Escala de animo",
  version: "1.0",
  fecha: "2026-08-23 17:00",
  responsable: "rrivera3",
  p1: 1,
  p2: 1,
  p3: 1,
  p4: 3,
  p5: 3,
  p6: 0,
  p7: 0,
  p8: 2,
  p9: 1,
  puntuacion: 12,
  resultado: "medio"
})

db.aplicaciones.insertOne({
  id_paciente: 25,
  id_sesion: 648,
  clave: "ESC-ANIMO",
  cuestionario: "Escala de animo",
  version: "1.0",
  fecha: "2026-09-13 17:00",
  responsable: "rrivera3",
  p1: 0,
  p2: 0,
  p3: 1,
  p4: 2,
  p5: 1,
  p6: 2,
  p7: 0,
  p8: 3,
  p9: 2,
  puntuacion: 11,
  resultado: "medio"
})

db.aplicaciones.insertOne({
  id_paciente: 26,
  id_sesion: 655,
  clave: "ESC-ANIMO",
  cuestionario: "Escala de animo",
  version: "1.0",
  fecha: "2025-10-26 17:00",
  responsable: "sgarcia2",
  p1: 2,
  p2: 0,
  p3: 3,
  p4: 0,
  p5: 2,
  p6: 2,
  p7: 3,
  p8: 3,
  p9: 3,
  puntuacion: 18,
  resultado: "medio"
})

db.aplicaciones.insertOne({
  id_paciente: 26,
  id_sesion: 662,
  clave: "ESC-ANIMO",
  cuestionario: "Escala de animo",
  version: "1.0",
  fecha: "2026-01-04 17:00",
  responsable: "sgarcia2",
  p1: 3,
  p2: 2,
  p3: 1,
  p4: 1,
  p5: 3,
  p6: 1,
  p7: 0,
  p8: 3,
  p9: 1,
  puntuacion: 15,
  resultado: "medio"
})

db.aplicaciones.insertOne({
  id_paciente: 26,
  id_sesion: 668,
  clave: "ESC-ANIMO",
  cuestionario: "Escala de animo",
  version: "1.0",
  fecha: "2026-02-22 17:00",
  responsable: "sgarcia2",
  p1: 3,
  p2: 3,
  p3: 1,
  p4: 0,
  p5: 3,
  p6: 1,
  p7: 1,
  p8: 0,
  p9: 2,
  puntuacion: 14,
  resultado: "medio"
})

db.aplicaciones.insertOne({
  id_paciente: 26,
  id_sesion: 676,
  clave: "ESC-ANIMO",
  cuestionario: "Escala de animo",
  version: "1.0",
  fecha: "2026-05-03 17:00",
  responsable: "sgarcia2",
  p1: 2,
  p2: 2,
  p3: 1,
  p4: 1,
  p5: 0,
  p6: 2,
  p7: 1,
  p8: 2,
  p9: 0,
  puntuacion: 11,
  resultado: "medio"
})

db.aplicaciones.insertOne({
  id_paciente: 26,
  id_sesion: 684,
  clave: "ESC-ANIMO",
  cuestionario: "Escala de animo",
  version: "1.0",
  fecha: "2026-07-05 17:00",
  responsable: "sgarcia2",
  p1: 2,
  p2: 2,
  p3: 3,
  p4: 0,
  p5: 0,
  p6: 0,
  p7: 0,
  p8: 0,
  p9: 2,
  puntuacion: 9,
  resultado: "bajo"
})

db.aplicaciones.insertOne({
  id_paciente: 30,
  id_sesion: 764,
  clave: "ESC-ANSIEDAD",
  cuestionario: "Escala de ansiedad",
  version: "1.0",
  fecha: "2026-01-08 10:00",
  responsable: "jdiaz5",
  p1: 3,
  p2: 2,
  p3: 1,
  p4: 2,
  p5: 3,
  p6: 3,
  p7: 3,
  puntuacion: 17,
  resultado: "alto"
})

db.aplicaciones.insertOne({
  id_paciente: 30,
  id_sesion: 769,
  clave: "ESC-ANSIEDAD",
  cuestionario: "Escala de ansiedad",
  version: "1.0",
  fecha: "2026-02-19 10:00",
  responsable: "jdiaz5",
  p1: 3,
  p2: 2,
  p3: 2,
  p4: 3,
  p5: 3,
  p6: 2,
  p7: 2,
  puntuacion: 17,
  resultado: "alto"
})

db.aplicaciones.insertOne({
  id_paciente: 30,
  id_sesion: 775,
  clave: "ESC-ANSIEDAD",
  cuestionario: "Escala de ansiedad",
  version: "1.0",
  fecha: "2026-04-16 10:00",
  responsable: "jdiaz5",
  p1: 1,
  p2: 2,
  p3: 3,
  p4: 3,
  p5: 3,
  p6: 3,
  p7: 1,
  puntuacion: 16,
  resultado: "alto"
})

db.aplicaciones.insertOne({
  id_paciente: 30,
  id_sesion: 780,
  clave: "ESC-ANSIEDAD",
  cuestionario: "Escala de ansiedad",
  version: "1.0",
  fecha: "2026-05-21 10:00",
  responsable: "jdiaz5",
  p1: 3,
  p2: 3,
  p3: 0,
  p4: 3,
  p5: 1,
  p6: 3,
  p7: 2,
  puntuacion: 15,
  resultado: "alto"
})

db.aplicaciones.insertOne({
  id_paciente: 30,
  id_sesion: 786,
  clave: "ESC-ANSIEDAD",
  cuestionario: "Escala de ansiedad",
  version: "1.0",
  fecha: "2026-07-23 10:00",
  responsable: "jdiaz5",
  p1: 3,
  p2: 2,
  p3: 1,
  p4: 0,
  p5: 3,
  p6: 1,
  p7: 3,
  puntuacion: 13,
  resultado: "medio"
})

db.aplicaciones.insertOne({
  id_paciente: 31,
  id_sesion: 832,
  clave: "ESC-ANSIEDAD",
  cuestionario: "Escala de ansiedad",
  version: "1.0",
  fecha: "2026-06-05 09:00",
  responsable: "hgarza7",
  p1: 2,
  p2: 2,
  p3: 3,
  p4: 1,
  p5: 2,
  p6: 2,
  p7: 3,
  puntuacion: 15,
  resultado: "alto"
})

db.aplicaciones.insertOne({
  id_paciente: 31,
  id_sesion: 834,
  clave: "ESC-ANSIEDAD",
  cuestionario: "Escala de ansiedad",
  version: "1.0",
  fecha: "2026-06-26 09:00",
  responsable: "hgarza7",
  p1: 3,
  p2: 2,
  p3: 3,
  p4: 2,
  p5: 1,
  p6: 0,
  p7: 3,
  puntuacion: 14,
  resultado: "medio"
})

db.aplicaciones.insertOne({
  id_paciente: 31,
  id_sesion: 836,
  clave: "ESC-ANSIEDAD",
  cuestionario: "Escala de ansiedad",
  version: "1.0",
  fecha: "2026-07-10 09:00",
  responsable: "hgarza7",
  p1: 2,
  p2: 1,
  p3: 0,
  p4: 3,
  p5: 2,
  p6: 2,
  p7: 3,
  puntuacion: 13,
  resultado: "medio"
})

db.aplicaciones.insertOne({
  id_paciente: 31,
  id_sesion: 838,
  clave: "ESC-ANSIEDAD",
  cuestionario: "Escala de ansiedad",
  version: "1.0",
  fecha: "2026-07-31 09:00",
  responsable: "hgarza7",
  p1: 1,
  p2: 1,
  p3: 0,
  p4: 2,
  p5: 1,
  p6: 3,
  p7: 2,
  puntuacion: 10,
  resultado: "medio"
})

db.aplicaciones.insertOne({
  id_paciente: 31,
  id_sesion: 840,
  clave: "ESC-ANSIEDAD",
  cuestionario: "Escala de ansiedad",
  version: "1.0",
  fecha: "2026-08-21 09:00",
  responsable: "hgarza7",
  p1: 0,
  p2: 1,
  p3: 2,
  p4: 2,
  p5: 0,
  p6: 3,
  p7: 0,
  puntuacion: 8,
  resultado: "medio"
})

// Bitacoras emocionales
db.bitacoras.insertOne({
  id_paciente: 3,
  fecha: "2026-08-11",
  estado: "otro",
  intensidad: 4,
  situacion: "Durmio poco varios dias",
  comentario: "Aplico lo que se vio en sesion",
  etiquetas: "sueno",
  registrado_por: "preyes1",
  fecha_registro: "2026-08-11 10:00"
})

db.bitacoras.insertOne({
  id_paciente: 3,
  fecha: "2026-08-25",
  estado: "motivado",
  intensidad: 5,
  situacion: "Logro terminar una tarea pendiente",
  comentario: "Comenta que se sintio acompanado",
  etiquetas: "logro",
  registrado_por: "preyes1",
  fecha_registro: "2026-08-25 10:00"
})

db.bitacoras.insertOne({
  id_paciente: 3,
  fecha: "2026-09-01",
  estado: "motivado",
  intensidad: 7,
  situacion: "Semana pesada en el trabajo",
  comentario: "Lo pudo manejar mejor que la vez pasada",
  etiquetas: "trabajo",
  registrado_por: "preyes1",
  fecha_registro: "2026-09-01 10:00"
})

db.bitacoras.insertOne({
  id_paciente: 3,
  fecha: "2026-09-08",
  estado: "triste",
  intensidad: 3,
  situacion: "Salio con amigos el fin de semana",
  comentario: "Le costo concentrarse en el dia",
  etiquetas: "social",
  registrado_por: "preyes1",
  fecha_registro: "2026-09-08 10:00"
})

db.bitacoras.insertOne({
  id_paciente: 4,
  fecha: "2026-09-08",
  estado: "tranquilo",
  intensidad: 8,
  situacion: "Dia sin nada en especial",
  comentario: "Aplico lo que se vio en sesion",
  etiquetas: "rutina",
  registrado_por: "preyes1",
  fecha_registro: "2026-09-08 17:00"
})

db.bitacoras.insertOne({
  id_paciente: 4,
  fecha: "2026-09-22",
  estado: "cansado",
  intensidad: 8,
  situacion: "Discusion con un familiar",
  comentario: "Comenta que se sintio acompanado",
  etiquetas: "familia",
  registrado_por: "preyes1",
  fecha_registro: "2026-09-22 17:00"
})

db.bitacoras.insertOne({
  id_paciente: 4,
  fecha: "2026-09-29",
  estado: "contento",
  intensidad: 4,
  situacion: "Discusion con un familiar",
  comentario: "Comenta que se sintio acompanado",
  etiquetas: "familia",
  registrado_por: "preyes1",
  fecha_registro: "2026-09-29 17:00"
})

db.bitacoras.insertOne({
  id_paciente: 4,
  fecha: "2026-10-06",
  estado: "ansioso",
  intensidad: 8,
  situacion: "Examen o entrega importante",
  comentario: "Le costo concentrarse en el dia",
  etiquetas: "escuela",
  registrado_por: "preyes1",
  fecha_registro: "2026-10-06 17:00"
})

db.bitacoras.insertOne({
  id_paciente: 8,
  fecha: "2026-08-28",
  estado: "ansioso",
  intensidad: 6,
  situacion: "Salio con amigos el fin de semana",
  comentario: "Lo pudo manejar mejor que la vez pasada",
  etiquetas: "social",
  registrado_por: "preyes1",
  fecha_registro: "2026-08-28 11:00"
})

db.bitacoras.insertOne({
  id_paciente: 8,
  fecha: "2026-09-25",
  estado: "enojado",
  intensidad: 5,
  situacion: "Dia sin nada en especial",
  comentario: "Lo pudo manejar mejor que la vez pasada",
  etiquetas: "rutina",
  registrado_por: "preyes1",
  fecha_registro: "2026-09-25 11:00"
})

db.bitacoras.insertOne({
  id_paciente: 8,
  fecha: "2026-10-02",
  estado: "contento",
  intensidad: 6,
  situacion: "Examen o entrega importante",
  comentario: "Le costo concentrarse en el dia",
  etiquetas: "escuela",
  registrado_por: "preyes1",
  fecha_registro: "2026-10-02 11:00"
})

db.bitacoras.insertOne({
  id_paciente: 8,
  fecha: "2026-10-16",
  estado: "ansioso",
  intensidad: 7,
  situacion: "Durmio poco varios dias",
  comentario: "Aplico lo que se vio en sesion",
  etiquetas: "sueno",
  registrado_por: "preyes1",
  fecha_registro: "2026-10-16 11:00"
})

db.bitacoras.insertOne({
  id_paciente: 12,
  fecha: "2026-09-16",
  estado: "tranquilo",
  intensidad: 4,
  situacion: "Practico la tecnica de respiracion",
  comentario: "Quiere trabajar esto en la siguiente sesion",
  etiquetas: "tarea",
  registrado_por: "preyes1",
  fecha_registro: "2026-09-16 17:00"
})

db.bitacoras.insertOne({
  id_paciente: 12,
  fecha: "2026-09-30",
  estado: "cansado",
  intensidad: 6,
  situacion: "Discusion con un familiar",
  comentario: "Comenta que se sintio acompanado",
  etiquetas: "familia",
  registrado_por: "preyes1",
  fecha_registro: "2026-09-30 17:00"
})

db.bitacoras.insertOne({
  id_paciente: 12,
  fecha: "2026-10-14",
  estado: "contento",
  intensidad: 7,
  situacion: "Salio con amigos el fin de semana",
  comentario: "Lo pudo manejar mejor que la vez pasada",
  etiquetas: "social",
  registrado_por: "preyes1",
  fecha_registro: "2026-10-14 17:00"
})

db.bitacoras.insertOne({
  id_paciente: 21,
  fecha: "2026-08-30",
  estado: "contento",
  intensidad: 7,
  situacion: "Discusion con un familiar",
  comentario: "Lo pudo manejar mejor que la vez pasada",
  etiquetas: "familia",
  registrado_por: "preyes1",
  fecha_registro: "2026-08-30 17:00"
})

db.bitacoras.insertOne({
  id_paciente: 21,
  fecha: "2026-09-13",
  estado: "cansado",
  intensidad: 5,
  situacion: "Discusion con un familiar",
  comentario: "Dice que lo noto mas en la noche",
  etiquetas: "familia",
  registrado_por: "preyes1",
  fecha_registro: "2026-09-13 17:00"
})

db.bitacoras.insertOne({
  id_paciente: 21,
  fecha: "2026-10-04",
  estado: "ansioso",
  intensidad: 4,
  situacion: "Durmio poco varios dias",
  comentario: "Lo pudo manejar mejor que la vez pasada",
  etiquetas: "sueno",
  registrado_por: "preyes1",
  fecha_registro: "2026-10-04 17:00"
})

db.bitacoras.insertOne({
  id_paciente: 21,
  fecha: "2026-10-18",
  estado: "cansado",
  intensidad: 8,
  situacion: "Salio con amigos el fin de semana",
  comentario: "Le costo concentrarse en el dia",
  etiquetas: "social",
  registrado_por: "preyes1",
  fecha_registro: "2026-10-18 17:00"
})

db.bitacoras.insertOne({
  id_paciente: 1,
  fecha: "2026-09-02",
  estado: "tranquilo",
  intensidad: 4,
  situacion: "Dia sin nada en especial",
  comentario: "Lo pudo manejar mejor que la vez pasada",
  etiquetas: "rutina",
  registrado_por: "rrodriguez6",
  fecha_registro: "2026-09-02 16:00"
})

db.bitacoras.insertOne({
  id_paciente: 1,
  fecha: "2026-09-09",
  estado: "ansioso",
  intensidad: 5,
  situacion: "Discusion con un familiar",
  comentario: "Aplico lo que se vio en sesion",
  etiquetas: "familia",
  registrado_por: "rrodriguez6",
  fecha_registro: "2026-09-09 16:00"
})

db.bitacoras.insertOne({
  id_paciente: 1,
  fecha: "2026-09-23",
  estado: "ansioso",
  intensidad: 4,
  situacion: "Practico la tecnica de respiracion",
  comentario: "Comenta que se sintio acompanado",
  etiquetas: "tarea",
  registrado_por: "rrodriguez6",
  fecha_registro: "2026-09-23 16:00"
})

db.bitacoras.insertOne({
  id_paciente: 1,
  fecha: "2026-10-14",
  estado: "tranquilo",
  intensidad: 4,
  situacion: "Durmio poco varios dias",
  comentario: "Aplico lo que se vio en sesion",
  etiquetas: "sueno",
  registrado_por: "rrodriguez6",
  fecha_registro: "2026-10-14 16:00"
})

db.bitacoras.insertOne({
  id_paciente: 2,
  fecha: "2026-09-04",
  estado: "triste",
  intensidad: 7,
  situacion: "Logro terminar una tarea pendiente",
  comentario: "Comenta que se sintio acompanado",
  etiquetas: "logro",
  registrado_por: "hgarza7",
  fecha_registro: "2026-09-04 16:00"
})

db.bitacoras.insertOne({
  id_paciente: 2,
  fecha: "2026-09-11",
  estado: "tranquilo",
  intensidad: 6,
  situacion: "Dia sin nada en especial",
  comentario: "Le costo concentrarse en el dia",
  etiquetas: "rutina",
  registrado_por: "hgarza7",
  fecha_registro: "2026-09-11 16:00"
})

db.bitacoras.insertOne({
  id_paciente: 2,
  fecha: "2026-09-25",
  estado: "enojado",
  intensidad: 8,
  situacion: "Logro terminar una tarea pendiente",
  comentario: "Le costo concentrarse en el dia",
  etiquetas: "logro",
  registrado_por: "hgarza7",
  fecha_registro: "2026-09-25 16:00"
})

db.bitacoras.insertOne({
  id_paciente: 2,
  fecha: "2026-10-09",
  estado: "triste",
  intensidad: 7,
  situacion: "Examen o entrega importante",
  comentario: "Le costo concentrarse en el dia",
  etiquetas: "escuela",
  registrado_por: "hgarza7",
  fecha_registro: "2026-10-09 16:00"
})

// Notas SOAP de las sesiones
db.resumenes.insertOne({
  id_sesion: 58,
  id_paciente: 3,
  transcripcion: "Cuenta que salio con amigos el fin de semana y que lo disfruto mas que antes",
  observacion: "Reporta que aplico la tecnica dos veces en la semana",
  proxima_accion: "Revisar el registro de la semana",
  subjetivo: "Cuenta que salio con amigos el fin de semana y que lo disfruto mas que antes. Ultimo registro de la bitacora emocional (2026-09-01): motivado, intensidad 7/10.",
  objetivo: "Sesion 4 del 01/09/2026 10:00 (Presencial, 50 min). Actividad: Activacion conductual: programar actividades agradables. Bienestar semanal: 15 puntos (nivel medio).",
  analisis: "Reporta que aplico la tecnica dos veces en la semana. Objetivo trabajado: Desarrollar habilidades de regulacion emocional (Tecnicas aplicadas por semana).",
  plan: "Proxima accion: Revisar el registro de la semana.",
  texto_generado: "S: Cuenta que salio con amigos el fin de semana y que lo disfruto mas que antes. Ultimo registro de la bitacora emocional (2026-09-01): motivado, intensidad 7/10.\n\nO: Sesion 4 del 01/09/2026 10:00 (Presencial, 50 min). Actividad: Activacion conductual: programar actividades agradables. Bienestar semanal: 15 puntos (nivel medio).\n\nA: Reporta que aplico la tecnica dos veces en la semana. Objetivo trabajado: Desarrollar habilidades de regulacion emocional (Tecnicas aplicadas por semana).\n\nP: Proxima accion: Revisar el registro de la semana.",
  texto: "S: Cuenta que salio con amigos el fin de semana y que lo disfruto mas que antes. Ultimo registro de la bitacora emocional (2026-09-01): motivado, intensidad 7/10.\n\nO: Sesion 4 del 01/09/2026 10:00 (Presencial, 50 min). Actividad: Activacion conductual: programar actividades agradables. Bienestar semanal: 15 puntos (nivel medio).\n\nA: Reporta que aplico la tecnica dos veces en la semana. Objetivo trabajado: Desarrollar habilidades de regulacion emocional (Tecnicas aplicadas por semana).\n\nP: Proxima accion: Revisar el registro de la semana.\nNota del terapeuta: se acordo revisar el avance en dos semanas.",
  editado: true,
  versiones: [{"texto": "S: Cuenta que salio con amigos el fin de semana y que lo disfruto mas que antes. Ultimo registro de la bitacora emocional (2026-09-01): motivado, intensidad 7/10.\n\nO: Sesion 4 del 01/09/2026 10:00 (Presencial, 50 min). Actividad: Activacion conductual: programar actividades agradables. Bienestar semanal: 15 puntos (nivel medio).\n\nA: Reporta que aplico la tecnica dos veces en la semana. Objetivo trabajado: Desarrollar habilidades de regulacion emocional (Tecnicas aplicadas por semana).\n\nP: Proxima accion: Revisar el registro de la semana.", "fecha": "2026-09-01 10:00", "usuario": "preyes1"}],
  estado: "aprobado",
  autor: "preyes1",
  fecha_creacion: "2026-09-01 10:00",
  fecha_modificacion: "2026-09-01 10:00",
  fecha_aprobacion: "2026-09-01 10:00"
})

db.resumenes.insertOne({
  id_sesion: 59,
  id_paciente: 3,
  transcripcion: "Cuenta que salio con amigos el fin de semana y que lo disfruto mas que antes",
  observacion: "Reporta que aplico la tecnica dos veces en la semana",
  proxima_accion: "Revisar el registro de la semana",
  subjetivo: "Cuenta que salio con amigos el fin de semana y que lo disfruto mas que antes. Ultimo registro de la bitacora emocional (2026-09-08): triste, intensidad 3/10.",
  objetivo: "Sesion 5 del 08/09/2026 10:00 (Presencial, 45 min). Actividad: Solucion de problemas. Actividad: Psicoeducacion sobre el problema y el tratamiento. Bienestar semanal: 17 puntos (nivel medio).",
  analisis: "Reporta que aplico la tecnica dos veces en la semana. Objetivo trabajado: Reducir conductas de evitacion (Episodios de evitacion por semana). Objetivo trabajado: Desarrollar habilidades de regulacion emocional (Tecnicas aplicadas por semana).",
  plan: "Acuerdo: Anotar situaciones que generan evitacion (fecha limite 15/09/2026). Proxima accion: Revisar el registro de la semana.",
  texto_generado: "S: Cuenta que salio con amigos el fin de semana y que lo disfruto mas que antes. Ultimo registro de la bitacora emocional (2026-09-08): triste, intensidad 3/10.\n\nO: Sesion 5 del 08/09/2026 10:00 (Presencial, 45 min). Actividad: Solucion de problemas. Actividad: Psicoeducacion sobre el problema y el tratamiento. Bienestar semanal: 17 puntos (nivel medio).\n\nA: Reporta que aplico la tecnica dos veces en la semana. Objetivo trabajado: Reducir conductas de evitacion (Episodios de evitacion por semana). Objetivo trabajado: Desarrollar habilidades de regulacion emocional (Tecnicas aplicadas por semana).\n\nP: Acuerdo: Anotar situaciones que generan evitacion (fecha limite 15/09/2026). Proxima accion: Revisar el registro de la semana.",
  texto: "S: Cuenta que salio con amigos el fin de semana y que lo disfruto mas que antes. Ultimo registro de la bitacora emocional (2026-09-08): triste, intensidad 3/10.\n\nO: Sesion 5 del 08/09/2026 10:00 (Presencial, 45 min). Actividad: Solucion de problemas. Actividad: Psicoeducacion sobre el problema y el tratamiento. Bienestar semanal: 17 puntos (nivel medio).\n\nA: Reporta que aplico la tecnica dos veces en la semana. Objetivo trabajado: Reducir conductas de evitacion (Episodios de evitacion por semana). Objetivo trabajado: Desarrollar habilidades de regulacion emocional (Tecnicas aplicadas por semana).\n\nP: Acuerdo: Anotar situaciones que generan evitacion (fecha limite 15/09/2026). Proxima accion: Revisar el registro de la semana.",
  editado: false,
  versiones: [],
  estado: "aprobado",
  autor: "preyes1",
  fecha_creacion: "2026-09-08 10:00",
  fecha_modificacion: null,
  fecha_aprobacion: "2026-09-08 10:00"
})

db.resumenes.insertOne({
  id_sesion: 107,
  id_paciente: 4,
  transcripcion: "Dice que pudo practicar la respiracion antes de dormir y que se sintio mas tranquilo",
  observacion: "Reporta que aplico la tecnica dos veces en la semana",
  proxima_accion: "Revisar el registro de la semana",
  subjetivo: "Dice que pudo practicar la respiracion antes de dormir y que se sintio mas tranquilo. Ultimo registro de la bitacora emocional (2026-09-29): contento, intensidad 4/10.",
  objetivo: "Sesion 43 del 29/09/2026 17:00 (Presencial, 60 min). Actividad: Reestructuracion cognitiva de pensamientos automaticos.",
  analisis: "Reporta que aplico la tecnica dos veces en la semana. Objetivo trabajado: Reducir sintomas de ansiedad (Puntuacion ESC-ANSIEDAD).",
  plan: "Proxima accion: Revisar el registro de la semana.",
  texto_generado: "S: Dice que pudo practicar la respiracion antes de dormir y que se sintio mas tranquilo. Ultimo registro de la bitacora emocional (2026-09-29): contento, intensidad 4/10.\n\nO: Sesion 43 del 29/09/2026 17:00 (Presencial, 60 min). Actividad: Reestructuracion cognitiva de pensamientos automaticos.\n\nA: Reporta que aplico la tecnica dos veces en la semana. Objetivo trabajado: Reducir sintomas de ansiedad (Puntuacion ESC-ANSIEDAD).\n\nP: Proxima accion: Revisar el registro de la semana.",
  texto: "S: Dice que pudo practicar la respiracion antes de dormir y que se sintio mas tranquilo. Ultimo registro de la bitacora emocional (2026-09-29): contento, intensidad 4/10.\n\nO: Sesion 43 del 29/09/2026 17:00 (Presencial, 60 min). Actividad: Reestructuracion cognitiva de pensamientos automaticos.\n\nA: Reporta que aplico la tecnica dos veces en la semana. Objetivo trabajado: Reducir sintomas de ansiedad (Puntuacion ESC-ANSIEDAD).\n\nP: Proxima accion: Revisar el registro de la semana.\nNota del terapeuta: se acordo revisar el avance en dos semanas.",
  editado: true,
  versiones: [{"texto": "S: Dice que pudo practicar la respiracion antes de dormir y que se sintio mas tranquilo. Ultimo registro de la bitacora emocional (2026-09-29): contento, intensidad 4/10.\n\nO: Sesion 43 del 29/09/2026 17:00 (Presencial, 60 min). Actividad: Reestructuracion cognitiva de pensamientos automaticos.\n\nA: Reporta que aplico la tecnica dos veces en la semana. Objetivo trabajado: Reducir sintomas de ansiedad (Puntuacion ESC-ANSIEDAD).\n\nP: Proxima accion: Revisar el registro de la semana.", "fecha": "2026-09-29 17:00", "usuario": "preyes1"}],
  estado: "aprobado",
  autor: "preyes1",
  fecha_creacion: "2026-09-29 17:00",
  fecha_modificacion: "2026-09-29 17:00",
  fecha_aprobacion: "2026-09-29 17:00"
})

db.resumenes.insertOne({
  id_sesion: 108,
  id_paciente: 4,
  transcripcion: "Reporta una discusion con un familiar que lo dejo preocupado varios dias",
  observacion: "El paciente llego puntual y participo durante toda la sesion",
  proxima_accion: "Revisar el registro de la semana",
  subjetivo: "Reporta una discusion con un familiar que lo dejo preocupado varios dias. Ultimo registro de la bitacora emocional (2026-10-06): ansioso, intensidad 8/10.",
  objetivo: "Sesion 44 del 06/10/2026 17:00 (Presencial, 50 min). Actividad: Aplicacion de un cuestionario.",
  analisis: "El paciente llego puntual y participo durante toda la sesion. Objetivo trabajado: Reducir conductas de evitacion (Episodios de evitacion por semana).",
  plan: "Proxima accion: Revisar el registro de la semana.",
  texto_generado: "S: Reporta una discusion con un familiar que lo dejo preocupado varios dias. Ultimo registro de la bitacora emocional (2026-10-06): ansioso, intensidad 8/10.\n\nO: Sesion 44 del 06/10/2026 17:00 (Presencial, 50 min). Actividad: Aplicacion de un cuestionario.\n\nA: El paciente llego puntual y participo durante toda la sesion. Objetivo trabajado: Reducir conductas de evitacion (Episodios de evitacion por semana).\n\nP: Proxima accion: Revisar el registro de la semana.",
  texto: "S: Reporta una discusion con un familiar que lo dejo preocupado varios dias. Ultimo registro de la bitacora emocional (2026-10-06): ansioso, intensidad 8/10.\n\nO: Sesion 44 del 06/10/2026 17:00 (Presencial, 50 min). Actividad: Aplicacion de un cuestionario.\n\nA: El paciente llego puntual y participo durante toda la sesion. Objetivo trabajado: Reducir conductas de evitacion (Episodios de evitacion por semana).\n\nP: Proxima accion: Revisar el registro de la semana.",
  editado: false,
  versiones: [],
  estado: "aprobado",
  autor: "preyes1",
  fecha_creacion: "2026-10-06 17:00",
  fecha_modificacion: null,
  fecha_aprobacion: "2026-10-06 17:00"
})

db.resumenes.insertOne({
  id_sesion: 239,
  id_paciente: 8,
  transcripcion: "Menciona que olvido hacer el registro algunos dias pero que lo retomo",
  observacion: "Reporta que aplico la tecnica dos veces en la semana",
  proxima_accion: "Revisar el registro de la semana",
  subjetivo: "Menciona que olvido hacer el registro algunos dias pero que lo retomo. Ultimo registro de la bitacora emocional (2026-10-02): contento, intensidad 6/10.",
  objetivo: "Sesion 20 del 02/10/2026 11:00 (Presencial, 60 min). Actividad: Exposicion gradual a situaciones evitadas. Actividad: Ensayo de conductas asertivas.",
  analisis: "Reporta que aplico la tecnica dos veces en la semana. Objetivo trabajado: Mejorar adherencia a tareas terapeuticas (% de tareas cumplidas). Objetivo trabajado: Reducir conductas de evitacion (Episodios de evitacion por semana).",
  plan: "Acuerdo: Practicar respiracion diafragmatica antes de dormir (fecha limite 09/10/2026). Proxima accion: Revisar el registro de la semana.",
  texto_generado: "S: Menciona que olvido hacer el registro algunos dias pero que lo retomo. Ultimo registro de la bitacora emocional (2026-10-02): contento, intensidad 6/10.\n\nO: Sesion 20 del 02/10/2026 11:00 (Presencial, 60 min). Actividad: Exposicion gradual a situaciones evitadas. Actividad: Ensayo de conductas asertivas.\n\nA: Reporta que aplico la tecnica dos veces en la semana. Objetivo trabajado: Mejorar adherencia a tareas terapeuticas (% de tareas cumplidas). Objetivo trabajado: Reducir conductas de evitacion (Episodios de evitacion por semana).\n\nP: Acuerdo: Practicar respiracion diafragmatica antes de dormir (fecha limite 09/10/2026). Proxima accion: Revisar el registro de la semana.",
  texto: "S: Menciona que olvido hacer el registro algunos dias pero que lo retomo. Ultimo registro de la bitacora emocional (2026-10-02): contento, intensidad 6/10.\n\nO: Sesion 20 del 02/10/2026 11:00 (Presencial, 60 min). Actividad: Exposicion gradual a situaciones evitadas. Actividad: Ensayo de conductas asertivas.\n\nA: Reporta que aplico la tecnica dos veces en la semana. Objetivo trabajado: Mejorar adherencia a tareas terapeuticas (% de tareas cumplidas). Objetivo trabajado: Reducir conductas de evitacion (Episodios de evitacion por semana).\n\nP: Acuerdo: Practicar respiracion diafragmatica antes de dormir (fecha limite 09/10/2026). Proxima accion: Revisar el registro de la semana.",
  editado: false,
  versiones: [],
  estado: "aprobado",
  autor: "preyes1",
  fecha_creacion: "2026-10-02 11:00",
  fecha_modificacion: null,
  fecha_aprobacion: "2026-10-02 11:00"
})

db.resumenes.insertOne({
  id_sesion: 240,
  id_paciente: 8,
  transcripcion: "Menciona que olvido hacer el registro algunos dias pero que lo retomo",
  observacion: "Se observo mas tranquilo que en la sesion anterior",
  proxima_accion: "Revisar el registro de la semana",
  subjetivo: "Menciona que olvido hacer el registro algunos dias pero que lo retomo. Ultimo registro de la bitacora emocional (2026-10-16): ansioso, intensidad 7/10.",
  objetivo: "Sesion 21 del 16/10/2026 11:00 (Presencial, 60 min). Actividad: Activacion conductual: programar actividades agradables.",
  analisis: "Se observo mas tranquilo que en la sesion anterior. Objetivo trabajado: Mejorar adherencia a tareas terapeuticas (% de tareas cumplidas).",
  plan: "Proxima accion: Revisar el registro de la semana.",
  texto_generado: "S: Menciona que olvido hacer el registro algunos dias pero que lo retomo. Ultimo registro de la bitacora emocional (2026-10-16): ansioso, intensidad 7/10.\n\nO: Sesion 21 del 16/10/2026 11:00 (Presencial, 60 min). Actividad: Activacion conductual: programar actividades agradables.\n\nA: Se observo mas tranquilo que en la sesion anterior. Objetivo trabajado: Mejorar adherencia a tareas terapeuticas (% de tareas cumplidas).\n\nP: Proxima accion: Revisar el registro de la semana.",
  texto: "S: Menciona que olvido hacer el registro algunos dias pero que lo retomo. Ultimo registro de la bitacora emocional (2026-10-16): ansioso, intensidad 7/10.\n\nO: Sesion 21 del 16/10/2026 11:00 (Presencial, 60 min). Actividad: Activacion conductual: programar actividades agradables.\n\nA: Se observo mas tranquilo que en la sesion anterior. Objetivo trabajado: Mejorar adherencia a tareas terapeuticas (% de tareas cumplidas).\n\nP: Proxima accion: Revisar el registro de la semana.\nNota del terapeuta: se acordo revisar el avance en dos semanas.",
  editado: true,
  versiones: [{"texto": "S: Menciona que olvido hacer el registro algunos dias pero que lo retomo. Ultimo registro de la bitacora emocional (2026-10-16): ansioso, intensidad 7/10.\n\nO: Sesion 21 del 16/10/2026 11:00 (Presencial, 60 min). Actividad: Activacion conductual: programar actividades agradables.\n\nA: Se observo mas tranquilo que en la sesion anterior. Objetivo trabajado: Mejorar adherencia a tareas terapeuticas (% de tareas cumplidas).\n\nP: Proxima accion: Revisar el registro de la semana.", "fecha": "2026-10-16 11:00", "usuario": "preyes1"}],
  estado: "aprobado",
  autor: "preyes1",
  fecha_creacion: "2026-10-16 11:00",
  fecha_modificacion: "2026-10-16 11:00",
  fecha_aprobacion: "2026-10-16 11:00"
})

db.resumenes.insertOne({
  id_sesion: 333,
  id_paciente: 12,
  transcripcion: "Cuenta que salio con amigos el fin de semana y que lo disfruto mas que antes",
  observacion: "Se observo mas tranquilo que en la sesion anterior",
  proxima_accion: "Revisar el registro de la semana",
  subjetivo: "Cuenta que salio con amigos el fin de semana y que lo disfruto mas que antes. Ultimo registro de la bitacora emocional (2026-09-30): cansado, intensidad 6/10.",
  objetivo: "Sesion 2 del 30/09/2026 17:00 (Presencial, 50 min). Actividad: Revision de las tareas de la sesion anterior. Actividad: Solucion de problemas. Escala de animo: 17 puntos (nivel medio). Bienestar semanal: 11 puntos (nivel bajo).",
  analisis: "Se observo mas tranquilo que en la sesion anterior. Objetivo trabajado: Mejorar adherencia a tareas terapeuticas (% de tareas cumplidas). Objetivo trabajado: Reducir sintomas de animo bajo (Puntuacion ESC-ANIMO).",
  plan: "Proxima accion: Revisar el registro de la semana.",
  texto_generado: "S: Cuenta que salio con amigos el fin de semana y que lo disfruto mas que antes. Ultimo registro de la bitacora emocional (2026-09-30): cansado, intensidad 6/10.\n\nO: Sesion 2 del 30/09/2026 17:00 (Presencial, 50 min). Actividad: Revision de las tareas de la sesion anterior. Actividad: Solucion de problemas. Escala de animo: 17 puntos (nivel medio). Bienestar semanal: 11 puntos (nivel bajo).\n\nA: Se observo mas tranquilo que en la sesion anterior. Objetivo trabajado: Mejorar adherencia a tareas terapeuticas (% de tareas cumplidas). Objetivo trabajado: Reducir sintomas de animo bajo (Puntuacion ESC-ANIMO).\n\nP: Proxima accion: Revisar el registro de la semana.",
  texto: "S: Cuenta que salio con amigos el fin de semana y que lo disfruto mas que antes. Ultimo registro de la bitacora emocional (2026-09-30): cansado, intensidad 6/10.\n\nO: Sesion 2 del 30/09/2026 17:00 (Presencial, 50 min). Actividad: Revision de las tareas de la sesion anterior. Actividad: Solucion de problemas. Escala de animo: 17 puntos (nivel medio). Bienestar semanal: 11 puntos (nivel bajo).\n\nA: Se observo mas tranquilo que en la sesion anterior. Objetivo trabajado: Mejorar adherencia a tareas terapeuticas (% de tareas cumplidas). Objetivo trabajado: Reducir sintomas de animo bajo (Puntuacion ESC-ANIMO).\n\nP: Proxima accion: Revisar el registro de la semana.\nNota del terapeuta: se acordo revisar el avance en dos semanas.",
  editado: true,
  versiones: [{"texto": "S: Cuenta que salio con amigos el fin de semana y que lo disfruto mas que antes. Ultimo registro de la bitacora emocional (2026-09-30): cansado, intensidad 6/10.\n\nO: Sesion 2 del 30/09/2026 17:00 (Presencial, 50 min). Actividad: Revision de las tareas de la sesion anterior. Actividad: Solucion de problemas. Escala de animo: 17 puntos (nivel medio). Bienestar semanal: 11 puntos (nivel bajo).\n\nA: Se observo mas tranquilo que en la sesion anterior. Objetivo trabajado: Mejorar adherencia a tareas terapeuticas (% de tareas cumplidas). Objetivo trabajado: Reducir sintomas de animo bajo (Puntuacion ESC-ANIMO).\n\nP: Proxima accion: Revisar el registro de la semana.", "fecha": "2026-09-30 17:00", "usuario": "preyes1"}],
  estado: "aprobado",
  autor: "preyes1",
  fecha_creacion: "2026-09-30 17:00",
  fecha_modificacion: "2026-09-30 17:00",
  fecha_aprobacion: "2026-09-30 17:00"
})

db.resumenes.insertOne({
  id_sesion: 334,
  id_paciente: 12,
  transcripcion: "Menciona que olvido hacer el registro algunos dias pero que lo retomo",
  observacion: "Le costo identificar las situaciones que detonan el malestar",
  proxima_accion: "Revisar el registro de la semana",
  subjetivo: "Menciona que olvido hacer el registro algunos dias pero que lo retomo. Ultimo registro de la bitacora emocional (2026-10-14): contento, intensidad 7/10.",
  objetivo: "Sesion 3 del 14/10/2026 17:00 (Videollamada, 50 min). Actividad: Entrenamiento en respiracion diafragmatica. Escala de animo: 16 puntos (nivel medio). Bienestar semanal: 10 puntos (nivel bajo).",
  analisis: "Le costo identificar las situaciones que detonan el malestar. Objetivo trabajado: Aumentar participacion en actividades sociales (Actividades sociales por semana).",
  plan: "Acuerdo: Practicar respiracion diafragmatica antes de dormir (fecha limite 21/10/2026). Proxima accion: Revisar el registro de la semana.",
  texto_generado: "S: Menciona que olvido hacer el registro algunos dias pero que lo retomo. Ultimo registro de la bitacora emocional (2026-10-14): contento, intensidad 7/10.\n\nO: Sesion 3 del 14/10/2026 17:00 (Videollamada, 50 min). Actividad: Entrenamiento en respiracion diafragmatica. Escala de animo: 16 puntos (nivel medio). Bienestar semanal: 10 puntos (nivel bajo).\n\nA: Le costo identificar las situaciones que detonan el malestar. Objetivo trabajado: Aumentar participacion en actividades sociales (Actividades sociales por semana).\n\nP: Acuerdo: Practicar respiracion diafragmatica antes de dormir (fecha limite 21/10/2026). Proxima accion: Revisar el registro de la semana.",
  texto: "S: Menciona que olvido hacer el registro algunos dias pero que lo retomo. Ultimo registro de la bitacora emocional (2026-10-14): contento, intensidad 7/10.\n\nO: Sesion 3 del 14/10/2026 17:00 (Videollamada, 50 min). Actividad: Entrenamiento en respiracion diafragmatica. Escala de animo: 16 puntos (nivel medio). Bienestar semanal: 10 puntos (nivel bajo).\n\nA: Le costo identificar las situaciones que detonan el malestar. Objetivo trabajado: Aumentar participacion en actividades sociales (Actividades sociales por semana).\n\nP: Acuerdo: Practicar respiracion diafragmatica antes de dormir (fecha limite 21/10/2026). Proxima accion: Revisar el registro de la semana.",
  editado: false,
  versiones: [],
  estado: "aprobado",
  autor: "preyes1",
  fecha_creacion: "2026-10-14 17:00",
  fecha_modificacion: null,
  fecha_aprobacion: "2026-10-14 17:00"
})

db.resumenes.insertOne({
  id_sesion: 584,
  id_paciente: 21,
  transcripcion: "Cuenta que salio con amigos el fin de semana y que lo disfruto mas que antes",
  observacion: "Reporta que aplico la tecnica dos veces en la semana",
  proxima_accion: "Revisar el registro de la semana",
  subjetivo: "Cuenta que salio con amigos el fin de semana y que lo disfruto mas que antes. Ultimo registro de la bitacora emocional (2026-10-04): ansioso, intensidad 4/10.",
  objetivo: "Sesion 36 del 04/10/2026 17:00 (Presencial, 50 min). Actividad: Relajacion muscular progresiva.",
  analisis: "Reporta que aplico la tecnica dos veces en la semana. Objetivo trabajado: Mejorar adherencia a tareas terapeuticas (% de tareas cumplidas).",
  plan: "Acuerdo: Practicar respiracion diafragmatica antes de dormir (fecha limite 11/10/2026). Proxima accion: Revisar el registro de la semana.",
  texto_generado: "S: Cuenta que salio con amigos el fin de semana y que lo disfruto mas que antes. Ultimo registro de la bitacora emocional (2026-10-04): ansioso, intensidad 4/10.\n\nO: Sesion 36 del 04/10/2026 17:00 (Presencial, 50 min). Actividad: Relajacion muscular progresiva.\n\nA: Reporta que aplico la tecnica dos veces en la semana. Objetivo trabajado: Mejorar adherencia a tareas terapeuticas (% de tareas cumplidas).\n\nP: Acuerdo: Practicar respiracion diafragmatica antes de dormir (fecha limite 11/10/2026). Proxima accion: Revisar el registro de la semana.",
  texto: "S: Cuenta que salio con amigos el fin de semana y que lo disfruto mas que antes. Ultimo registro de la bitacora emocional (2026-10-04): ansioso, intensidad 4/10.\n\nO: Sesion 36 del 04/10/2026 17:00 (Presencial, 50 min). Actividad: Relajacion muscular progresiva.\n\nA: Reporta que aplico la tecnica dos veces en la semana. Objetivo trabajado: Mejorar adherencia a tareas terapeuticas (% de tareas cumplidas).\n\nP: Acuerdo: Practicar respiracion diafragmatica antes de dormir (fecha limite 11/10/2026). Proxima accion: Revisar el registro de la semana.",
  editado: false,
  versiones: [],
  estado: "aprobado",
  autor: "preyes1",
  fecha_creacion: "2026-10-04 17:00",
  fecha_modificacion: null,
  fecha_aprobacion: "2026-10-04 17:00"
})

db.resumenes.insertOne({
  id_sesion: 585,
  id_paciente: 21,
  transcripcion: "Comenta que la semana fue pesada en el trabajo y que le costo dormir los primeros dias",
  observacion: "Reporta que aplico la tecnica dos veces en la semana",
  proxima_accion: "Revisar el registro de la semana",
  subjetivo: "Comenta que la semana fue pesada en el trabajo y que le costo dormir los primeros dias. Ultimo registro de la bitacora emocional (2026-10-18): cansado, intensidad 8/10.",
  objetivo: "Sesion 37 del 18/10/2026 17:00 (Telefonica, 50 min). Actividad: Ejercicio de atencion plena.",
  analisis: "Reporta que aplico la tecnica dos veces en la semana. Objetivo trabajado: Mejorar adherencia a tareas terapeuticas (% de tareas cumplidas).",
  plan: "Proxima accion: Revisar el registro de la semana.",
  texto_generado: "S: Comenta que la semana fue pesada en el trabajo y que le costo dormir los primeros dias. Ultimo registro de la bitacora emocional (2026-10-18): cansado, intensidad 8/10.\n\nO: Sesion 37 del 18/10/2026 17:00 (Telefonica, 50 min). Actividad: Ejercicio de atencion plena.\n\nA: Reporta que aplico la tecnica dos veces en la semana. Objetivo trabajado: Mejorar adherencia a tareas terapeuticas (% de tareas cumplidas).\n\nP: Proxima accion: Revisar el registro de la semana.",
  texto: "S: Comenta que la semana fue pesada en el trabajo y que le costo dormir los primeros dias. Ultimo registro de la bitacora emocional (2026-10-18): cansado, intensidad 8/10.\n\nO: Sesion 37 del 18/10/2026 17:00 (Telefonica, 50 min). Actividad: Ejercicio de atencion plena.\n\nA: Reporta que aplico la tecnica dos veces en la semana. Objetivo trabajado: Mejorar adherencia a tareas terapeuticas (% de tareas cumplidas).\n\nP: Proxima accion: Revisar el registro de la semana.",
  editado: false,
  versiones: [],
  estado: "aprobado",
  autor: "preyes1",
  fecha_creacion: "2026-10-18 17:00",
  fecha_modificacion: null,
  fecha_aprobacion: "2026-10-18 17:00"
})
