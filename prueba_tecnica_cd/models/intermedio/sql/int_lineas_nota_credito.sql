-- Lineas de notas de credito, con una marca que indica si la factura que las origina
-- esta dentro de los datos o es anterior al periodo.
-- El número de factura funciona como un contador
-- Todas las notas de credito vienen en quetzales.
SELECT
    r.DocEntry,
    r.LineNum,
    CAST(o.DocDate AS DATE)     AS fecha,
    r.ItemCode,
    r.WhsCode,
    r.U_Ubicacion,
    r.Quantity                  AS cantidad,
    r.LineTotal                 AS devolucion_gtq,
    r.StockValue                AS costo_gtq,
    r.BaseEntry                 AS factura_origen,
    CASE
        WHEN f.DocEntry IS NULL THEN TRUE
        ELSE FALSE
    END                         AS factura_anterior_al_periodo,
    CASE
        WHEN o.Canceled = 'N' THEN TRUE
        ELSE FALSE
    END                         AS se_cuenta
FROM {{ ref('stg_rin1') }} AS r
JOIN {{ ref('stg_orin') }} AS o
    ON r.DocEntry = o.DocEntry
LEFT JOIN {{ ref('int_facturas') }} AS f
    ON r.BaseEntry = f.DocEntry