-- 1. Proveedores y sus productos (solo proveedores que tienen productos)
SELECT 
  pr.nombre AS proveedor,
  p.nombre AS producto
FROM proveedores pr
INNER JOIN productos p ON p.proveedor_id = pr.id
ORDER BY pr.nombre, p.nombre;

-- 2. Todos los proveedores y cuántos productos tiene cada uno (incluye 0)
SELECT 
  pr.id,
  pr.nombre AS proveedor,
  COUNT(p.id) AS cantidad_productos
FROM proveedores pr
LEFT JOIN productos p ON p.proveedor_id = pr.id
GROUP BY pr.id, pr.nombre
ORDER BY cantidad_productos DESC, pr.nombre;

-- 3. Ventas sin ningún producto cargado en venta_productos
SELECT 
  v.id,
  v.cliente_id,
  v.fecha,
  v.total
FROM ventas v
LEFT JOIN venta_productos vp ON vp.venta_id = v.id
WHERE vp.venta_id IS NULL
ORDER BY v.id;

-- 4. Todos los métodos de pago y cuántas ventas tiene cada uno
SELECT 
  mp.id,
  mp.nombre AS metodo_pago,
  COUNT(v.id) AS cantidad_ventas
FROM ventas v
RIGHT JOIN metodos_pago mp ON mp.id = v.metodo_pago_id
GROUP BY mp.id, mp.nombre
ORDER BY cantidad_ventas DESC, mp.nombre;

-- 5. Productos que nunca se vendieron
SELECT 
  p.id,
  p.nombre,
  p.precio,
  p.stock
FROM productos p
FULL OUTER JOIN venta_productos vp ON vp.producto_id = p.id
WHERE vp.producto_id IS NULL
ORDER BY p.id;

-- 6. Todas las combinaciones producto x método de pago
SELECT 
  p.nombre AS producto,
  p.precio,
  mp.nombre AS metodo_pago
FROM productos p
CROSS JOIN metodos_pago mp
ORDER BY p.nombre, mp.nombre;

/*
  Devuelve 336 filas. 
  Un CROSS JOIN no tiene condición de unión por lo que combina cada fila de productos con cada fila de metodos_pago, así que el resultado es el producto cartesiano. 
  Con 42 productos y 8 métodos de pago son 42x8 = 336.
*/

-- 7. Cliente, fecha de venta y total de unidades de cada venta
SELECT 
  v.id AS venta_id,
  c.nombre AS cliente,
  v.fecha,
  SUM(vp.cantidad) AS unidades_totales
FROM ventas v
INNER JOIN venta_productos vp ON vp.venta_id = v.id
INNER JOIN clientes c ON c.id = v.cliente_id
GROUP BY v.id, c.nombre, v.fecha
ORDER BY v.fecha, v.id;

-- 8. Total facturado (cantidad * precio_unitario) por proveedor, de mayor a menor
SELECT 
  pr.nombre AS proveedor,
  SUM(vp.cantidad * vp.precio_unitario) AS total_facturado
FROM venta_productos vp
INNER JOIN productos p ON p.id = vp.producto_id
INNER JOIN proveedores pr ON pr.id = p.proveedor_id
GROUP BY pr.id, pr.nombre
ORDER BY total_facturado DESC;

-- 9. Todos los productos con su proveedor y unidades vendidas (0 si nunca se vendió)
SELECT 
  p.id,
  p.nombre AS producto,
  pr.nombre AS proveedor,
  COALESCE(SUM(vp.cantidad), 0) AS unidades_vendidas
FROM productos p
INNER JOIN proveedores pr ON pr.id = p.proveedor_id
LEFT JOIN venta_productos vp ON vp.producto_id = p.id
GROUP BY p.id, p.nombre, pr.nombre
ORDER BY unidades_vendidas DESC, p.nombre;

-- 10. Todas las ventas con cliente, método de pago y productos distintos (0 si no tiene)
SELECT 
  v.id AS venta_id,
  c.nombre AS cliente,
  mp.nombre AS metodo_pago,
  COUNT(DISTINCT vp.producto_id) AS productos_distintos
FROM ventas v
INNER JOIN clientes c ON c.id = v.cliente_id
INNER JOIN metodos_pago mp ON mp.id = v.metodo_pago_id
LEFT JOIN venta_productos vp ON vp.venta_id = v.id
GROUP BY v.id, c.nombre, mp.nombre
ORDER BY v.id;

-- 11. Todos los proveedores y en cuántas ventas distintas se vendió algún producto suyo
SELECT 
  pr.id,
  pr.nombre AS proveedor,
  COUNT(DISTINCT vp.venta_id) AS ventas_distintas
FROM proveedores pr
LEFT JOIN productos p ON p.proveedor_id = pr.id
LEFT JOIN venta_productos vp ON vp.producto_id = p.id
GROUP BY pr.id, pr.nombre
ORDER BY ventas_distintas DESC, pr.nombre;

/*
  Desaparecen Bebidas del Litoral (id 10) y Panificadora San Juan (id 11). 
  Ninguno tiene productos, así que después del primer LEFT JOIN quedan con p.id en NULL. Al hacer INNER JOIN con venta_productos esa fila no encuentra coincidencia y se descarta. 
*/