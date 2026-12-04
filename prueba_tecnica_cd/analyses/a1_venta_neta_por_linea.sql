-- Pregunta A1: comprobacion del modelo ventas_netas.
-- Debe tener una fila por linea de documento.

WITH resumen AS (
    SELECT
        tipo_documento,
        DocEntry,
        LineNum,
        venta_neta_gtq
    FROM {{ ref('ventas_netas') }}
)

SELECT
    tipo_documento,
    COUNT(*) AS lineas,
    COUNT(DISTINCT (DocEntry, LineNum)) AS combinaciones_unicas,
    COUNT(*) - COUNT(DISTINCT (DocEntry, LineNum)) AS lineas_repetidas,
    ROUND(SUM(venta_neta_gtq), 2) AS venta_neta_gtq
FROM resumen
GROUP BY tipo_documento
ORDER BY tipo_documento