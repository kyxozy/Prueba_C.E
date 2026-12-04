SELECT
    WhsCode,
    MIN(Canal) AS canal_unico
FROM {{ ref('stg_obin') }}
WHERE Canal IS NOT NULL
  AND TRIM(Canal) <> ''
GROUP BY WhsCode
HAVING COUNT(DISTINCT Canal) = 1