# modeltexuml - UML 2.5.1 diagrams with TikZ

LaTeX package for drawing UML 2.5.1 diagrams with TikZ. Every symbol of the language is
defined once, in a shared core, and every diagram type reuses it. Version 1.0.0 has the
class diagram (with the examples of the OMG specification and the Jacobson stereotypes
boundary, control and entity) and the use case diagram (actors, use cases, subject,
include and extend, with the OMG examples), colour for every element and stereotypes defined
by the user, with the four archetypes of UML in Color, and the sequence diagram (lifelines, messages, activations, creation and destruction, combined fragments), the package diagram (nesting, imports, merges, models and profiles) and the state machine diagram (states, regions, pseudostates, transitions, graphical transition symbols, protocol state machines) and the activity diagram (actions, control and object nodes, pins, flows, swimlanes, regions, exception handlers, pins), and the component and composite structure diagram (components, ports, provided and required interfaces, parts, connectors, collaborations), and the deployment diagram (nodes, devices, execution environments, artifacts, deployment specifications, communication paths), and the communication diagram (lifelines, connectors, numbered messages), the timing diagram, the interaction overview diagram and the object diagram and the profile diagram, that is, the fourteen diagrams of UML 2.5.1; 1.0.0 is the first complete version.

Web site: https://xexeo.github.io/ModelTeX-uml/

Deferred views in 1.1.0 use ModelTeX-base 0.6.4 or later and
[modeltex-basic](https://github.com/xexeo/ModelTeX-base).
Use `umlview` for drawings that need forward references and the shared
shape, group and connector phases. Existing immediate TikZ figures and
the sequence and timing environments keep their original syntax.

Everything is in `modeltex-uml.dtx`, written as a literate program: package, TikZ library,
manual, examples, quick reference, bibliography, the XMI readers `modeltex-uml.lua` and
`uml2tikz.py3`, `main.tex` and `makedist.ps1`. Nothing else is a source.

## Compiling

    latexmk -lualatex modeltex-uml.dtx     # manual (MiKTeX or TeX Live)
    .\\makedist.ps1                     # manual, quick reference and dist\\

or `lualatex modeltex-uml.dtx`, `bibtex modeltexuml`, `lualatex modeltex-uml.dtx` (twice). On
Overleaf the main document is `main.tex` with the LuaLaTeX compiler.

## Surface syntax

    \begin{umldiagram}[LR,colors]
      \Class{Order}{Order}{\umlpri\ date : Date}{\umlpub\ total() : Real}
      \Class{Line}{OrderLine}{\umlpub\ quantity : Integer}{}
      \relate[role 2=lines,mult 2={1..*}]{Order -> Line}
    \end{umldiagram}

The short commands exist only inside `umldiagram` (or `tikzpicture[uml dsl]`), so they never
clash with other packages. Raw TikZ still works inside.

## Using

    \usepackage[colors]{modeltex-uml}
    \begin{tikzpicture}[uml diagram]
    \umlclass[at={(0,0)},name=A]{Order}{\umlpri\ date : Date}{\umlpub\ total() : Real}
    \umlclass[at={(5,0)},name=B]{Customer}{}{}
    \umlassoc{A.east}{B.west}{}{*}{customer}{1}{}
    \end{tikzpicture}

## Models from UML tools (XMI)

With LuaLaTeX, no shell escape:

    \includeuml[max width=\linewidth]{model.xmi}

With another engine, write the cache first (`texlua` comes with MiKTeX and TeX Live):

    texlua modeltex-uml.lua model.xmi --cache
    python uml2tikz.py3 model.xmi -o model.umlcache.tex     # same output

License: LPPL 1.3c. Author: Geraldo Xexeo (PESC/COPPE/UFRJ).

## Declaration of AI use

AI model: Claude Sonnet 5.5 (claude-sonnet-5-5), through Claude Code. Date: 2026-12-17.
Human author responsible: Geraldo Xexeo. Review by the human author: pending.
