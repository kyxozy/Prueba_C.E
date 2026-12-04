
-- Pregunta B1: resumen de productos en riesgo por acción sugerida.


SELECT
    accion,
    COUNT(*) AS combinaciones,
    COUNT(CASE WHEN disponible = 0 THEN 1 END) AS ya_sin_disponible,
    ROUND(SUM(venta_en_riesgo_gtq), 2) AS venta_en_riesgo_gtq

FROM {{ ref('b1_riesgo_de_quiebre') }}

GROUP BY accion

UNION ALL

-- Calcular el total de todas las acciones.
SELECT
    'TOTAL' AS accion,
    COUNT(*) AS combinaciones,
    COUNT(CASE WHEN disponible = 0 THEN 1 END) AS ya_sin_disponible,
    ROUND(SUM(venta_en_riesgo_gtq), 2) AS venta_en_riesgo_gtq

FROM {{ ref('b1_riesgo_de_quiebre') }}

ORDER BY
    CASE WHEN accion = 'TOTAL' THEN 1 ELSE 0 END,
    venta_en_riesgo_gtq DESC
