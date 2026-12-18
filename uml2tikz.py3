#!/usr/bin/env python3
import itertools
import sys
import xml.etree.ElementTree as ET

VIS = {"public": "\\umlpub", "private": "\\umlpri", "protected": "\\umlpro",
       "package": "\\umlpkg"}
ESC = {"\\": "\\textbackslash{}", "&": "\\&", "%": "\\%", "$": "\\$", "#": "\\#",
       "_": "\\_", "{": "\\{", "}": "\\}", "~": "\\textasciitilde{}",
       "^": "\\textasciicircum{}", "[": "{[}", "]": "{]}"}
KINDS = {"Class": "class", "AssociationClass": "class", "Interface": "interface",
         "DataType": "datatype", "PrimitiveType": "primitive", "Enumeration": "enumeration",
         "Actor": "actor", "UseCase": "usecase", "Component": "component", "Node": "node",
         "Device": "node", "ExecutionEnvironment": "node", "Artifact": "artifact",
         "Package": "package"}
SHIFT = {"uml open": 3.5, "uml diamond": 6.0, "uml filled diamond": 6.0}
GAP, VGAP, MAXW = 24.0, 28.0, 170.0

def esc(s):
    return "".join(ESC.get(c, c) for c in s)

def num(x):
    t = ("%.1f" % x).rstrip("0").rstrip(".")
    return "0" if t in ("-0", "") else t

class Node:
    def __init__(self, tag, attrs, children, text):
        self.tag, self.attrs, self.children, self.text = tag, attrs, children, text

    def get(self, key, default=None):
        return self.attrs.get(key, default)

    def kids(self, tag):
        return [c for c in self.children if c.tag == tag]

    def kid(self, tag):
        for c in self.children:
            if c.tag == tag:
                return c
        return None

def convert_tree(el):
    attrs = {}
    for k, v in el.attrib.items():
        x = "XMI" in k.split("}")[0]
        k = k.split("}")[-1].split(":")[-1]
        if x and k == "type":
            k, v = "xtype", v.split(":")[-1]
        attrs[k] = v
    kids = [convert_tree(c) for c in el if isinstance(c.tag, str)]
    return Node(el.tag.split("}")[-1].split(":")[-1], attrs, kids, (el.text or "").strip())

def parse_file(path):
    return convert_tree(ET.parse(path).getroot())

def walk(node, fn):
    fn(node)
    for c in node.children:
        walk(c, fn)

class Model:
    pass

class Box:
    pass
def type_name(m, node):
    t = node.get("type")
    if t in m.byid:
        return m.byid[t].get("name", "")
    k = node.kid("type")
    if k is not None:
        ref = k.get("href") or k.get("idref") or ""
        if ref in m.byid:
            return m.byid[ref].get("name", "")
        return ref.split("#")[-1]
    return t or ""

def bound(node, tag):
    k = node.kid(tag)
    if k is None:
        return None
    v = k.get("value", "0" if tag == "lowerValue" else "1")
    return "*" if v in ("*", "-1") else v

def mult(node):
    lo, up = bound(node, "lowerValue"), bound(node, "upperValue")
    if lo is None and up is None:
        return ""
    lo, up = lo or "1", up or "1"
    if lo == up:
        return lo
    if lo == "0" and up == "*":
        return "*"
    return lo + ".." + up

def prop_string(m, p):
    out = []
    if p.get("isReadOnly") == "true":
        out.append("readOnly")
    if p.get("isOrdered") == "true":
        out.append("ordered")
    if p.get("isUnique") == "false":
        out.append("nonunique")
    if p.get("isDerivedUnion") == "true":
        out.append("union")
    for sid in p.get("subsettedProperty", "").split():
        if sid in m.byid:
            out.append("subsets " + m.byid[sid].get("name", ""))
    return out

def fmt_attr(m, p):
    txt = ("/" if p.get("isDerived") == "true" else "") + esc(p.get("name", ""))
    t, mu = esc(type_name(m, p)), mult(p)
    if t:
        txt += " : " + t
        if mu and mu != "1":
            txt += "[" + esc(mu) + "]"
    d = p.kid("defaultValue")
    if d is not None:
        txt += " = " + esc(d.get("value", d.get("body", "")))
    pr = prop_string(m, p)
    if pr:
        txt += " \\{" + esc(", ".join(pr)) + "\\}"
    if p.get("isStatic") == "true":
        txt = "\\umlstatic{" + txt + "}"
    return VIS.get(p.get("visibility", "public"), "\\umlpub") + " " + txt

def fmt_oper(m, o):
    ps, ret = [], ""
    for q in o.kids("ownedParameter"):
        d = q.get("direction", "in")
        if d == "return":
            ret = esc(type_name(m, q))
            continue
        t = esc(type_name(m, q))
        ps.append(("" if d == "in" else d + " ") + esc(q.get("name", "")) +
                  (" : " + t if t else ""))
    txt = esc(o.get("name", "")) + "(" + ", ".join(ps) + ")"
    if ret:
        txt += " : " + ret
    if o.get("isStatic") == "true":
        txt = "\\umlstatic{" + txt + "}"
    if o.get("isAbstract") == "true":
        txt = "\\umlabs{" + txt + "}"
    return VIS.get(o.get("visibility", "public"), "\\umlpub") + " " + txt
