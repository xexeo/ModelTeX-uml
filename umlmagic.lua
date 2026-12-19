%%
%% This is file `umlmagic.lua',
%% generated with the docstrip utility.
%%
%% The original source files were:
%%
%% umlmagic.dtx  (with options: `lua')
%% 
%% IMPORTANT NOTICE:
%% 
%% For the copyright see the source file.
%% 
%% Any modified versions of this file must be renamed
%% with new filenames distinct from umlmagic.lua.
%% 
%% For distribution of the original source see the terms
%% for copying and modification in the file umlmagic.dtx.
%% 
%% This generated file may be distributed as long as the
%% original source files, as listed above, are part of the
%% same distribution. (The sources need not necessarily be
%% in the same archive or directory.)
local M = {}

local VIS = {public = "\\umlpub", private = "\\umlpri", protected = "\\umlpro",
             package = "\\umlpkg"}
local ESC = {["\\"] = "\\textbackslash{}", ["&"] = "\\&", ["%"] = "\\%", ["$"] = "\\$",
             ["#"] = "\\#", ["_"] = "\\_", ["{"] = "\\{", ["}"] = "\\}",
             ["~"] = "\\textasciitilde{}", ["^"] = "\\textasciicircum{}",
             ["["] = "{[}", ["]"] = "{]}"}
local KINDS = {Class = "class", AssociationClass = "class", Interface = "interface",
               DataType = "datatype", PrimitiveType = "primitive",
               Enumeration = "enumeration",
               Actor = "actor", UseCase = "usecase", Component = "component",
               Node = "node", Device = "node", ExecutionEnvironment = "node",
               Artifact = "artifact", Package = "package"}
local SHIFT = {["uml open"] = 3.5, ["uml diamond"] = 6.0, ["uml filled diamond"] = 6.0}
local GAP, VGAP, MAXW = 24.0, 28.0, 170.0

local function esc(s)
  return (s:gsub("[\\&%%$#_{}~%^%[%]]", function(c) return ESC[c] end))
end

local function ulen(s) return utf8.len(s) or #s end

local function num(x)
  local t = string.format("%.1f", x):gsub("0+$", ""):gsub("%.$", "")
  if t == "-0" or t == "" then return "0" end
  return t
end

