# Prueba técnica – Científico de Datos Junior – SLC

Caso práctico con datos ficticios de SAP B1 de agosto de 2026 (ventas e inventario).
Todos los montos están en quetzales (GTQ) y el período es del 1 al 21 de agosto de 2026.

## Qué hay en este repositorio

| Entregable | Archivo |
|---|---|
| Consulta de la Parte A1 (SQL Server) | `ventas.sql` |
| Reproducción de A1 en Python | `scripts/ventas.py` |
| Respuestas numéricas de la Parte A | `respuestas_A.csv` (lo genera `scripts/respuestas_A.py`) |
| Parte B – análisis para el negocio | `notebooks/analisis_para_el_negocio.ipynb` |
| Resumen ejecutivo de una página | `resumen_ejecutivo.pdf` (fuente en `documentos/`) |
| Parte C – modelo predictivo | `notebooks/modelo_predictivo_de_quiebre.ipynb` |
| Predicciones de la Parte C | `predicciones.csv` |
| Uso de inteligencia artificial | `USO_IA.md` |
| Librerías | `requirements.txt` |

Otras carpetas:

- `datos/`: los archivos entregados con la prueba (parquet y CSV).
- `models/`: proyecto dbt sobre DuckDB. `staging` lee los archivos, `intermedio` limpia y
  `final` deja las tablas que usan los análisis.
- `analyses/`: las consultas de dbt que responden cada pregunta de las Partes A y B.
- `notebooks/exploracion_de_tablas.ipynb`: exploración inicial de los datos, de donde salen
  los hallazgos de calidad.
- `documentos/`: fuente LaTeX del resumen ejecutivo. Ver `documentos/LEEME.md`.

## Cómo ejecutar

Todo se ejecuta desde la carpeta del proyecto (donde está `dbt_project.yml`).

```bash
# 1. Instalar las librerias
pip install -r requirements.txt

# 2. Construir las tablas con dbt (crea prueba_tecnica_cd.duckdb)
dbt build --profiles-dir .

# 3. Parte A: reproduccion en Python y archivo de respuestas
python scripts/ventas.py
python scripts/respuestas_A.py
```

Después se ejecutan los dos notebooks de principio a fin (*Run All*):

4. `notebooks/analisis_para_el_negocio.ipynb` (Parte B). Su sección 7 escribe las cifras y
   los datos de las gráficas del resumen en `documentos/generado/`.
5. `notebooks/modelo_predictivo_de_quiebre.ipynb` (Parte C). Escribe `predicciones.csv`.

El resumen ejecutivo se compila con LuaLaTeX desde `documentos/`
(`latexmk resumen_ejecutivo.tex`) y el PDF se copia a la raíz. Solo hace falta si cambian los
números o el texto; el PDF ya compilado está en el repositorio.

Notas:

- La base `prueba_tecnica_cd.duckdb` no se guarda en Git; el paso 2 la crea.
- Los notebooks abren la base en modo de solo lectura. Si dbt u otro notebook la tiene
  abierta, hay que cerrarlo antes.
- `matplotlib` es opcional: si no está o falla, el notebook de la Parte B se ejecuta sin
  gráficas y el resto no cambia.

## Supuestos

**Venta neta (Parte A)**

1. Solo cuentan los documentos con `Canceled = 'N'`.
2. Las facturas en USD se convierten con el tipo de cambio del documento (`LineTotal * DocRate`).
   El costo (`StockValue`) ya viene en GTQ y no se convierte.
3. Las notas de crédito se restan en el mes en que se emiten, aunque la factura original sea
   anterior a agosto. Quedan marcadas en la columna `factura_anterior_al_periodo`.
4. El canal de una venta es el de su ubicación. Si la línea no trae ubicación, se usa el canal
   de la bodega solo cuando la bodega tiene un único canal; si no, queda sin canal.
5. Las líneas sin `ItemCode`, sin SKU o sin canal no se eliminan: cuentan en la venta total y
   se muestran aparte donde hace falta.
6. No hay notas de débito en los datos (`DocSubType` solo trae `'--'`). `ventas.sql` las
   contempla igualmente, en positivo.

**Inventario**

7. El stock "al corte" es el de la última foto (21 de agosto).
8. El inventario no guarda filas en cero: un SKU sin fila en un día en que su bodega sí
   reportó se considera agotado. Si la bodega completa no reportó, se considera sin dato.
9. Disponible = existencias − comprometido (mínimo cero).

**Análisis para el negocio (Parte B)**

