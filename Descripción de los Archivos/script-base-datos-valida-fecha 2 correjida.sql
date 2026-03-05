-- 1) Resumen: cuántas buenas vs malas
SELECT
  COUNT(*) AS total,
  COUNT(*) FILTER (WHERE btrim(fecha) ~ '^\d{4}-\d{2}-\d{2}$') AS buenas,
  COUNT(*) FILTER (WHERE btrim(fecha) !~ '^\d{4}-\d{2}-\d{2}$') AS malas
FROM operaciones;

-- 2) Mostrar solo las fechas MALAS (si existen)
SELECT id_registro, fecha
FROM operaciones
WHERE fecha IS NULL
   OR btrim(fecha) !~ '^\d{4}-\d{2}-\d{2}$'
LIMIT 200;

-- 3) Mostrar solo las fechas BUENAS (ejemplos)
SELECT id_registro, fecha
FROM operaciones
WHERE fecha IS NOT NULL
  AND btrim(fecha) ~ '^\d{4}-\d{2}-\d{2}$'
LIMIT 20;