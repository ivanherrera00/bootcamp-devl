# Tarea clase 16

## 1. KPI: Ventas totales por empleado

Analicé cuánto dinero genera cada empleado de Northwind
para identificar quiénes generaron más dinero a la empresa.

## 2. Query SQL

``` sql
SELECT
    e.first_name,
    SUM(f.total_amount) AS total_sales
FROM northwind_olap.fact_sales f
INNER JOIN northwind_olap.dim_employee e ON f.employee_id = e.employee_id
GROUP BY e.first_name
ORDER BY total_sales DESC;
```

## 3. Gráfico

**¿Cuánto dinero genera cada empleado en ventas?**

![Gráfico de ventas totales por empleado](image.png)

## 4. Justificación del gráfico

Elig´i un gráfico de barras horizontales porque permite visualizar
y comparar cuánto dinero genera cada empleado en ventas. De esta manera,
se pueden identificar fácilmente los empleados que generan mayores
ingresos y las diferencias entre sus resultados.