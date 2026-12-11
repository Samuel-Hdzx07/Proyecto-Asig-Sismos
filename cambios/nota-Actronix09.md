# Cambio de esquema · Damas Garnica Adrian (Actronix09)

**Práctica 3, ejercicio 8** · Propuesta P04, *Identidad territorial consistente* ([issue #6](https://github.com/Samuel-Hdzx07/Proyecto-Asig-Sismos/issues/6))

| Entregable | Archivo |
| :-- | :-- |
| Script del cambio | [`cambio-Actronix09.sql`](cambio-Actronix09.sql) |
| Captura de la ejecución sobre la copia `sismos_p3_adrian` | [`cambio-Actronix09-ejecucion.png`](../capturas/cambio-Actronix09-ejecucion.png) |
| Consulta que solo funciona después del cambio | [`consulta-Actronix09.sql`](consulta-Actronix09.sql) · [captura](../capturas/cambio-Actronix09-consulta.png) · [salida](../capturas/cambio-Actronix09-consulta.txt) |

## Nota

**Regla de transformación.** El estado pasó a ser una entidad fuerte, `entidad_federativa`, con la clave del INEGI como llave primaria. Una entidad fuerte se convierte en una tabla con sus atributos. Después apliqué la regla de las relaciones 1:N: la llave del lado uno pasa como llave foránea al lado muchos (Elmasri & Navathe, 2016, cap. 9). Un estado tiene muchas formas de escribirse (`identificador_territorial`) y muchas filas en cada dimensión, así que `clave_entidad` entró como llave foránea en `identificador_territorial`, `dim_sismos`, `dim_zonas` y `dim_economia`.

**Por qué esta estrategia.** Cada fila de una dimensión pertenece a un solo estado, así que basta con una columna. Una tabla intermedia para cada dimensión no agregaba nada. Las formas en que cada fuente escribe el estado (`CHIS`, `Michoacán de Ocampo`, `7`) quedan en su propia tabla, y `UNIQUE (fuente, valor)` impide que una misma forma apunte a dos estados.

**Qué pasa con los datos que ya existen.** No se borra ni se cambia ninguna columna: `estado`, `nombre_estado`, `entidad` y `nombre_entidad` siguen igual. La columna nueva se llena con `UPDATE`. En población sale de la clave numérica, en economía del nombre o de su equivalencia, y en sismos de la abreviatura, o del final de la referencia cuando la columna `estado` viene vacía. Quedaron con estado 319,589 sismos. Los 3 restantes terminan en «, N» porque la referencia se cortó a los 100 caracteres, y no adiviné si eran NL o NAY, así que se quedan en `NULL`. Población y economía son catálogos de los 32 estados, así que ahí la columna quedó `NOT NULL` y `UNIQUE`.

## La consulta nueva

Junta por estado los sismos de magnitud 5 o más, la población y la producción bruta. En la base original falla porque no hay ninguna columna común entre las tres dimensiones. En la copia, Chiapas encabeza la lista con 624 sismos de magnitud 5 o más, aunque Baja California Sur tiene más por habitante: 185 por millón.

## Referencias

Elmasri, R. y Navathe, S. B. (2016). *Fundamentals of database systems* (7.ª ed.). Pearson.
