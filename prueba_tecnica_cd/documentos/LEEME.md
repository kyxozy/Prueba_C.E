# Carpeta `documentos`

Contiene el resumen ejecutivo de la Parte B, escrito en LaTeX.

| Archivo | Para qué sirve |
|---|---|
| `resumen_ejecutivo.tex` | Fuente del resumen (una página). No tiene números escritos a mano. |
| `resumen_ejecutivo.pdf` | El entregable ya compilado. |
| `generado/cifras.tex` | Una instrucción de LaTeX por cada número del resumen. **Lo escribe el cuaderno.** |
| `generado/barras_b*.tex` | Los datos de las cuatro gráficas de barras (una instrucción `\barra` por barra). **Los escribe el cuaderno.** |
| `generado/composicion_b3.tex` | La parte del inventario que está detenida, para la barra de composición. **Lo escribe el cuaderno.** |
| `imagenes/logo_slctrade.png` | Logo usado en el encabezado. |
| `.latexmkrc` | Le indica a `latexmk` (y por tanto a LaTeX Workshop) que compile con LuaLaTeX. |

## Cómo actualizar el PDF

1. `dbt run` en la raíz del proyecto.
2. Ejecutar completo `notebooks/analisis_para_el_negocio.ipynb` (su sección 7 reescribe la carpeta `generado/`).
3. Abrir `resumen_ejecutivo.tex` en VS Code y compilar con LaTeX Workshop
   (o, desde esta carpeta, `latexmk resumen_ejecutivo.tex`).

## Cómo rastrear un número

Cada cifra del PDF es una instrucción como `\BunoRiesgoTotal`. En `generado/cifras.tex`
aparece con su valor, su descripción y la sección del cuaderno donde se calcula. La sección 7
del cuaderno muestra la misma lista como tabla.

## Requisitos de LaTeX

TeX Live o MiKTeX con LuaLaTeX y los paquetes `fontspec`, `babel-spanish`, `tcolorbox`,
`xcolor`, `graphicx`, `microtype`, `extsizes` y la tipografía `tex-gyre`
(MiKTeX los instala solo la primera vez que se compila).

## Sobre las gráficas

Las gráficas del resumen se dibujan en LaTeX (barras hechas con `\rule`), no con matplotlib:
el cuaderno solo escribe los largos y las etiquetas. Por eso el PDF se puede generar aunque
matplotlib no funcione en el equipo.
