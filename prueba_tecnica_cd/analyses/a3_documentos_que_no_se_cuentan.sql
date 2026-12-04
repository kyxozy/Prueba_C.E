-- Pregunta A3: cuantos documentos de venta no deberian contarse
-- Respuesta: la suma de las filas donde se_cuenta es falso
SELECT
    Canceled,
    se_cuenta,
    COUNT(*) AS documentos
FROM {{ ref('int_facturas') }}
GROUP BY 1, 2
ORDER BY documentos DESC