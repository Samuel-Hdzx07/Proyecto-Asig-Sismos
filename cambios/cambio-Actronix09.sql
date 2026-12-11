-- =====================================================================
-- Práctica 3, Ejercicio 8 - Cambio de esquema por integrante
-- Propuesta 4: Identidad territorial consistente (issue #6)
-- Ejecutar SOBRE LA COPIA: psql -U postgres -d sismos_p3_adrian -f cambio-Actronix09.sql
--
-- Hoy cada dimensión guarda el estado a su manera: dim_sismos con una
-- abreviatura del SSN (y vacía en 115,897 sismos), dim_zonas con la clave
-- del INEGI como número y dim_economia solo con el nombre, con acentos.
-- El cambio agrega una identidad única por estado y hace que las tres
-- dimensiones apunten a ella. No se borra ni se modifica ninguna columna
-- existente.
-- =====================================================================
BEGIN;

-- ---------------------------------------------------------------------
-- 1. La identidad única: una fila por estado (entidad fuerte).
--    La clave es la del INEGI con dos dígitos. Las 32 filas salen del
--    catálogo del censo (dim_zonas), que ya trae la clave como número.
-- ---------------------------------------------------------------------

CREATE TABLE entidad_federativa (
    clave_entidad CHAR(2)      PRIMARY KEY CHECK (clave_entidad ~ '^[0-9]{2}$'),
    nombre        VARCHAR(100) NOT NULL UNIQUE
);

INSERT INTO entidad_federativa (clave_entidad, nombre)
SELECT lpad(entidad::text, 2, '0'), nom_ent FROM dim_zonas
ORDER BY entidad;

-- ---------------------------------------------------------------------
-- 2. Las formas en que aparece cada estado en los datos.
--    Relación 1:N: un estado tiene muchas formas y cada forma es de un
--    solo estado. La clave del lado uno pasa como llave foránea al lado
--    muchos. UNIQUE (fuente, valor) impide que una misma forma apunte a
--    dos estados.
--    Solo se guardan las formas distintas al nombre de entidad_federativa:
--    las que coinciden se unen directo.
-- ---------------------------------------------------------------------

CREATE TABLE identificador_territorial (
    id_identificador INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    clave_entidad    CHAR(2)       NOT NULL REFERENCES entidad_federativa (clave_entidad),
    fuente           VARCHAR(30)   NOT NULL,
    valor            VARCHAR(100)  NOT NULL,
    CONSTRAINT uq_identificador UNIQUE (fuente, valor)
);

-- Abreviaturas del SSN: columna estado de dim_sismos o final de
-- referencia_de_localizacion ('..., CHIS'). Aparecen las 32.
INSERT INTO identificador_territorial (clave_entidad, fuente, valor) VALUES
    ('01', 'ssn_abreviatura', 'AGS'),
    ('02', 'ssn_abreviatura', 'BC'),
    ('03', 'ssn_abreviatura', 'BCS'),
    ('04', 'ssn_abreviatura', 'CAMP'),
    ('05', 'ssn_abreviatura', 'COAH'),
    ('06', 'ssn_abreviatura', 'COL'),
    ('07', 'ssn_abreviatura', 'CHIS'),
    ('08', 'ssn_abreviatura', 'CHIH'),
    ('09', 'ssn_abreviatura', 'CDMX'),
    ('10', 'ssn_abreviatura', 'DGO'),
    ('11', 'ssn_abreviatura', 'GTO'),
    ('12', 'ssn_abreviatura', 'GRO'),
    ('13', 'ssn_abreviatura', 'HGO'),
    ('14', 'ssn_abreviatura', 'JAL'),
    ('15', 'ssn_abreviatura', 'MEX'),
    ('16', 'ssn_abreviatura', 'MICH'),
    ('17', 'ssn_abreviatura', 'MOR'),
    ('18', 'ssn_abreviatura', 'NAY'),
    ('19', 'ssn_abreviatura', 'NL'),
    ('20', 'ssn_abreviatura', 'OAX'),
    ('21', 'ssn_abreviatura', 'PUE'),
    ('22', 'ssn_abreviatura', 'QRO'),
    ('23', 'ssn_abreviatura', 'QR'),
    ('24', 'ssn_abreviatura', 'SLP'),
    ('25', 'ssn_abreviatura', 'SIN'),
    ('26', 'ssn_abreviatura', 'SON'),
    ('27', 'ssn_abreviatura', 'TAB'),
    ('28', 'ssn_abreviatura', 'TAMS'),
    ('29', 'ssn_abreviatura', 'TLAX'),
    ('30', 'ssn_abreviatura', 'VER'),
    ('31', 'ssn_abreviatura', 'YUC'),
    ('32', 'ssn_abreviatura', 'ZAC');

-- Nombres de dim_sismos.nombre_estado que no coinciden con el oficial.
-- Los otros 20 nombres ya son iguales.
INSERT INTO identificador_territorial (clave_entidad, fuente, valor) VALUES
    ('30', 'ssn_nombre', 'Veracruz');

-- Nombres de dim_economia.nombre_entidad que no coinciden con el oficial:
-- el censo económico usa acentos y algunos nombres completos.
INSERT INTO identificador_territorial (clave_entidad, fuente, valor) VALUES
    ('09', 'censo_economico', 'Ciudad de México'),
    ('15', 'censo_economico', 'México'),
    ('16', 'censo_economico', 'Michoacán de Ocampo'),
    ('19', 'censo_economico', 'Nuevo León'),
    ('22', 'censo_economico', 'Querétaro de Arteaga'),
    ('24', 'censo_economico', 'San Luis Potosí'),
    ('31', 'censo_economico', 'Yucatán');

-- ---------------------------------------------------------------------
-- 3. Cada dimensión apunta a la identidad.
--    Otra relación 1:N por dimensión (un estado, muchas filas), así que
--    clave_entidad entra como llave foránea en cada una. Entra admitiendo
--    NULL porque las filas existentes todavía no la tienen.
-- ---------------------------------------------------------------------

ALTER TABLE dim_sismos
    ADD COLUMN clave_entidad CHAR(2) REFERENCES entidad_federativa (clave_entidad);
ALTER TABLE dim_zonas
    ADD COLUMN clave_entidad CHAR(2) REFERENCES entidad_federativa (clave_entidad);
ALTER TABLE dim_economia
    ADD COLUMN clave_entidad CHAR(2) REFERENCES entidad_federativa (clave_entidad);

-- dim_sismos tiene 319,592 filas: el índice hace rápidas las uniones por estado
CREATE INDEX ix_dim_sismos_clave_entidad ON dim_sismos (clave_entidad);

-- ---------------------------------------------------------------------
-- 4. Llenar la columna nueva con los datos que ya existen.
-- ---------------------------------------------------------------------

-- Población: ya trae la clave del INEGI como número (7 → '07')
UPDATE dim_zonas SET clave_entidad = lpad(entidad::text, 2, '0');

-- Economía: por el nombre, directo o por su equivalencia
UPDATE dim_economia e
   SET clave_entidad = coalesce(
         (SELECT ef.clave_entidad FROM entidad_federativa ef
           WHERE ef.nombre = e.nombre_entidad),
         (SELECT i.clave_entidad FROM identificador_territorial i
           WHERE i.fuente = 'censo_economico' AND i.valor = e.nombre_entidad));

-- Sismos: por la abreviatura. Si la columna estado está vacía, se toma del
-- final de la referencia. upper() recupera la que viene escrita 'OAx'.
-- Los 3 sismos que terminan en ', N' (la referencia se cortó a los 100
-- caracteres) se quedan en NULL: 'N' podría ser NL o NAY y no se adivina.
UPDATE dim_sismos s
   SET clave_entidad = i.clave_entidad
  FROM identificador_territorial i
 WHERE i.fuente = 'ssn_abreviatura'
   AND i.valor = upper(coalesce(nullif(s.estado, ''),
                                substring(s.referencia_de_localizacion from ',\s*([A-Za-z]+)\s*$')));

-- Población y economía son catálogos de los 32 estados: ninguna fila puede
-- quedarse sin clave. En sismos sí se permite NULL (los no asignables).
ALTER TABLE dim_zonas    ALTER COLUMN clave_entidad SET NOT NULL;
ALTER TABLE dim_economia ALTER COLUMN clave_entidad SET NOT NULL;

-- Cada estado aparece una sola vez en cada catálogo
ALTER TABLE dim_zonas    ADD CONSTRAINT uq_dim_zonas_clave_entidad    UNIQUE (clave_entidad);
ALTER TABLE dim_economia ADD CONSTRAINT uq_dim_economia_clave_entidad UNIQUE (clave_entidad);

-- Resumen de la carga
SELECT 'dim_sismos' AS tabla, count(clave_entidad) AS con_estado, count(*) - count(clave_entidad) AS sin_estado FROM dim_sismos
UNION ALL
SELECT 'dim_zonas', count(clave_entidad), count(*) - count(clave_entidad) FROM dim_zonas
UNION ALL
SELECT 'dim_economia', count(clave_entidad), count(*) - count(clave_entidad) FROM dim_economia;

COMMIT;
