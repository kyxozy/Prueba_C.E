"""Parte A - Genera respuestas_A.csv a partir de los modelos de dbt.

Cada respuesta se calcula con SQL sobre la base DuckDB que construye 'dbt run',
de modo que ningun numero del archivo se escribe a mano. Las consultas son las
mismas de la carpeta analyses/sql_y_calidad_de_datos/, reducidas a un numero.

Uso (desde la carpeta del proyecto, despues de 'dbt run'):
    python scripts/respuestas_A.py
"""
import csv
import os
from pathlib import Path

import duckdb

RAIZ = Path(__file__).resolve().parent.parent
os.chdir(RAIZ)  # las vistas de dbt leen los datos con la ruta relativa datos/
conexion = duckdb.connect(str(RAIZ / "prueba_tecnica_cd.duckdb"), read_only=True)


def numero(sql):
    """Ejecuta una consulta que devuelve un solo valor."""
    return conexion.execute(sql).fetchone()[0]


def dinero(valor):
    """Monto con dos decimales, sin separador de miles."""
    return f"{valor:.2f}"


# --- A1 y A2: venta neta ------------------------------------------------------
lineas = numero("SELECT COUNT(*) FROM ventas_netas")
venta_neta = numero("SELECT SUM(venta_neta_gtq) FROM ventas_netas")
facturas = numero("SELECT SUM(venta_neta_gtq) FROM ventas_netas WHERE tipo_documento = 'factura'")
notas = numero("SELECT SUM(venta_neta_gtq) FROM ventas_netas WHERE tipo_documento = 'nota_credito'")

# --- A3: documentos que no se cuentan -----------------------------------------
no_se_cuentan = numero("SELECT COUNT(*) FROM int_facturas WHERE NOT se_cuenta")
cancelados_y = numero("SELECT COUNT(*) FROM int_facturas WHERE Canceled = 'Y'")
cancelados_c = numero("SELECT COUNT(*) FROM int_facturas WHERE Canceled = 'C'")

# --- A4: lineas que necesitan conversion de moneda ----------------------------
lineas_usd = numero("SELECT COUNT(*) FROM int_lineas_factura WHERE se_cuenta AND necesita_conversion")
monto_usd = numero("SELECT SUM(venta_moneda_documento) FROM int_lineas_factura WHERE se_cuenta AND necesita_conversion")
monto_gtq = numero("SELECT SUM(venta_gtq) FROM int_lineas_factura WHERE se_cuenta AND necesita_conversion")
tipo_de_cambio = numero("SELECT MAX(DocRate) FROM int_lineas_factura WHERE necesita_conversion")

# --- A5: filas de inventario que sobran ---------------------------------------
filas_origen = numero("SELECT COUNT(*) FROM stg_inventario_regional")
filas_unicas = numero("SELECT COUNT(*) FROM int_inventario")
copias_exactas = filas_origen - numero("SELECT COUNT(*) FROM (SELECT DISTINCT * FROM stg_inventario_regional)")

# --- A6: inventario no confiable ----------------------------------------------
dias_sin_foto = conexion.execute("""
    SELECT bodega, STRING_AGG(STRFTIME(fecha, '%d'), ', ' ORDER BY fecha)
    FROM int_inventario_dias
    WHERE situacion = 'sin foto en medio del periodo'
    GROUP BY bodega
""").fetchall()
n_dias_sin_foto = numero("SELECT COUNT(*) FROM int_inventario_dias WHERE situacion = 'sin foto en medio del periodo'")
filas_sin_costo = numero("SELECT COUNT(*) FROM stg_inventario_regional WHERE sum_CostoTotal IS NULL")
filas_sin_sku = numero("SELECT COUNT(*) FROM stg_inventario_regional WHERE SKU IS NULL")

# --- A7: notas de credito de facturas anteriores a agosto ---------------------
monto_anterior = numero(
    "SELECT SUM(devolucion_gtq) FROM int_lineas_nota_credito WHERE se_cuenta AND factura_anterior_al_periodo")
lineas_anterior = numero(
    "SELECT COUNT(*) FROM int_lineas_nota_credito WHERE se_cuenta AND factura_anterior_al_periodo")
notas_anterior = numero(
    "SELECT COUNT(DISTINCT DocEntry) FROM int_lineas_nota_credito WHERE se_cuenta AND factura_anterior_al_periodo")

