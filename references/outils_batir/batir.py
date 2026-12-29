# Petits outils pour bâtir des décors dans Blender (bpy) : boîtes, rondins, faces texturées, animations, export GLB.
# Repère Blender : x à droite, y vers le fond, z en haut. À l'export : Godot (x, y, z) = (x, z, -y).
import bpy, bmesh, math, json, random
from mathutils import Vector, Matrix

TEX = '/home/claude/chalet/tex/'
ECH = {'rondin': 0.9, 'planches': 0.55, 'plancher': 0.5, 'bardeaux_toit': 0.45, 'pierre': 0.5, 'herbe': 0.35, 'terre': 0.4}   # tuiles par mètre
_mats = {}


def neuf(ips=30):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    _mats.clear()
    bpy.context.scene.render.fps = ips
    return bpy.context.scene


def mat(nom, tex=None, coul=(1, 1, 1), rug=.85, metal=0.0, emis=None, force=1.0, alpha=None, deux_faces=False):
    if nom in _mats:
        return _mats[nom]
    m = bpy.data.materials.new(nom); m.use_nodes = True; nt = m.node_tree; p = nt.nodes['Principled BSDF']
    p.inputs['Roughness'].default_value = rug; p.inputs['Metallic'].default_value = metal
    p.inputs['Base Color'].default_value = (*coul, 1)
    if tex:
        im = bpy.data.images.load(tex if tex.startswith('/') else TEX + tex); im.pack()
        t = nt.nodes.new('ShaderNodeTexImage'); t.image = im
        nt.links.new(t.outputs[0], p.inputs['Base Color'])
        if alpha == 'tex':
            nt.links.new(t.outputs[1], p.inputs['Alpha'])
        if emis == 'tex':
            nt.links.new(t.outputs[0], p.inputs['Emission Color']); p.inputs['Emission Strength'].default_value = force
    if emis is not None and emis != 'tex':
        p.inputs['Emission Color'].default_value = (*emis, 1); p.inputs['Emission Strength'].default_value = force
    if alpha is not None:
        if alpha != 'tex':
            p.inputs['Alpha'].default_value = alpha
        m.surface_render_method = 'BLENDED'
    m.use_backface_culling = not deux_faces
    _mats[nom] = m
    return m


def mats_de_base():
    mat('rondin', 'rondin.png', rug=.8); mat('planches', 'planches.png', rug=.85); mat('plancher', 'plancher.png', rug=.7)
    mat('bardeaux_toit', 'bardeaux_toit.png', rug=.9); mat('pierre', 'pierre.png', rug=.95)
    mat('couleurs', 'couleurs.png', rug=.8); mat('metal', 'metal.png', rug=.38, metal=1.0)
    mat('neige', coul=(.93, .95, .98), rug=.55); mat('suie', coul=(.02, .02, .02), rug=1)
    mat('vitre', coul=(1.0, .78, .40), rug=.2, emis=(1.0, .62, .22), force=1.6, alpha=.55)
    mat('braise', coul=(1, .35, .05), emis=(1.0, .32, .04), force=5.0)
    mat('ampoule', coul=(1, .85, .6), emis=(1.0, .78, .45), force=6.0)


