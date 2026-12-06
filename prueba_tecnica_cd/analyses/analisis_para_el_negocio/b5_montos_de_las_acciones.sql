
SELECT
    '1a. Trasladar desde otro centro de distribucion' AS accion,
    'B1: b1_riesgo_de_quiebre' AS sale_de,
    COUNT(*) AS elementos,
    ROUND(SUM(venta_en_riesgo_gtq), 2) AS monto_gtq
FROM {{ ref('b1_riesgo_de_quiebre') }}
WHERE accion = 'trasladar'

UNION ALL

SELECT
    '1b. Comprar lo que no se puede trasladar',
    'B1: b1_riesgo_de_quiebre',
    COUNT(*),
    ROUND(SUM(venta_en_riesgo_gtq), 2)
FROM {{ ref('b1_riesgo_de_quiebre') }}
WHERE accion = 'comprar'

UNION ALL

SELECT
    '2. Dar salida a los 10 SKU detenidos de mayor valor',
    'B3: fct_inventario_detenido',
    COUNT(*),
    ROUND(SUM(valor_detenido_gtq), 2)
FROM (
    SELECT valor_detenido_gtq
    FROM {{ ref('fct_inventario_detenido') }}
    WHERE antiguedad = 'todo el periodo'
    ORDER BY valor_detenido_gtq DESC
    LIMIT 10
) AS mayores

UNION ALL

SELECT
    '3. Revisar ventas bajo costo de telefonia a distribuidores',
    'B4: ventas_netas',
    COUNT(*),
    ROUND(SUM(venta_neta_gtq - costo_gtq), 2)
FROM {{ ref('ventas_netas') }}
WHERE tipo_documento = 'factura'
  AND venta_neta_gtq > 1
  AND venta_neta_gtq < costo_gtq
  AND grupo_articulo = 'TELEFONIA Y ACC'
  AND canal = 'DISTY'

ORDER BY accion
