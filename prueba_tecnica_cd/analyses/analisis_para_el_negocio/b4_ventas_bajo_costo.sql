
-- Ventas realizadas por debajo del costo
SELECT
    COALESCE(grupo_articulo, '(sin grupo)') AS grupo_articulo,
    COALESCE(canal, '(sin canal)') AS canal,

    COUNT(*) AS lineas,
    COUNT(DISTINCT sku) AS skus,

    ROUND(SUM(venta_neta_gtq), 2) AS venta_gtq,
    ROUND(SUM(venta_neta_gtq - costo_gtq), 2) AS perdida_gtq

FROM {{ ref('ventas_netas') }}

WHERE tipo_documento = 'factura'
  AND venta_neta_gtq > 1
  AND venta_neta_gtq < costo_gtq

GROUP BY grupo_articulo, canal
ORDER BY perdida_gtq
