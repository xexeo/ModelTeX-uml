# Builds the manual and the quick reference and collects the files in dist\
$ErrorActionPreference = 'Stop'
lualatex modeltex-uml.dtx
bibtex modeltexuml
lualatex modeltex-uml.dtx
lualatex modeltex-uml.dtx
lualatex modeltex-uml-quickref.tex
New-Item -ItemType Directory -Force dist | Out-Null
Copy-Item modeltex-uml.sty, tikzlibrarymodeltex-uml.code.tex, modeltex-uml.lua, uml2tikz.py3, modeltex-uml.pdf, modeltex-uml-quickref.pdf dist
