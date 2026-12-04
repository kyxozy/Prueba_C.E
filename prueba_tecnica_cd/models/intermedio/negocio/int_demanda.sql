-- Demanda del periodo por SKU y bodega (Cobertura de 7 días o menos	Es el plazo de acción que pide B5: la próxima semana)
-- Calcula las unidades y ventas promedio por día calendario.
-- Solo considera facturas, no notas de crédito.

SELECT
    sku,
    bodega,
    MAX(grupo_articulo) AS grupo_articulo,
    SUM(cantidad) AS unidades_vendidas,
    COUNT(DISTINCT fecha) AS dias_con_venta,
    SUM(venta_neta_gtq) AS venta_gtq,
    SUM(cantidad) / {{ var('dias_del_periodo') }}.0 AS unidades_por_dia,
    SUM(venta_neta_gtq) / {{ var('dias_del_periodo') }}.0 AS venta_gtq_por_dia

FROM {{ ref('ventas_netas') }}
WHERE tipo_documento = 'factura'
  AND sku IS NOT NULL
  AND bodega IS NOT NULL
  AND cantidad > 0
GROUP BY
    sku,
    bodega