# Configuracion de latexmk para esta carpeta.
# LaTeX Workshop usa latexmk por defecto; con este archivo compila con LuaLaTeX
# sin tener que cambiar la configuracion de VS Code.
$pdf_mode = 4;                                   # 4 = generar el PDF con lualatex
$lualatex = 'lualatex -interaction=nonstopmode -synctex=1 -file-line-error %O %S';
$out_dir = '.';