10. "Pronto" es una cobertura de 7 días o menos, porque B5 pide acciones para la próxima semana.
11. El ritmo de venta usa los 21 días calendario y solo facturas.
12. El riesgo de quiebre se calcula para combinaciones con al menos 3 días con venta. Los
    pedidos grandes y aislados (uno o dos días) no tienen un ritmo diario con sentido.
13. Productos vitales: clasificación ABC por venta neta con cortes de 80% y 95%.
14. Dinero detenido: SKU con existencias al corte y cero unidades facturadas en ninguna bodega
    durante el período, valorado al costo.
15. Rentabilidad: utilidad bruta (venta neta menos costo). Los parámetros están en la sección
    `vars` de `dbt_project.yml`.

**Modelo predictivo (Parte C)**

16. Las variables usan solo información hasta el 21 de agosto (el notebook lo comprueba).
17. La validación es cruzada, estratificada y agrupada por SKU, porque todas las etiquetas son
    de la misma semana y un mismo SKU aparece en varias bodegas.
18. El umbral de alerta es el que minimiza el costo (Q 1,500 por quiebre no alertado y Q 150
    por alerta falsa) sobre las predicciones fuera de muestra.

## Problemas de calidad encontrados

| # | Problema | Dónde | Efecto | Cómo se trató |
|---|---|---|---|---|
| 1 | Documentos cancelados registrados dos veces: 25 con `Canceled = 'Y'` y 25 con `'C'`, con líneas idénticas | `oinv` | Inflan la venta si se cuentan | Se excluyen los 50 |
| 2 | 224 líneas de facturas en USD mezcladas con las de GTQ | `oinv`, `inv1` | Su monto está en dólares; subestima la venta | `LineTotal * DocRate` |
| 3 | 10 `ItemCode` repetidos en el catálogo (una fila con segmento real y otra `SIN SEGMENTO`) | `oitm` | El cruce duplica líneas: la venta neta sube Q 68.2 millones | Una fila por `ItemCode` |
| 4 | El SKU (`InvntryUom`) trae rellenos: `(en blanco)`, `N/A`, `NULL`, vacío | `oitm` | SKU falsos que agrupan productos distintos | Se convierten en nulo |
| 5 | Notas de crédito de facturas anteriores a agosto (70 líneas, Q 2.3 millones) | `rin1` | Restan venta de agosto sin su venta original | Se restan y se marcan |
| 6 | Líneas sin `ItemCode` ni bodega, con costo cero | `inv1`, `rin1` | No se pueden asignar a producto ni canal | Cuentan en el total; en B4 van como "sin grupo" |
| 7 | Líneas sin ubicación (`U_Ubicacion` nulo) | `inv1`, `rin1` | No tienen canal directo | Canal de la bodega si es único |
| 8 | 246 filas repiten la llave fecha + bodega + ubicación + SKU | `inventario_regional` | No son copias: es el mismo SKU bajo dos grupos (regular y promocional) | Se consolidan sumando |
| 9 | `GT1CEDI` no tiene foto de inventario del 15 al 17 de agosto | `inventario_regional` | Parece que el inventario cae y vuelve | Esos días son "sin dato", no "sin existencias" |
| 10 | 447 filas de inventario sin costo y 89 sin SKU | `inventario_regional` | Subestiman el valor; las sin SKU no cruzan con ventas | Costo como cero; las sin SKU quedan fuera de los análisis por SKU |
| 11 | El canal no usa la misma lista en `owhs`, `obin` e inventario; hay canales vacíos y un canal `OTROS` que solo aparece del 1 al 6 de agosto | varias | El canal del inventario no es comparable con el de ventas | El canal de ventas sale siempre de `obin` |
| 12 | Miles de líneas de factura con monto entre Q 0 y Q 1 y costo real | `inv1` | Márgenes absurdos si se tratan como ventas | Se marcan como precio simbólico en B4 |
| 13 | Teléfonos facturados a menos del 10% de su costo (línea mayor a Q 1) | `inv1` | Pérdida que no capta el filtro anterior | Se reporta aparte en B4 |
| 14 | Líneas con venta y costo cero (servicios, repuestos) | `inv1` | Margen de 100% que no es real | Marcadas como no confiables en B4 |
| 15 | Textos que solo cambian por mayúsculas (`Partes`/`PARTES`, `N/A`/`n/a`) | `oitm` | Categorías partidas en dos | No afectan los cálculos entregados |
| 16 | Filas de inventario donde lo comprometido supera a las existencias | `inventario_regional` | Disponible negativo | Disponible mínimo cero |

El detalle y la evidencia de cada punto están en `notebooks/exploracion_de_tablas.ipynb` y en
las consultas de `analyses/sql_y_calidad_de_datos/`.
