
-- Pregunta B3: resumen del dinero detenido por grupo de articulo.

WITH total AS (
    SELECT
        SUM(costo_gtq) AS valor_inventario_gtq
    FROM {{ ref('int_stock_al_corte') }}
)

SELECT
    COALESCE(d.grupo_articulo, '(sin grupo)') AS grupo_articulo,
    COUNT(*) AS skus,
    SUM(d.existencias) AS unidades,
    ROUND(SUM(d.valor_detenido_gtq), 2) AS valor_detenido_gtq,
    ROUND(
        100.0 * SUM(d.valor_detenido_gtq) / MAX(t.valor_inventario_gtq),
        2
    ) AS porcentaje_del_inventario
FROM {{ ref('fct_inventario_detenido') }} AS d
CROSS JOIN total AS t
GROUP BY d.grupo_articulo
ORDER BY valor_detenido_gtq DESC
