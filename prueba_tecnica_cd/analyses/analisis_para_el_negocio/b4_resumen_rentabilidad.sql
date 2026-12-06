SELECT
    CASE
        WHEN motivo_no_confiable = '' THEN 'confiable'
        ELSE 'no confiable'
    END AS resultado,

    COUNT(*) AS combinaciones,
    SUM(lineas) AS lineas,
    ROUND(SUM(venta_neta_gtq), 2) AS venta_neta_gtq,
    ROUND(SUM(utilidad_gtq), 2) AS utilidad_gtq,
    ROUND(
        100.0 * SUM(utilidad_gtq) /
        NULLIF(SUM(venta_neta_gtq), 0),
        2
    ) AS margen_pct

FROM {{ ref('fct_rentabilidad') }}

GROUP BY resultado
ORDER BY resultado