def make_box(m, e):
    b = Box()
    b.id, b.kind, b.name = e.get("id"), KINDS[e.get("xtype")], e.get("name", "")
    b.abstract = e.get("isAbstract") == "true"
    b.active = e.get("isActive") == "true"
    b.attrs, b.ops = [], []
    for p in e.kids("ownedAttribute"):
        if p.get("association") is None:
            b.attrs.append(fmt_attr(m, p))
    for lit in e.kids("ownedLiteral"):
        b.attrs.append(esc(lit.get("name", "")))
    for o in e.kids("ownedOperation"):
        b.ops.append(fmt_oper(m, o))
    b.hx = b.hy = None
    ext = e.kid("Extension")
    lay = ext.kid("layout") if ext is not None else None
    if lay is not None:
        b.hx, b.hy = float(lay.get("x", "0")), float(lay.get("y", "0"))
    return b

def assoc_ends(m, a):
    ids = a.get("memberEnd", "").split() or [c.get("idref") for c in a.kids("memberEnd")]
    nav = set(a.get("navigableOwnedEnd", "").split())
    nav |= set(c.get("idref") for c in a.kids("navigableOwnedEnd"))
    ends = []
    for i in ids:
        p = m.byid.get(i)
        if p is None or p.get("type") not in m.boxes:
            continue
        owner = m.owner.get(i)
        ends.append({"name": p.get("name", ""), "type": p.get("type"), "mult": mult(p),
                     "agg": p.get("aggregation", "none"),
                     "nav": owner in m.boxes or i in nav})
    return ends

def build(root, which=None):
    m = Model()
    m.byid, m.warn, m.owner = {}, [], {}
    walk(root, lambda n: m.byid.__setitem__(n.get("id"), n) if n.get("id") else None)
    for n in m.byid.values():
        for p in n.kids("ownedAttribute"):
            m.owner[p.get("id")] = n.get("id")
    scope = root
    if which:
        found = [n for n in m.byid.values() if n.get("xtype") == "Package" and n.get("name") == which]
        if found:
            scope = found[0]
        else:
            m.warn.append("diagram '%s' not found; using the whole model" % which)
    elems, hosts = [], [scope]

    def collect(n):
        hosts.append(n)
        for c in n.children:
            if c.tag == "packagedElement":
                elems.append(c)
                if c.get("xtype") == "Package":
                    collect(c)
            elif c.tag in ("Model", "Package"):
                collect(c)
    if scope.tag == "XMI":
        for c in scope.children:
            collect(c) if c.tag in ("Model", "Package") else None
    else:
        collect(scope)
    m.boxes, m.order, m.rels, m.notes = {}, [], [], []
    # A package is drawn as a box only when a relation of the package diagram
    # (import, merge, dependency) mentions it; otherwise it is just a container.
    refd = set()
    for e in elems:
        for k in e.kids("packageImport"):
            refd.update([e.get("id"), k.get("importedPackage")])
        for k in e.kids("packageMerge"):
            refd.update([e.get("id"), k.get("mergedPackage")])
        if e.get("xtype") in ("Dependency", "Usage", "Abstraction"):
            refd.update([e.get("client"), e.get("supplier")])

    def boxed(e):
        t = e.get("xtype")
        return t in KINDS and (t != "Package" or e.get("id") in refd)
    for e in elems:
        if boxed(e):
            b = make_box(m, e)
            m.boxes[b.id] = b
            m.order.append(b.id)
    for e in elems:
        t = e.get("xtype", "")
        if boxed(e):
            i = e.get("id")

            def link(kind, a, b, label):
                if a in m.boxes and b in m.boxes:
                    m.rels.append((kind, a, b, label))
            for k in e.kids("include"):
                link("dep", i, k.get("addition"), "include")
            for k in e.kids("extend"):
                link("dep", i, k.get("extendedCase"), "extend")
            for k in e.kids("packageImport"):
                link("dep", i, k.get("importedPackage"), "import")
            for k in e.kids("packageMerge"):
                link("dep", i, k.get("mergedPackage"), "merge")
            for k in e.kids("deployment"):
                link("dep", k.get("deployedArtifact"), i, "deploy")
            for k in e.kids("manifestation"):
                link("dep", i, k.get("utilizedElement"), "manifest")
            for k in e.kids("realization"):
                link("real", k.get("realizingClassifier"), i, "")
            for g in e.kids("generalization"):
                if g.get("general") in m.boxes:
                    m.rels.append(("gen", e.get("id"), g.get("general"), ""))
            for g in e.kids("interfaceRealization"):
                if g.get("contract") in m.boxes:
                    m.rels.append(("real", e.get("id"), g.get("contract"), ""))
    for e in elems:
        t = e.get("xtype", "")
        if t in ("Dependency", "Usage", "Realization", "Abstraction"):
            cl, su = e.get("client"), e.get("supplier")
            if cl in m.boxes and su in m.boxes:
                st = {"Usage": "use", "Abstraction": "abstraction"}.get(t, "")
                m.rels.append(("real" if t == "Realization" else "dep", cl, su, st))
    for e in elems:
        if e.get("xtype") in ("Association", "AssociationClass"):
            ends = assoc_ends(m, e)
            if len(ends) >= 2:
                m.rels.append(("assoc", e, ends, e.get("name", "")))
    seen = set()
    for host in hosts + elems:
        for cm in host.kids("ownedComment"):
            if cm.get("id") in seen:
                continue
            seen.add(cm.get("id"))
            body = cm.get("body") or (cm.kid("body").text if cm.kid("body") else "")
            tg = [x for x in cm.get("annotatedElement", "").split() if x in m.boxes]
            if not tg and host.get("id") in m.boxes:
                tg = [host.get("id")]
            m.notes.append((body, tg))
    return m
