-- 7.1) Top 8 Departamentos por monto total (SUM(venta))
SELECT
  departamento,
  SUM(venta) AS monto_total
FROM vista_operaciones
GROUP BY departamento
ORDER BY monto_total DESC
LIMIT 8;


-- 7.2) Top 15 Municipios de Antioquia por cantidad (SUM(cantidad))
SELECT
  municipio,
  SUM(cantidad) AS cantidad_total
FROM vista_operaciones
WHERE departamento = 'Antioquia'
GROUP BY municipio
ORDER BY cantidad_total DESC
LIMIT 15;

-- 7.3) Top 5 Departamentos por cantidad del producto MANZALOCA
SELECT
  departamento,
  SUM(cantidad) AS cantidad_total
FROM vista_operaciones
WHERE producto = 'MANZALOCA'
GROUP BY departamento
ORDER BY cantid
ad_total DESC
LIMIT 5;

-- 7.4) 5 Municipios con menor monto total (SUM(venta))
SELECT
  departamento,
  municipio,
  SUM(venta) AS monto_total
FROM vista_operaciones
GROUP BY departamento, municipio
ORDER BY monto_total ASC
LIMIT 5;


-- 7.5 Cantidad total por producto y por departamento
SELECT
    departamento,
    producto,
    SUM(cantidad) AS cantidad_total
FROM vista_operaciones
GROUP BY departamento, producto
ORDER BY departamento, cantidad_total DESC;

-- 7.6) Monto total por producto en Antioquia
SELECT
  producto,
  SUM(venta) AS monto_total
FROM vista_operaciones
WHERE departamento = 'Antioquia'
GROUP BY producto
ORDER BY monto_total DESC;

-- Tabla (operaciones + joins)
SELECT d.nombre AS departamento, SUM(o.cantidad * p.precio) AS monto_total
FROM operaciones o
JOIN departamentos d ON d.id_departamento = o.id_departamento
JOIN productos p ON p.id_producto = o.id_producto
GROUP BY d.nombre
ORDER BY monto_total DESC
LIMIT 8;

-- Vista
SELECT departamento, SUM(venta) AS monto_total
FROM vista_operaciones
GROUP BY departamento
ORDER BY monto_total DESC
LIMIT 8;
