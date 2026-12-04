-- Pregunta A8: cuanto cambia la venta neta si se cruza con el catalogo sin revisarlo
-- Se calcula la misma venta neta dos veces: con el catalogo limpio y con el original.

WITH lineas AS (
    SELECT ItemCode, venta_gtq AS monto
    FROM {{ ref('int_lineas_factura') }}
    WHERE se_cuenta

    UNION ALL

    SELECT ItemCode, -devolucion_gtq AS monto
    FROM {{ ref('int_lineas_nota_credito') }}
    WHERE se_cuenta
)

SELECT
    '1. catalogo corregido'     AS cruce,
    COUNT(*)                    AS lineas,
    ROUND(SUM(l.monto), 2)      AS venta_neta_gtq
FROM lineas AS l
LEFT JOIN {{ ref('int_catalogo') }} AS c
    ON l.ItemCode = c.ItemCode

UNION ALL

SELECT
    '2. catalogo sin revisar',
    COUNT(*),
    ROUND(SUM(l.monto), 2)
FROM lineas AS l
LEFT JOIN {{ ref('stg_oitm') }} AS c
    ON l.ItemCode = c.ItemCode

ORDER BY 1