import pya, os, re, collections

A = os.path.abspath
PDK = "15nm/NanGate_15nm_OCL_v0.1_2014_06_Apache.A/NanGate_15nm_OCL_v0.1_2014_06_Apache.A"
TECH_LEF  = A("pnr/tech/NanGate_15nm_OCL.tech.experimental.lef")
MACRO_LEF = A("pnr/tech/NanGate_15nm_OCL.macro.lef")
CELL_GDS  = A(PDK + "/back_end/gds/NanGate_15nm_OCL.gds")
DEF_FILE  = A("pnr/results/rv32_npu_core_powered.def")
OUT       = A("pnr/results/rv32_npu_core.gds")
TOP       = "rv32_npu_core"
for f in (TECH_LEF, MACRO_LEF, CELL_GDS, DEF_FILE):
    if not os.path.exists(f):
        print("MISSING:", f)
        raise SystemExit(1)

# LEF layer -> (GDS layer, datatype). M1/V1/MINT1 measured against the cell GDS; the rest ASSUMED.
LMAP = {"M1": (15, 0), "V1": (17, 0), "MINT1": (18, 0),
        "VINT1": (30, 0), "MINT2": (31, 0), "VINT2": (32, 0), "MINT3": (33, 0),
        "VINT3": (34, 0), "MINT4": (35, 0), "VINT4": (36, 0), "MINT5": (37, 0)}

# ---- pass 1: DEF + LEF (routing, vias, pins)
opt = pya.LoadLayoutOptions()
cfg = opt.lefdef_config
cfg.dbu = 0.001
cfg.lef_files = [TECH_LEF, MACRO_LEF]
cfg.read_all_layers = True
cfg.produce_cell_outlines = False
for name in ("routing", "special_routing", "pins", "labels", "via_geometry", "lef_pins", "obstructions"):
    try:
        setattr(cfg, name + "_suffix", "")
        setattr(cfg, name + "_datatype", 0)
    except Exception as e:
        print("note: cannot set", name, e)
opt.lefdef_config = cfg
ly = pya.Layout()
ly.read(DEF_FILE, opt)

# ---- remap reader layers by LEF layer name
for n, li in enumerate(list(ly.layer_indexes())):
    ly.set_info(li, pya.LayerInfo(1000 + n, 0, ly.get_info(li).name))
bad = []
for li in list(ly.layer_indexes()):
    i = ly.get_info(li)
    if i.layer < 1000:
        continue
    b = i.name.replace(" ", ".").split(".")[0]
    if b in LMAP:
        ly.move_layer(li, ly.layer(*LMAP[b]))
        ly.delete_layer(li)
    elif any(not c.shapes(li).is_empty() for c in ly.each_cell()):
        bad.append(i.name)
if bad:
    print("UNMAPPED LAYERS WITH SHAPES:", bad)
    raise SystemExit(1)

# ---- pass 2: real cell layouts replace the LEF abstracts
o2 = pya.LoadLayoutOptions()
o2.cell_conflict_resolution = pya.LoadLayoutOptions.CellConflictResolution.OverwriteCell
ly.read(CELL_GDS, o2)
top = ly.cell(TOP)

def cnt(layout, topc, l, d):
    li = layout.find_layer(l, d)
    return 0 if li is None else pya.Region(layout.begin_shapes(topc, li)).count()

v1, vint1 = cnt(ly, top, 17, 0), cnt(ly, top, 30, 0)
print("V1 shapes:", v1, " VINT1 shapes:", vint1, "(need V1 > 100000 and VINT1 > 0)")
if vint1 == 0 or v1 < 100000:
    print("Routed vias are missing -> NOT writing the GDS")
    raise SystemExit(1)

# ---- cell placement straight from the DEF
txt = open(DEF_FILE).read()
units = int(re.search(r"UNITS\s+DISTANCE\s+MICRONS\s+(\d+)", txt).group(1))
scale = 1000.0 / units
sec = re.search(r"^COMPONENTS\s+\d+\s*;(.*?)^END COMPONENTS", txt, re.S | re.M).group(1)
comp_re = re.compile(r"-\s+(\S+)\s+(\S+)\s[^;]*?\+\s*(?:PLACED|FIXED|COVER)\s*\(\s*(-?\d+)\s+(-?\d+)\s*\)\s*([A-Z]+)\s*;")
comps = [(m.group(2), int(round(int(m.group(3)) * scale)), int(round(int(m.group(4)) * scale)), m.group(5))
         for m in comp_re.finditer(sec)]
used = {c[0] for c in comps}
print("DEF components:", len(comps), " distinct macros:", len(used))

size, cur = {}, None
for line in open(MACRO_LEF):
    t = line.split()
    if len(t) >= 2 and t[0] == "MACRO":
        cur = t[1]
    elif cur and len(t) >= 4 and t[0] == "SIZE":
        size[cur] = (round(float(t[1]) * 1000), round(float(t[3]) * 1000))

ORI = {"N": (0, False), "S": (2, False), "FN": (2, True), "FS": (0, True)}
missing = [m for m in used if m not in size or ly.cell(m) is None or ly.cell(m).bbox().empty()]
unknown = sorted({c[3] for c in comps if c[3] not in ORI})
if missing or unknown or len(comps) == 0:
    print("macros without LEF size or GDS cell:", sorted(missing), " unsupported orientations:", unknown)
    raise SystemExit(1)

def placed(layout, topc):
    bl = layout.find_layer(200, 0)
    c = collections.Counter()
    for i in topc.each_inst():
        n = i.cell.name
        if n in used:
            b = i.cell.bbox_per_layer(bl).transformed(i.trans)
            c[(n, b.left, b.bottom)] += 1
    return c

exp = collections.Counter((m, x, y) for m, x, y, o in comps)
pre = placed(ly, top)
print("reader placement mismatches vs DEF (before rebuild):", sum(((exp - pre) + (pre - exp)).values()))

kept = [i.cell_inst for i in top.each_inst() if i.cell.name not in used]
top.clear_insts()
for ci in kept:
    top.insert(ci)
for macro, x, y, o in comps:
    w, h = size[macro]
    rot, mir = ORI[o]
    tb = pya.Box(0, 0, w, h).transformed(pya.Trans(rot, mir, 0, 0))
    top.insert(pya.CellInstArray(ly.cell(macro).cell_index(), pya.Trans(rot, mir, x - tb.left, y - tb.bottom)))

# ---- write
so = pya.SaveLayoutOptions()
so.format = "GDS2"
so.clear_cells()
so.add_cell(top.cell_index())
ly.write(OUT, so)

# ---- re-read and verify
chk = pya.Layout()
chk.read(OUT)
t = chk.top_cell()
post = placed(chk, t)
bad_place = sum(((exp - post) + (post - exp)).values())
bl = chk.find_layer(200, 0)
odd = []
for m in used:
    b = chk.cell(m).bbox_per_layer(bl)
    if (b.left, b.bottom, b.width(), b.height()) != (0, 0, size[m][0], size[m][1]):
        odd.append(m)
print("dbu:", chk.dbu, " top:", t.name, " bbox um:", t.dbbox())
print("instances in GDS:", sum(post.values()), " (DEF:", len(comps), ")")
print("placement mismatches vs DEF (final):", bad_place)
print("cells whose GDS boundary differs from LEF size:", sorted(odd))
for (l, d) in sorted(set(LMAP.values())):
    print("  layer %d/%d : %d shapes" % (l, d, cnt(chk, t, l, d)))
print("RESULT:", "OK" if bad_place == 0 and not odd else "CHECK ABOVE")
