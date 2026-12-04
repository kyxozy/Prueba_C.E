-- Pregunta A1: venta neta de agosto por linea de documento.
-- Facturas en positivo y notas de credito en negativo, con SKU, grupo de articulo,
-- bodega, canal y ubicacion.
-- Notas de debito: el LEEME las menciona, pero no existe ninguna en los datos
-- (oinv.DocSubType solo tiene el valor '--').

WITH lineas AS (

    SELECT
        'factura'               AS tipo_documento,
        DocEntry,
        LineNum,
        fecha,
        ItemCode,
        WhsCode,
        U_Ubicacion,
        cantidad,
        venta_gtq               AS venta_neta_gtq,
        costo_gtq,
        FALSE                   AS factura_anterior_al_periodo
    FROM {{ ref('int_lineas_factura') }}
    WHERE se_cuenta

    UNION ALL


    SELECT
        'nota_credito'          AS tipo_documento,
        DocEntry,
        LineNum,
        fecha,
        ItemCode,
        WhsCode,
        U_Ubicacion,
        -cantidad               AS cantidad,
        -devolucion_gtq         AS venta_neta_gtq,
        -costo_gtq              AS costo_gtq,
        factura_anterior_al_periodo
    FROM {{ ref('int_lineas_nota_credito') }}
    WHERE se_cuenta
)

SELECT
    l.tipo_documento,
    l.DocEntry,
    l.LineNum,
    l.fecha,
    l.ItemCode,
    c.sku,
    c.grupo_articulo,
    l.WhsCode                                               AS bodega,
    b.WhsName                                               AS nombre_bodega,
    u.Ubicacion                                             AS ubicacion,
    -- Canal: primero el de la ubicacion; si falta, el canal unico de la bodega
    COALESCE(NULLIF(TRIM(u.Canal), ''), cb.canal_unico)     AS canal,
    CASE
        WHEN NULLIF(TRIM(u.Canal), '') IS NOT NULL THEN 'ubicacion'
        WHEN cb.canal_unico IS NOT NULL THEN 'canal unico de la bodega'
        ELSE 'sin canal'
    END                                                     AS origen_del_canal,
    l.cantidad,
    l.venta_neta_gtq,
    l.costo_gtq,
    l.factura_anterior_al_periodo
FROM lineas AS l
LEFT JOIN {{ ref('int_catalogo') }} AS c
    ON l.ItemCode = c.ItemCode
LEFT JOIN {{ ref('stg_owhs') }} AS b
    ON l.WhsCode = b.WhsCode
LEFT JOIN {{ ref('stg_obin') }} AS u
    ON l.U_Ubicacion = u.AbsEntry
LEFT JOIN {{ ref('int_canal_bodega') }} AS cb
    ON l.WhsCode = cb.WhsCode
WHERE l.fecha BETWEEN DATE '2026-08-01' AND DATE '2026-08-21'