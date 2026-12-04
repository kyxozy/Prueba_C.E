-- Pregunta A2: venta neta total del 1 al 21 de agosto, en GTQ.
-- Se muestra el total con los dos criterios posibles para las notas de credito
-- de facturas anteriores a agosto (ver pregunta A7).

SELECT
    ROUND(
        SUM(CASE
            WHEN tipo_documento = 'factura'
            THEN venta_neta_gtq
        END), 2
    ) AS facturas_gtq,

    ROUND(
        SUM(CASE
            WHEN tipo_documento = 'nota_credito'
            THEN venta_neta_gtq
        END), 2
    ) AS notas_de_credito_gtq,

    ROUND(
        SUM(venta_neta_gtq), 2
    ) AS venta_neta_gtq,

    ROUND(
        SUM(CASE
            WHEN factura_anterior_al_periodo = FALSE
            THEN venta_neta_gtq
        END), 2
    ) AS venta_neta_sin_nc_de_facturas_anteriores

FROM {{ ref('ventas_netas') }}