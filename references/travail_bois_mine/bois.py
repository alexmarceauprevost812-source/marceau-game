# Le travail du bois et de la mine : outils du héros, bois coupé, sapins à abattre (au ras du sol ou à 4 pieds), roche à minerai.
#   python3 bois.py   -> outils_travail.glb, bois_coupe.glb, sapins_abattage.glb, roche_minerai.glb
import sys, math, random, bpy, bmesh
sys.path.insert(0, '/home/claude/chalet')
from batir import *
from mathutils import Vector, Matrix
ECH['ecorce'] = 1.2; ECH['roche'] = .45
def materiaux():
    mats_de_base(); mat('ecorce', '/home/claude/decor/textures/ecorce.png', rug=.95); mat('roche', 'roche_grise.png', rug=.95)
    mat('peinture_orange', coul=(1.0, .35, .02), rug=.5, emis=(1.0, .30, .02), force=.6)
    mat('coupe', coul=(.80, .62, .36), rug=.8); mat('minerai', coul=(.09, .028, .012), rug=.45, metal=.5)

# ================= outils du héros. Origine = la main droite, au bout du manche. Manche le long de +z (Blender) = +y dans Godot = l'axe de l'os « arme ».
neuf(); materiaux(); r = vide('outils_travail')
h = B(); h.m('couleurs', 7).rondin((0, 0, -.10), (0, 0, .74), .019, seg=8, r1=.016)
h.m('metal', 1).boite((-.035, -.014, .62), (.03, .014, .74))                      # la tête
h.m('metal', 0).poly([(-.035, -.014, .62), (-.035, .014, .62), (-.15, .004, .58), (-.15, -.004, .58)]).poly([(-.035, .014, .74), (-.035, -.014, .74), (-.15, -.004, .78), (-.15, .004, .78)])
h.poly([(-.035, -.014, .74), (-.035, -.014, .62), (-.15, -.004, .58), (-.15, -.004, .78)]).poly([(-.035, .014, .62), (-.035, .014, .74), (-.15, .004, .78), (-.15, .004, .58)]).poly([(-.15, -.004, .58), (-.15, .004, .58), (-.15, .004, .78), (-.15, -.004, .78)])
h.objet('hache', r)
p = B(); p.m('couleurs', 7).rondin((0, 0, -.10), (0, 0, .86), .020, seg=8, r1=.017)
p.m('metal', 1).boite((-.022, -.03, .80), (.022, .03, .86)).rondin((0, -.03, .83), (0, -.34, .77), .020, seg=6, r1=.004).rondin((0, .03, .83), (0, .30, .78), .020, seg=6, r1=.012)
p.objet('pioche', r, (.5, 0, 0))
c = B(); c.m('couleurs', 12).rondin((0, 0, -.09), (0, 0, .08), .033, seg=12); c.m('peinture_orange').rondin((0, 0, -.05), (0, 0, .04), .0335, seg=12, bouts=False)
c.m('couleurs', 5).rondin((0, 0, .08), (0, 0, .10), .028, seg=10, r1=.02); c.m('peinture_orange').rondin((0, 0, .10), (0, 0, .125), .012, seg=8)
c.objet('canne_peinture', r, (1.0, 0, 0))
m = B(); m.m('couleurs', 7).rondin((0, 0, -.05), (0, 0, .27), .014, seg=7); m.m('metal', 1).boite((-.05, -.016, .25), (.035, .016, .29))
m.objet('marteau', r, (1.5, 0, 0))
exporte('/home/claude/travail/outils_travail.glb')

# ================= bois coupé
neuf(); materiaux(); r = vide('bois_coupe'); random.seed(3)
def billot(b, a, c, ray):
    b.m('ecorce').rondin(a, c, ray, seg=10, bouts=False)
    ax = (Vector(c) - Vector(a)).normalized(); u = ax.orthogonal().normalized(); v = ax.cross(u)
    for (pt, sens) in ((Vector(a), -1), (Vector(c), 1)):
        tour = [pt + ray * (math.cos(2 * math.pi * k / 10) * u + math.sin(2 * math.pi * k / 10) * v) for k in range(10)]
        b.m('coupe').poly(tour if sens == 1 else tour[::-1])
b = B(); billot(b, (-1.22, 0, .16), (1.22, 0, .16), .16); b.objet('billot_8_pieds', r)
b = B()
for (y, z, ray) in ((-.34, .16, .16), (0, .16, .17), (.34, .16, .16), (-.17, .45, .16), (.17, .45, .15), (0, .73, .15)): billot(b, (-1.22 + random.uniform(-.06, .06), y, z), (1.22 + random.uniform(-.06, .06), y, z), ray)
b.objet('pile_billots', r, (0, 2.0, 0))
b = B(); b.m('planches').boite((-1.22, -.0445, 0), (1.22, .0445, .038)); b.objet('planche_2x4', r, (0, -1.2, 0))
b = B()
for etage in range(4):
    for k in range(4): b.m('planches').boite((-1.22, -.20 + k * .10, .09 + etage * .048), (1.22, -.20 + k * .10 + .089, .09 + etage * .048 + .038))
for x in (-.8, .8): b.m('couleurs', 6).boite((x - .045, -.24, 0), (x + .045, .24, .09))
b.objet('pile_2x4', r, (0, -2.2, 0))
b = B(); b.m('peinture_orange').rondin((0, 0, -.04), (0, 0, .04), 1.0, seg=14, bouts=False); b.objet('marque_peinture', r, (3, 0, 0))   # rayon 1 : grossir en x et z au rayon du tronc
exporte('/home/claude/travail/bois_coupe.glb')

