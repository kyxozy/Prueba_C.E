-- Catalogo de productos con una sola fila por ItemCode.
-- Regla 1: cuando un ItemCode aparece dos veces, se conserva la fila con segmento real
--          y se descarta la que dice 'SIN SEGMENTO'.
-- Regla 2: el SKU esta en InvntryUom (lo indica el LEEME). Los textos que significan
--          "sin dato" se convierten en nulo.
-- Evidencia: cuaderno de exploracion, secciones "Busqueda de posibles llaves",
--            "Productos repetidos" y "Textos que podrian ser un relleno".

WITH numeradas AS (
    SELECT
        *,
        -- Numera las filas de cada ItemCode: la que tiene segmento real queda primero
        ROW_NUMBER() OVER (
            PARTITION BY ItemCode
            ORDER BY CASE WHEN U_Segmento = 'SIN SEGMENTO' THEN 1 ELSE 0 END
        )                                       AS orden,
        COUNT(*) OVER (PARTITION BY ItemCode)   AS veces_en_catalogo
    FROM {{ ref('stg_oitm') }}
)

SELECT
    c.ItemCode,
    CASE
        WHEN c.InvntryUom IS NULL THEN NULL
        WHEN TRIM(c.InvntryUom) = '' THEN NULL
        WHEN UPPER(TRIM(c.InvntryUom)) IN ('(EN BLANCO)', 'N/A', 'NULL') THEN NULL
        ELSE c.InvntryUom
    END                                         AS sku,
    c.ItmsGrpCod,
    g.GrupoArticulo                             AS grupo_articulo,
    c.U_Familia                                 AS familia,
    c.U_SubFamilia                              AS subfamilia,
    c.U_Segmento                                AS segmento,
    CASE
        WHEN c.veces_en_catalogo > 1 THEN TRUE
        ELSE FALSE
    END                                         AS estaba_repetido
FROM numeradas AS c
LEFT JOIN {{ ref('stg_oitb') }} AS g
    ON c.ItmsGrpCod = g.ItmsGrpCod
WHERE c.orden = 1