# --- A8: efecto de cruzar con el catalogo sin revisar -------------------------
venta_sin_revisar, lineas_sin_revisar = conexion.execute("""
    WITH lineas AS (
        SELECT ItemCode, venta_gtq AS monto FROM int_lineas_factura WHERE se_cuenta
        UNION ALL
        SELECT ItemCode, -devolucion_gtq AS monto FROM int_lineas_nota_credito WHERE se_cuenta
    )
    SELECT SUM(l.monto), COUNT(*)
    FROM lineas AS l
    LEFT JOIN stg_oitm AS c ON l.ItemCode = c.ItemCode
""").fetchone()
codigos_repetidos = numero("SELECT COUNT(*) FROM (SELECT ItemCode FROM stg_oitm GROUP BY 1 HAVING COUNT(*) > 1)")

sin_foto_texto = "; ".join(f"{bodega} los dias {dias} de agosto" for bodega, dias in dias_sin_foto)

respuestas = [
    ("A1", lineas,
     f"Lineas de documento que devuelve ventas.sql: facturas en positivo y notas de credito en negativo, "
     f"del 1 al 21 de agosto. No hay notas de debito en los datos (DocSubType solo trae '--'). "
     f"scripts/ventas.py reproduce la consulta en pandas y da las mismas {lineas} lineas."),
    ("A2", dinero(venta_neta),
     f"Facturas {dinero(facturas)} mas notas de credito {dinero(notas)}. Incluye: documentos con Canceled = 'N', "
     f"facturas en USD convertidas con DocRate, y todas las notas de credito emitidas en el periodo. "
     f"Excluye: los {no_se_cuentan} documentos cancelados y sus copias (A3)."),
    ("A3", no_se_cuentan,
     f"Documentos de OINV con Canceled distinto de 'N': {cancelados_y} con 'Y' y {cancelados_c} con 'C'. "
     f"Los 'C' son copia exacta de los 'Y' (mismas lineas y montos, otra numeracion): son el documento "
     f"cancelado y su documento de cancelacion. Ninguno es venta."),
    ("A4", lineas_usd,
     f"Lineas de facturas en USD (DocCur = 'USD') que cuentan como venta. Su LineTotal esta en dolares: "
     f"suman {dinero(monto_usd)} USD y deben multiplicarse por DocRate ({tipo_de_cambio}). "
     f"Monto correcto: {dinero(monto_gtq)} GTQ. El costo (StockValue) ya esta en GTQ y no se convierte."),
    ("A4_monto_gtq", dinero(monto_gtq),
     "Monto correcto en GTQ de las lineas de A4 (LineTotal * DocRate)."),
    ("A5", filas_origen - filas_unicas,
     f"Filas que repiten la llave fecha + bodega + ubicacion + SKU: {filas_origen} filas menos {filas_unicas} "
     f"combinaciones unicas. No son copias exactas (hay {copias_exactas} filas identicas): es el mismo SKU "
     f"registrado bajo dos grupos de articulo (regular y promocional). Criterio: no se descarta existencia; "
     f"se consolidan en una fila sumando stock y costo, y se conserva el grupo de la fila con mas stock."),
    ("A6", n_dias_sin_foto,
     f"Dias-bodega sin foto de inventario en medio del periodo: {sin_foto_texto}. Como el inventario no guarda "
     f"filas en cero, esos dias parecen 'sin existencias' y no lo son: se tratan como sin dato (se usa el ultimo "
     f"stock conocido) y el stock al corte se toma del dia 21, que si esta completo. Ademas hay "
     f"{filas_sin_costo} filas sin costo y {filas_sin_sku} filas sin SKU."),
    ("A7", dinero(monto_anterior),
     f"{lineas_anterior} lineas en {notas_anterior} notas de credito cuyo BaseEntry es menor que la primera "
     f"factura de agosto. Si se restan de la venta de agosto: una nota de credito reduce la venta del mes en "
     f"que se emite, no la del mes de la factura original. Se dejan marcadas para poder reportarlas aparte."),
    ("A8", dinero(round(venta_sin_revisar, 2) - round(venta_neta, 2)),
     f"La venta neta sube de {dinero(venta_neta)} a {dinero(venta_sin_revisar)} GTQ porque OITM tiene "
     f"{codigos_repetidos} ItemCode repetidos: al cruzar, cada linea de esos productos se duplica "
     f"({lineas_sin_revisar - lineas} lineas de mas). Se corrige dejando una fila por ItemCode."),
]

with open(RAIZ / "respuestas_A.csv", "w", newline="", encoding="utf-8") as archivo:
    escritor = csv.writer(archivo)
    escritor.writerow(["pregunta", "respuesta", "explicacion"])
    escritor.writerows(respuestas)

conexion.close()
for pregunta, respuesta, _ in respuestas:
    print(f"{pregunta:14s} {respuesta}")
print("\nArchivo escrito: respuestas_A.csv")

