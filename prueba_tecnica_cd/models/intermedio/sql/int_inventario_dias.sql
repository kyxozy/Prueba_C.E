-- Una fila por bodega y por dia del periodo, indicando si ese dia hay foto de inventario.
-- Regla: si una bodega no tiene filas un dia que esta entre su primera y su ultima foto,
--        ese dia se considera "sin dato", no "sin existencias".
-- Evidencia: cuaderno de exploracion, seccion "Fechas".

WITH dias AS (
    SELECT DISTINCT
        fecha
    FROM {{ ref('int_inventario') }}

),

bodegas AS (
    SELECT
        bodega,
        MIN(fecha) AS primera_foto,
        MAX(fecha) AS ultima_foto,
        COUNT(DISTINCT fecha) AS dias_con_foto
    FROM {{ ref('int_inventario') }}
    GROUP BY bodega

),

por_dia AS (
    SELECT
        bodega,
        fecha,
        COUNT(*) AS filas,
        COUNT(DISTINCT sku) AS skus,
        SUM(existencias) AS existencias,
        SUM(costo_gtq) AS costo_gtq
    FROM {{ ref('int_inventario') }}
    GROUP BY
        bodega,
        fecha

)

SELECT
    b.bodega,
    d.fecha,
    COALESCE(p.filas, 0) AS filas,
    COALESCE(p.skus, 0) AS skus,

    p.existencias,
    p.costo_gtq,

    b.dias_con_foto,

    CASE
        WHEN p.filas IS NOT NULL THEN 'con foto'

        WHEN d.fecha BETWEEN b.primera_foto AND b.ultima_foto
            THEN 'sin foto en medio del periodo'

        ELSE 'sin foto fuera de su rango'
    END AS situacion

FROM bodegas AS b

CROSS JOIN dias AS d

LEFT JOIN por_dia AS p
    ON b.bodega = p.bodega
    AND d.fecha = p.fecha