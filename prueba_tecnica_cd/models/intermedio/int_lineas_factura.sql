-- Lineas de factura con los montos llevados a quetzales.
-- Regla: la venta se multiplica por el tipo de cambio del documento (DocRate).
--        El costo (StockValue) NO se multiplica porque ya esta en quetzales.

SELECT
    l.DocEntry,
    l.LineNum,
    f.fecha,
    l.ItemCode,
    l.WhsCode,
    l.U_Ubicacion,
    l.Quantity                                AS cantidad,
    f.DocCur, 
    f.DocRate,
    l.LineTotal                               AS venta_moneda_documento,
    l.LineTotal * (f.DocRate)                 AS venta_gtq,
    l.StockValue                              AS costo_gtq,
    (l.LineTotal * f.DocRate) - l.StockValue  AS utilidad_gtq,
    CASE
        WHEN f.DocCur <> 'QTZ' THEN TRUE
        ELSE FALSE
    END                                     AS necesita_conversion,
    f.se_cuenta
FROM {{ ref('stg_inv1') }} AS l
JOIN {{ ref('int_facturas') }} AS f
    ON l.DocEntry = f.DocEntry