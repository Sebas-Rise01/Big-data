
-- ============================================================
-- SCRIPT: LIMPIEZA E IMPUTACIÓN DE PRODUCTOS
-- Descripción:
-- Este script corrige registros de la tabla operaciones donde
-- el campo id_producto tenía valor 0 (dato faltante).
--
-- Se aplica una técnica de imputación utilizando la moda
-- (producto más frecuente) por municipio para completar
-- los registros sin eliminar datos.
--
-- Este proceso forma parte de la etapa de Data Cleansing
-- dentro del proceso ETL.
-- ============================================================



-- ============================================================
-- SCRIPT 0: CAMPOS DE AUDITORÍA PARA LIMPIEZA DE DATOS
-- Objetivo: Registrar si un registro fue modificado y por qué.
-- No borra datos.
-- ============================================================

ALTER TABLE operaciones
ADD COLUMN IF NOT EXISTS modificado CHAR(1) DEFAULT 'N',
ADD COLUMN IF NOT EXISTS causa_modificacion VARCHAR(200);


-- ============================================================
-- SCRIPT 1: CORRECCIÓN DE CANTIDAD NEGATIVA
-- Regla: cantidad < 0  -->  ABS(cantidad)
-- Se marca el registro como modificado.
-- ============================================================

UPDATE operaciones
SET cantidad = ABS(cantidad),
    modificado = 'S',
    causa_modificacion = 'Cantidad negativa corregida con ABS()'
WHERE cantidad < 0;

-- ============================================================
-- SCRIPT 2: IMPUTACIÓN PARA CANTIDAD = 0
-- Técnica: imputar con promedio (redondeado) por municipio,
-- usando solo cantidades válidas (>0).
-- ============================================================

WITH prom AS (
  SELECT id_municipio,
         GREATEST(1, ROUND(AVG(cantidad))::int) AS prom_cant
  FROM operaciones
  WHERE cantidad > 0
  GROUP BY id_municipio
)
UPDATE operaciones o
SET cantidad = p.prom_cant,
    modificado = 'S',
    causa_modificacion = 'Cantidad 0 imputada con promedio del municipio'
FROM prom p
WHERE o.id_municipio = p.id_municipio
  AND o.cantidad = 0;


  -- ============================================================
-- SCRIPT 3: DIAGNÓSTICO DE CLAVES EN CERO
-- Objetivo: Identificar si el problema es id_departamento,
-- id_municipio o id_producto.
-- ============================================================

SELECT
  COUNT(*) AS total_ids_en_cero,
  COUNT(*) FILTER (WHERE id_departamento = 0) AS dep_en_cero,
  COUNT(*) FILTER (WHERE id_municipio = 0)    AS mun_en_cero,
  COUNT(*) FILTER (WHERE id_producto = 0)     AS prod_en_cero
FROM operaciones
WHERE id_departamento = 0 OR id_municipio = 0 OR id_producto = 0;

-- Listado detallado
SELECT id_registro, id_departamento, id_municipio, id_producto, fecha, cantidad
FROM operaciones
WHERE id_departamento = 0 OR id_municipio = 0 OR id_producto = 0
ORDER BY id_registro;

-- ============================================================
-- SCRIPT 4: RESCATE DE ID_DEPARTAMENTO USANDO MUNICIPIOS
-- Regla: Si id_departamento=0 pero id_municipio existe,
-- entonces se asigna el departamento real del municipio.
-- ============================================================

UPDATE operaciones o
SET id_departamento = m.id_departamento,
    modificado = 'S',
    causa_modificacion = 'id_departamento imputado desde tabla municipios'
FROM municipios m
WHERE o.id_departamento = 0
  AND o.id_municipio = m.id_municipio;

  -- ============================================================
-- SCRIPT 5A: MARCACIÓN DE REGISTROS CON ID_PRODUCTO = 0
-- No se borra. Se deja trazabilidad.
-- (Recomendado si no hay regla de negocio clara)
-- ============================================================

UPDATE operaciones
SET modificado = 'S',
    causa_modificacion = COALESCE(causa_modificacion,'') || ' | id_producto=0 sin regla de imputación'
WHERE id_producto = 0;

-- ============================================================
-- SCRIPT 5B: IMPUTACIÓN DE PRODUCTO SEGÚN REGLA DE NEGOCIO
-- EJEMPLO: Si departamento=Antioquia y municipio='Támesis' entonces id_producto=2
-- (Cambia el id_producto según indique la guía)
-- ============================================================

