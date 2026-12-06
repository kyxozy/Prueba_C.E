
-- Pregunta B2: resumen de la clasificación ABC y del inventario por clase.

WITH resumen AS (
    SELECT
        clase,
        COUNT(*) AS skus,
        SUM(venta_neta_gtq) AS venta_neta_gtq,
        SUM(valor_inventario_gtq) AS valor_inventario_gtq,

        COUNT(
            CASE WHEN disponible = 0 THEN 1 END
        ) AS skus_sin_disponible,

        COUNT(
            CASE
                WHEN dias_de_cobertura <= {{ var('horizonte_dias') }}
                THEN 1
            END
        ) AS skus_con_cobertura_baja

    FROM {{ ref('b2_productos_vitales') }}

    GROUP BY clase

)

SELECT
    clase,
    skus,
    ROUND(
        100.0 * skus / SUM(skus) OVER (),
        1
    ) AS pct_de_los_skus,

    ROUND(venta_neta_gtq, 2) AS venta_neta_gtq,

    ROUND(
        100.0 * venta_neta_gtq / SUM(venta_neta_gtq) OVER (),
        1
    ) AS pct_de_la_venta,
    ROUND(valor_inventario_gtq, 2) AS valor_inventario_gtq,
    skus_sin_disponible,
    skus_con_cobertura_baja

FROM resumen

ORDER BY clase
