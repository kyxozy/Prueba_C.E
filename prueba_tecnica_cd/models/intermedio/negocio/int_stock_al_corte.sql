-- Existencias por SKU y bodega en la última fecha disponible.

SELECT
    sku,
    bodega,
    SUM(existencias) AS existencias,
    SUM(comprometido) AS comprometido,
    SUM(pedido) AS pedido,
    SUM(costo_gtq) AS costo_gtq,
    GREATEST(
        SUM(existencias) - SUM(comprometido),
        0
    ) AS disponible

FROM {{ ref('int_inventario') }}

WHERE fecha = (
    SELECT MAX(fecha)
    FROM {{ ref('int_inventario') }}
)
AND sku IS NOT NULL

GROUP BY
    sku,
    bodega