class B:
    """Un maillage qu'on remplit de boîtes, de rondins et de faces, avec un ou plusieurs matériaux."""

    def __init__(s):
        s.bm = bmesh.new(); s.uv = s.bm.loops.layers.uv.new('UVMap'); s.mats = []; s.i = 0; s.ech = 1.0; s.case = None

    def m(s, nom, case=None):
        # Choisit le matériau des prochaines faces. case = numéro de couleur dans une palette (couleurs.png ou metal.png).
        mt = _mats[nom]
        if mt not in s.mats:
            s.mats.append(mt)
        s.i = s.mats.index(mt); s.ech = ECH.get(nom, 1.0)
        s.case = None if case is None else ((case % 4 + .5) / 4, 1 - (case // 4 + .5) / 4)
        return s

    def _fin(s, f, uvs=None, lisse=False):
        f.material_index = s.i; f.smooth = lisse
        if s.case is not None:
            for l in f.loops:
                l[s.uv].uv = s.case
        elif uvs is not None:
            for l, uv in zip(f.loops, uvs):
                l[s.uv].uv = uv
        else:
            f.normal_update(); n = f.normal; ax = max(range(3), key=lambda k: abs(n[k]))
            for l in f.loops:
                c = l.vert.co
                uv = (c.y, c.z) if ax == 0 else (c.x, c.z) if ax == 1 else (c.x, c.y)
                l[s.uv].uv = (uv[0] * s.ech, uv[1] * s.ech)
        return f

    def poly(s, pts, uvs=None, lisse=False):
        s._fin(s.bm.faces.new([s.bm.verts.new(p) for p in pts]), uvs, lisse)
        return s

    def boite(s, a, b):
        x0, x1 = sorted((a[0], b[0])); y0, y1 = sorted((a[1], b[1])); z0, z1 = sorted((a[2], b[2]))
        for q in (((x0, y0, z0), (x0, y1, z0), (x1, y1, z0), (x1, y0, z0)), ((x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1)),
                  ((x0, y0, z0), (x1, y0, z0), (x1, y0, z1), (x0, y0, z1)), ((x1, y1, z0), (x0, y1, z0), (x0, y1, z1), (x1, y1, z1)),
                  ((x0, y1, z0), (x0, y0, z0), (x0, y0, z1), (x0, y1, z1)), ((x1, y0, z0), (x1, y1, z0), (x1, y1, z1), (x1, y0, z1))):
            s.poly(q)
        return s

    def rondin(s, p0, p1, r, seg=10, r1=None, bouts=True):
        p0, p1 = Vector(p0), Vector(p1); ax = (p1 - p0); L = ax.length; ax.normalize(); r1 = r if r1 is None else r1
        u = ax.orthogonal().normalized(); v = ax.cross(u)
        A = [p0 + r * (math.cos(2 * math.pi * k / seg) * u + math.sin(2 * math.pi * k / seg) * v) for k in range(seg)]
        C = [p1 + r1 * (math.cos(2 * math.pi * k / seg) * u + math.sin(2 * math.pi * k / seg) * v) for k in range(seg)]
        tour = 2 * math.pi * max(r, r1) * s.ech
        for k in range(seg):
            n = (k + 1) % seg
            s.poly((A[k], A[n], C[n], C[k]), ((0, k / seg * tour), (0, (k + 1) / seg * tour), (L * s.ech, (k + 1) / seg * tour), (L * s.ech, k / seg * tour)), lisse=True)
        if bouts:
            if r > 1e-5:
                s.poly(A[::-1])
            if r1 > 1e-5:
                s.poly(C)
        return s

    def ovale(s, c, r, seg=12, ann=8):
        # une boule étirée (corps d'animal, sac, buisson) : centre c, rayons r
        def pt(i, j):
            az = 2 * math.pi * (i % seg) / seg; el = -math.pi / 2 + math.pi * j / ann
            return (c[0] + r[0] * math.cos(el) * math.cos(az), c[1] + r[1] * math.cos(el) * math.sin(az), c[2] + r[2] * math.sin(el))
        for j in range(ann):
            for i in range(seg):
                if j == 0: s.poly([pt(0, 0), pt(i + 1, 1), pt(i, 1)], lisse=True)
                elif j == ann - 1: s.poly([pt(i, j), pt(i + 1, j), pt(0, ann)], lisse=True)
                else: s.poly([pt(i, j), pt(i + 1, j), pt(i + 1, j + 1), pt(i, j + 1)], lisse=True)
        return s

    def objet(s, nom, parent=None, pos=(0, 0, 0)):
        me = bpy.data.meshes.new(nom); s.bm.to_mesh(me); s.bm.free()
        for mt in s.mats:
            me.materials.append(mt)
        o = bpy.data.objects.new(nom, me); bpy.context.scene.collection.objects.link(o); o.location = pos
        if parent is not None:
            o.parent = parent
        return o


def vide(nom, parent=None, pos=(0, 0, 0)):
    o = bpy.data.objects.new(nom, None); bpy.context.scene.collection.objects.link(o); o.location = pos; o.empty_display_size = .2
    if parent is not None:
        o.parent = parent
    return o


def anim(nom, cles, lineaire=False):
    """cles = {objet: [(image, {'location': ..., 'rotation_euler': ..., 'scale': ...}), ...]} -> une piste NLA du même nom sur chaque objet."""
    for o, liste in cles.items():
        for f, vals in liste:
            for canal, v in vals.items():
                setattr(o, canal, v); o.keyframe_insert(canal, frame=f)
        ad = o.animation_data; a = ad.action; a.name = nom + '_' + o.name; slot = ad.action_slot
        if lineaire:
            for l in a.layers:
                for st in l.strips:
                    for cb in st.channelbags:
                        for fc in cb.fcurves:
                            for k in fc.keyframe_points:
                                k.interpolation = 'LINEAR'
        t = ad.nla_tracks.new(); t.name = nom; st = t.strips.new(nom, 0, a); st.action_slot = slot; ad.action = None
        f0, v0 = liste[0]
        for canal, v in v0.items():
            setattr(o, canal, v)


def godot(p):
    return [round(p[0], 3), round(p[2], 3), round(-p[1], 3)]


class Collisions:
    """Liste de boîtes (centre + taille, repère Godot) pour que Claude Code pose les murs invisibles."""

    def __init__(s):
        s.boites = []; s.points = {}

    def boite(s, nom, a, b, mobile=False):
        c = [(a[k] + b[k]) / 2 for k in range(3)]; t = [abs(b[k] - a[k]) for k in range(3)]
        s.boites.append({'nom': nom, 'centre': godot(c), 'taille': [round(t[0], 3), round(t[2], 3), round(t[1], 3)], 'mobile': mobile})

    def point(s, nom, p):
        s.points[nom] = godot(p)


def exporte(chemin, boucles=()):
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.export_scene.gltf(filepath=chemin, export_format='GLB', export_animations=True, export_animation_mode='NLA_TRACKS', export_yup=True, export_image_format='AUTO')
    if boucles:      # « -loop » au bout du nom : Godot met l'animation en boucle et enlève ce bout
        import struct
        d = open(chemin, 'rb').read(); n = struct.unpack('<I', d[12:16])[0]; j = json.loads(d[20:20 + n]); reste = d[20 + n:]
        for a in j.get('animations', []):
            if a['name'] in boucles:
                a['name'] += '-loop'
        t = json.dumps(j, separators=(',', ':')).encode(); t += b' ' * (-len(t) % 4)
        open(chemin, 'wb').write(d[:8] + struct.pack('<I', 20 + len(t) + len(reste)) + struct.pack('<I', len(t)) + b'JSON' + t + reste)
    tri = sum(len(o.data.loop_triangles) for o in bpy.data.objects if o.type == 'MESH' and not o.data.calc_loop_triangles())
    print('ecrit', chemin, '|', tri, 'triangles |', len([o for o in bpy.data.objects]), 'noeuds')
