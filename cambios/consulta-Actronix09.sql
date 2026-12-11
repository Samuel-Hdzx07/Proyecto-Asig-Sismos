-- =====================================================================
-- Práctica 3, Ejercicio 8 - Consulta que solo es posible con el cambio
-- Propuesta 4: Identidad territorial consistente (issue #6)
-- Ejecutar SOBRE LA COPIA: psql -U postgres -d sismos_p3_adrian -f consulta-Actronix09.sql
--
-- Junta por estado los sismos (dim_sismos), la población (dim_zonas) y la
-- economía (dim_economia). Antes del cambio no hay una columna común: los
-- sismos traen la abreviatura del SSN, la población la clave del INEGI
-- como número y la economía el nombre con acentos.
-- =====================================================================
SELECT ef.clave_entidad,
       ef.nombre,
       count(s.id_sismo) FILTER (WHERE s.magnitud >= 5)   AS sismos_m5,
       max(s.magnitud)                                    AS magnitud_max,
       z.pobtot                                           AS poblacion,
       round((count(s.id_sismo) FILTER (WHERE s.magnitud >= 5)
              * 1e6 / z.pobtot)::numeric, 1)              AS m5_por_millon_hab,
       round(e.produccion_bruta_total::numeric)           AS produccion_bruta
  FROM entidad_federativa ef
  JOIN dim_zonas    z USING (clave_entidad)
  JOIN dim_economia e USING (clave_entidad)
  LEFT JOIN dim_sismos s USING (clave_entidad)
 GROUP BY ef.clave_entidad, ef.nombre, z.pobtot, e.produccion_bruta_total
 ORDER BY sismos_m5 DESC
 LIMIT 10;
