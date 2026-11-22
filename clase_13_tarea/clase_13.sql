-- 1. vista_detalle_ventas: una fila por cada producto vendido
CREATE VIEW vista_detalle_ventas AS
SELECT 
  v.id AS venta_id,
  v.fecha,
  c.nombre  AS cliente,
  mp.nombre AS metodo_pago,
  p.nombre  AS producto,
  pr.nombre AS proveedor,
  vp.cantidad,
  vp.precio_unitario,
  vp.cantidad * vp.precio_unitario AS subtotal
FROM venta_productos vp
INNER JOIN ventas v ON v.id = vp.venta_id
INNER JOIN clientes c ON c.id = v.cliente_id
INNER JOIN metodos_pago mp ON mp.id = v.metodo_pago_id
INNER JOIN productos p ON p.id = vp.producto_id
INNER JOIN proveedores pr ON pr.id = p.proveedor_id;

-- Comprobación
SELECT *
FROM vista_detalle_ventas
ORDER BY venta_id, producto
LIMIT 15;

-- 2. Consultas sobre vista_detalle_ventas
-- Total gastado por cada cliente, de mayor a menor
SELECT 
  cliente,
  SUM(subtotal) AS total_gastado
FROM vista_detalle_ventas
GROUP BY cliente
ORDER BY total_gastado DESC, cliente;

-- Productos más vendidos (unidades), de mayor a menor
SELECT 
  producto,
  SUM(cantidad) AS unidades_vendidas
FROM vista_detalle_ventas
GROUP BY producto
ORDER BY unidades_vendidas DESC, producto;

-- 3. vista_stock_bajo: productos con menos de 10 unidades
CREATE VIEW vista_stock_bajo AS
SELECT 
  p.id,
  p.nombre,
  p.stock,
  pr.nombre   AS proveedor,
  pr.telefono AS telefono_proveedor
FROM productos p
INNER JOIN proveedores pr ON pr.id = p.proveedor_id
WHERE p.stock < 10;

-- Comprobación
SELECT *
FROM vista_stock_bajo
ORDER BY stock, nombre;

-- 4. mv_ventas_por_mes (vista materializada)
CREATE MATERIALIZED VIEW mv_ventas_por_mes AS
SELECT 
  DATE_TRUNC('month', fecha)::date AS mes,
  COUNT(*) AS cantidad_ventas,
  COALESCE(SUM(total), 0) AS total_vendido
FROM ventas
GROUP BY DATE_TRUNC('month', fecha)::date;

-- Primera consulta (estado inicial)
SELECT * FROM mv_ventas_por_mes ORDER BY mes;
-- Insertar una venta nueva en un mes que todavía no existe (diciembre 2025)
INSERT INTO ventas (cliente_id, metodo_pago_id, fecha, total)
VALUES (1, 3, '2025-12-15 10:00:00', 10.00);
-- Consultar otra vez: la vista materializada
/*
  No cambiío. 
  Una vista materializada guarda el resultado en disco cuando se crea, y no se actualiza sola cuando cambian las tablas de origen. 
  La segunda consulta devuelve exactamente lo mismo que la primera.
*/
SELECT * FROM mv_ventas_por_mes ORDER BY mes;
-- Actualizar los datos guardados
REFRESH MATERIALIZED VIEW mv_ventas_por_mes;
-- Consultar otra vez: ahora aparece diciembre 2025
SELECT * FROM mv_ventas_por_mes ORDER BY mes;

-- 5. Índices que ya existen en la base
SELECT 
  schemaname,
  tablename,
  indexname,
  indexdef
FROM pg_indexes
WHERE schemaname = 'public'
ORDER BY tablename, indexname;

-- Índices existentes y por qué:
--   clientes_pkey          -> clientes(id)                         : PRIMARY KEY
--   clientes_email_key     -> clientes(email)                      : UNIQUE
--   proveedores_pkey       -> proveedores(id)                      : PRIMARY KEY
--   productos_pkey         -> productos(id)                        : PRIMARY KEY
--   metodos_pago_pkey      -> metodos_pago(id)                     : PRIMARY KEY
--   ventas_pkey            -> ventas(id)                           : PRIMARY KEY
--   venta_productos_pkey   -> venta_productos(venta_id, producto_id): PRIMARY KEY compuesta
-- PostgreSQL crea solo un índice B-tree único para cada PRIMARY KEY y cada UNIQUE, porque lo necesita para comprobar que no se repitan valores.

CREATE TABLE prueba_indices (
    id         INTEGER,
    cliente_id INTEGER,
    fecha      DATE,
    total      NUMERIC(10,2)
);

