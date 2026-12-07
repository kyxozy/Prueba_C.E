/* =============================================================================
   Parte A1 - Venta neta de agosto por linea de documento          (SQL Server)

   Devuelve una fila por linea de documento del 1 al 21 de agosto de 2026:
     - facturas y notas de debito en positivo (ambas viven en OINV/INV1)
     - notas de credito en negativo (ORIN/RIN1)
   con SKU, grupo de articulo, bodega, canal y ubicacion. Montos en GTQ.

   Es la misma logica del modelo dbt models/final/ventas_netas.sql (que corre en
   DuckDB) escrita en T-SQL. Los nombres de tabla son los de SAP Business One.

   Reglas aplicadas (cada una se justifica en el README):
     1. Solo documentos con Canceled = 'N'. Los 'Y' (documento cancelado) y los
        'C' (documento de cancelacion) son copia uno del otro y no son venta.
     2. Las facturas en USD se llevan a GTQ con el tipo de cambio del documento
        (LineTotal * DocRate). El costo (StockValue) ya esta en GTQ.
     3. El SKU es OITM.InvntryUom. El catalogo trae ItemCode repetidos, asi que
        se deja una sola fila por ItemCode antes de cruzar (si no, las lineas
        se duplican).
     4. El canal es el de la ubicacion (OBIN.Canal). Si la linea no trae
        ubicacion, se usa el canal de la bodega solo cuando la bodega tiene un
        unico canal en OBIN.
     5. Las notas de credito se restan en el mes en que se emiten, aunque la
        factura original sea anterior a agosto. Se marcan en una columna.
   ============================================================================= */

WITH catalogo AS (
    -- Una sola fila por ItemCode: primero la que tiene segmento real
    SELECT
        ItemCode,
        sku,
        ItmsGrpCod
    FROM (
        SELECT
            ItemCode,
            CASE
                WHEN InvntryUom IS NULL THEN NULL
                WHEN LTRIM(RTRIM(InvntryUom)) = '' THEN NULL
                WHEN UPPER(LTRIM(RTRIM(InvntryUom))) IN ('(EN BLANCO)', 'N/A', 'NULL') THEN NULL
                ELSE InvntryUom
            END AS sku,
            ItmsGrpCod,
            ROW_NUMBER() OVER (
                PARTITION BY ItemCode
                ORDER BY CASE WHEN U_Segmento = 'SIN SEGMENTO' THEN 1 ELSE 0 END
            ) AS orden
        FROM dbo.OITM
    ) AS numeradas
    WHERE orden = 1
),

canal_de_bodega AS (
    -- Bodegas cuyas ubicaciones tienen un unico canal
    SELECT
        WhsCode,
        MIN(Canal) AS canal_unico
    FROM dbo.OBIN
    WHERE Canal IS NOT NULL
      AND LTRIM(RTRIM(Canal)) <> ''
    GROUP BY WhsCode
    HAVING COUNT(DISTINCT Canal) = 1
),

lineas AS (
    -- Facturas y notas de debito: en positivo, convertidas a GTQ
    SELECT
        CASE WHEN f.DocSubType = 'DN' THEN 'nota_debito' ELSE 'factura' END AS tipo_documento,
        l.DocEntry,
        l.LineNum,
        CAST(f.DocDate AS date)          AS fecha,
        l.ItemCode,
        l.WhsCode,
        l.U_Ubicacion,
        l.Quantity                       AS cantidad,
        l.LineTotal * f.DocRate          AS venta_neta_gtq,
        l.StockValue                     AS costo_gtq,
        CAST(0 AS bit)                   AS factura_anterior_al_periodo
    FROM dbo.INV1 AS l
    INNER JOIN dbo.OINV AS f
        ON l.DocEntry = f.DocEntry
    WHERE f.Canceled = 'N'

    UNION ALL

    -- Notas de credito: en negativo. Todas vienen en GTQ.
    SELECT
        'nota_credito'                   AS tipo_documento,
        r.DocEntry,
        r.LineNum,
        CAST(o.DocDate AS date)          AS fecha,
        r.ItemCode,
        r.WhsCode,
        r.U_Ubicacion,
        -r.Quantity                      AS cantidad,
        -r.LineTotal                     AS venta_neta_gtq,
        -r.StockValue                    AS costo_gtq,
        -- 1 si la factura que origina la devolucion no esta en OINV (es anterior a agosto)
        CASE WHEN origen.DocEntry IS NULL THEN CAST(1 AS bit) ELSE CAST(0 AS bit) END
                                         AS factura_anterior_al_periodo
    FROM dbo.RIN1 AS r
    INNER JOIN dbo.ORIN AS o
        ON r.DocEntry = o.DocEntry
    LEFT JOIN dbo.OINV AS origen
        ON r.BaseEntry = origen.DocEntry
    WHERE o.Canceled = 'N'
)

SELECT
    l.tipo_documento,
    l.DocEntry,
    l.LineNum,
    l.fecha,
    l.ItemCode,
    c.sku,
    g.GrupoArticulo                                          AS grupo_articulo,
    l.WhsCode                                                AS bodega,
    b.WhsName                                                AS nombre_bodega,
    u.Ubicacion                                              AS ubicacion,
    COALESCE(NULLIF(LTRIM(RTRIM(u.Canal)), ''), cb.canal_unico) AS canal,
    l.cantidad,
    l.venta_neta_gtq,
    l.costo_gtq,
    l.factura_anterior_al_periodo
FROM lineas AS l
LEFT JOIN catalogo AS c
    ON l.ItemCode = c.ItemCode
LEFT JOIN dbo.OITB AS g
    ON c.ItmsGrpCod = g.ItmsGrpCod
LEFT JOIN dbo.OWHS AS b
    ON l.WhsCode = b.WhsCode
LEFT JOIN dbo.OBIN AS u
    ON l.U_Ubicacion = u.AbsEntry
LEFT JOIN canal_de_bodega AS cb
    ON l.WhsCode = cb.WhsCode
WHERE l.fecha >= '20260801'
  AND l.fecha <= '20260821'
ORDER BY
    l.tipo_documento,
    l.DocEntry,
    l.LineNum;
