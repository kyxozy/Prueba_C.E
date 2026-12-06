
-- Pregunta B4: rentabilidad por grupo de articulo y canal.

WITH lineas AS (
    SELECT
        COALESCE(grupo_articulo, '(sin grupo)') AS grupo_articulo,
        COALESCE(canal, '(sin canal)') AS canal,
        tipo_documento,
        venta_neta_gtq,
        costo_gtq,

                tipo_documento = 'factura'
            AND venta_neta_gtq <= 1 AS es_precio_simbolico,

   
        costo_gtq = 0
            AND venta_neta_gtq <> 0 AS es_sin_costo

    FROM {{ ref('ventas_netas') }}
),

agrupado AS (
    SELECT
        grupo_articulo,
        canal,

        COUNT(*) AS lineas,

        SUM(venta_neta_gtq) AS venta_neta_gtq,
        SUM(costo_gtq) AS costo_gtq,
        SUM(venta_neta_gtq - costo_gtq) AS utilidad_gtq,
        COUNT(CASE WHEN es_precio_simbolico THEN 1 END)
            AS lineas_precio_simbolico,
        SUM(CASE WHEN es_precio_simbolico THEN costo_gtq ELSE 0 END)
            AS costo_precio_simbolico_gtq,
        COUNT(CASE WHEN es_sin_costo THEN 1 END)
            AS lineas_sin_costo,

        SUM(CASE WHEN es_sin_costo THEN venta_neta_gtq ELSE 0 END)
            AS venta_sin_costo_gtq

    FROM lineas
    GROUP BY grupo_articulo, canal
)

SELECT
    grupo_articulo,
    canal,
    lineas,

    ROUND(venta_neta_gtq, 2) AS venta_neta_gtq,
    ROUND(costo_gtq, 2) AS costo_gtq,
    ROUND(utilidad_gtq, 2) AS utilidad_gtq,
    ROUND(100.0 * utilidad_gtq / NULLIF(venta_neta_gtq, 0), 2)
        AS margen_pct,

    lineas_precio_simbolico,
    ROUND(costo_precio_simbolico_gtq, 2) AS costo_precio_simbolico_gtq,

    lineas_sin_costo,
    ROUND(venta_sin_costo_gtq, 2) AS venta_sin_costo_gtq,
    CASE
        WHEN grupo_articulo = '(sin grupo)'
            THEN 'sin grupo de articulo'

        WHEN canal = '(sin canal)'
            THEN 'sin canal asignado'

        WHEN venta_neta_gtq <= 0
            THEN 'sin venta positiva'

        WHEN ABS(venta_sin_costo_gtq) >= 0.5 * ABS(venta_neta_gtq)
            THEN 'la mayor parte de la venta no tiene costo'

        WHEN costo_precio_simbolico_gtq >= 0.5 * costo_gtq
            THEN 'la mayor parte del costo viene de precios simbolicos'

        WHEN lineas < {{ var('minimo_lineas_confiable') }}
            THEN 'muy pocas lineas'

        ELSE ''
    END AS motivo_no_confiable

FROM agrupado
ORDER BY utilidad_gtq DESC