def vis_len(s):
    n, i = 0, 0
    while i < len(s):
        if s[i] == "\\":
            i += 1
            if i < len(s) and s[i].isalpha():
                while i < len(s) and s[i].isalpha():
                    i += 1
                while i < len(s) and s[i] == " ":
                    i += 1
            else:
                i += 1
        else:
            i += 1
        n += 1
    return n

def box_size(b):
    if b.kind == "actor":
        return 18.0, 26.0
    ln = max([vis_len(r) for r in [b.name] + b.attrs + b.ops] + [6])
    w = max(16.0, ln * 1.55 + 4.0)
    h = 7.0 + 3.9 * (len(b.attrs) + len(b.ops)) + 2.5 * ((1 if b.attrs else 0) + (1 if b.ops else 0))
    if b.kind in ("interface", "enumeration", "datatype", "primitive"):
        h += 3.5
    if b.kind == "usecase":
        return max(30.0, ln * 1.6 + 12.0), 16.0
    if b.kind in ("component", "node", "artifact"):
        return max(26.0, ln * 1.7 + 8.0), 16.0
    if b.kind == "package":
        return max(24.0, ln * 1.6 + 6.0), 14.0
    return w, h

def tip_at(near, far):
    t = []
    if far["agg"] == "composite":
        t.append("uml filled diamond")
    elif far["agg"] == "shared":
        t.append("uml diamond")
    if near["nav"] and not far["nav"]:
        t.append("uml open")
    return t

def upper_lower(r):
    if r[0] in ("gen", "real"):
        return r[2], r[1]
    if r[0] == "dep":
        return r[1], r[2]
    if r[0] == "assoc" and len(r[2]) == 2:
        e1, e2 = r[2]
        for near, far in ((e1, e2), (e2, e1)):
            if far["agg"] != "none":
                return near["type"], far["type"]
        for near, far in ((e1, e2), (e2, e1)):
            if near["nav"] and not far["nav"]:
                return far["type"], near["type"]
    return None

def reaches(down, x, y):
    stack, seen = [x], set()
    while stack:
        v = stack.pop()
        if v == y:
            return True
        if v not in seen:
            seen.add(v)
            stack += down.get(v, [])
    return False

def chain(row, nb):
    left, out = list(row), []
    while left:
        cur = left.pop(0)
        out.append(cur)
        while True:
            nxt = [j for j in left if j in nb[cur]]
            if not nxt:
                break
            cur = nxt[0]
            left.remove(cur)
            out.append(cur)
    return out

def split_row(row, size):
    parts, cur, w = [], [], 0.0
    for i in row:
        if cur and w + GAP + size[i][0] > MAXW:
            parts.append(cur)
            cur, w = [], 0.0
        w += size[i][0] + (GAP if cur else 0.0)
        cur.append(i)
    return parts + [cur]

def layout(m):
    ids = m.order
    down, up, nb = {}, {}, {i: [] for i in ids}
    for r in m.rels:
        ts = [e["type"] for e in r[2]] if r[0] == "assoc" else [r[1], r[2]]
        for x in ts:
            nb[x] += [y for y in ts if y != x]
        ul = upper_lower(r)
        if ul and ul[0] != ul[1] and not reaches(down, ul[1], ul[0]):
            down.setdefault(ul[0], []).append(ul[1])
            up.setdefault(ul[1], []).append(ul[0])
    level = {i: 0 for i in ids}
    for _ in range(len(ids) + 1):
        changed = False
        for i in ids:
            for p in up.get(i, []):
                if level[i] < level[p] + 1:
                    level[i] = level[p] + 1
                    changed = True
        if not changed:
            break
    bylevel = {}
    for i in ids:
        bylevel.setdefault(level[i], []).append(i)
    lvs = sorted(bylevel)
    order = {lv: (chain(bylevel[lv], nb) if lv == lvs[0] else bylevel[lv]) for lv in lvs}
    for sweep in (1, -1, 1):
        for lv in (lvs if sweep == 1 else lvs[::-1]):
            adj = lv - sweep
            if adj not in order:
                continue
            at = {j: k for k, j in enumerate(order[adj])}
            cur = {j: k for k, j in enumerate(order[lv])}

            def key(i):
                v = [at[j] / max(1.0, len(at) - 1.0) for j in nb[i] if j in at]
                return (sum(v) / len(v) if v else cur[i] / max(1.0, len(cur) - 1.0), cur[i])
            order[lv] = sorted(order[lv], key=key)
    pos, rows, y, n = {}, {}, 0.0, 0
    for lv in lvs:
        size = {i: box_size(m.boxes[i]) for i in order[lv]}
        for part in split_row(order[lv], size):
            n += 1
            rows[n] = part
            x = -(sum(size[i][0] for i in part) + GAP * (len(part) - 1)) / 2.0
            hmax = max(size[i][1] for i in part)
            for i in part:
                w, h = size[i]
                pos[i] = (x + w / 2.0, y - hmax / 2.0, w, h)
                x += w + GAP
            y -= hmax + VGAP
    for i in ids:
        if m.boxes[i].hx is not None:
            pos[i] = (m.boxes[i].hx, m.boxes[i].hy, pos[i][2], pos[i][3])
    return pos, rows
