CREATE ROLE terapia_user WITH LOGIN PASSWORD :'clave';

CREATE DATABASE terapia_final OWNER terapia_user;


-- Hora de Mexico para CURRENT_DATE y CURRENT_TIMESTAMP (el servidor esta en UTC)
ALTER DATABASE terapia_final SET timezone TO 'America/Monterrey';

\c terapia_final
ALTER SCHEMA public OWNER TO terapia_user;
