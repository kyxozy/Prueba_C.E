
-- Pregunta B3: mercaderia que ocupa bodega sin venderse y cuanto dinero representa.
-- Definicion: un SKU esta detenido si tiene existencias al corte y no se facturo
-- ninguna unidad en ninguna bodega durante todo el periodo.
-- Metrica: valor detenido = costo del inventario al corte, en GTQ.

WITH vendidos AS (
    SELECT sku
    FROM {{ ref('int_demanda') }}
    GROUP BY sku
),

historia AS (
    SELECT
        sku,
        MIN(fecha) AS primera_fecha_en_inventario,
        COUNT(DISTINCT fecha) AS dias_en_inventario
    FROM {{ ref('int_inventario') }}
    WHERE sku IS NOT NULL
    GROUP BY sku
),

stock AS (
    SELECT
        sku,
        COUNT(*) AS bodegas_con_existencias,
        ARG_MAX(bodega, costo_gtq) AS bodega_principal,
        SUM(existencias) AS existencias,
        COALESCE(SUM(costo_gtq), 0) AS valor_gtq
    FROM {{ ref('int_stock_al_corte') }}
    WHERE existencias > 0
    GROUP BY sku
),

grupos AS (

    SELECT
        sku,
        ARG_MAX(grupo_articulo, existencias) AS grupo_articulo
    FROM {{ ref('int_inventario') }}
    WHERE fecha = (
        SELECT MAX(fecha)
        FROM {{ ref('int_inventario') }}
    )
      AND sku IS NOT NULL
    GROUP BY sku
)

SELECT
    ROW_NUMBER() OVER (
        ORDER BY s.valor_gtq DESC, s.sku
    ) AS posicion,
    s.sku,
    g.grupo_articulo,
    s.bodega_principal,
    s.bodegas_con_existencias,
    s.existencias,
    ROUND(s.valor_gtq, 2) AS valor_detenido_gtq,
    ROUND(
        100.0 * s.valor_gtq / SUM(s.valor_gtq) OVER (),
        2
    ) AS pct_del_valor_detenido,
    h.primera_fecha_en_inventario,
    h.dias_en_inventario,


    CASE
        WHEN h.primera_fecha_en_inventario = (
            SELECT MIN(fecha)
            FROM {{ ref('int_inventario') }}
        )
            THEN 'todo el periodo'
        ELSE 'llego durante el periodo'
    END AS antiguedad

FROM stock AS s

LEFT JOIN historia AS h
    ON s.sku = h.sku

LEFT JOIN grupos AS g
    ON s.sku = g.sku

WHERE NOT EXISTS (
    SELECT 1
    FROM vendidos AS v
    WHERE v.sku = s.sku
)

ORDER BY posicion
