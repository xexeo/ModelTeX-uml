# Changelog

## 0.12.1 - 2026-12-18
- Fix: the tab of `InteractionUse` and `InlineInteraction` was painted white over the fill of the node; the cut corner now shows the fill.
- New: the key `uml name below` of `UseCase`, the alternative notation of the specification (an ellipse of fixed size with the name below); example added.

## 0.12.0 - 2026-12-18
- Profile diagram (OMG clause 12.3): `Metaclass`, `Stereotype`, `Extension` (filled triangle, `{required}`), `ProfileFit`, `MetaclassReference` and `MetamodelReference` («reference»), `StereotypedClass` (applied stereotype with tagged values) and `StereotypeIcon`.
- Three new examples.

## 0.11.1 - 2026-12-18
- Review of the earlier diagrams. Fix: `Deploy`, `Manifestation` and `Usage` keep their keyword when the chain is written with `..>`.
- New: `ModelFit` (a model drawn around members), `ArtifactIcon` (the icon-only artifact), `TDestroy` (destruction occurrence in timing diagrams).
- Lost and found messages in communication diagrams, drawn with a dot node (example added).
- Manual: the headings of the examples no longer stay alone at the bottom of a page.

## 0.11.0 - 2026-12-18
- Object diagram (OMG clauses 9.8 and 11.4): `Instance`, `InstanceValue` (value specification below the name), `Link`, `SlotLink` (a slot drawn as a link), `InstanceFit` (an instance with nested roles).
- Quick reference redesigned: one coloured box for each diagram, in three columns.
- Three new examples.

## 0.10.0 - 2026-12-18
- Timing diagram (OMG clause 17.11), in the new environment `umltiming`: `TLifeline`, `Timing` (step lines), `TValue` (compact lifeline), `TEvent`, `TMessage`, `TDuration`, `TTicks`; keys `unit` and `frame`.
- Interaction overview diagram (clause 17.10): `InteractionUse` and `InlineInteraction` in `umldiagram`, with the control nodes and flows of the activity diagram.
- Fix: the right face of the cube of a node in the deployment diagram went below the front face; it now has the right perspective.
- Four new examples.

## 0.9.0 - 2026-12-18
- Communication diagram (OMG clause 17.9): `Lifeline` boxes, connectors with `PartConnector`, and `Message`, a small arrow beside the connector with the sequence expression as label (keys `uml side`, `uml slot`, `uml pos`, `uml async`, `uml reply`).
- Two new examples; found and lost messages are not implemented.

## 0.8.0 - 2026-12-18
- Deployment diagram (OMG clause 19): `Node`, `Device`, `ExecutionEnvironment` (cube with depth), `NodeFit` (a node drawn around artifacts and nested nodes), `Artifact` (page icon), `DeploymentSpecification`.
- Relations `Deploy` and `Manifestation` (dashed arrows with their keywords) and `CommunicationPath`.
- Colour kinds `node` and `artifact`; four new examples.

## 0.7.1 - 2026-12-18
- Manual: the surface-syntax section now documents `colors`, `straight`, `frame=`, `Comment`, `loop=` and `offset=`.
- Site: the structure example image was added to the component section.

## 0.7.0 - 2026-12-18
- Component and composite structure diagram (OMG clauses 11.2, 11.3, 11.6 and 11.7): `Component` (icon, compartments for provided and required interfaces, realizations and artifacts), `Port`, `Part` (multiplicity, role, keyword, values).
- Interfaces in ball and socket notation: `ProvidedInterface`, `RequiredInterface` (key `uml dir`) and `AssemblyConnector` (ball inside socket on the line).
- `ComponentFit` and `ClassFit` draw the internal structure around existing parts; `PartConnector`.
- Collaborations: `Collaboration`, `CollaborationUse`, `CollaborationFit`, `RoleBinding`.
- Colour kinds `component` and `part`; five new examples.

## 0.6.1 - 2026-12-18
- Pins (OMG clause 16): arrow inside the pin (`uml pin arrow`), streaming pins (`uml stream`, filled), exception pins (`uml exception`), annotations `{stream}`, `{control}` and `[state]`, `ControlPin`, `ValuePin`, standalone `Pin`, `ParameterSet`.
- `LocalPrecondition` and `LocalPostcondition` notes attached to an action.
- One new example (`act-pins`).

## 0.6.0 - 2026-12-18
- Activity diagram (OMG chapters 15 and 16): `ActionNode`, `CallBehaviorAction` (rake), `SendSignalAction`, `AcceptEventAction`, `AcceptTimeEvent` (hourglass).
- Control nodes `InitialNode`, `ActivityFinalNode`, `FlowFinalNode`, `DecisionNode`, `MergeNode`, `ForkNode`, `JoinNode`; object nodes `ObjectNode` (states, annotations), `CentralBuffer`, `DataStore`, `SignalObjectNode`, `ParameterNode`; `InputPin`, `OutputPin`, `Connector`.
- Flows `ControlFlow`, `ObjectFlow`, `InterruptingEdge` and `ExceptionHandler` (lightning bolt, key `uml bolt`).
- Groups `InterruptibleRegion`, `StructuredNode`, `LoopNode`, `ConditionalNode`, `ExpansionRegion`, `ActivityBorder` (with pre- and postconditions) and `Swimlanes` (vertical or horizontal); `Activity` in class notation.
- Colour kind `activity`; six new examples.

## 0.5.0 - 2026-12-18
- State machine diagram (OMG chapter 14): `State` (name, internal compartment, invariant, name tab, decomposition icon), `CompositeState` (regions separated by `|`, dashed dividers, `uml stacked`, region names, internal behaviours), `SubmachineState`, `StateList`.
- Pseudostates: `Initial`, `FinalState`, `Junction`, `Merge`, `Choice`, `ShallowHistory`, `DeepHistory`, `Terminate`, `Fork`, `Join`, `EntryPoint`, `ExitPoint`.
- Graphical transition symbols: `SignalReceipt`, `SignalSend`, `Action`; `Transition` and `ProtocolTransition` with open heads, self-loops on any side (`loop=`) and parallel transitions (`offset=`); `StateMachine` in class notation.
- General diagram frame: `frame={stm Name}` on `umldiagram`, with the heading tab.
- Nine new examples from OMG chapter 14; Bank in the ATM use case example no longer touches the system box.
- Manual: `|` is restored to an ordinary character when examples are typeset.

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
