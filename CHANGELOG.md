# Changelog

## 0.4.0 - 2026-12-18
- Package diagram: `Package`, `PackageFit` (nesting), `Ownership` (circle-plus), `Model`, `Profile`.
- Package relationships: `PackageImport`, `PackageAccess`, `ElementImport`, `ElementAccess` (key `alias`), `PackageMerge`, `ProfileApplication`, with translatable keywords.
- Four new examples from clauses 7.4 and 12.2 of the OMG specification.
- Labels of package relationships sit beside vertical lines instead of on them.

## 0.2.2 - 2026-12-18
- Mode `straight`: lines leave and arrive at the border point facing the other node (anchors by angle), so lines of one node no longer share a point.
- ATM example redrawn without multiplicities; site images re-rendered at higher resolution.

## 0.2.1 - 2026-12-18
- Colour of every element: `uml fill`, `color` in `umldiagram`, `\umlsetcolor`.
- `\declarestereotype[color=..,stereotypename=..]{base}{command}` defines a stereotype and its command.
- UML in Color (Coad): `MomentInterval`, `Role`, `PartyPlaceThing`, `Description`.

## 0.2.0 - 2026-12-18
- Use case diagram: `Actor`, `UseCase`, `Subject`, `Include`, `Extend` (with `note` for condition and extension point), classifier-rectangle forms `UseCaseBox`, `ActorBox`, `ActorIcon`.
- Environment key `straight` for lines between facing anchors.
- Five new examples from chapter 18 of the OMG specification.

## 0.1.0 - 2026-12-18
- Class diagram (UML 2.5.1): classifiers, relations, OMG examples, XMI readers (Lua, Python).
- Surface syntax `umldiagram` with implicit cursor, chained relations and locally scoped commands.
- Use case notation (actor, use case, subject, include, extend).
- Jacobson stereotypes: boundary, control, entity.

Versioning: each new diagram type is a new minor version; complete UML is 1.0.0.
