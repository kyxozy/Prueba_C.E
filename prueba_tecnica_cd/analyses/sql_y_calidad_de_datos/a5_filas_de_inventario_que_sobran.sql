-- Pregunta A5: cuantas filas de inventario_regional sobran.
-- Llave usada: fecha + bodega + ubicacion + SKU.


SELECT
    CASE
        WHEN filas_de_origen = 1 THEN '1. combinacion unica'
        WHEN sku IS NULL THEN '3. repetida, con SKU nulo'
        ELSE '2. repetida, con SKU'
    END AS situacion,
    COUNT(*) AS combinaciones,
    SUM(filas_de_origen) AS filas_originales,
    SUM(filas_de_origen) - COUNT(*) AS filas_que_sobran

FROM {{ ref('int_inventario') }}

GROUP BY
    CASE
        WHEN filas_de_origen = 1 THEN '1. combinacion unica'
        WHEN sku IS NULL THEN '3. repetida, con SKU nulo'
        ELSE '2. repetida, con SKU'
    END

ORDER BY situacion