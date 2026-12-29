# Les défenses du village, la ferme, les animaux et le camion du village.
#   python3 village.py   -> defenses_village.glb, ferme.glb, vache.glb, cochon.glb, poule.glb, camion_village.glb, village.json
# Tout regarde vers -y dans Blender, donc vers +z dans Godot. 30 images par seconde.
import sys, math, json, random
sys.path.insert(0, '/home/claude/chalet')
from batir import *
ECH['planches_rouges'] = .55; ECH['tole_toit'] = .5
r = math.radians
INFO = {}

def materiaux():
    mats_de_base(); mat('planches_rouges', 'planches_rouges.png', rug=.85); mat('tole_toit', 'tole_toit.png', rug=.45, metal=.6)
    mat('toile', coul=(.20, .15, .08), rug=1); mat('boue', coul=(.10, .065, .04), rug=1); mat('paille', coul=(.62, .46, .16), rug=1)
    mat('blanc', coul=(.82, .80, .76), rug=.9); mat('noir', coul=(.02, .02, .02), rug=.9); mat('rose', coul=(.62, .25, .24), rug=.8)
    mat('jaune', coul=(.85, .55, .08), rug=.7); mat('rouge', coul=(.55, .03, .02), rug=.7); mat('brun', coul=(.20, .10, .04), rug=.9)
    mat('vert_camion', coul=(.03, .13, .06), rug=.45, metal=.3); mat('pneu', coul=(.015, .015, .015), rug=.95); mat('verre', coul=(.05, .08, .10), rug=.1, metal=.6)

def pieu(b, x, y, z0, z1, ray=.14):                       # rondin debout taillé en pointe
    b.m('rondin').rondin((x, y, z0), (x, y, z1 - .32), ray, seg=8).rondin((x, y, z1 - .32), (x, y, z1), ray, seg=8, r1=.01, bouts=False)

# ================= défenses
neuf(); materiaux(); random.seed(7); R = vide('defenses_village'); col = Collisions()
b = B()
for k in range(14): pieu(b, -1.86 + k * .286, 0, 0, 3.0 + random.uniform(0, .35))
for z in (.9, 2.2): b.m('rondin').rondin((-2.0, .19, z), (2.0, .19, z), .09, seg=8)
b.objet('palissade_4m', R); col.boite('palissade_4m', (-2, -.15, 0), (2, .28, 3.0))
# porte de palissade : deux poteaux, deux battants qui s'ouvrent vers l'intérieur (+y)
g = vide('palissade_porte', R, (6, 0, 0)); b = B()
for x in (-2.0, 2.0): pieu(b, x, 0, 0, 3.8, .20)
b.m('rondin').rondin((-2.2, 0, 3.45), (2.2, 0, 3.45), .13, seg=8); b.objet('cadre_porte', g)
battants = []
for sg, nom in ((-1, 'battant_gauche'), (1, 'battant_droit')):
    b = B(); L = 1.78
    b.m('planches').boite((0, -.04, .15), (sg * L, .04, 3.0)); b.m('couleurs', 6).boite((0, -.07, .5), (sg * L, .07, .64)).boite((0, -.07, 2.4), (sg * L, .07, 2.54)); b.m('metal', 1).boite((sg * (L - .25), -.09, 1.35), (sg * (L - .05), .09, 1.5))
    battants.append(b.objet(nom, g, (sg * -1.8 * 1.0, 0, 0)))
battants[0].location = (-1.8, 0, 0); battants[1].location = (1.8, 0, 0)
col.boite('porte_poteau_g', (3.8, -.2, 0), (4.2, .2, 3.8)); col.boite('porte_poteau_d', (7.8, -.2, 0), (8.2, .2, 3.8)); col.boite('porte_battants', (4.2, -.06, 0), (7.8, .06, 3.0), mobile=True)
# barricade : un rondin couché hérissé de pieux croisés
b = B(); b.m('rondin').rondin((-1.6, 0, .75), (1.6, 0, .75), .11, seg=8)
for k in range(7):
    x = -1.4 + k * .47
    for sg in (1, -1): b.m('rondin').rondin((x, sg * .85, 0), (x, -sg * .55, 1.45), .055, seg=6).rondin((x, -sg * .55, 1.45), (x, -sg * .67, 1.72), .055, seg=6, r1=.005, bouts=False)
