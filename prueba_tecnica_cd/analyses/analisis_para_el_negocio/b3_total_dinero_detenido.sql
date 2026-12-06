
-- Pregunta B3: comprobacion del modelo y total del dinero detenido.

SELECT
    antiguedad,
    COUNT(*) AS skus,
    COUNT(*) - COUNT(DISTINCT sku) AS skus_repetidos,
    SUM(existencias) AS unidades,
    ROUND(SUM(valor_detenido_gtq), 2) AS valor_detenido_gtq
FROM {{ ref('fct_inventario_detenido') }}
GROUP BY 1
ORDER BY valor_detenido_gtq DESC
