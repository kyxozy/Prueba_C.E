
-- Pregunta B2: clasificar los SKU según su importancia en ventas. 
-- A = hasta el 80% de la venta acumulada.
-- B = del 80% hasta el 95%.
-- C = el resto.

WITH venta_por_sku AS (
    SELECT
        sku,
        MAX(grupo_articulo) AS grupo_articulo,
        SUM(venta_neta_gtq) AS venta_neta_gtq,
        SUM(venta_neta_gtq - costo_gtq) AS utilidad_gtq,

        SUM(
            CASE
                WHEN tipo_documento = 'factura' THEN cantidad
                ELSE 0
            END
        ) AS unidades_vendidas

    FROM {{ ref('ventas_netas') }}

    WHERE sku IS NOT NULL

    GROUP BY sku

),

clasificacion_ventas AS (
    SELECT
        *,
        ROW_NUMBER() OVER (
            ORDER BY venta_neta_gtq DESC, sku
        ) AS posicion,

        SUM(venta_neta_gtq) OVER () AS venta_total_gtq,

        -- Calcular la venta acumulada incluyendo el SKU actual.
        SUM(venta_neta_gtq) OVER (
            ORDER BY venta_neta_gtq DESC, sku
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        ) AS venta_acumulada_gtq

    FROM venta_por_sku

),

inventario AS (
    SELECT
        sku,
        SUM(existencias) AS existencias,
        SUM(disponible) AS disponible,
        SUM(pedido) AS pedido,
        SUM(costo_gtq) AS valor_inventario_gtq

    FROM {{ ref('int_stock_al_corte') }}

    GROUP BY sku

)

SELECT
    v.posicion,
    v.sku,
    v.grupo_articulo,

    CASE
        WHEN 100.0 * v.venta_acumulada_gtq / NULLIF(v.venta_total_gtq, 0)
            <= {{ var('corte_clase_a') }} THEN 'A'

        WHEN 100.0 * v.venta_acumulada_gtq / NULLIF(v.venta_total_gtq, 0)
            <= {{ var('corte_clase_b') }} THEN 'B'

        ELSE 'C'
    END AS clase,

    ROUND(v.venta_neta_gtq, 2) AS venta_neta_gtq,

    ROUND(
        100.0 * v.venta_neta_gtq / NULLIF(v.venta_total_gtq, 0),
        2
    ) AS pct_de_la_venta,

    ROUND(
        100.0 * v.venta_acumulada_gtq / NULLIF(v.venta_total_gtq, 0),
        2
    ) AS pct_acumulado,

    ROUND(v.utilidad_gtq, 2) AS utilidad_gtq,
    v.unidades_vendidas,
    COALESCE(i.existencias, 0) AS existencias,
    COALESCE(i.disponible, 0) AS disponible,
    COALESCE(i.pedido, 0) AS pedido,
    ROUND(COALESCE(i.valor_inventario_gtq, 0), 2) AS valor_inventario_gtq,

    ROUND(
        COALESCE(i.disponible, 0)
        / NULLIF(v.unidades_vendidas / {{ var('dias_del_periodo') }}.0, 0),
        1
    ) AS dias_de_cobertura

FROM clasificacion_ventas AS v

LEFT JOIN inventario AS i
    ON v.sku = i.sku

ORDER BY v.posicion
