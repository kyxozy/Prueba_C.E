"""Parte A1 - Reproduccion en Python (pandas) de la consulta ventas.sql.

Lee los parquet de la carpeta datos/, aplica las mismas reglas que ventas.sql y
devuelve la venta neta por linea de documento. Si la base de dbt existe, compara
el resultado contra la tabla ventas_netas para comprobar que coinciden.

Uso (desde la carpeta del proyecto):
    python scripts/ventas.py
"""
from pathlib import Path

import pandas as pd

RAIZ = Path(__file__).resolve().parent.parent
DATOS = RAIZ / "datos"
INICIO = pd.Timestamp("2026-08-01")
FIN = pd.Timestamp("2026-08-21")


def leer(nombre):
    """Lee una tabla de la carpeta datos/."""
    return pd.read_parquet(DATOS / f"{nombre}.parquet")


def catalogo_sin_repetidos():
    """Una sola fila por ItemCode: primero la que tiene segmento real."""
    oitm = leer("oitm").copy()
    oitm["sin_segmento"] = (oitm["U_Segmento"] == "SIN SEGMENTO").astype(int)
    # sort estable: dentro de cada ItemCode queda primero la fila con segmento
    oitm = oitm.sort_values(["ItemCode", "sin_segmento"], kind="stable").drop_duplicates("ItemCode")
    limpio = oitm["InvntryUom"].str.strip().str.upper()
    es_relleno = oitm["InvntryUom"].isna() | limpio.isin(["", "(EN BLANCO)", "N/A", "NULL"])
    oitm["sku"] = oitm["InvntryUom"].where(~es_relleno)
    grupos = leer("oitb").rename(columns={"GrupoArticulo": "grupo_articulo"})
    return oitm.merge(grupos, on="ItmsGrpCod", how="left")[["ItemCode", "sku", "grupo_articulo"]]


def canal_unico_por_bodega(obin):
    """Bodegas cuyas ubicaciones tienen un unico canal."""
    con_canal = obin[obin["Canal"].notna() & (obin["Canal"].str.strip() != "")]
    canales = con_canal.groupby("WhsCode")["Canal"].agg(["nunique", "min"])
    return canales.loc[canales["nunique"] == 1, "min"].rename("canal_unico").reset_index()


def venta_neta_por_linea():
    """Facturas en positivo y notas de credito en negativo, en GTQ."""
    oinv, inv1 = leer("oinv"), leer("inv1")
    orin, rin1 = leer("orin"), leer("rin1")
    obin, owhs = leer("obin"), leer("owhs")

    # Facturas (y notas de debito): solo documentos no cancelados, convertidas a GTQ
    facturas = inv1.merge(oinv, on="DocEntry", how="inner")
    facturas = facturas[facturas["Canceled"] == "N"]
    lineas_factura = pd.DataFrame({
        "tipo_documento": facturas["DocSubType"].map(lambda t: "nota_debito" if t == "DN" else "factura"),
        "DocEntry": facturas["DocEntry"],
        "LineNum": facturas["LineNum"],
        "fecha": pd.to_datetime(facturas["DocDate"]).dt.normalize(),
        "ItemCode": facturas["ItemCode"],
        "WhsCode": facturas["WhsCode"],
        "U_Ubicacion": facturas["U_Ubicacion"],
        "cantidad": facturas["Quantity"],
        "venta_neta_gtq": facturas["LineTotal"] * facturas["DocRate"],
        "costo_gtq": facturas["StockValue"],
        "factura_anterior_al_periodo": False,
    })

    # Notas de credito: en negativo; se marca si su factura de origen no esta en los datos
    notas = rin1.merge(orin, on="DocEntry", how="inner")
    notas = notas[notas["Canceled"] == "N"]
    lineas_nota = pd.DataFrame({
        "tipo_documento": "nota_credito",
        "DocEntry": notas["DocEntry"],
        "LineNum": notas["LineNum"],
        "fecha": pd.to_datetime(notas["DocDate"]).dt.normalize(),
        "ItemCode": notas["ItemCode"],
        "WhsCode": notas["WhsCode"],
        "U_Ubicacion": notas["U_Ubicacion"],
        "cantidad": -notas["Quantity"],
        "venta_neta_gtq": -notas["LineTotal"],
        "costo_gtq": -notas["StockValue"],
        "factura_anterior_al_periodo": ~notas["BaseEntry"].isin(oinv["DocEntry"]),
    })

    lineas = pd.concat([lineas_factura, lineas_nota], ignore_index=True)
    lineas = lineas[(lineas["fecha"] >= INICIO) & (lineas["fecha"] <= FIN)]

    # Cruces: catalogo sin repetidos, bodega, ubicacion y canal
    lineas = lineas.merge(catalogo_sin_repetidos(), on="ItemCode", how="left")
    lineas = lineas.merge(owhs[["WhsCode", "WhsName"]], on="WhsCode", how="left")
    ubicaciones = obin[["AbsEntry", "Ubicacion", "Canal"]].rename(columns={"Canal": "canal_de_ubicacion"})
    lineas = lineas.merge(ubicaciones, left_on="U_Ubicacion", right_on="AbsEntry", how="left")
    lineas = lineas.merge(canal_unico_por_bodega(obin), on="WhsCode", how="left")

    canal_ubicacion = lineas["canal_de_ubicacion"].str.strip().replace("", pd.NA)
    lineas["canal"] = canal_ubicacion.fillna(lineas["canal_unico"])

    return lineas.rename(columns={"WhsCode": "bodega", "WhsName": "nombre_bodega", "Ubicacion": "ubicacion"})[[
        "tipo_documento", "DocEntry", "LineNum", "fecha", "ItemCode", "sku", "grupo_articulo",
        "bodega", "nombre_bodega", "ubicacion", "canal", "cantidad", "venta_neta_gtq", "costo_gtq",
        "factura_anterior_al_periodo"]]


if __name__ == "__main__":
    ventas = venta_neta_por_linea()
    resumen = ventas.groupby("tipo_documento").agg(lineas=("DocEntry", "count"), venta_neta_gtq=("venta_neta_gtq", "sum"))
    print(resumen.round(2).to_string())
    print(f"\nLineas: {len(ventas):,}")
    print(f"Venta neta total (GTQ): {ventas['venta_neta_gtq'].sum():,.2f}")

    # Comprobacion contra el modelo de dbt, si la base ya se construyo
    base = RAIZ / "prueba_tecnica_cd.duckdb"
    if base.exists():
        import duckdb
        import os

        os.chdir(RAIZ)
        conexion = duckdb.connect(str(base), read_only=True)
        lineas_dbt, total_dbt = conexion.execute("SELECT COUNT(*), SUM(venta_neta_gtq) FROM ventas_netas").fetchone()
        con_sku_dbt, con_canal_dbt = conexion.execute("SELECT COUNT(sku), COUNT(canal) FROM ventas_netas").fetchone()
        conexion.close()
        print(f"\nModelo dbt ventas_netas: {lineas_dbt:,} lineas, {total_dbt:,.2f} GTQ")
        assert lineas_dbt == len(ventas), "el numero de lineas no coincide con dbt"
        assert abs(total_dbt - ventas["venta_neta_gtq"].sum()) < 0.01, "el total no coincide con dbt"
        assert con_sku_dbt == ventas["sku"].notna().sum(), "las lineas con SKU no coinciden con dbt"
        assert con_canal_dbt == ventas["canal"].notna().sum(), "las lineas con canal no coinciden con dbt"
        print("Coincide con el modelo de dbt: lineas, total, lineas con SKU y lineas con canal.")
