-- Canceled tiene tres valores: N, Y y C.
-- N es el valor normal y tiene casi todos los registros.
-- Y y C son copia exacta una de otra (mismas lineas y mismos montos),
-- por lo que ninguna de las dos se cuenta como venta.

SELECT
    DocEntry,
    CAST(DocDate AS DATE) AS fecha,
    Canceled,
    DocCur,
    DocRate,
    CASE
        WHEN Canceled = 'N' THEN TRUE
        ELSE FALSE
    END AS se_cuenta
FROM {{ ref('stg_oinv') }}