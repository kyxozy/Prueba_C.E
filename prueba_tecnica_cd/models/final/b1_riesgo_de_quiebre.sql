
-- Pregunta B1: identificar productos que podrían quedarse sin inventario.
-- Se calcula la cobertura y se estima la venta que podría estar en riesgo.

WITH sku_con_inventario AS (
    -- Obtener los productos que alguna vez tuvieron inventario.
    SELECT DISTINCT
        sku
    FROM {{ ref('int_inventario') }}
    WHERE sku IS NOT NULL
),

inventario_cedi AS (
    -- Obtener el inventario disponible en los centros de distribución.
    SELECT
        sku,
        bodega,
        disponible
    FROM {{ ref('int_stock_al_corte') }}
    WHERE bodega LIKE '%CEDI%'

),

disponible_cedi AS (
    -- Sumar el inventario disponible de cada SKU en todos los CEDI.
    SELECT
        sku,
        SUM(disponible) AS disponible_total_cedi
    FROM inventario_cedi
    GROUP BY sku

),

inventario_demanda AS (
    -- Combinar la demanda con el inventario actual.
    SELECT
        d.sku,
        d.bodega,
        d.grupo_articulo,
        d.dias_con_venta,
        d.unidades_por_dia,
        d.venta_gtq_por_dia,

        -- Inventario actual de la bodega.
        COALESCE(s.disponible, 0) AS disponible,
        COALESCE(s.pedido, 0) AS pedido,

        -- Calcular cuántos días duraría el inventario.
        COALESCE(s.disponible, 0) / NULLIF(d.unidades_por_dia, 0)
            AS dias_de_cobertura,

        -- Inventario disponible en otros CEDI.
        COALESCE(c.disponible_total_cedi, 0)
            - COALESCE(i.disponible, 0) AS disponible_en_otros_cedi

    FROM {{ ref('int_demanda') }} AS d

    INNER JOIN sku_con_inventario AS si
        ON d.sku = si.sku

    LEFT JOIN {{ ref('int_stock_al_corte') }} AS s
        ON d.sku = s.sku
        AND d.bodega = s.bodega

    LEFT JOIN disponible_cedi AS c
        ON d.sku = c.sku

    LEFT JOIN inventario_cedi AS i
        ON d.sku = i.sku
        AND d.bodega = i.bodega

    WHERE d.dias_con_venta >= {{ var('dias_minimos_de_venta') }}

),

riesgo AS (

    -- Calcular las unidades que hacen falta y la venta en riesgo.
    SELECT
        *,
        GREATEST(
            (unidades_por_dia * {{ var('horizonte_dias') }}) - disponible,
            0
        ) AS unidades_faltantes,

        venta_gtq_por_dia * GREATEST(
            {{ var('horizonte_dias') }} - dias_de_cobertura,
            0
        ) AS venta_en_riesgo_gtq

    FROM inventario_demanda

)

-- Mostrar únicamente los productos con cobertura dentro del horizonte.
SELECT
    sku,
    bodega,
    grupo_articulo,
    dias_con_venta,
    ROUND(unidades_por_dia, 2) AS unidades_por_dia,
    disponible,
    pedido,
    ROUND(dias_de_cobertura, 1) AS dias_de_cobertura,
    CEIL(unidades_faltantes) AS unidades_faltantes,
    disponible_en_otros_cedi,
    ROUND(venta_en_riesgo_gtq, 2) AS venta_en_riesgo_gtq,

    CASE
        WHEN unidades_faltantes = 0 THEN 'sin faltante'
        WHEN disponible_en_otros_cedi >= unidades_faltantes THEN 'trasladar'
        ELSE 'comprar'
    END AS accion

FROM riesgo

WHERE dias_de_cobertura <= {{ var('horizonte_dias') }}

ORDER BY venta_en_riesgo_gtq DESC