b.objet('barricade', R, (0, -5, 0)); col.boite('barricade', (-1.6, -5.8, 0), (1.6, -4.2, 1.5))
# sacs de sable : un muret en arc, quatre rangs
b = B(); random.seed(2)
for rang in range(4):
    n = 7 - (rang % 2)
    for k in range(n):
        a = r(-36 + 72 * (k + .5 * (rang % 2)) / 6.5); x = 3.2 * math.sin(a); y = 3.2 * (1 - math.cos(a))
        b.m('toile').ovale((x, y, .14 + rang * .26), (.30, .19, .15), seg=8, ann=5)
b.objet('sacs_de_sable', R, (6, -5, 0)); col.boite('sacs_de_sable', (4.1, -5.25, 0), (7.9, -4.3, 1.1))
# tour de guet : plate-forme à 5 m, garde-corps, toit, échelle
b = B(); H = 5.0
for (x, y) in ((-1.3, -1.3), (1.3, -1.3), (-1.3, 1.3), (1.3, 1.3)): b.m('rondin').rondin((x * 1.15, y * 1.15, 0), (x, y, H + 2.3), .13, seg=8)
for (a, c) in (((-1.45, -1.45, .2), (1.36, -1.36, 4.6)), ((1.45, -1.45, .2), (-1.36, -1.36, 4.6)), ((-1.45, 1.45, .2), (1.36, 1.36, 4.6)), ((-1.45, -1.45, .2), (-1.36, 1.36, 4.6)), ((1.45, 1.45, .2), (1.36, -1.36, 4.6))): b.rondin(a, c, .06, seg=6)
b.m('planches').boite((-1.7, -1.7, H - .08), (1.7, 1.7, H))
for (a, c) in (((-1.7, -1.7), (1.7, -1.62)), ((-1.7, 1.62), (1.7, 1.7)), ((-1.7, -1.7), (-1.62, 1.7)), ((1.62, -1.7), (1.7, .5))):
    b.m('planches').boite((a[0], a[1], H + .35), (c[0], c[1], H + .55)).boite((a[0], a[1], H + .85), (c[0], c[1], H + 1.05))
for sg in (1, -1):
    pts = [(-1.95, 0, H + 3.0), (1.95, 0, H + 3.0), (1.95, sg * 1.95, H + 2.15), (-1.95, sg * 1.95, H + 2.15)]
    b.m('bardeaux_toit').poly(pts if sg == -1 else pts[::-1]); b.m('planches').poly(pts[::-1] if sg == -1 else pts)
for sg in (-1, 1): b.m('rondin').rondin((1.75, 1.0 + sg * .22, 0), (1.72, 1.0 + sg * .22, H + .9), .04, seg=6)
for k in range(15): b.m('rondin').rondin((1.74, .78, .3 + k * .34), (1.74, 1.22, .3 + k * .34), .025, seg=6)
b.objet('tour_de_guet', R, (-7, 0, 0))
for (x, y) in ((-1.5, -1.5), (1.5, -1.5), (-1.5, 1.5), (1.5, 1.5)): col.boite('tour_poteau', (-7 + x - .15, y - .15, 0), (-7 + x + .15, y + .15, H))
col.boite('tour_plancher', (-8.7, -1.7, H - .08), (-5.3, 1.7, H)); col.point('poste_du_tireur', (-7, -1.0, H)); col.point('pied_de_l_echelle', (-5.0, 1.0, 0))
anim('ouvrir_porte', {battants[0]: [(0, {'rotation_euler': (0, 0, 0)}), (36, {'rotation_euler': (0, 0, r(-100))})], battants[1]: [(0, {'rotation_euler': (0, 0, 0)}), (36, {'rotation_euler': (0, 0, r(100))})]})
exporte('/home/claude/travail/defenses_village.glb'); INFO['defenses_village.glb'] = {'collisions': col.boites, 'reperes': col.points}