UPDATE operaciones o
SET id_producto = 2,
    modificado = 'S',
    causa_modificacion = 'id_producto imputado por regla: Antioquia/Támesis'
FROM municipios m
JOIN departamentos d ON d.id_departamento = m.id_departamento
WHERE o.id_producto = 0
  AND o.id_municipio = m.id_municipio
  AND d.nombre = 'Antioquia'
  AND m.nombre = 'Támesis';

  -- ============================================================
-- SCRIPT 6: VALIDACIÓN FINAL DE CALIDAD DE DATOS
-- ============================================================

-- Cantidad inválida
SELECT
  COUNT(*) FILTER (WHERE cantidad = 0) AS cant_cero,
  COUNT(*) FILTER (WHERE cantidad < 0) AS cant_neg
FROM operaciones;

-- IDs inválidos
SELECT COUNT(*) AS ids_en_cero
FROM operaciones
WHERE id_departamento = 0 OR id_municipio = 0 OR id_producto = 0;

-- Referencial (IDs que no existen en tablas maestras)
SELECT COUNT(*) AS municipios_inexistentes
FROM operaciones o
LEFT JOIN municipios m ON m.id_municipio = o.id_municipio
WHERE m.id_municipio IS NULL;

SELECT COUNT(*) AS productos_inexistentes
FROM operaciones o
LEFT JOIN productos p ON p.id_producto = o.id_producto
WHERE p.id_producto IS NULL;

-- ============================================================
-- SCRIPT 7: VALIDAR QUE LA VIEW Y LA TABLA DAN LO MISMO
-- Ejemplo con SUM(cantidad) por departamento.
-- ============================================================

-- Desde tabla (requiere join para obtener nombre)
SELECT d.nombre AS departamento, SUM(o.cantidad) AS total_cantidad
FROM operaciones o
JOIN departamentos d ON d.id_departamento = o.id_departamento
GROUP BY d.nombre
ORDER BY total_cantidad DESC;

-- Desde vista
SELECT departamento, SUM(cantidad) AS total_cantidad
FROM vista_operaciones
GROUP BY departamento
ORDER BY total_cantidad DESC;



-- ============================================================
-- PASO 4: IMPUTAR ID_DEPARTAMENTO DESDE MUNICIPIOS
-- Si operaciones.id_departamento = 0 y existe el municipio,
-- se asigna el id_departamento real del municipio.
-- ============================================================

UPDATE operaciones o
SET id_departamento = m.id_departamento,
    modificado = 'S',
    causa_modificacion = COALESCE(o.causa_modificacion,'') || ' | id_departamento imputado desde municipios'
FROM municipios m
WHERE o.id_departamento = 0
  AND o.id_municipio = m.id_municipio;

-- ============================================================
-- PASO 5A: MARCAR REGISTROS CON ID_PRODUCTO=0 (NO IMPUTABLE)
-- No borra registros.
-- ============================================================

WITH moda_dep AS (
  SELECT o.id_departamento,
         (SELECT id_producto
          FROM operaciones o2
          WHERE o2.id_departamento = o.id_departamento
            AND o2.id_producto <> 0
          GROUP BY id_producto
          ORDER BY COUNT(*) DESC, id_producto
          LIMIT 1) AS prod_moda
  FROM operaciones o
  WHERE o.id_producto = 0
  GROUP BY o.id_departamento
)
UPDATE operaciones o
SET id_producto = md.prod_moda,
    modificado = 'S',
    causa_modificacion = COALESCE(o.causa_modificacion,'') || ' | id_producto imputado con moda del departamento'
FROM moda_dep md
WHERE o.id_producto = 0
  AND o.id_departamento = md.id_departamento
  AND md.prod_moda IS NOT NULL;

-- ============================================================
-- PASO 6: VALIDACIÓN FINAL
-- ============================================================

SELECT
  COUNT(*) AS total,
  COUNT(*) FILTER (WHERE cantidad = 0) AS cant_cero,
  COUNT(*) FILTER (WHERE cantidad < 0) AS cant_neg,
  COUNT(*) FILTER (WHERE id_departamento = 0) AS dep_en_cero,
  COUNT(*) FILTER (WHERE id_municipio = 0) AS mun_en_cero,
  COUNT(*) FILTER (WHERE id_producto = 0) AS prod_en_cero
FROM operaciones;

SELECT
  (SELECT COUNT(*) FROM operaciones) AS operaciones,
  (SELECT COUNT(*) FROM vista_operaciones) AS vista_operaciones;


