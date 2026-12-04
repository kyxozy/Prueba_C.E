SELECT
    factura_anterior_al_periodo,
    COUNT(*)                            AS lineas,
    COUNT(DISTINCT DocEntry)            AS notas_de_credito,
    MIN(factura_origen)                 AS menor_factura_origen,
    MAX(factura_origen)                 AS mayor_factura_origen,
    ROUND(SUM(devolucion_gtq), 2)       AS monto_gtq
FROM {{ ref('int_lineas_nota_credito') }}
WHERE se_cuenta
GROUP BY 1
ORDER BY 1