# Uso de inteligencia artificial

> **Nota para mí antes de entregar:** 
## Herramientas

| Herramienta | Para qué la usé |
|---|---|
| ChatGPT | Estructurar mejor el SQL del cuaderno de exploración que busca columnas con los mismos valores aunque tengan distinto nombre, y las posibles llaves de cada tabla (combinaciones de hasta 4 columnas). |
| Claude (Anthropic) | Parte B, Parte C, empaquetado de la Parte A y documentación. Detalle abajo. |

## En qué partes usé Claude

**Parte A.** Los modelos de dbt (`models/`) y los análisis (`analyses/sql_y_calidad_de_datos/`)
son míos. Con Claude:

- traduje el modelo `ventas_netas` a SQL Server (`ventas.sql`);
- escribí la reproducción en pandas (`scripts/ventas.py`) y la comprobación contra dbt;
- generé `respuestas_A.csv` a partir de mis análisis (`scripts/respuestas_A.py`).

**Parte B.** Los modelos de dbt (`b1_riesgo_de_quiebre`, `b2_productos_vitales`,
`fct_inventario_detenido`, `fct_rentabilidad`), sus parámetros y los análisis de
`analyses/analisis_para_el_negocio/` hice el resumen ejecutivo en LaTeX (`documentos/resumen_ejecutivo.tex`) son míos. Con Claude:

- armé el cuaderno `notebooks/analisis_para_el_negocio.ipynb`: la explicación del SQL bloque por
  bloque, las pruebas de sensibilidad, el remuestreo de márgenes y la tabla de trazabilidad;
-  Hice el mecanismo por el que el cuaderno escribe las cifras y las gráficas que lee el 

**Parte C.** El cuaderno `notebooks/modelo_predictivo_de_quiebre.ipynb` (variables, validación,
modelos, umbral y `predicciones.csv`) lo construí con Claude.

**Documentación.** Borrador del `README.md`, de `requirements.txt` y de este archivo.

## Hallazgos que salieron de la IA

Debo verificarlos por mi cuenta antes de entregar y dejar aquí solo los que comprobé:

- Las ventas bajo costo de telefonía a distribuidores mezclan dos casos: unidades facturadas a
  menos del 10% del costo y ventas con descuento leve.
- El filtro de "al menos 3 días con venta" deja fuera cerca de la mitad de lo facturado
  (pedidos grandes de un solo día).
- Las filas repetidas del inventario no son copias exactas: es el mismo SKU bajo dos grupos de
  artículo (regular y promocional).

## Qué corregí o cambié de lo que me propuso

- Reescribí varios textos del cuaderno de la Parte B que no reflejaban cómo lo explico yo.
- El cuaderno se cerraba al graficar en mi computadora; se cambió para que funcione sin
  `matplotlib`.
- *(Completar: decisiones del modelo o del análisis que revisé y cambié.)*