INSERT INTO prueba_indices (id, cliente_id, fecha, total)
SELECT 
  g,
  (FLOOR(random() * 100000) + 1)::int,
  DATE '2024-01-01' + (random() * 730)::int,
  ROUND((random() * 1000)::numeric, 2)
FROM generate_series(1, 1000000) AS g;

-- Búsqueda por cliente_id SIN índice
EXPLAIN ANALYZE
SELECT * FROM prueba_indices WHERE cliente_id = 5000;
-- Execution Time SIN índice: 37.639 ms | Tipo de scan: Parallel Seq Scan on prueba_indices

CREATE INDEX idx_prueba_cliente_id ON prueba_indices (cliente_id);

-- La misma búsqueda CON índice
EXPLAIN ANALYZE
SELECT * FROM prueba_indices WHERE cliente_id = 5000;
-- Execution Time CON índice: 0.359 ms | Tipo de scan: Bitmap Index Scan on idx_prueba_cliente_id

-- Borrar la tabla
DROP TABLE prueba_indices;

-- 8. fn_total_gastado: total gastado por un cliente (0 si nunca compró)
CREATE FUNCTION fn_total_gastado(p_cliente_id INT)
RETURNS NUMERIC
LANGUAGE sql
AS $$
    SELECT COALESCE(SUM(vp.cantidad * vp.precio_unitario), 0)
    FROM ventas v
    INNER JOIN venta_productos vp ON vp.venta_id = v.id
    WHERE v.cliente_id = p_cliente_id;
$$;

-- Todos los clientes con su total gastado, de mayor a menor
SELECT 
  c.id,
  c.nombre,
  fn_total_gastado(c.id) AS total_gastado
FROM clientes c
ORDER BY total_gastado DESC, c.nombre;

-- 9. sp_aumentar_precios: aumenta el precio de todos los productos de un proveedor
CREATE PROCEDURE sp_aumentar_precios(
    p_proveedor_id INT,
    p_porcentaje   NUMERIC
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_actualizados INTEGER;
BEGIN
    IF p_porcentaje <= -100 THEN
        RAISE EXCEPTION 'El porcentaje (%) no es válido: dejaría precios en 0 o negativos', p_porcentaje;
    END IF;

    UPDATE productos
    SET precio = ROUND(precio * (1 + p_porcentaje / 100), 2)
    WHERE proveedor_id = p_proveedor_id;

    GET DIAGNOSTICS v_actualizados = ROW_COUNT;

    RAISE NOTICE 'Productos actualizados: %', v_actualizados;
END;
$$;

-- Prueba: aumentar 10 % los productos de "Lácteos del Valle" (proveedor id 8)
-- Precios ANTES
SELECT p.id, p.nombre, p.precio
FROM productos p
INNER JOIN proveedores pr ON pr.id = p.proveedor_id
WHERE pr.nombre = 'Lácteos del Valle'
ORDER BY p.id;

CALL sp_aumentar_precios(8, 10);

-- Precios DESPUÉS
SELECT p.id, p.nombre, p.precio
FROM productos p
INNER JOIN proveedores pr ON pr.id = p.proveedor_id
WHERE pr.nombre = 'Lácteos del Valle'
ORDER BY p.id;

-- 10. trg_descontar_stock
CREATE FUNCTION fn_descontar_stock()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    UPDATE productos
    SET stock = stock - NEW.cantidad
    WHERE id = NEW.producto_id;

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_descontar_stock
AFTER INSERT ON venta_productos
FOR EACH ROW
EXECUTE FUNCTION fn_descontar_stock();

-- Prueba: stock de la Leche Entera ANTES
SELECT id, nombre, stock FROM productos WHERE id = 1;

-- Crear una venta nueva (RETURNING id muestra el id asignado)
INSERT INTO ventas (cliente_id, metodo_pago_id, total)
VALUES (1, 3, 3.00)
RETURNING id;

-- Agregar 2 unidades de Leche Entera (id 1) a la venta recién creada.
INSERT INTO venta_productos (venta_id, producto_id, cantidad, precio_unitario)
VALUES (currval(pg_get_serial_sequence('ventas', 'id')), 1, 2, 1.50);

-- Stock de la Leche Entera DESPUÉS
SELECT id, nombre, stock FROM productos WHERE id = 1;

-- 11. Jamón Cocido (id 25, stock 0)
-- PostgreSQL devuelve un ERROR y corta el script
INSERT INTO venta_productos (venta_id, producto_id, cantidad, precio_unitario)
VALUES (currval(pg_get_serial_sequence('ventas', 'id')), 25, 1, 3.10);