# ================= sapins à abattre : chaque sapin du décor coupé en deux, la souche qui reste et l'arbre qui tombe
neuf(); S = bpy.context.scene
bpy.ops.import_scene.gltf(filepath='/home/claude/decor/foret/foret.glb')
sapins = {o.name: o for o in bpy.data.objects if o.type == 'MESH' and o.name.startswith('sapin')}
print('sapins trouves', sorted(sapins), [round(max((o.matrix_world @ v.co).z for v in o.data.vertices), 2) for o in sapins.values()])
racine = vide('sapins_abattage'); coupe_mat = mat('coupe', coul=(.80, .62, .36), rug=.8); cles = {}
vert = mat('sapin', coul=(.16, .34, .16), rug=.9)      # dans le jeu, à remplacer par Decor.vegetation() : c'est lui qui porte la texture des sapins
for nom, src in sorted(sapins.items()):
    for sorte, haut in (('bas', .15), ('haut', 1.22)):
        parts = []
        for cote, garde_haut in (('souche', False), ('arbre', True)):
            o = src.copy(); o.data = src.data.copy(); S.collection.objects.link(o); o.name = f'{nom}_{sorte}_{cote}'
            if not o.data.materials: o.data.materials.append(vert)
            bm = bmesh.new(); bm.from_mesh(o.data); bm.transform(src.matrix_world)
            res = bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=(0, 0, haut), plane_no=(0, 0, 1), clear_inner=garde_haut, clear_outer=not garde_haut)
            # bouche le tronc à la coupe (seulement près de l'axe : pas les branches)
            bord = [e for e in bm.edges if e.is_boundary and all(abs(v.co.z - haut) < 1e-4 and math.hypot(v.co.x, v.co.y) < .45 for v in e.verts)]
            if bord:
                f = bmesh.ops.holes_fill(bm, edges=bord, sides=0)
                if coupe_mat.name not in [m.name for m in o.data.materials]: o.data.materials.append(coupe_mat)
                for face in f.get('faces', []): face.material_index = len(o.data.materials) - 1
            if garde_haut: bm.transform(Matrix.Translation((0, 0, -haut)))       # l'arbre pivote à la coupe
            bm.to_mesh(o.data); bm.free(); o.matrix_world = Matrix.Identity(4); o.parent = racine
            o.rotation_mode = 'XYZ'                                                  # les objets importés d'un .glb tournent en quaternions : sans ça, l'animation ne sort pas
            if garde_haut: o.location = (0, 0, haut); cles[o] = None
            parts.append(o)
for o in sapins.values(): bpy.data.objects.remove(o)
for o in list(bpy.data.objects):
    if o.parent is None and o is not racine: bpy.data.objects.remove(o)
r_ = math.radians                                                                # il tombe vers +y (Blender) = vers -z dans Godot
anim('tomber', {o: [(0, {'rotation_euler': (0, 0, 0)}), (10, {'rotation_euler': (r_(-2), 0, 0)}), (24, {'rotation_euler': (r_(-11), 0, 0)}), (44, {'rotation_euler': (r_(-88), 0, 0)}), (48, {'rotation_euler': (r_(-84), 0, 0)}), (52, {'rotation_euler': (r_(-87), 0, 0)})] for o in cles})
exporte('/home/claude/travail/sapins_abattage.glb')

# ================= roche à minerai : une grosse roche avec des veines de fer, et trois morceaux de minerai
neuf(); materiaux(); r = vide('roche_minerai'); random.seed(9)
def caillou(b, m, rx, ry, rz, graine, seg=9, ann=5, pos=(0, 0, 0), veines=0):
    random.seed(graine); R = [[1 + random.uniform(-.09, .09) + .10 * math.sin(i * 2.4 + j * 1.7 + graine) for i in range(seg)] for j in range(ann + 1)]
    def pt(i, j):
        az = 2 * math.pi * (i % seg) / seg; el = -math.pi / 2 * .25 + (math.pi / 2 * 1.25) * j / ann; k = R[j][i % seg]
        return (pos[0] + rx * k * math.cos(el) * math.cos(az), pos[1] + ry * k * math.cos(el) * math.sin(az), pos[2] + max(0, rz * k * math.sin(el) + rz * .12))
    for j in range(ann):
        for i in range(seg):
            b.m('minerai' if (veines and (i * 7 + j * 3 + graine) % veines == 0) else m)
            if j == ann - 1: b.poly([pt(i, j), pt(i + 1, j), (pos[0], pos[1], pos[2] + rz * 1.08)], lisse=True)
            else: b.poly([pt(i, j), pt(i + 1, j), pt(i + 1, j + 1), pt(i, j + 1)], lisse=True)
b = B(); caillou(b, 'roche', 1.5, 1.2, 1.25, 4, seg=16, ann=9, veines=7); caillou(b, 'roche', .8, .7, .7, 6, seg=12, ann=6, pos=(1.3, .4, 0), veines=6); caillou(b, 'roche', .6, .55, .5, 8, seg=10, ann=5, pos=(-1.2, -.5, 0), veines=7)
b.objet('grosse_roche', r)
b = B(); caillou(b, 'roche', .9, .7, .45, 14, seg=9, ann=4); caillou(b, 'roche', .45, .4, .3, 16, pos=(.7, .3, 0)); b.objet('roche_videe', r, (5, 0, 0))
for k in range(3):
    b = B(); caillou(b, 'minerai', .13, .11, .10, 20 + k, seg=6, ann=3); b.objet('minerai_fer_%d' % (k + 1), r, (-3 + k * .5, 0, 0))
exporte('/home/claude/travail/roche_minerai.glb')