# ================= ferme
neuf(); materiaux(); random.seed(4); R = vide('ferme'); col = Collisions()
# grange rouge, toit de tôle à deux pentes brisées, grande porte double
b = B(); W, D, HM, HB, HF = 4.0, 5.0, 3.4, 5.4, 6.6        # demi-largeur, demi-profondeur, mur, brisure, faîte
for (a, c) in (((-W, -D, 0), (W, -D + .15, HM)), ((-W, D - .15, 0), (W, D, HM)), ((-W, -D, 0), (-W + .15, D, HM)), ((W - .15, -D, 0), (W, D, HM))): b.m('planches_rouges').boite(a, c)
for y, sens in ((-D + .07, 1), (D - .07, -1)):
    for yy, s2 in ((y - .07, 1), (y + .07, -1)):
        pts = [(-W, yy, HM), (W, yy, HM), (W * .62, yy, HB), (0, yy, HF), (-W * .62, yy, HB)]
        b.m('planches_rouges').poly(pts if s2 == 1 else pts[::-1])
e = ECH['tole_toit']
for sg in (1, -1):
    for (x0, z0, x1, z1) in ((W + .35, HM - .25, W * .62, HB), (W * .62, HB, 0, HF)):
        L = math.hypot(x1 - x0, z1 - z0); pts = [(sg * x0, -D - .5, z0), (sg * x0, D + .5, z0), (sg * x1, D + .5, z1), (sg * x1, -D - .5, z1)]; uvs = [(0, 0), ((2 * D + 1) * e, 0), ((2 * D + 1) * e, L * e), (0, L * e)]
        b.m('tole_toit').poly(pts if sg == 1 else pts[::-1], uvs if sg == 1 else uvs[::-1]); b.m('planches').poly(pts[::-1] if sg == 1 else pts)
b.m('blanc')
for (a, c) in (((-1.7, -D - .03, 0), (-1.55, -D, 3.0)), ((1.55, -D - .03, 0), (1.7, -D, 3.0)), ((-1.7, -D - .03, 3.0), (1.7, -D, 3.15)), ((-.55, -D - .03, 4.3), (.55, -D, 4.4)), ((-.55, -D - .03, 5.2), (.55, -D, 5.3)), ((-.55, -D - .03, 4.3), (-.45, -D, 5.3)), ((.45, -D - .03, 4.3), (.55, -D, 5.3))): b.boite(a, c)
b.m('suie').boite((-.45, -D - .02, 4.4), (.45, -D + .01, 5.2))
b.objet('grange', R)
portes = []
for sg, nom in ((-1, 'porte_grange_gauche'), (1, 'porte_grange_droite')):
    p = B(); p.m('planches_rouges').boite((0, -.04, .05), (sg * 1.52, .04, 2.98)); p.m('blanc')
    for (a, c) in (((0, -.06, .05), (sg * 1.52, -.04, .2)), ((0, -.06, 2.83), (sg * 1.52, -.04, 2.98)), ((0, -.06, .05), (sg * .12, -.04, 2.98)), ((sg * 1.40, -.06, .05), (sg * 1.52, -.04, 2.98))): p.boite(a, c)
    portes.append(p.objet(nom, R, (sg * 1.53, -D - .06, 0)))
for nom, a, c in (('grange_mur_g', (-W, -D, 0), (-W + .15, D, HM)), ('grange_mur_d', (W - .15, -D, 0), (W, D, HM)), ('grange_fond', (-W, D - .15, 0), (W, D, HM)), ('grange_avant_g', (-W, -D, 0), (-1.55, -D + .15, HM)), ('grange_avant_d', (1.55, -D, 0), (W, -D + .15, HM))): col.boite(nom, a, c)
col.boite('grange_portes', (-1.55, -D - .1, 0), (1.55, -D, 3.0), mobile=True); col.point('dans_la_grange', (0, 0, 0)); col.point('devant_la_grange', (0, -D - 2, 0))
# clôture de champ : un piquet de 4 pieds, et une travée d'un mètre à étirer entre deux piquets
b = B(); b.m('ecorce' if False else 'rondin').rondin((0, 0, 0), (0, 0, 1.22), .09, seg=8); b.objet('piquet_champ', R, (8, -6, 0))
b = B()
for z in (.45, .80, 1.10): b.m('metal', 1).rondin((0, 0, z), (1, 0, z), .006, seg=4, bouts=False)
b.objet('fil_cloture_1m', R, (8, -5, 0))
b = B()
for z in (.50, .95): b.m('planches').boite((0, -.02, z - .05), (1, .02, z + .05))
b.objet('traverse_cloture_1m', R, (8, -4, 0))
# enclos à cochons : clôture basse de planches, boue, auge, petit abri
b = B(); E = 2.5
for k in range(9):
    for (x, y) in ((-E + k * E / 4, -E), (-E + k * E / 4, E), (-E, -E + k * E / 4), (E, -E + k * E / 4)): b.m('rondin').rondin((x, y, 0), (x, y, 1.0), .05, seg=6)
