-- Pregunta A4: cuantas lineas de factura necesitan un ajuste y cual es su monto en GTQ

SELECT
    DocCur,
    DocRate,
    COUNT(*)                                AS lineas,
    ROUND(SUM(venta_moneda_documento), 2)   AS monto_sin_ajustar,
    ROUND(SUM(venta_gtq), 2)                AS monto_correcto_gtq
FROM {{ ref('int_lineas_factura') }}
WHERE se_cuenta = TRUE
  AND necesita_conversion = TRUE
GROUP BY 1, 2