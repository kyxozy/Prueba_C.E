SELECT

    CAST(DataMartDate AS DATE) AS fecha,
    CodigoAlmacen AS bodega,
    Ubicacion AS ubicacion,
    SKU AS sku,
    MAX(Canal) AS canal,
    ARG_MAX(GrupoArticulo, sum_Stock) AS grupo_articulo,
    SUM(sum_Stock) AS existencias,
    SUM(sum_Comprometido) AS comprometido,
    SUM(sum_Pedido) AS pedido,
    SUM(sum_CostoTotal) AS costo_gtq,
    COUNT(*) AS filas_de_origen,
    COUNT(DISTINCT GrupoArticulo) AS grupos_de_origen

FROM {{ ref('stg_inventario_regional') }}

GROUP BY
    CAST(DataMartDate AS DATE),
    CodigoAlmacen,
    Ubicacion,
    SKU