for z in (.35, .75):
    for (a, c) in (((-E, -E - .02, z - .06), (E, -E + .02, z + .06)), ((-E, E - .02, z - .06), (E, E + .02, z + .06)), ((-E - .02, -E, z - .06), (-E + .02, E, z + .06)), ((E - .02, -E, z - .06), (E + .02, .6, z + .06))): b.m('planches').boite(a, c)
b.m('boue').poly([((E - .2) * math.cos(2 * math.pi * k / 14) * (.85 + .15 * math.sin(k * 2.1)), (E - .2) * math.sin(2 * math.pi * k / 14) * (.85 + .15 * math.cos(k * 1.7)), .025) for k in range(14)])
b.m('planches').boite((-1.2, -E + .3, 0), (.2, -E + .7, .28)); b.m('boue').boite((-1.15, -E + .35, .2), (.15, -E + .65, .26))
b.m('planches').boite((-E + .1, E - 1.6, 0), (-E + 1.7, E - 1.5, 1.1)).boite((-E + .1, E - .1, 0), (-E + 1.7, E, 1.1)).boite((-E + .1, E - 1.6, 0), (-E + .18, E, 1.1)); b.m('tole_toit').boite((-E, E - 1.75, 1.1), (-E + 1.85, E + .1, 1.16))
b.objet('enclos_cochons', R, (-9, -2, 0)); col.boite('enclos_cochons', (-9 - E, -2 - E, 0), (-9 + E, -2 + E, 1.0)); col.point('milieu_enclos', (-9, -2, 0))
# poulailler sur pattes, avec sa rampe et sa cour grillagée
b = B()
for (x, y) in ((-.7, -.55), (.7, -.55), (-.7, .55), (.7, .55)): b.m('rondin').rondin((x, y, 0), (x, y, .7), .05, seg=6)
b.m('planches').boite((-.85, -.7, .7), (.85, .7, .78)).boite((-.85, .62, .78), (.85, .7, 1.7)).boite((-.85, -.7, .78), (-.77, .7, 1.7)).boite((.77, -.7, .78), (.85, .7, 1.7)).boite((-.85, -.7, .78), (-.25, -.62, 1.7)).boite((.25, -.7, .78), (.85, -.62, 1.7)).boite((-.25, -.7, 1.3), (.25, -.62, 1.7))
for sg in (1, -1):
    pts = [(-1.0, 0, 2.15), (1.0, 0, 2.15), (1.0, sg * .9, 1.65), (-1.0, sg * .9, 1.65)]; b.m('tole_toit').poly(pts if sg == -1 else pts[::-1]); b.m('planches').poly(pts[::-1] if sg == -1 else pts)
b.m('planches').poly([(-.22, -.7, .78), (.22, -.7, .78), (.22, -1.7, .02), (-.22, -1.7, .02)][::-1]).poly([(-.22, -.7, .78), (.22, -.7, .78), (.22, -1.7, .02), (-.22, -1.7, .02)])
for k in range(5): b.m('couleurs', 6).boite((-.22, -.86 - k * .18, .66 - k * .137), (.22, -.84 - k * .18, .69 - k * .137))
for (x, y) in ((-1.6, -2.6), (1.6, -2.6), (-1.6, -.7), (1.6, -.7), (0, -2.6)): b.m('rondin').rondin((x, y, 0), (x, y, 1.3), .035, seg=6)
for z in (.05, .45, .85, 1.25):
    for (a, c) in (((-1.6, -2.6, z), (1.6, -2.6, z)), ((-1.6, -2.6, z), (-1.6, -.7, z)), ((1.6, -2.6, z), (1.6, -.7, z))): b.m('metal', 1).rondin(a, c, .006, seg=4, bouts=False)
for k in range(17):
    x = -1.6 + k * .2; b.m('metal', 1).rondin((x, -2.6, 0), (x, -2.6, 1.3), .004, seg=4, bouts=False)