def labw(e):
    """Width reserved for the name and the multiplicity written at an end of an association."""
    n = max(len(e["name"]), len(e["mult"]))
    return 1.5 * n + 2.0 if n > 0 else 0.0

class Router:
    def __init__(self, pos, rows, names, order):
        self.order, self.rows = order, rows
        self.pos, self.names, self.buses, self.warn = pos, names, [], []
        self.where, self.rowtop, self.plans, self.ports, self.defs = {}, {}, [], {}, []
        self.groups, self.cors, self.use = [], [], {}
        for lv, row in rows.items():
            self.rowtop[lv] = max(pos[i][1] + pos[i][3] / 2.0 for i in row)
            for k, i in enumerate(row):
                self.where[i] = (lv, k)

    def plan(self, a, b, keep, tip=False):
        pos, w = self.pos, self.where
        if a == b:
            p = dict(kind="loop", s=a, e=a, ss="north", es="north", vert=False)
        elif abs(pos[a][1] - pos[b][1]) < 1.0:
            if not keep and pos[a][0] > pos[b][0]:
                a, b = b, a
            if w[a][0] == w[b][0] and abs(w[a][1] - w[b][1]) == 1:
                d = ("east", "west") if pos[a][0] <= pos[b][0] else ("west", "east")
                p = dict(kind="row", s=a, e=b, ss=d[0], es=d[1], vert=False)
            else:
                p = dict(kind="top", s=a, e=b, ss="north", es="north", vert=False)
        else:
            top, bot = (a, b) if pos[a][1] > pos[b][1] else (b, a)
            if not keep and top != a:
                a, b = b, a
            p = dict(kind="gap", s=a, e=b, ss="north" if a == bot else "south",
                     es="north" if b == bot else "south", vert=True, top=top, bot=bot)
            if w[bot][0] - w[top][0] > 1:
                p["kind"] = "far"
            elif abs(pos[top][0] - pos[bot][0]) < 3.0:
                p["kind"] = "straight"
        p["tip"] = tip
        p["lw"] = (0.0, 0.0)
        self.plans.append(p)
        return p

    def plan_set(self, kind, parent, kids):
        g = dict(kind=kind, parent=parent, kids=kids, plans=[])
        for k, c in enumerate(kids):
            p = dict(kind="genchild", s=c, e=parent, ss="north", es="south", vert=True,
                     tip=True, lw=(0.0, 0.0), first=(k == 0), group=g)
            g["plans"].append(p)
            self.plans.append(p)
        self.groups.append(g)
        return g

    def sideswap(self):
        tipuse = set()
        for p in self.plans:
            if p["kind"] != "loop" and p["tip"]:
                tipuse.add((p["e"], p["es"]))
        for p in self.plans:
            if p["kind"] != "gap" or p["tip"] or (p["top"], "south") not in tipuse:
                continue
            top, bot = p["top"], p["bot"]
            xt, wt = self.pos[top][0], self.pos[top][2]
            xb = self.pos[bot][0]
            if xb < xt - wt / 2.0 - 10.0:
                side = "west"
            elif xb > xt + wt / 2.0 + 10.0:
                side = "east"
            else:
                continue
            lo, hi = min(xb, xt), max(xb, xt)
            if any(i != top and lo < self.pos[i][0] + self.pos[i][2] / 2.0
                   and hi > self.pos[i][0] - self.pos[i][2] / 2.0
                   for i in self.rows[self.where[top][0]]):
                continue
            if p["s"] == top:
                p["ss"] = side
            else:
                p["es"] = side
            p["kind"] = "lroute"

    def clear(self, p, x):
        ya, yb = self.pos[p["s"]][1], self.pos[p["e"]][1]
        for i in self.order:
            if i == p["s"] or i == p["e"]:
                continue
            bx, by, bw, bh = self.pos[i]
            if (abs(bx - x) < bw / 2.0 + 2.0 and min(ya, yb) < by + bh / 2.0
                    and max(ya, yb) > by - bh / 2.0):
                return False
        return True

    def assign(self):
        use = {}
        for p in self.plans:
            if p["kind"] == "loop":
                continue
            for who, side, other, tip, lw in ((p["s"], p["ss"], p["e"], False, p["lw"][0]),
                                              (p["e"], p["es"], p["s"], p["tip"], p["lw"][1])):
                ox = self.pos[other][0]
                if p["kind"] == "genchild" and who == p["e"]:
                    if not p["first"]:
                        continue
                    pl = p["group"]["plans"]
                    ox = sum(self.pos[q["s"]][0] for q in pl) / len(pl)
                use.setdefault((who, side), []).append((0 if tip else 1, ox, id(p), who, lw))
        self.use = use
        for (who, side), lst in use.items():
            lst.sort(key=lambda t: (t[0], t[1]))
            k = len(lst)
            wd = self.pos[who][2] if side in ("north", "south") else self.pos[who][3]
            lwm = max(t[4] for t in lst)
            if side in ("east", "west"):
                lwm = 0.0
            st = max(8.0 if lst[0][0] == 0 else 5.0, lwm)
            st = min(st, max(5.0, (wd - 4.0) / max(k - 1, 1)))
            for j, t in enumerate(lst):
                self.ports[(t[2], t[3], side)] = (j - (k - 1) / 2.0) * st if k > 1 else 0.0
        for p in self.plans:
            if p["kind"] not in ("gap", "far", "straight"):
                continue
            a, b = p["s"], p["e"]
            ka, kb = len(use[(a, p["ss"])]), len(use[(b, p["es"])])
            if ka > 1 and kb > 1:
                continue
            xa, xb = self.pos[a][0], self.pos[b][0]
            wa, wb = self.pos[a][2], self.pos[b][2]
            pa = self.ports.get((id(p), a, p["ss"]), 0.0)
            pb = self.ports.get((id(p), b, p["es"]), 0.0)
            if ka == 1 and kb == 1:
                lo = max(xa - wa / 2.0, xb - wb / 2.0) + 3.0
                hi = min(xa + wa / 2.0, xb + wb / 2.0) - 3.0
                if lo > hi:
                    continue
                x = min(max(xa, lo), hi)
            elif ka == 1:
                x = xb + pb
                if abs(x - xa) > wa / 2.0 - 3.0:
                    continue
            else:
                x = xa + pa
                if abs(x - xb) > wb / 2.0 - 3.0:
                    continue
            if not self.clear(p, x):
                continue
            self.ports[(id(p), a, p["ss"])] = x - xa
            self.ports[(id(p), b, p["es"])] = x - xb
            p["kind"] = "straight"

    def point(self, p, who, side):
        nm = self.names[who]
        off = self.ports.get((id(p), who, side), 0.0)
        if abs(off) < 0.05:
            return nm + "." + side
        cn = "umlp%d" % (len(self.defs) + 1)
        sh = "xshift" if side in ("north", "south") else "yshift"
        self.defs.append("\\coordinate (%s) at ([%s=%smm]%s.%s);" % (cn, sh, num(off), nm, side))
        return cn

    def xy(self, p, who, side):
        x, y, w, h = self.pos[who]
        off = self.ports.get((id(p), who, side), 0.0)
        if abs(off) < 0.05:
            off = 0.0
        return {"north": (x + off, y + h / 2.0), "south": (x + off, y - h / 2.0),
                "east": (x + w / 2.0, y + off), "west": (x - w / 2.0, y + off)}[side]

    def bus(self, y):
        self.buses.append("\\coordinate (umlbus%d) at (0mm,%smm);" % (len(self.buses) + 1, num(y)))
        return "umlbus%d" % len(self.buses)

    def corridor(self, p, xu, xl):
        rt, rb = self.where[p["top"]][0], self.where[p["bot"]][0]
        iv = []
        for lv in range(rt + 1, rb):
            for i in self.rows[lv]:
                x, y, w, h = self.pos[i]
                iv.append((x - w / 2.0 - 4.0, x + w / 2.0 + 4.0))
        iv.sort()
        free, cur = [], -1e9
        for lo, hi in iv:
            if lo > cur:
                free.append((cur, lo))
            cur = max(cur, hi)
        free.append((cur, 1e9))
        pref, best, bc = (xu + xl) / 2.0, None, None
        for lo, hi in free:
            if hi - lo < 4.0:
                continue
            for d in (0, 3, -3, 6, -6, 9, -9):
                x = min(max(pref, lo + 2.0), hi - 2.0) + d
                if x < lo + 1.5 or x > hi - 1.5:
                    continue
                c = abs(x - xu) + abs(x - xl) + abs(d) * 0.1
                if any(abs(x - u) < 2.5 for u in self.cors):
                    c += 100.0
                if bc is None or c < bc - 1e-9:
                    best, bc = x, c
        if best is None:
            best = pref
        self.cors.append(best)
        return best

    def crossings(self, lst, perm):
        c = 0
        for i in range(len(perm)):
            for j in range(i + 1, len(perm)):
                A, B = lst[perm[i]], lst[perm[j]]
                v = B[1] + B[2]
                lo, hi = min(v), max(v)
                c += len([x for x in A[2] if lo + 0.5 < x < hi - 0.5])
                v = A[1] + A[2]
                lo, hi = min(v), max(v)
                c += len([x for x in B[1] if lo + 0.5 < x < hi - 0.5])
        return c

    def finish(self):
        ents, keys = {}, []

        def add(key, p, ups, lows):
            if key not in ents:
                ents[key] = []
                keys.append(key)
            ents[key].append((p, ups, lows))
        for p in self.plans:
            k = p["kind"]
            if k in ("loop", "row", "straight"):
                continue
            if k == "genchild":
                if p["first"]:
                    g = p["group"]
                    add("g%d" % self.where[g["kids"][0]][0], g,
                        [self.xy(p, g["parent"], "south")[0]],
                        [self.xy(q, q["s"], "north")[0] for q in g["plans"]])
                continue
            xs = self.xy(p, p["s"], p["ss"])[0]
            xe = self.xy(p, p["e"], p["es"])[0]
            if k == "top":
                add("t%d" % self.where[p["s"]][0], p, [], [xs, xe])
                continue
            xu, xl = (xs, xe) if p["s"] == p["top"] else (xe, xs)
            if k == "gap":
                add("g%d" % self.where[p["bot"]][0], p, [xu], [xl])
            else:
                xc = self.corridor(p, xu, xl)
                p["xc"] = xc
                add("g%d" % (self.where[p["top"]][0] + 1), p, [xu], [xc])
                add("g%d" % self.where[p["bot"]][0], p, [xc], [xl])
        for key in keys:
            lst = ents[key]
            n = len(lst)
            best = list(range(n))
            if 1 < n <= 6:
                bc = None
                # itertools.permutations is a generator in lexicographic order:
                # O(n) memory, and the same first minimum as the list of all of them.
                for pm in itertools.permutations(range(n)):
                    c = self.crossings(lst, pm)
                    if bc is None or c < bc:
                        bc, best = c, list(pm)
                    if c == 0:
                        break  # nothing can be better than no crossing
            for rank, idx in enumerate(best):
                lst[idx][0].setdefault("rank", {})[key] = (rank, n)

    def busy(self, p, key):
        rank, n = p["rank"][key]
        lv = int(key[1:])
        if key[0] == "t":
            return self.rowtop[lv] + 7.0 + 2.5 * (n - 1 - rank)
        st = min(2.4, (VGAP - 8.0) / max(n - 1, 1))
        return self.rowtop[lv] + VGAP / 2.0 + st * ((n - 1) / 2.0 - rank)

    def check(self, p, pts):
        for i in self.order:
            x, y, w, h = self.pos[i]
            if i in (p["s"], p["e"]):
                continue
            for (x1, y1), (x2, y2) in zip(pts, pts[1:]):
                if (max(x1, x2) > x - w / 2.0 - 1.0 and min(x1, x2) < x + w / 2.0 + 1.0 and
                        max(y1, y2) > y - h / 2.0 - 1.0 and min(y1, y2) < y + h / 2.0 + 1.0):
                    self.warn.append("a line from %s to %s crosses the box of %s" % (
                        self.names[p["s"]], self.names[p["e"]], self.names[i]))
                    return

    def render_set(self, g):
        y = self.busy(g, "g%d" % self.where[g["kids"][0]][0])
        b = self.bus(y)
        first = g["plans"][0]
        pp = self.point(first, g["parent"], "south")
        q0 = self.xy(first, g["parent"], "south")
        dash = ",dashed" if g["kind"] == "real" else ""
        out = ["\\draw[uml line%s,arrows={uml triangle-}] (%s) -- (%s |- %s);" % (dash, pp, pp, b)]
        for q in g["plans"]:
            cp = self.point(q, q["s"], "north")
            c0 = self.xy(q, q["s"], "north")
            out.append("\\draw[uml line%s] (%s) -- (%s |- %s) -- (%s |- %s);" % (dash, cp, cp, b, pp, b))
            self.check(q, [c0, (c0[0], y), (q0[0], y), q0])
        return out

    def render(self, p):
        n = self.names
        if p["kind"] == "loop":
            lw = max(8.0, max(p["lw"]) + 2.0)
            return dict(sa="[yshift=4.5mm]%s.east" % n[p["s"]],
                        ea="[yshift=-4.5mm]%s.east" % n[p["s"]],
                        opt=",route={-- ++(%smm,0) |-},uml side route" % num(lw), vert=False,
                        s=p["s"], kind="loop", nm="")
        sa, ea = self.point(p, p["s"], p["ss"]), self.point(p, p["e"], p["es"])
        p0, p1 = self.xy(p, p["s"], p["ss"]), self.xy(p, p["e"], p["es"])
        opt, pts, nm = "", [p0, p1], ""
        if p["kind"] == "top":
            y = self.busy(p, "t%d" % self.where[p["s"]][0])
            bn = self.bus(y)
            opt = ",route={-- (%s |- %s) -|},uml top route" % (sa, bn)
            pts = [p0, (p0[0], y), (p1[0], y), p1]
            nm = "$(%s |- %s)!0.5!(%s |- %s)$" % (sa, bn, ea, bn)
        elif p["kind"] == "lroute":
            if p["s"] == p["top"]:
                opt = ",route={-|},first horizontal"
                pts = [p0, (p1[0], p0[1]), p1]
                nm = "$(%s)!0.5!(%s |- %s)$" % (sa, ea, sa)
            else:
                opt = ",route={|-},last horizontal"
                pts = [p0, (p0[0], p1[1]), p1]
                nm = "$(%s |- %s)!0.5!(%s)$" % (sa, ea, ea)
        elif p["kind"] == "gap":
            y = self.busy(p, "g%d" % self.where[p["bot"]][0])
            bn = self.bus(y)
            opt = ",route={-- (%s |- %s) -|}" % (sa, bn)
            pts = [p0, (p0[0], y), (p1[0], y), p1]
            nm = "$(%s |- %s)!0.5!(%s |- %s)$" % (sa, bn, ea, bn)
        elif p["kind"] == "far":
            yu = self.busy(p, "g%d" % (self.where[p["top"]][0] + 1))
            yl = self.busy(p, "g%d" % self.where[p["bot"]][0])
            bu, bl = self.bus(yu), self.bus(yl)
            xc = p["xc"]
            cn = "umlcor%d" % (len(self.defs) + 1)
            self.defs.append("\\coordinate (%s) at (%smm,0mm);" % (cn, num(xc)))
            if p["s"] == p["top"]:
                seq = [(sa, bu), (cn, bu), (cn, bl), (ea, bl)]
                pts = [p0, (p0[0], yu), (xc, yu), (xc, yl), (p1[0], yl), p1]
            else:
                seq = [(sa, bl), (cn, bl), (cn, bu), (ea, bu)]
                pts = [p0, (p0[0], yl), (xc, yl), (xc, yu), (p1[0], yu), p1]
            opt = ",route={-- %s --}" % " -- ".join("(%s |- %s)" % t for t in seq)
            if abs(pts[2][0] - pts[1][0]) >= abs(pts[5][0] - pts[4][0]):
                nm = "$(%s |- %s)!0.5!(%s |- %s)$" % (seq[0][0], seq[0][1], seq[1][0], seq[1][1])
            else:
                nm = "$(%s |- %s)!0.5!(%s |- %s)$" % (seq[2][0], seq[2][1], seq[3][0], seq[3][1])
        self.check(p, pts)
        return dict(sa=sa, ea=ea, opt=opt, vert=p["vert"], s=p["s"], kind=p["kind"], nm=nm)

