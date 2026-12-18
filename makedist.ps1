# Builds the manual and the quick reference and collects the files in dist\
$ErrorActionPreference = 'Stop'
lualatex umlmagic.dtx
bibtex umlmagic
lualatex umlmagic.dtx
lualatex umlmagic.dtx
lualatex umlmagic-quickref.tex
New-Item -ItemType Directory -Force dist | Out-Null
Copy-Item umlmagic.sty, tikzlibraryumlmagic.code.tex, umlmagic.lua, uml2tikz.py3, umlmagic.pdf, umlmagic-quickref.pdf dist