b.m('paille').boite((-.7, -.5, .78), (.7, .55, .84))
b.objet('poulailler', R, (9, 2, 0)); col.boite('poulailler', (9 - .85, 2 - .7, 0), (9 + .85, 2 + .7, 2.1)); col.boite('cour_poules', (9 - 1.6, 2 - 2.6, 0), (9 + 1.6, 2 - .7, 1.3)); col.point('cour_des_poules', (9, .3, 0))
# abreuvoir et balle de foin
b = B(); b.m('metal', 1).boite((-.9, -.3, .25), (.9, .3, .55)); b.m('couleurs', 9).boite((-.85, -.25, .5), (.85, .25, .555))
for x in (-.75, .75): b.m('metal', 1).boite((x - .04, -.3, 0), (x + .04, .3, .25))
b.objet('abreuvoir', R, (0, -9, 0)); col.boite('abreuvoir', (-.9, -9.3, 0), (.9, -8.7, .55))
b = B(); b.m('paille').rondin((-.6, 0, .6), (.6, 0, .6), .6, seg=14); b.objet('balle_de_foin', R, (3, -9, 0)); col.boite('balle_de_foin', (2.4, -9.6, 0), (3.6, -8.4, 1.2))
anim('ouvrir_grange', {portes[0]: [(0, {'rotation_euler': (0, 0, 0)}), (45, {'rotation_euler': (0, 0, r(105))})], portes[1]: [(0, {'rotation_euler': (0, 0, 0)}), (45, {'rotation_euler': (0, 0, r(-105))})]})
exporte('/home/claude/travail/ferme.glb'); INFO['ferme.glb'] = {'collisions': col.boites, 'reperes': col.points}

# ================= animaux : un corps, une tête, quatre pattes et une queue qui bougent
def pattes(parent, places, long, ray, coul, sabot):
    out = []
    for k, (x, y, z) in enumerate(places):
        p = B(); p.m(coul).rondin((0, 0, 0), (0, 0, -long + .05), ray, seg=7, r1=ray * .75); p.m(sabot).rondin((0, 0, -long + .05), (0, 0, -long), ray * .85, seg=7)
        out.append(p.objet(('patte_avant_droite', 'patte_avant_gauche', 'patte_arriere_droite', 'patte_arriere_gauche')[k], parent, (x, y, z)))
    return out
def marche(corps, P, amp, n=36, dz=.015):
    cles = {corps: [(f, {'location': (corps.location.x, corps.location.y, corps.location.z + dz * math.cos(4 * math.pi * f / n))}) for f in range(0, n + 1, 3)]}
    for k, p in enumerate(P):
        ph = 0 if k in (0, 3) else math.pi
        cles[p] = [(f, {'rotation_euler': (r(amp * math.sin(2 * math.pi * f / n + ph)), 0, 0)}) for f in range(0, n + 1, 3)]
    return cles

# --- vache
neuf(); materiaux(); R = vide('vache')
c = B(); c.m('blanc').ovale((0, 0, 0), (.36, .85, .42), seg=14, ann=9).rondin((0, -.62, .12), (0, -.98, .30), .22, seg=10, r1=.17)
for (pos, ray) in (((.27, .25, .12), (.13, .32, .26)), ((-.30, -.20, .05), (.10, .30, .28)), ((.10, .55, .28), (.24, .22, .18)), ((-.22, .45, -.05), (.17, .2, .25)), ((.26, -.42, .0), (.13, .18, .2))): c.m('noir').ovale(pos, ray, seg=8, ann=6)
c.m('rose').ovale((0, .38, -.42), (.17, .22, .13), seg=8, ann=5)
corps = c.objet('corps', R, (0, 0, 1.02))
t = B(); t.m('blanc').ovale((0, -.20, 0), (.17, .27, .19), seg=10, ann=7); t.m('noir').ovale((.12, -.16, .06), (.07, .12, .1), seg=6, ann=5); t.m('rose').ovale((0, -.42, -.06), (.13, .10, .11), seg=8, ann=5)
for sg in (1, -1):
    t.m('jaune').rondin((sg * .12, -.08, .16), (sg * .24, -.10, .30), .03, seg=6, r1=.005, bouts=False); t.m('noir').ovale((sg * .22, -.03, .08), (.09, .03, .06), seg=6, ann=4); t.m('noir').ovale((sg * .09, -.36, .05), (.025, .02, .03), seg=5, ann=4)
