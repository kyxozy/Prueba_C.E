-- Pregunta A6: identificar bodegas y días sin foto de inventario.
-- Se compara cada día sin foto con el inventario promedio de la bodega.

WITH inventario_normal AS (

        SELECT
        bodega,
        ROUND(AVG(filas)) AS filas_en_un_dia_normal,
        ROUND(AVG(existencias)) AS existencias_en_un_dia_normal,
        ROUND(AVG(costo_gtq), 2) AS costo_gtq_en_un_dia_normal

    FROM {{ ref('int_inventario_dias') }}

    WHERE situacion = 'con foto'

    GROUP BY bodega

)


SELECT
    d.bodega,
    d.fecha,
    d.situacion,


    n.filas_en_un_dia_normal,
    n.existencias_en_un_dia_normal,
    n.costo_gtq_en_un_dia_normal

FROM {{ ref('int_inventario_dias') }} AS d


INNER JOIN inventario_normal AS n
    ON d.bodega = n.bodega


WHERE d.situacion = 'sin foto en medio del periodo'

ORDER BY
    d.bodega,
    d.fecha