local function split(s)
  local out = {}
  for w in (s or ""):gmatch("%S+") do out[#out + 1] = w end
  return out
end

local function contains(list, x)
  for _, v in ipairs(list) do if v == x then return true end end
  return false
end

local function index_of(list, x)
  for k, v in ipairs(list) do if v == x then return k end end
end

local function remove_value(list, x)
  table.remove(list, index_of(list, x))
end

local function sorted(list, key)
  local out, keys = {}, {}
  for _, v in ipairs(list) do
    local k = key(v)
    local pos = #out + 1
    while pos > 1 and (keys[pos - 1][1] > k[1] or
          (keys[pos - 1][1] == k[1] and keys[pos - 1][2] > k[2])) do
      pos = pos - 1
    end
    table.insert(out, pos, v)
    table.insert(keys, pos, k)
  end
  return out
end
-- XML reader: elements, attributes, text, entities, comments, CDATA, prolog.
local ENT = {lt = "<", gt = ">", amp = "&", quot = '"', apos = "'"}

local function unescape(s)
  return (s:gsub("&(#?x?%w+);", function(e)
    if ENT[e] then return ENT[e] end
    local n = e:match("^#x(%x+)$")
    if n then return utf8.char(tonumber(n, 16)) end
    n = e:match("^#(%d+)$")
    if n then return utf8.char(tonumber(n)) end
  end))
end

local function parse_attrs(s)
  local attrs = {}
  for k, q, v in s:gmatch("([%w_:%.%-]+)%s*=%s*([\"'])(.-)%2") do
    local prefix, name = k:match("^([%w_%.%-]+):([%w_%.%-]+)$")
    if prefix == "xmi" and name == "type" then
      attrs.xtype = unescape(v):match("([^:]*)$")
    elseif prefix == "xmlns" or k == "xmlns" then
      attrs[k] = v
    else
      attrs[name or k] = unescape(v)
    end
  end
  return attrs
end

local function new_node(tag, attrs)
  return {tag = tag, attrs = attrs, children = {}, text = ""}
end

local function get(n, k, default)
  local v = n.attrs[k]
  if v == nil then return default end
  return v
end

local function kids(n, tag)
  local out = {}
  for _, c in ipairs(n.children) do if c.tag == tag then out[#out + 1] = c end end
  return out
end

local function kid(n, tag)
  for _, c in ipairs(n.children) do if c.tag == tag then return c end end
end

-- Position of the ">" that closes the tag that starts at s. A ">" inside a quoted value
-- (a name such as "a > b") does not close it. Instead of looking at one character at a time
-- (one string allocated per character), the search jumps with string.find to the next
-- quote or ">", so the cost is proportional to the number of attributes, not of characters.
local function tag_end(src, s)
  local k = s + 1
  while true do
    local p = src:find("[\"'>]", k)
    if not p then return #src end
    local c = src:sub(p, p)
    if c == ">" then return p end
    local q = src:find(c, p + 1, true)
    if not q then return #src end
    k = q + 1
  end
end

function M.parse(src)
  local root = new_node("#root", {})
  local stack, pos = {root}, 1
  while true do
    local s, e = src:find("<", pos, true)
    if not s then break end
    local text = src:sub(pos, s - 1)
    if text:find("%S") then
      local top = stack[#stack]
      top.text = (top.text .. unescape(text)):gsub("^%s+", ""):gsub("%s+$", "")
    end
    if src:sub(s, s + 3) == "<!--" then
      local _, e2 = src:find("-->", s, true)
      pos = (e2 or #src) + 1
    elseif src:sub(s, s + 8) == "<![CDATA[" then
      local c1, c2 = src:find("]]>", s, true)
      local top = stack[#stack]
      top.text = top.text .. src:sub(s + 9, (c1 or #src + 1) - 1)
      pos = (c2 or #src) + 1
    elseif src:sub(s, s + 1) == "<?" or src:sub(s, s + 1) == "<!" then
      local _, e2 = src:find(">", s, true)
      pos = (e2 or #src) + 1
    elseif src:sub(s, s + 1) == "</" then
      local _, e2 = src:find(">", s, true)
      if #stack > 1 then stack[#stack] = nil end
      pos = (e2 or #src) + 1
    else
      local e2 = tag_end(src, s)
      local body = src:sub(s + 1, e2 - 1)
      local selfclose = body:sub(-1) == "/"
      if selfclose then body = body:sub(1, -2) end
      local name, rest = body:match("^([^%s/]+)%s*(.*)$")
      local tag = name:match("([^:]*)$")
      local node = new_node(tag, parse_attrs(rest))
      local top = stack[#stack]
      top.children[#top.children + 1] = node
      if not selfclose then stack[#stack + 1] = node end
      pos = e2 + 1
    end
  end
  return root.children[1]
end

local function walk(node, fn)
  fn(node)
  for _, c in ipairs(node.children) do walk(c, fn) end
end
local function type_name(m, node)
  local t = get(node, "type")
  if t and m.byid[t] then return get(m.byid[t], "name", "") end
  local k = kid(node, "type")
  if k then
    local ref = get(k, "href") or get(k, "idref") or ""
    if m.byid[ref] then return get(m.byid[ref], "name", "") end
    return ref:match("([^#]*)$")
  end
  return t or ""
end

local function bound(node, tag)
  local k = kid(node, tag)
  if not k then return nil end
  local v = get(k, "value", tag == "lowerValue" and "0" or "1")
  if v == "*" or v == "-1" then return "*" end
  return v
end

local function mult(node)
  local lo, up = bound(node, "lowerValue"), bound(node, "upperValue")
  if lo == nil and up == nil then return "" end
  lo, up = lo or "1", up or "1"
  if lo == up then return lo end
  if lo == "0" and up == "*" then return "*" end
  return lo .. ".." .. up
end

local function prop_string(m, p)
  local out = {}
  if get(p, "isReadOnly") == "true" then out[#out + 1] = "readOnly" end
  if get(p, "isOrdered") == "true" then out[#out + 1] = "ordered" end
  if get(p, "isUnique") == "false" then out[#out + 1] = "nonunique" end
  if get(p, "isDerivedUnion") == "true" then out[#out + 1] = "union" end
  for _, sid in ipairs(split(get(p, "subsettedProperty", ""))) do
    if m.byid[sid] then out[#out + 1] = "subsets " .. get(m.byid[sid], "name", "") end
  end
  return out
end

local function fmt_attr(m, p)
  local txt = (get(p, "isDerived") == "true" and "/" or "") .. esc(get(p, "name", ""))
  local t, mu = esc(type_name(m, p)), mult(p)
  if t ~= "" then
    txt = txt .. " : " .. t
    if mu ~= "" and mu ~= "1" then txt = txt .. "[" .. esc(mu) .. "]" end
  end
  local d = kid(p, "defaultValue")
  if d then txt = txt .. " = " .. esc(get(d, "value", get(d, "body", ""))) end
  local pr = prop_string(m, p)
  if #pr > 0 then txt = txt .. " \\{" .. esc(table.concat(pr, ", ")) .. "\\}" end
  if get(p, "isStatic") == "true" then txt = "\\umlstatic{" .. txt .. "}" end
  return (VIS[get(p, "visibility", "public")] or "\\umlpub") .. " " .. txt
end

local function fmt_oper(m, o)
  local ps, ret = {}, ""
  for _, q in ipairs(kids(o, "ownedParameter")) do
    local d = get(q, "direction", "in")
    if d == "return" then
      ret = esc(type_name(m, q))
    else
      local t = esc(type_name(m, q))
      ps[#ps + 1] = (d == "in" and "" or d .. " ") .. esc(get(q, "name", "")) ..
                    (t ~= "" and " : " .. t or "")
    end
  end
  local txt = esc(get(o, "name", "")) .. "(" .. table.concat(ps, ", ") .. ")"
  if ret ~= "" then txt = txt .. " : " .. ret end
  if get(o, "isStatic") == "true" then txt = "\\umlstatic{" .. txt .. "}" end
  if get(o, "isAbstract") == "true" then txt = "\\umlabs{" .. txt .. "}" end
  return (VIS[get(o, "visibility", "public")] or "\\umlpub") .. " " .. txt
end
local function make_box(m, e)
  local b = {id = get(e, "id"), kind = KINDS[get(e, "xtype")], name = get(e, "name", "")}
  b.abstract = get(e, "isAbstract") == "true"
  b.active = get(e, "isActive") == "true"
  b.attrs, b.ops = {}, {}
  for _, p in ipairs(kids(e, "ownedAttribute")) do
    if get(p, "association") == nil then b.attrs[#b.attrs + 1] = fmt_attr(m, p) end
  end
  for _, lit in ipairs(kids(e, "ownedLiteral")) do
    b.attrs[#b.attrs + 1] = esc(get(lit, "name", ""))
  end
  for _, o in ipairs(kids(e, "ownedOperation")) do b.ops[#b.ops + 1] = fmt_oper(m, o) end
  local ext = kid(e, "Extension")
  local lay = ext and kid(ext, "layout")
  if lay then
    b.hx, b.hy = tonumber(get(lay, "x", "0")), tonumber(get(lay, "y", "0"))
  end
  return b
end

local function assoc_ends(m, a)
  local ids = split(get(a, "memberEnd", ""))
  if #ids == 0 then
    for _, c in ipairs(kids(a, "memberEnd")) do ids[#ids + 1] = get(c, "idref") end
  end
  local nav = {}
  for _, v in ipairs(split(get(a, "navigableOwnedEnd", ""))) do nav[v] = true end
  for _, c in ipairs(kids(a, "navigableOwnedEnd")) do nav[get(c, "idref")] = true end
  local ends = {}
  for _, i in ipairs(ids) do
    local p = m.byid[i]
    if p and m.boxes[get(p, "type")] then
      local owner = m.owner[i]
      ends[#ends + 1] = {name = get(p, "name", ""), type = get(p, "type"), mult = mult(p),
                         agg = get(p, "aggregation", "none"),
                         nav = (owner ~= nil and m.boxes[owner] ~= nil) or nav[i] == true}
    end
  end
  return ends
end
function M.build(root, which)
  local m = {byid = {}, warn = {}, owner = {}}
  walk(root, function(n) if get(n, "id") then m.byid[get(n, "id")] = n end end)
  walk(root, function(n)
    for _, p in ipairs(kids(n, "ownedAttribute")) do m.owner[get(p, "id")] = get(n, "id") end
  end)
  local scope = root
  if which then
    local found
    walk(root, function(n)
      if not found and get(n, "xtype") == "Package" and get(n, "name") == which then found = n end
    end)
    if found then scope = found
    else m.warn[#m.warn + 1] = "diagram '" .. which .. "' not found; using the whole model" end
  end
  local elems, hosts = {}, {scope}
  local function collect(n)
    hosts[#hosts + 1] = n
    for _, c in ipairs(n.children) do
      if c.tag == "packagedElement" then
        elems[#elems + 1] = c
        if get(c, "xtype") == "Package" then collect(c) end
      elseif c.tag == "Model" or c.tag == "Package" then
        collect(c)
      end
    end
  end
  if scope.tag == "XMI" then
    for _, c in ipairs(scope.children) do
      if c.tag == "Model" or c.tag == "Package" then collect(c) end
    end
  else
    collect(scope)
  end
  m.boxes, m.order, m.rels, m.notes = {}, {}, {}, {}
  -- A package is drawn as a box only when a relation of the package diagram
  -- (import, merge, dependency) mentions it; otherwise it is just a container.
  local refd = {}
  for _, e in ipairs(elems) do
    local t = get(e, "xtype", "")
    for _, k in ipairs(kids(e, "packageImport")) do
      refd[get(e, "id", "")] = true; refd[get(k, "importedPackage", "")] = true
    end
    for _, k in ipairs(kids(e, "packageMerge")) do
      refd[get(e, "id", "")] = true; refd[get(k, "mergedPackage", "")] = true
    end
    if t == "Dependency" or t == "Usage" or t == "Abstraction" then
      refd[get(e, "client", "")] = true; refd[get(e, "supplier", "")] = true
    end
  end
  local function boxed(e)
    local t = get(e, "xtype", "")
    return KINDS[t] ~= nil and (t ~= "Package" or refd[get(e, "id", "")] == true)
  end
  for _, e in ipairs(elems) do
    if boxed(e) then
      local b = make_box(m, e)
      m.boxes[b.id] = b
      m.order[#m.order + 1] = b.id
    end
  end
  for _, e in ipairs(elems) do
    if boxed(e) then
      local id = get(e, "id")
      local function link(kind, a, b, label)
        if m.boxes[a or ""] and m.boxes[b or ""] then
          m.rels[#m.rels + 1] = {kind, a, b, label}
        end
      end
      for _, k in ipairs(kids(e, "include")) do link("dep", id, get(k, "addition"), "include") end
      for _, k in ipairs(kids(e, "extend")) do link("dep", id, get(k, "extendedCase"), "extend") end
      for _, k in ipairs(kids(e, "packageImport")) do link("dep", id, get(k, "importedPackage"), "import") end
      for _, k in ipairs(kids(e, "packageMerge")) do link("dep", id, get(k, "mergedPackage"), "merge") end
      for _, k in ipairs(kids(e, "deployment")) do link("dep", get(k, "deployedArtifact"), id, "deploy") end
      for _, k in ipairs(kids(e, "manifestation")) do link("dep", id, get(k, "utilizedElement"), "manifest") end
      for _, k in ipairs(kids(e, "realization")) do link("real", get(k, "realizingClassifier"), id, "") end
      for _, g in ipairs(kids(e, "generalization")) do
        if m.boxes[get(g, "general", "")] then
          m.rels[#m.rels + 1] = {"gen", get(e, "id"), get(g, "general"), ""}
        end
      end
      for _, g in ipairs(kids(e, "interfaceRealization")) do
        if m.boxes[get(g, "contract", "")] then
          m.rels[#m.rels + 1] = {"real", get(e, "id"), get(g, "contract"), ""}
        end
      end
    end
  end
  for _, e in ipairs(elems) do
    local t = get(e, "xtype", "")
    if t == "Dependency" or t == "Usage" or t == "Realization" or t == "Abstraction" then
      local cl, su = get(e, "client", ""), get(e, "supplier", "")
      if m.boxes[cl] and m.boxes[su] then
        local st = (t == "Usage" and "use") or (t == "Abstraction" and "abstraction") or ""
        m.rels[#m.rels + 1] = {t == "Realization" and "real" or "dep", cl, su, st}
      end
    end
  end
  for _, e in ipairs(elems) do
    local t = get(e, "xtype", "")
    if t == "Association" or t == "AssociationClass" then
      local ends = assoc_ends(m, e)
      if #ends >= 2 then m.rels[#m.rels + 1] = {"assoc", e, ends, get(e, "name", "")} end
    end
  end
  local seen = {}
  local all = {}
  for _, h in ipairs(hosts) do all[#all + 1] = h end
  for _, h in ipairs(elems) do all[#all + 1] = h end
  for _, host in ipairs(all) do
    for _, cm in ipairs(kids(host, "ownedComment")) do
      if not seen[get(cm, "id", "")] then
        seen[get(cm, "id", "")] = true
        local body = get(cm, "body")
        if not body then
          local bk = kid(cm, "body")
          body = bk and bk.text or ""
        end
        local tg = {}
        for _, x in ipairs(split(get(cm, "annotatedElement", ""))) do
          if m.boxes[x] then tg[#tg + 1] = x end
        end
        if #tg == 0 and m.boxes[get(host, "id", "")] then tg[1] = get(host, "id") end
        m.notes[#m.notes + 1] = {body, tg}
      end
    end
  end
  return m
end
local function vis_len(s)
  s = s:gsub("\\%a+ *", "x")
  s = s:gsub("\\.", "x")
  return ulen(s)
end

local function box_size(b)
  if b.kind == "actor" then return 18.0, 26.0 end
  local ln = 6
  local rows = {b.name}
  for _, r in ipairs(b.attrs) do rows[#rows + 1] = r end
  for _, r in ipairs(b.ops) do rows[#rows + 1] = r end
  for _, r in ipairs(rows) do ln = math.max(ln, vis_len(r)) end
  local w = math.max(16.0, ln * 1.55 + 4.0)
  local h = 7.0 + 3.9 * (#b.attrs + #b.ops) +
            2.5 * ((#b.attrs > 0 and 1 or 0) + (#b.ops > 0 and 1 or 0))
  if b.kind == "interface" or b.kind == "enumeration" or b.kind == "datatype" or
     b.kind == "primitive" then h = h + 3.5 end
  if b.kind == "usecase" then return math.max(30.0, ln * 1.6 + 12.0), 16.0 end
  if b.kind == "component" or b.kind == "node" or b.kind == "artifact" then
    return math.max(26.0, ln * 1.7 + 8.0), 16.0
  end
  if b.kind == "package" then return math.max(24.0, ln * 1.6 + 6.0), 14.0 end
  return w, h
end

local function tip_at(near, far)
  local t = {}
  if far.agg == "composite" then t[#t + 1] = "uml filled diamond"
  elseif far.agg == "shared" then t[#t + 1] = "uml diamond" end
  if near.nav and not far.nav then t[#t + 1] = "uml open" end
  return t
end

local function tip_text(t)
  if #t == 0 then return "" end
  if #t == 1 then return t[1] end
  return "{" .. table.concat(t, "}{") .. "}"
end

local function shift_of(t)
  local s = 1.0
  for _, x in ipairs(t) do s = math.max(s, SHIFT[x]) end
  return s
end

local function upper_lower(r)
  if r[1] == "gen" or r[1] == "real" then return r[3], r[2] end
  if r[1] == "dep" then return r[2], r[3] end
  if r[1] == "assoc" and #r[3] == 2 then
    local e1, e2 = r[3][1], r[3][2]
    for _, pr in ipairs({{e1, e2}, {e2, e1}}) do
      if pr[2].agg ~= "none" then return pr[1].type, pr[2].type end
    end
    for _, pr in ipairs({{e1, e2}, {e2, e1}}) do
      if pr[1].nav and not pr[2].nav then return pr[2].type, pr[1].type end
    end
  end
end

local function reaches(down, x, y)
  local stack, seen = {x}, {}
  while #stack > 0 do
    local v = table.remove(stack)
    if v == y then return true end
    if not seen[v] then
      seen[v] = true
      for _, w in ipairs(down[v] or {}) do stack[#stack + 1] = w end
    end
  end
  return false
end

local function chain(row, nb)
  local left, out = {}, {}
  for _, v in ipairs(row) do left[#left + 1] = v end
  while #left > 0 do
    local cur = table.remove(left, 1)
    out[#out + 1] = cur
    while true do
      local nxt
      for _, j in ipairs(left) do
        if contains(nb[cur], j) then nxt = j break end
      end
      if not nxt then break end
      cur = nxt
      remove_value(left, cur)
      out[#out + 1] = cur
    end
  end
  return out
end

local function split_row(row, size)
  local parts, cur, w = {}, {}, 0.0
  for _, i in ipairs(row) do
    if #cur > 0 and w + GAP + size[i][1] > MAXW then
      parts[#parts + 1] = cur
      cur, w = {}, 0.0
    end
    w = w + size[i][1] + (#cur > 0 and GAP or 0.0)
    cur[#cur + 1] = i
  end
  parts[#parts + 1] = cur
  return parts
end
local function layout(m)
  local ids = m.order
  local down, up, nb = {}, {}, {}
  for _, i in ipairs(ids) do nb[i] = {} end
  for _, r in ipairs(m.rels) do
    local ts = {}
    if r[1] == "assoc" then
      for _, e in ipairs(r[3]) do ts[#ts + 1] = e.type end
    else
      ts = {r[2], r[3]}
    end
    for _, x in ipairs(ts) do
      for _, y in ipairs(ts) do
        if y ~= x then nb[x][#nb[x] + 1] = y end
      end
    end
    local u, l = upper_lower(r)
    if u and u ~= l and not reaches(down, l, u) then
      down[u] = down[u] or {}
      down[u][#down[u] + 1] = l
      up[l] = up[l] or {}
      up[l][#up[l] + 1] = u
    end
  end
  local level = {}
  for _, i in ipairs(ids) do level[i] = 0 end
  for _ = 1, #ids + 1 do
    local changed = false
    for _, i in ipairs(ids) do
      for _, p in ipairs(up[i] or {}) do
        if level[i] < level[p] + 1 then
          level[i] = level[p] + 1
          changed = true
        end
      end
    end
    if not changed then break end
  end
  local bylevel, lvs = {}, {}
  for _, i in ipairs(ids) do
    if not bylevel[level[i]] then
      bylevel[level[i]] = {}
      lvs[#lvs + 1] = level[i]
    end
    table.insert(bylevel[level[i]], i)
  end
  table.sort(lvs)
  local order = {}
  for _, lv in ipairs(lvs) do
    order[lv] = (lv == lvs[1]) and chain(bylevel[lv], nb) or bylevel[lv]
  end
  for _, sweep in ipairs({1, -1, 1}) do
    local seq = {}
    for k = 1, #lvs do seq[k] = sweep == 1 and lvs[k] or lvs[#lvs + 1 - k] end
    for _, lv in ipairs(seq) do
      local adj = lv - sweep
      if order[adj] then
        local at, cur, nat, ncur = {}, {}, 0, 0
        for k, j in ipairs(order[adj]) do at[j] = k - 1; nat = nat + 1 end
        for k, j in ipairs(order[lv]) do cur[j] = k - 1; ncur = ncur + 1 end
        order[lv] = sorted(order[lv], function(i)
          local sum, cnt = 0.0, 0
          for _, j in ipairs(nb[i]) do
            if at[j] then
              sum = sum + at[j] / math.max(1.0, nat - 1.0)
              cnt = cnt + 1
            end
          end
          return {cnt > 0 and sum / cnt or cur[i] / math.max(1.0, ncur - 1.0), cur[i]}
        end)
      end
    end
  end
  local pos, rows, y, n = {}, {}, 0.0, 0
  for _, lv in ipairs(lvs) do
    local size = {}
    for _, i in ipairs(order[lv]) do
      local w, h = box_size(m.boxes[i])
      size[i] = {w, h}
    end
    for _, part in ipairs(split_row(order[lv], size)) do
      n = n + 1
      rows[n] = part
      local tw = GAP * (#part - 1)
      local hmax = 0.0
      for _, i in ipairs(part) do
        tw = tw + size[i][1]
        hmax = math.max(hmax, size[i][2])
      end
      local x = -tw / 2.0
      for _, i in ipairs(part) do
        local w, h = size[i][1], size[i][2]
        pos[i] = {x + w / 2.0, y - hmax / 2.0, w, h}
        x = x + w + GAP
      end
      y = y - hmax - VGAP
    end
  end
  for _, i in ipairs(ids) do
    if m.boxes[i].hx then pos[i] = {m.boxes[i].hx, m.boxes[i].hy, pos[i][3], pos[i][4]} end
  end
  return pos, rows, n
end
-- Visits the permutations of 1..n in lexicographic order, one array reused
-- for all of them (the next permutation is computed in place), so the memory
-- is O(n) instead of the O(n * n!) of a list of all permutations. The visitor
-- returns true to stop early. The order is the lexicographic one, so that the
-- first permutation with the fewest crossings is the same as before.
local function each_perm(n, visit)
  local a = {}
  for k = 1, n do a[k] = k end
  while true do
    if visit(a) then return end
    local i = n - 1
    while i >= 1 and a[i] > a[i + 1] do i = i - 1 end
    if i < 1 then return end
    local j = n
    while a[j] < a[i] do j = j - 1 end
    a[i], a[j] = a[j], a[i]
    local l, r = i + 1, n
    while l < r do a[l], a[r] = a[r], a[l]; l = l + 1; r = r - 1 end
  end
end

-- Width reserved for the name and the multiplicity written at an end of an association.
local function labw(e)
  local n = math.max(ulen(e.name), ulen(e.mult))
  if n > 0 then return 1.5 * n + 2.0 end
  return 0.0
end

local Router = {}
Router.__index = Router

local function new_router(pos, rows, nrows, names, order)
  local R = setmetatable({pos = pos, names = names, buses = {}, warn = {}, rows = rows,
                          where = {}, rowtop = {}, plans = {}, ports = {}, defs = {},
                          groups = {}, cors = {}, use = {}, order = order}, Router)
  for lv = 1, nrows do
    local row = rows[lv]
    local top = -1e30
    for k, i in ipairs(row) do
      top = math.max(top, pos[i][2] + pos[i][4] / 2.0)
      R.where[i] = {lv, k}
    end
    R.rowtop[lv] = top
  end
  return R
end

function Router:add(p)
  self.plans[#self.plans + 1] = p
  p.id = #self.plans
  return p
end

function Router:plan(a, b, keep, tip)
  local pos, w = self.pos, self.where
  local p
  if a == b then
    p = {kind = "loop", s = a, e = a, ss = "north", es = "north", vert = false}
  elseif math.abs(pos[a][2] - pos[b][2]) < 1.0 then
    if not keep and pos[a][1] > pos[b][1] then a, b = b, a end
    if w[a][1] == w[b][1] and math.abs(w[a][2] - w[b][2]) == 1 then
      local d1, d2 = "west", "east"
      if pos[a][1] <= pos[b][1] then d1, d2 = "east", "west" end
      p = {kind = "row", s = a, e = b, ss = d1, es = d2, vert = false}
    else
      p = {kind = "top", s = a, e = b, ss = "north", es = "north", vert = false}
    end
  else
    local top, bot = b, a
    if pos[a][2] > pos[b][2] then top, bot = a, b end
    if not keep and top ~= a then a, b = b, a end
    p = {kind = "gap", s = a, e = b, ss = a == bot and "north" or "south",
         es = b == bot and "north" or "south", vert = true, top = top, bot = bot}
    if w[bot][1] - w[top][1] > 1 then
      p.kind = "far"
    elseif math.abs(pos[top][1] - pos[bot][1]) < 3.0 then
      p.kind = "straight"
    end
  end
  p.tip = tip or false
  p.lw = {0.0, 0.0}
  return self:add(p)
end

function Router:plan_set(kind, parent, kids)
  local g = {kind = kind, parent = parent, kids = kids, plans = {}}
  for k, c in ipairs(kids) do
    local p = self:add({kind = "genchild", s = c, e = parent, ss = "north", es = "south",
                        vert = true, tip = true, lw = {0.0, 0.0}, first = (k == 1), group = g})
    g.plans[#g.plans + 1] = p
  end
  self.groups[#self.groups + 1] = g
  return g
end

function Router:sideswap()
  local tipuse = {}
  for _, p in ipairs(self.plans) do
    if p.kind ~= "loop" and p.tip then tipuse[p.e .. "|" .. p.es] = true end
  end
  for _, p in ipairs(self.plans) do
    if p.kind == "gap" and not p.tip and tipuse[p.top .. "|south"] then
      local top, bot = p.top, p.bot
      local xt, wt = self.pos[top][1], self.pos[top][3]
      local xb = self.pos[bot][1]
      local side
      if xb < xt - wt / 2.0 - 10.0 then side = "west"
      elseif xb > xt + wt / 2.0 + 10.0 then side = "east" end
      if side then
        local lo, hi = math.min(xb, xt), math.max(xb, xt)
        local blocked = false
        for _, i in ipairs(self.rows[self.where[top][1]]) do
          if i ~= top and lo < self.pos[i][1] + self.pos[i][3] / 2.0 and
             hi > self.pos[i][1] - self.pos[i][3] / 2.0 then blocked = true end
        end
        if not blocked then
          if p.s == top then p.ss = side else p.es = side end
          p.kind = "lroute"
        end
      end
    end
  end
end

function Router:clear(p, x)
  local ya, yb = self.pos[p.s][2], self.pos[p.e][2]
  for _, i in ipairs(self.order) do
    if i ~= p.s and i ~= p.e then
      local bx, by, bw, bh = table.unpack(self.pos[i])
      if math.abs(bx - x) < bw / 2.0 + 2.0 and math.min(ya, yb) < by + bh / 2.0 and
         math.max(ya, yb) > by - bh / 2.0 then return false end
    end
  end
  return true
end

function Router:assign()
  local use, keys = {}, {}
  for _, p in ipairs(self.plans) do
    if p.kind ~= "loop" then
      local ends = {{p.s, p.ss, p.e, false, p.lw[1]}, {p.e, p.es, p.s, p.tip, p.lw[2]}}
      for _, t in ipairs(ends) do
        local who, side, other, tip, lw = t[1], t[2], t[3], t[4], t[5]
        local ox = self.pos[other][1]
        local skip = false
        if p.kind == "genchild" and who == p.e then
          if not p.first then
            skip = true
          else
            local pl = p.group.plans
            ox = 0.0
            for _, q in ipairs(pl) do ox = ox + self.pos[q.s][1] end
            ox = ox / #pl
          end
        end
        if not skip then
          local k = who .. "|" .. side
          if not use[k] then use[k] = {}; keys[#keys + 1] = k end
          table.insert(use[k], {tip and 0 or 1, ox, p.id, who, lw, side})
        end
      end
    end
  end
  self.use = use
  for _, k in ipairs(keys) do
    local lst = sorted(use[k], function(t) return {t[1], t[2]} end)
    use[k] = lst
    local cnt = #lst
    local who, side = lst[1][4], lst[1][6]
    local wd = (side == "north" or side == "south") and self.pos[who][3] or self.pos[who][4]
    local lwm = 0.0
    for _, t in ipairs(lst) do lwm = math.max(lwm, t[5]) end
    if side == "east" or side == "west" then lwm = 0.0 end
    local st = math.max(lst[1][1] == 0 and 8.0 or 5.0, lwm)
    st = math.min(st, math.max(5.0, (wd - 4.0) / math.max(cnt - 1, 1)))
    for j, t in ipairs(lst) do
      local off = 0.0
      if cnt > 1 then off = (j - 1 - (cnt - 1) / 2.0) * st end
      self.ports[t[3] .. "|" .. t[4] .. "|" .. t[6]] = off
    end
  end
  for _, p in ipairs(self.plans) do
    if p.kind == "gap" or p.kind == "far" or p.kind == "straight" then
      local a, b = p.s, p.e
      local ka, kb = #use[a .. "|" .. p.ss], #use[b .. "|" .. p.es]
      if not (ka > 1 and kb > 1) then
        local xa, xb = self.pos[a][1], self.pos[b][1]
        local wa, wb = self.pos[a][3], self.pos[b][3]
        local pa, pb = self:port(p, a, p.ss), self:port(p, b, p.es)
        local x
        if ka == 1 and kb == 1 then
          local lo = math.max(xa - wa / 2.0, xb - wb / 2.0) + 3.0
          local hi = math.min(xa + wa / 2.0, xb + wb / 2.0) - 3.0
          if lo <= hi then x = math.min(math.max(xa, lo), hi) end
        elseif ka == 1 then
          x = xb + pb
          if math.abs(x - xa) > wa / 2.0 - 3.0 then x = nil end
        else
          x = xa + pa
          if math.abs(x - xb) > wb / 2.0 - 3.0 then x = nil end
        end
        if x and self:clear(p, x) then
          self.ports[p.id .. "|" .. a .. "|" .. p.ss] = x - xa
          self.ports[p.id .. "|" .. b .. "|" .. p.es] = x - xb
          p.kind = "straight"
        end
      end
    end
  end
end

function Router:port(p, who, side)
  return self.ports[p.id .. "|" .. who .. "|" .. side] or 0.0
end

function Router:point(p, who, side)
  local nm = self.names[who]
  local off = self:port(p, who, side)
  if math.abs(off) < 0.05 then return nm .. "." .. side end
  local cn = "umlp" .. (#self.defs + 1)
  local sh = (side == "north" or side == "south") and "xshift" or "yshift"
  self.defs[#self.defs + 1] = string.format("\\coordinate (%s) at ([%s=%smm]%s.%s);",
                                            cn, sh, num(off), nm, side)
  return cn
end

function Router:xy(p, who, side)
  local x, y, w, h = table.unpack(self.pos[who])
  local off = self:port(p, who, side)
  if math.abs(off) < 0.05 then off = 0.0 end
  if side == "north" then return {x + off, y + h / 2.0} end
  if side == "south" then return {x + off, y - h / 2.0} end
  if side == "east" then return {x + w / 2.0, y + off} end
  return {x - w / 2.0, y + off}
end

function Router:bus(y)
  self.buses[#self.buses + 1] = string.format("\\coordinate (umlbus%d) at (0mm,%smm);",
                                              #self.buses + 1, num(y))
  return "umlbus" .. #self.buses
end

function Router:corridor(p, xu, xl)
  local rt, rb = self.where[p.top][1], self.where[p.bot][1]
  local iv = {}
  for lv = rt + 1, rb - 1 do
    for _, i in ipairs(self.rows[lv]) do
      local x, y, w, h = table.unpack(self.pos[i])
      iv[#iv + 1] = {x - w / 2.0 - 4.0, x + w / 2.0 + 4.0}
    end
  end
  table.sort(iv, function(a, b) if a[1] ~= b[1] then return a[1] < b[1] end return a[2] < b[2] end)
  local free, cur = {}, -1e9
  for _, t in ipairs(iv) do
    if t[1] > cur then free[#free + 1] = {cur, t[1]} end
    cur = math.max(cur, t[2])
  end
  free[#free + 1] = {cur, 1e9}
  local pref, best, bc = (xu + xl) / 2.0, nil, nil
  for _, f in ipairs(free) do
    local lo, hi = f[1], f[2]
    if hi - lo >= 4.0 then
      for _, d in ipairs({0, 3, -3, 6, -6, 9, -9}) do
        local x = math.min(math.max(pref, lo + 2.0), hi - 2.0) + d
        if not (x < lo + 1.5 or x > hi - 1.5) then
          local c = math.abs(x - xu) + math.abs(x - xl) + math.abs(d) * 0.1
          for _, u in ipairs(self.cors) do
            if math.abs(x - u) < 2.5 then c = c + 100.0; break end
          end
          if bc == nil or c < bc - 1e-9 then best, bc = x, c end
        end
      end
    end
  end
  if best == nil then best = pref end
  self.cors[#self.cors + 1] = best
  return best
end

function Router:crossings(lst, perm)
  local c = 0
  local function span(e)
    local lo, hi = 1e30, -1e30
    for _, x in ipairs(e[2]) do lo = math.min(lo, x); hi = math.max(hi, x) end
    for _, x in ipairs(e[3]) do lo = math.min(lo, x); hi = math.max(hi, x) end
    return lo, hi
  end
  for i = 1, #perm do
    for j = i + 1, #perm do
      local A, B = lst[perm[i]], lst[perm[j]]
      local lo, hi = span(B)
      for _, x in ipairs(A[3]) do if lo + 0.5 < x and x < hi - 0.5 then c = c + 1 end end
      lo, hi = span(A)
      for _, x in ipairs(B[2]) do if lo + 0.5 < x and x < hi - 0.5 then c = c + 1 end end
    end
  end
  return c
end

function Router:finish()
  local ents, keys = {}, {}
  local function add(key, p, ups, lows)
    if not ents[key] then ents[key] = {}; keys[#keys + 1] = key end
    table.insert(ents[key], {p, ups, lows})
  end
  for _, p in ipairs(self.plans) do
    local k = p.kind
    if k ~= "loop" and k ~= "row" and k ~= "straight" then
      if k == "genchild" then
        if p.first then
          local g = p.group
          local lows = {}
          for _, q in ipairs(g.plans) do lows[#lows + 1] = self:xy(q, q.s, "north")[1] end
          add("g" .. self.where[g.kids[1]][1], g, {self:xy(p, g.parent, "south")[1]}, lows)
        end
      else
        local xs = self:xy(p, p.s, p.ss)[1]
        local xe = self:xy(p, p.e, p.es)[1]
        if k == "top" then
          add("t" .. self.where[p.s][1], p, {}, {xs, xe})
        else
          local xu, xl = xe, xs
          if p.s == p.top then xu, xl = xs, xe end
          if k == "gap" then
            add("g" .. self.where[p.bot][1], p, {xu}, {xl})
          else
            local xc = self:corridor(p, xu, xl)
            p.xc = xc
            add("g" .. (self.where[p.top][1] + 1), p, {xu}, {xc})
            add("g" .. self.where[p.bot][1], p, {xc}, {xl})
          end
        end
      end
    end
  end
  for _, key in ipairs(keys) do
    local lst = ents[key]
    local n = #lst
    local best = {}
    for k = 1, n do best[k] = k end
    if n > 1 and n <= 6 then
      local bc
      each_perm(n, function(pm)
        local c = self:crossings(lst, pm)
        if bc == nil or c < bc then bc, best = c, {table.unpack(pm)} end
        return c == 0   -- nothing can be better than no crossing
      end)
    end
    for rank, idx in ipairs(best) do
      local p = lst[idx][1]
      p.rank = p.rank or {}
      p.rank[key] = {rank - 1, n}
    end
  end
end

function Router:busy(p, key)
  local rank, n = p.rank[key][1], p.rank[key][2]
  local lv = tonumber(key:sub(2))
  if key:sub(1, 1) == "t" then return self.rowtop[lv] + 7.0 + 2.5 * (n - 1 - rank) end
  local st = math.min(2.4, (VGAP - 8.0) / math.max(n - 1, 1))
  return self.rowtop[lv] + VGAP / 2.0 + st * ((n - 1) / 2.0 - rank)
end

function Router:check(p, pts)
  for _, i in ipairs(self.order) do
    if i ~= p.s and i ~= p.e then
      local x, y, w, h = table.unpack(self.pos[i])
      for k = 1, #pts - 1 do
        local x1, y1, x2, y2 = pts[k][1], pts[k][2], pts[k + 1][1], pts[k + 1][2]
        if math.max(x1, x2) > x - w / 2.0 - 1.0 and math.min(x1, x2) < x + w / 2.0 + 1.0 and
           math.max(y1, y2) > y - h / 2.0 - 1.0 and math.min(y1, y2) < y + h / 2.0 + 1.0 then
          self.warn[#self.warn + 1] = string.format("a line from %s to %s crosses the box of %s",
                                                    self.names[p.s], self.names[p.e], self.names[i])
          return
        end
      end
    end
  end
end

function Router:render_set(g)
  local y = self:busy(g, "g" .. self.where[g.kids[1]][1])
  local b = self:bus(y)
  local first = g.plans[1]
  local pp = self:point(first, g.parent, "south")
  local q0 = self:xy(first, g.parent, "south")
  local dash = g.kind == "real" and ",dashed" or ""
  local out = {string.format("\\draw[uml line%s,arrows={uml triangle-}] (%s) -- (%s |- %s);",
                             dash, pp, pp, b)}
  for _, q in ipairs(g.plans) do
    local cp = self:point(q, q.s, "north")
    local c0 = self:xy(q, q.s, "north")
    out[#out + 1] = string.format("\\draw[uml line%s] (%s) -- (%s |- %s) -- (%s |- %s);",
                                  dash, cp, cp, b, pp, b)
    self:check(q, {c0, {c0[1], y}, {q0[1], y}, q0})
  end
  return out
end

function Router:render(p)
  local n = self.names
  if p.kind == "loop" then
    local lw = math.max(8.0, math.max(p.lw[1], p.lw[2]) + 2.0)
    return {sa = "[yshift=4.5mm]" .. n[p.s] .. ".east",
            ea = "[yshift=-4.5mm]" .. n[p.s] .. ".east",
            opt = string.format(",route={-- ++(%smm,0) |-},uml side route", num(lw)),
            vert = false, s = p.s, kind = "loop", nm = ""}
  end
  local sa, ea = self:point(p, p.s, p.ss), self:point(p, p.e, p.es)
  local p0, p1 = self:xy(p, p.s, p.ss), self:xy(p, p.e, p.es)
  local opt, pts, nm = "", {p0, p1}, ""
  local function mid(a, b, c, d)
    return string.format("$(%s |- %s)!0.5!(%s |- %s)$", a, b, c, d)
  end
  if p.kind == "top" then
    local y = self:busy(p, "t" .. self.where[p.s][1])
    local bn = self:bus(y)
    opt = string.format(",route={-- (%s |- %s) -|},uml top route", sa, bn)
    pts = {p0, {p0[1], y}, {p1[1], y}, p1}
    nm = mid(sa, bn, ea, bn)
  elseif p.kind == "lroute" then
    if p.s == p.top then
      opt = ",route={-|},first horizontal"
      pts = {p0, {p1[1], p0[2]}, p1}
      nm = string.format("$(%s)!0.5!(%s |- %s)$", sa, ea, sa)
    else
      opt = ",route={|-},last horizontal"
      pts = {p0, {p0[1], p1[2]}, p1}
      nm = string.format("$(%s |- %s)!0.5!(%s)$", sa, ea, ea)
    end
  elseif p.kind == "gap" then
    local y = self:busy(p, "g" .. self.where[p.bot][1])
    local bn = self:bus(y)
    opt = string.format(",route={-- (%s |- %s) -|}", sa, bn)
    pts = {p0, {p0[1], y}, {p1[1], y}, p1}
    nm = mid(sa, bn, ea, bn)
  elseif p.kind == "far" then
    local yu = self:busy(p, "g" .. (self.where[p.top][1] + 1))
    local yl = self:busy(p, "g" .. self.where[p.bot][1])
    local bu, bl = self:bus(yu), self:bus(yl)
    local xc = p.xc
    local cn = "umlcor" .. (#self.defs + 1)
    self.defs[#self.defs + 1] = string.format("\\coordinate (%s) at (%smm,0mm);", cn, num(xc))
    local seq
    if p.s == p.top then
      seq = {{sa, bu}, {cn, bu}, {cn, bl}, {ea, bl}}
      pts = {p0, {p0[1], yu}, {xc, yu}, {xc, yl}, {p1[1], yl}, p1}
    else
      seq = {{sa, bl}, {cn, bl}, {cn, bu}, {ea, bu}}
      pts = {p0, {p0[1], yl}, {xc, yl}, {xc, yu}, {p1[1], yu}, p1}
    end
    local parts = {}
    for _, t in ipairs(seq) do parts[#parts + 1] = string.format("(%s |- %s)", t[1], t[2]) end
    opt = ",route={-- " .. table.concat(parts, " -- ") .. " --}"
    if math.abs(pts[3][1] - pts[2][1]) >= math.abs(pts[6][1] - pts[5][1]) then
      nm = mid(seq[1][1], seq[1][2], seq[2][1], seq[2][2])
    else
      nm = mid(seq[3][1], seq[3][2], seq[4][1], seq[4][2])
    end
  end
  self:check(p, pts)
  return {sa = sa, ea = ea, opt = opt, vert = p.vert, s = p.s, kind = p.kind, nm = nm}
end
local function wrap(text, width)
  local lines, cur = {}, ""
  for _, w in ipairs(split(text)) do
    if cur ~= "" and ulen(cur) + 1 + ulen(w) > width then
      lines[#lines + 1] = cur
      cur = w
    else
      cur = (cur ~= "") and (cur .. " " .. w) or w
    end
  end
  lines[#lines + 1] = cur
  return lines
end

function M.write(m)
  local pos, rows, nrows = layout(m)
  local names = {}
  for k, i in ipairs(m.order) do names[i] = "N" .. k end
  local R = new_router(pos, rows, nrows, names, m.order)
  local gens, gk, grp = {}, {}, {}
  for k, r in ipairs(m.rels) do
    if r[1] == "gen" or r[1] == "real" then
      local key = r[1] .. "|" .. r[3]
      if not gens[key] then gens[key] = {}; gk[#gk + 1] = key end
      table.insert(gens[key], k)
    end
  end
  for _, key in ipairs(gk) do
    local ks = gens[key]
    local kids, seen, dup, par = {}, {}, false, nil
    for _, k in ipairs(ks) do
      local r = m.rels[k]
      par = r[3]
      if seen[r[2]] then dup = true end
      seen[r[2]] = true
      kids[#kids + 1] = r[2]
    end
    if #ks > 1 and not dup and not seen[par] then
      local lv, same = R.where[kids[1]][1], true
      for _, c in ipairs(kids) do
        if R.where[c][1] ~= lv then same = false end
      end
      if same and R.where[par][1] == lv - 1 then
        local g = R:plan_set(m.rels[ks[1]][1], par, kids)
        for j, k in ipairs(ks) do grp[k] = g.plans[j] end
      end
    end
  end
  local items = {}
  for k, r in ipairs(m.rels) do
    if grp[k] then
      items[#items + 1] = {r, nil, grp[k]}
    elseif r[1] ~= "assoc" then
      items[#items + 1] = {r, nil, R:plan(r[2], r[3], true, true)}
    elseif #r[3] == 2 then
      local e1, e2 = r[3][1], r[3][2]
      local p = R:plan(e1.type, e2.type, false)
      local a, b = e1, e2
      if p.s ~= e1.type then a, b = e2, e1 end
      p.lw = {labw(a), labw(b)}
      items[#items + 1] = {r, {a, b}, p}
    else
      items[#items + 1] = {r, nil, nil}
    end
  end
  R:sideswap()
  R:assign()
  R:finish()
  local out, mid = {}, 0
  for _, it in ipairs(items) do
    local r, ends2, p = it[1], it[2], it[3]
    if r[1] ~= "assoc" and p.kind == "genchild" then
      if p.first then
        for _, l in ipairs(R:render_set(p.group)) do out[#out + 1] = l end
      end
    elseif r[1] ~= "assoc" then
      local style = ({gen = "uml generalization", real = "uml realization",
                      dep = "uml dependency"})[r[1]]
      local q = R:render(p)
      local lab = r[4] ~= "" and ("\\guillemotleft\\," .. r[4] .. "\\,\\guillemotright") or ""
      out[#out + 1] = string.format("\\umlrel[%s%s]{%s}{%s}{%s}", style, q.opt, q.sa, q.ea, lab)
    else
      local ae, ends = r[2], r[3]
      if not p then
        mid = mid + 1
        local dn = "D" .. mid
        local sx, sy = 0.0, 0.0
        for _, e in ipairs(ends) do sx = sx + pos[e.type][1]; sy = sy + pos[e.type][2] end
        out[#out + 1] = string.format("\\umlassocdiamond[at={(%smm,%smm)}]{%s}",
                                      num(sx / #ends), num(sy / #ends), dn)
        for _, e in ipairs(ends) do
          out[#out + 1] = string.format("\\umlassoc[uml association]{%s}{%s}{}{}{%s}{%s}{}",
                                        dn, names[e.type], esc(e.name), esc(e.mult))
        end
      else
        local e1, e2 = ends2[1], ends2[2]
        local q = R:render(p)
        if r[4] ~= "" and q.nm ~= "" then
          local k = #R.defs + 1
          q.opt = q.opt .. ",name at=umlnm" .. k
          R.defs[#R.defs + 1] = string.format("\\coordinate (umlnm%d) at (%s);", k, q.nm)
        end
        local ts, te = tip_at(e1, e2), tip_at(e2, e1)
        local opt = string.format("uml tips={%s}{%s},uml start shift=%smm,uml end shift=%smm%s%s",
                                  tip_text(ts), tip_text(te), num(shift_of(ts)), num(shift_of(te)),
                                  q.vert and ",uml vertical" or "", q.opt)
        local isac = get(ae, "xtype") == "AssociationClass"
        if isac then opt = opt .. ",mid=umlmid" .. names[get(ae, "id")] end
        out[#out + 1] = string.format("\\umlassoc[%s]{%s}{%s}{%s}{%s}{%s}{%s}{%s}", opt, q.sa,
                                      q.ea, esc(e1.name), esc(e1.mult), esc(e2.name),
                                      esc(e2.mult), esc(r[4]))
        if isac then
          out[#out + 1] = string.format("\\umlassocclass{%s}{umlmid%s}", names[get(ae, "id")],
                                        names[get(ae, "id")])
        end
      end
    end
  end
  local L = {"\\begin{tikzpicture}[uml diagram]"}
  for _, i in ipairs(m.order) do
    local b = m.boxes[i]
    local opt = string.format("at={(%smm,%smm)},name=%s", num(pos[i][1]), num(pos[i][2]), names[i])
    local att, ops = table.concat(b.attrs, "\\\\ "), table.concat(b.ops, "\\\\ ")
    local nm = esc(b.name)
    if b.kind == "actor" then
      L[#L + 1] = string.format("\\umlactor[%s]{x}{%s}", opt, nm)
    elseif b.kind == "usecase" then
      L[#L + 1] = string.format("\\umlusecase[%s]{x}{%s}", opt, nm)
    elseif b.kind == "component" then
      L[#L + 1] = string.format("\\umlcomponent[%s]{%s}", opt, nm)
    elseif b.kind == "node" then
      L[#L + 1] = string.format("\\umlnode[%s]{%s}{}", opt, nm)
    elseif b.kind == "artifact" then
      L[#L + 1] = string.format("\\umlartifact[%s]{%s}{}", opt, nm)
    elseif b.kind == "package" then
      L[#L + 1] = string.format("\\umlpackage[%s]{%s}{}", opt, nm)
    elseif b.kind == "class" then
      local cmd = b.abstract and "umlabstractclass" or (b.active and "umlactiveclass" or "umlclass")
      L[#L + 1] = string.format("\\%s[%s]{%s}{%s}{%s}", cmd, opt, nm, att, ops)
    elseif b.kind == "interface" then
      L[#L + 1] = string.format("\\umlinterface[%s]{%s}{%s}{%s}", opt, nm, att, ops)
    elseif b.kind == "datatype" then
      L[#L + 1] = string.format("\\umldatatype[%s]{%s}{%s}{%s}", opt, nm, att, ops)
    elseif b.kind == "primitive" then
      L[#L + 1] = string.format("\\umlprimitive[%s]{%s}", opt, nm)
    else
      L[#L + 1] = string.format("\\umlenumeration[%s]{%s}{%s}", opt, nm, att)
    end
  end
  for _, l in ipairs(R.defs) do L[#L + 1] = l end
  for _, l in ipairs(R.buses) do L[#L + 1] = l end
  for _, l in ipairs(out) do L[#L + 1] = l end
  for _, w in ipairs(R.warn) do io.stderr:write("uml2tikz: warning: " .. w .. "\n") end
  local xmax, ytop = 0.0, 0.0
  for _, i in ipairs(m.order) do
    xmax = math.max(xmax, pos[i][1] + pos[i][3] / 2.0)
    ytop = math.max(ytop, pos[i][2] + pos[i][4] / 2.0)
  end
  for k, nt in ipairs(m.notes) do
    local lines = wrap(nt[1], 26)
    local mx = 0
    for _, x in ipairs(lines) do mx = math.max(mx, ulen(x)) end
    local nw = mx * 1.8 + 8
    local esl = {}
    for _, x in ipairs(lines) do esl[#esl + 1] = esc(x) end
    L[#L + 1] = string.format("\\umlnote[at={(%smm,%smm)},name=NT%d]{%s}",
                              num(xmax + 12 + nw / 2.0), num(ytop - 6 - 18 * (k - 1)), k,
                              table.concat(esl, "\\\\ "))
    for _, t in ipairs(nt[2]) do
      L[#L + 1] = string.format("\\draw[uml link] (NT%d) -- (%s);", k, names[t])
    end
  end
  L[#L + 1] = "\\end{tikzpicture}"
  return table.concat(L, "\n") .. "\n"
end
local function read_all(path)
  local f = assert(io.open(path, "rb"))
  local s = f:read("*a")
  f:close()
  return s
end

function M.convert(path, diagram)
  local m = M.build(M.parse(read_all(path)), diagram)
  for _, w in ipairs(m.warn) do io.stderr:write("uml2tikz: warning: " .. w .. "\n") end
  return M.write(m)
end

function M.cache(path, diagram, out)
  if diagram == "" then diagram = nil end
  local f = assert(io.open(out, "wb"))
  f:write(M.convert(path, diagram))
  f:close()
end

local function main(argv)
  if #argv < 1 or argv[1] == "-h" or argv[1] == "--help" then
    print("usage: texlua umlmagic.lua model.xmi [out.tex] [--diagram NAME]")
    return 0
  end
  local src, out, dg, i = argv[1], nil, nil, 2
  while i <= #argv do
    if argv[i] == "--diagram" then dg = argv[i + 1]; i = i + 2
    elseif argv[i] == "-o" then out = argv[i + 1]; i = i + 2
    else out = out or argv[i]; i = i + 1 end
  end
  local txt = M.convert(src, dg)
  if out then
    local f = assert(io.open(out, "wb"))
    f:write(txt)
    f:close()
  else
    io.write(txt)
  end
  return 0
end

umlmagic = M
if not umlmagic_loaded_by_tex and arg and arg[0] and arg[0]:match("umlmagic%.lua$") then
  os.exit(main(arg))
end
return M
\endinput
%%
%% End of file `umlmagic.lua'.