tete = t.objet('tete', corps, (0, -.98, .30))
P = pattes(corps, ((-.20, -.55, -.30), (.20, -.55, -.30), (-.20, .55, -.30), (.20, .55, -.30)), .72, .075, 'blanc', 'noir')
q = B(); q.m('blanc').rondin((0, 0, 0), (0, .10, -.62), .025, seg=6); q.m('noir').ovale((0, .11, -.68), (.04, .04, .09), seg=6, ann=4); queue = q.objet('queue', corps, (0, .84, .18))
cl = {tete: [(0, {'rotation_euler': (r(4), 0, 0), 'location': (0, -.98, .30)}), (26, {'rotation_euler': (r(62), 0, 0), 'location': (0, -.95, .0)})] + [(34 + 8 * k, {'rotation_euler': (r(62 - (6 if k % 2 else 0)), 0, r(4 if k % 2 else -4)), 'location': (0, -.95, .0)}) for k in range(8)] + [(100, {'rotation_euler': (r(62), 0, 0), 'location': (0, -.95, .0)}), (124, {'rotation_euler': (r(4), 0, 0), 'location': (0, -.98, .30)}), (150, {'rotation_euler': (r(4), 0, 0), 'location': (0, -.98, .30)})],
      queue: [(f, {'rotation_euler': (0, r(18 * math.sin(2 * math.pi * f / 50)), 0)}) for f in range(0, 151, 5)]}
anim('brouter', cl); m = marche(corps, P, 22); m[tete] = [(f, {'rotation_euler': (r(6 + 4 * math.sin(4 * math.pi * f / 36)), 0, 0)}) for f in range(0, 37, 3)]; anim('marcher', m, lineaire=True)
exporte('/home/claude/travail/vache.glb', boucles=('brouter', 'marcher'))

# --- cochon
neuf(); materiaux(); R = vide('cochon')
c = B(); c.m('rose').ovale((0, 0, 0), (.25, .56, .27), seg=12, ann=8); corps = c.objet('corps', R, (0, 0, .47))
t = B(); t.m('rose').ovale((0, -.14, 0), (.17, .22, .18), seg=10, ann=7).rondin((0, -.30, -.03), (0, -.42, -.04), .075, seg=8)
t.m('brun').ovale((.03, -.425, -.03), (.014, .008, .02), seg=5, ann=3).ovale((-.03, -.425, -.03), (.014, .008, .02), seg=5, ann=3)
for sg in (1, -1): t.m('rose').poly([(sg * .08, -.10, .13), (sg * .17, -.14, .11), (sg * .15, -.24, .24)]).poly([(sg * .08, -.10, .13), (sg * .17, -.14, .11), (sg * .15, -.24, .24)][::-1]); t.m('noir').ovale((sg * .09, -.26, .06), (.02, .015, .02), seg=5, ann=3)
tete = t.objet('tete', corps, (0, -.52, .04))
P = pattes(corps, ((-.14, -.36, -.18), (.14, -.36, -.18), (-.14, .36, -.18), (.14, .36, -.18)), .29, .055, 'rose', 'brun')
q = B(); q.m('rose').rondin((0, 0, 0), (.04, .06, .05), .014, seg=5).rondin((.04, .06, .05), (-.03, .09, .09), .012, seg=5).rondin((-.03, .09, .09), (.02, .12, .12), .01, seg=5, r1=.003); queue = q.objet('queue', corps, (0, .54, .10))
cl = {tete: [(0, {'rotation_euler': (r(8), 0, 0)}), (14, {'rotation_euler': (r(46), 0, 0)})] + [(20 + 7 * k, {'rotation_euler': (r(46 + (8 if k % 2 else 0)), 0, r(14 * math.sin(k * 1.3)))}) for k in range(8)] + [(78, {'rotation_euler': (r(46), 0, 0)}), (90, {'rotation_euler': (r(8), 0, 0)})],
      queue: [(f, {'rotation_euler': (0, 0, r(25 * math.sin(2 * math.pi * f / 15)))}) for f in range(0, 91, 3)]}
anim('fouiller', cl); m = marche(corps, P, 26, n=24, dz=.01); anim('marcher', m, lineaire=True)
exporte('/home/claude/travail/cochon.glb', boucles=('fouiller', 'marcher'))