def tip_at(near, far):
    t = []
    if far["agg"] == "composite":
        t.append("uml filled diamond")
    elif far["agg"] == "shared":
        t.append("uml diamond")
    if near["nav"] and not far["nav"]:
        t.append("uml open")
    return t

def tip_text(t):
    return t[0] if len(t) == 1 else ("{" + "}{".join(t) + "}" if t else "")

def shift_of(t):
    return max([SHIFT[x] for x in t] + [1.0])
def wrap(text, width):
    lines, cur = [], ""
    for w in text.split():
        if cur and len(cur) + 1 + len(w) > width:
            lines.append(cur)
            cur = w
        else:
            cur = (cur + " " + w) if cur else w
    return lines + [cur]

def write(m):
    pos, rows = layout(m)
    names = {i: "N%d" % (k + 1) for k, i in enumerate(m.order)}
    R = Router(pos, rows, names, m.order)
    gens, gk, grp = {}, [], {}
    for k, r in enumerate(m.rels):
        if r[0] in ("gen", "real"):
            key = (r[0], r[2])
            if key not in gens:
                gens[key] = []
                gk.append(key)
            gens[key].append(k)
    for key in gk:
        ks = gens[key]
        kids = [m.rels[k][1] for k in ks]
        par = key[1]
        if len(ks) > 1 and len(set(kids)) == len(kids) and par not in kids:
            rws = set(R.where[c][0] for c in kids)
            if len(rws) == 1 and R.where[par][0] == list(rws)[0] - 1:
                g = R.plan_set(key[0], par, kids)
                for j, k in enumerate(ks):
                    grp[k] = g["plans"][j]
    items = []
    for k, r in enumerate(m.rels):
        if k in grp:
            items.append((r, None, grp[k]))
        elif r[0] != "assoc":
            items.append((r, None, R.plan(r[1], r[2], True, True)))
        elif len(r[2]) == 2:
            e1, e2 = r[2]
            p = R.plan(e1["type"], e2["type"], False)
            ends2 = (e1, e2) if p["s"] == e1["type"] else (e2, e1)
            p["lw"] = (labw(ends2[0]), labw(ends2[1]))
            items.append((r, ends2, p))
        else:
            items.append((r, None, None))
    R.sideswap()
    R.assign()
    R.finish()
    out, mid = [], 0
    for r, ends2, p in items:
        if r[0] != "assoc" and p["kind"] == "genchild":
            if p["first"]:
                out += R.render_set(p["group"])
            continue
        if r[0] != "assoc":
            style = {"gen": "uml generalization", "real": "uml realization",
                     "dep": "uml dependency"}[r[0]]
            q = R.render(p)
            lab = "\\guillemotleft\\,%s\\,\\guillemotright" % r[3] if r[3] else ""
            out.append("\\umlrel[%s%s]{%s}{%s}{%s}" % (style, q["opt"], q["sa"], q["ea"], lab))
            continue
        ae, ends = r[1], r[2]
        if p is None:
            mid += 1
            dn = "D%d" % mid
            out.append("\\umlassocdiamond[at={(%smm,%smm)}]{%s}" % (
                num(sum(pos[e["type"]][0] for e in ends) / len(ends)),
                num(sum(pos[e["type"]][1] for e in ends) / len(ends)), dn))
            for e in ends:
                out.append("\\umlassoc[uml association]{%s}{%s}{}{}{%s}{%s}{}" % (
                    dn, names[e["type"]], esc(e["name"]), esc(e["mult"])))
            continue
        e1, e2 = ends2
        q = R.render(p)
        if r[3] and q["nm"]:
            q["opt"] += ",name at=umlnm%d" % (len(R.defs) + 1)
            R.defs.append("\\coordinate (umlnm%d) at (%s);" % (len(R.defs) + 1, q["nm"]))
        ts, te = tip_at(e1, e2), tip_at(e2, e1)
        opt = "uml tips={%s}{%s},uml start shift=%smm,uml end shift=%smm%s%s" % (
            tip_text(ts), tip_text(te), num(shift_of(ts)), num(shift_of(te)),
            ",uml vertical" if q["vert"] else "", q["opt"])
        isac = ae.get("xtype") == "AssociationClass"
        if isac:
            opt += ",mid=umlmid" + names[ae.get("id")]
        out.append("\\umlassoc[%s]{%s}{%s}{%s}{%s}{%s}{%s}{%s}" % (
            opt, q["sa"], q["ea"], esc(e1["name"]), esc(e1["mult"]), esc(e2["name"]),
            esc(e2["mult"]), esc(r[3])))
        if isac:
            out.append("\\umlassocclass{%s}{umlmid%s}" % (names[ae.get("id")], names[ae.get("id")]))
    L = ["\\begin{tikzpicture}[uml diagram]"]
    for i in m.order:
        b = m.boxes[i]
        opt = "at={(%smm,%smm)},name=%s" % (num(pos[i][0]), num(pos[i][1]), names[i])
        att, ops = "\\\\ ".join(b.attrs), "\\\\ ".join(b.ops)
        nm = esc(b.name)
        if b.kind == "actor":
            L.append("\\umlactor[%s]{x}{%s}" % (opt, nm))
        elif b.kind == "usecase":
            L.append("\\umlusecase[%s]{x}{%s}" % (opt, nm))
        elif b.kind == "component":
            L.append("\\umlcomponent[%s]{%s}" % (opt, nm))
        elif b.kind == "node":
            L.append("\\umlnode[%s]{%s}{}" % (opt, nm))
        elif b.kind == "artifact":
            L.append("\\umlartifact[%s]{%s}{}" % (opt, nm))
        elif b.kind == "package":
            L.append("\\umlpackage[%s]{%s}{}" % (opt, nm))
        elif b.kind == "class":
            cmd = "umlabstractclass" if b.abstract else ("umlactiveclass" if b.active else "umlclass")
            L.append("\\%s[%s]{%s}{%s}{%s}" % (cmd, opt, nm, att, ops))
        elif b.kind == "interface":
            L.append("\\umlinterface[%s]{%s}{%s}{%s}" % (opt, nm, att, ops))
        elif b.kind == "datatype":
            L.append("\\umldatatype[%s]{%s}{%s}{%s}" % (opt, nm, att, ops))
        elif b.kind == "primitive":
            L.append("\\umlprimitive[%s]{%s}" % (opt, nm))
        else:
            L.append("\\umlenumeration[%s]{%s}{%s}" % (opt, nm, att))
    L += R.defs + R.buses + out
    for w in R.warn:
        sys.stderr.write("uml2tikz: warning: %s\n" % w)
    xmax = max([pos[i][0] + pos[i][2] / 2.0 for i in pos] + [0])
    ytop = max([pos[i][1] + pos[i][3] / 2.0 for i in pos] + [0])
    for k, (txt, tg) in enumerate(m.notes):
        lines = wrap(txt, 26)
        nw = max(len(x) for x in lines) * 1.8 + 8
        L.append("\\umlnote[at={(%smm,%smm)},name=NT%d]{%s}" % (
            num(xmax + 12 + nw / 2.0), num(ytop - 6 - 18 * k), k + 1,
            "\\\\ ".join(esc(x) for x in lines)))
        for t in tg:
            L.append("\\draw[uml link] (NT%d) -- (%s);" % (k + 1, names[t]))
    L.append("\\end{tikzpicture}")
    return "\n".join(L) + "\n"

def convert(path, diagram=None):
    m = build(parse_file(path), diagram)
    for w in m.warn:
        sys.stderr.write("uml2tikz: warning: %s\n" % w)
    return write(m)

def main(argv):
    if len(argv) < 2 or argv[1] in ("-h", "--help"):
        print("usage: uml2tikz.py3 model.xmi [-o out.tex] [--diagram NAME]")
        return 0
    out, dg, i = None, None, 2
    while i < len(argv):
        if argv[i] == "-o":
            out, i = argv[i + 1], i + 2
        elif argv[i] == "--diagram":
            dg, i = argv[i + 1], i + 2
        else:
            i += 1
    txt = convert(argv[1], dg)
    if out:
        with open(out, "w", encoding="utf-8", newline="\n") as f:
            f.write(txt)
    else:
        sys.stdout.buffer.write(txt.encode("utf-8"))
    return 0

if __name__ == "__main__":
    sys.exit(main(sys.argv))