# --- poule
neuf(); materiaux(); R = vide('poule')
c = B(); c.m('blanc').ovale((0, 0, 0), (.085, .13, .095), seg=10, ann=7).rondin((0, -.08, .04), (0, -.12, .13), .05, seg=8, r1=.035)
for k in range(5):
    a = r(-40 + 20 * k); c.m('blanc').poly([(0, .10, .02), (.06 * math.sin(a) + .02, .20, .13 + .05 * math.cos(a)), (.06 * math.sin(a) - .02, .20, .13 + .05 * math.cos(a))]); c.poly([(0, .10, .02), (.06 * math.sin(a) + .02, .20, .13 + .05 * math.cos(a)), (.06 * math.sin(a) - .02, .20, .13 + .05 * math.cos(a))][::-1])
corps = c.objet('corps', R, (0, 0, .24))
t = B(); t.m('blanc').ovale((0, -.01, 0), (.04, .045, .042), seg=8, ann=6); t.m('jaune').rondin((0, -.045, -.005), (0, -.085, -.012), .014, seg=5, r1=.001, bouts=False)
t.m('rouge').boite((-.006, -.04, .035), (.006, .02, .065)).ovale((0, -.045, -.04), (.01, .012, .02), seg=5, ann=4)
for sg in (1, -1): t.m('noir').ovale((sg * .033, -.025, .008), (.006, .006, .007), seg=4, ann=3)
tete = t.objet('tete', corps, (0, -.12, .15))
P = []
for sg, nom in ((-1, 'patte_droite'), (1, 'patte_gauche')):
    p = B(); p.m('jaune').rondin((0, 0, 0), (0, 0, -.15), .008, seg=5).rondin((0, 0, -.15), (0, -.045, -.155), .006, seg=4).rondin((0, 0, -.15), (.025, .02, -.155), .005, seg=4).rondin((0, 0, -.15), (-.025, .02, -.155), .005, seg=4)
    P.append(p.objet(nom, corps, (sg * .035, 0, -.085)))
cl = {tete: [(0, {'rotation_euler': (0, 0, 0), 'location': (0, -.12, .15)}), (10, {'rotation_euler': (0, 0, r(20)), 'location': (0, -.12, .15)}), (16, {'rotation_euler': (r(95), 0, 0), 'location': (0, -.17, -.02)}), (19, {'rotation_euler': (r(70), 0, 0), 'location': (0, -.16, .03)}), (22, {'rotation_euler': (r(95), 0, 0), 'location': (0, -.17, -.02)}), (26, {'rotation_euler': (r(70), 0, 0), 'location': (0, -.16, .03)}), (29, {'rotation_euler': (r(95), 0, 0), 'location': (0, -.17, -.02)}), (38, {'rotation_euler': (0, 0, r(-20)), 'location': (0, -.12, .15)}), (60, {'rotation_euler': (0, 0, 0), 'location': (0, -.12, .15)})],
      corps: [(0, {'rotation_euler': (0, 0, 0)}), (16, {'rotation_euler': (r(24), 0, 0)}), (29, {'rotation_euler': (r(24), 0, 0)}), (38, {'rotation_euler': (0, 0, 0)}), (60, {'rotation_euler': (0, 0, 0)})]}
anim('picorer', cl)
n = 16; m = {corps: [(f, {'location': (0, 0, .24 + .008 * math.cos(4 * math.pi * f / n))}) for f in range(0, n + 1, 2)], tete: [(f, {'location': (0, -.12 - .025 * math.sin(4 * math.pi * f / n), .15)}) for f in range(0, n + 1, 2)]}
for k, p in enumerate(P): m[p] = [(f, {'rotation_euler': (r(34 * math.sin(2 * math.pi * f / n + k * math.pi)), 0, 0)}) for f in range(0, n + 1, 2)]
anim('marcher', m, lineaire=True)
exporte('/home/claude/travail/poule.glb', boucles=('picorer', 'marcher'))

# ================= camion du village : vieux camion à ridelles. Roues en noeuds séparés (les faire tourner autour de x).
neuf(); materiaux(); R = vide('camion_village'); col = Collisions()
b = B()
b.m('metal', 1).boite((-.45, -2.9, .55), (.45, 3.1, .75))                                    # châssis
b.m('vert_camion').boite((-1.0, -1.95, .75), (1.0, -.55, 1.55)).boite((-.95, -1.85, 1.55), (.95, -.6, 2.3)).boite((-.72, -3.05, .8), (.72, -1.95, 1.55))   # cabine, capot
b.m('vert_camion').boite((-1.08, -3.0, .95), (-.72, -2.0, 1.12)).boite((.72, -3.0, .95), (1.08, -2.0, 1.12))                                             # ailes avant
b.m('verre').boite((-.85, -1.87, 1.62), (.85, -1.84, 2.2)).boite((-.97, -1.7, 1.62), (-.94, -.8, 2.2)).boite((.94, -1.7, 1.62), (.97, -.8, 2.2))
b.m('metal', 0).boite((-.6, -3.09, .9), (.6, -3.05, 1.45)).boite((-1.1, -3.2, .6), (1.1, -3.08, .74))
b.m('ampoule').rondin((-.88, -3.07, 1.25), (-.88, -3.0, 1.25), .11, seg=10).rondin((.88, -3.07, 1.25), (.88, -3.0, 1.25), .11, seg=10)
b.m('planches').boite((-1.12, -.45, .95), (1.12, 3.15, 1.03))                                   # plateau
for y in (-.4, .75, 1.9, 3.08):
    for x in (-1.08, 1.08): b.m('rondin').rondin((x, y, 1.03), (x, y, 1.95), .04, seg=6)
for z in (1.3, 1.7):
    b.m('planches').boite((-1.11, -.45, z - .07), (-1.07, 3.15, z + .07)).boite((1.07, -.45, z - .07), (1.11, 3.15, z + .07)).boite((-1.1, -.47, z - .07), (1.1, -.43, z + .07))
b.objet('camion', R)
for nom, x, y in (('roue_avant_droite', -.95, -2.45), ('roue_avant_gauche', .95, -2.45), ('roue_arriere_droite', -.98, 1.9), ('roue_arriere_gauche', .98, 1.9)):
    w = B(); w.m('pneu').rondin((-.15, 0, 0), (.15, 0, 0), .48, seg=16); w.m('metal', 0).rondin((-.16, 0, 0), (.16, 0, 0), .2, seg=10); w.objet(nom, R, (x, y, .48))
random.seed(6); ch = B()
for (x, z, ray) in ((-.66, 1.21, .17), (-.22, 1.2, .16), (.22, 1.21, .17), (.66, 1.2, .16), (-.44, 1.5, .16), (0, 1.5, .17), (.44, 1.5, .16), (-.2, 1.79, .15), (.22, 1.79, .16)):
    ch.m('rondin').rondin((x, -.25 + random.uniform(-.08, .08), z), (x, 2.19 + random.uniform(-.08, .08), z), ray, seg=8)
ch.objet('chargement_billots', R)
ch = B()
for etage in range(5):
    for k in range(9): ch.m('planches').boite((-.86 + k * .19, -.2, 1.05 + etage * .045), (-.86 + k * .19 + .089 * 2, 2.24, 1.05 + etage * .045 + .038))
ch.objet('chargement_2x4', R)
ch = B()
for (x, y, cz) in ((-.6, .1, 13), (.1, .1, 13), (.7, .15, 3), (-.6, .9, 3), (.1, .95, 13)): ch.m('couleurs', cz).boite((x - .3, y - .3, 1.03), (x + .3, y + .3, 1.5))
for (x, y) in ((-.5, 1.9), (.2, 2.0), (.75, 1.1), (-.1, 2.6)): ch.m('toile').ovale((x, y, 1.2), (.3, .42, .18), seg=8, ann=5)
ch.objet('chargement_nourriture', R)
col.boite('camion', (-1.12, -3.2, 0), (1.12, 3.15, 2.3)); col.point('place_du_chauffeur', (.45, -1.2, 1.2)); col.point('arriere_du_plateau', (0, 3.6, 0))
exporte('/home/claude/travail/camion_village.glb'); INFO['camion_village.glb'] = {'collisions': col.boites, 'reperes': col.points, 'note': 'un seul chargement visible à la fois : billots, 2x4 ou nourriture'}
json.dump({'repere': 'Godot : x, y (haut), z ; chaque fichier regarde vers +z', 'fichiers': INFO}, open('/home/claude/travail/village.json', 'w'), ensure_ascii=False, indent=1)
print('village.json ecrit')
