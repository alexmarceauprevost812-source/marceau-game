# Le chalet caché des montagnes : extérieur en rondins, intérieur avec foyer, et une cachette derrière la bibliothèque
# où sont rangés les outils spéciaux pour les armes.
#   python3 chalet.py   -> chalet_montagne.glb + chalet_montagne.json (collisions et repères)
# Origine : le seuil de la porte d'entrée, au sol. La façade regarde vers -y dans Blender, donc vers +z dans Godot.
import sys, math, json, random
sys.path.insert(0, '/home/claude/chalet')
from batir import *
from outils_speciaux import pose_outils

neuf(); mats_de_base(); random.seed(5)
racine = vide('chalet_montagne'); col = Collisions()
W, D, R, H, FAITE = 9.0, 7.0, .15, 2.7, 5.3
LX, RX, FY, BY = -W / 2 + R, W / 2 - R, R, D - R            # lignes du centre des quatre murs
pente = (FAITE - H) / RX
toit_z = lambda x: FAITE - pente * abs(x)                     # dessous du toit

PORTE = (-.55, .55, 0, 2.1)
FEN_AVANT = [(-3.3, -1.9, .9, 2.1), (1.9, 3.3, .9, 2.1)]
FEN_GAUCHE = [(1.6, 3.0, .9, 2.1)]

def morceaux(a, b, trous):                                    # une longueur moins des trous
    out = []; x = a
    for ta, tb in sorted(trous):
        if ta > x: out.append((x, ta))
        x = max(x, tb)
    if x < b: out.append((x, b))
    return out

# ---------- murs en rondins
murs = B()
def mur(le_long_de_x, fixe, a, b, ouvertures):
    for i in range(9):
        z = R + 2 * R * i
        trous = [(o[0], o[1]) for o in ouvertures if o[2] < z < o[3]]
        for (p, q) in morceaux(a - .35, b + .35, trous):
            murs.m('rondin').rondin((p, fixe, z) if le_long_de_x else (fixe, p, z), (q, fixe, z) if le_long_de_x else (fixe, q, z), R * 1.04)
    # coeur plein entre les rondins, pour qu'on ne voie pas le jour au travers
    murs.m('couleurs', 6)
    for (p, q) in morceaux(a, b, [(o[0], o[1]) for o in ouvertures]):
        murs.boite((p, fixe - .07, 0) if le_long_de_x else (fixe - .07, p, 0), (q, fixe + .07, H) if le_long_de_x else (fixe + .07, q, H))
    for o in ouvertures:
        for (z0, z1) in ((0, o[2]), (o[3], H)):
            if z1 - z0 > .01:
                murs.boite((o[0], fixe - .07, z0) if le_long_de_x else (fixe - .07, o[0], z0), (o[1], fixe + .07, z1) if le_long_de_x else (fixe + .07, o[1], z1))
mur(True, FY, LX, RX, [PORTE] + FEN_AVANT); mur(True, BY, LX, RX, [])
mur(False, LX, FY, BY, FEN_GAUCHE); mur(False, RX, FY, BY, [])
# pignons en planches (avant, arrière) et haut de la cloison de la cachette
def pignon(y, ep=.06, trou=None):
    for yy, sens in ((y - ep, 1), (y + ep, -1)):
        if trou is None:
            pts = [(LX, yy, H), (RX, yy, H), (0, yy, FAITE)]
            murs.m('planches').poly(pts if sens == 1 else pts[::-1])
        else:
            a, b, zt = trou
            for pts in ([(LX, yy, H), (a, yy, H), (a, yy, toit_z(a))], [(a, yy, zt), (b, yy, zt), (b, yy, toit_z(b)), (0, yy, FAITE), (a, yy, toit_z(a))], [(b, yy, H), (RX, yy, H), (b, yy, toit_z(b))]):
                murs.m('planches').poly(pts if sens == 1 else pts[::-1])
pignon(FY, trou=(-.5, .5, 4.45)); pignon(BY); pignon(5.0)
murs.objet('murs', racine)

# ---------- cadres, vitres, porte
cadres = B(); vitres = B()
def cadre(le_long_de_x, fixe, o, croix=True):
    a, b, z0, z1 = o; e = .07; p = .19
    def bt(u0, u1, w0, w1, pp=p):
        cadres.m('couleurs', 6).boite((u0, fixe - pp, w0) if le_long_de_x else (fixe - pp, u0, w0), (u1, fixe + pp, w1) if le_long_de_x else (fixe + pp, u1, w1))
    bt(a - e, a, z0 - e, z1 + e); bt(b, b + e, z0 - e, z1 + e); bt(a, b, z1, z1 + e); bt(a, b, z0 - e, z0)
    if croix:
        m = (a + b) / 2; bt(m - .02, m + .02, z0, z1, .03); bt(a, b, (z0 + z1) / 2 - .02, (z0 + z1) / 2 + .02, .03)
        q = [(a, fixe, z0), (b, fixe, z0), (b, fixe, z1), (a, fixe, z1)] if le_long_de_x else [(fixe, a, z0), (fixe, b, z0), (fixe, b, z1), (fixe, a, z1)]
        vitres.m('vitre').poly(q); vitres.poly(q[::-1])
for o in FEN_AVANT: cadre(True, FY, o)
for o in FEN_GAUCHE: cadre(False, LX, o)
cadre(True, FY, PORTE, croix=False)
cadre(True, FY, (-.5, .5, 2.82, 4.45))                        # porte-fenêtre du balcon, dans le pignon
cadres.objet('cadres', racine); vitres.objet('vitres', racine)

porte = B()
porte.m('planches').boite((0, -.03, .02), (1.1, .03, 2.08))
porte.m('couleurs', 6).boite((0, -.045, .25), (1.1, .045, .35)).boite((0, -.045, 1.7), (1.1, .045, 1.8))
porte.m('metal', 1).rondin((.98, -.09, 1.05), (.98, .09, 1.05), .022, seg=8)
porte = porte.objet('porte', racine, (-.55, FY, 0))

# ---------- sol, galerie, balcon, soubassement de pierre
sol = B()
sol.m('plancher').boite((-W / 2, 0, -.10), (W / 2, D, .02)).boite((-4.7, -1.9, -.10), (4.7, 0, .02)).boite((-4.7, -1.9, 2.62), (4.7, 0, 2.74))
sol.objet('planchers', racine)
bois = B()
for x in (-4.4, -1.5, 1.5, 4.4): bois.m('rondin').rondin((x, -1.7, 0), (x, -1.7, 2.62), .11)
bois.rondin((-4.75, -1.7, 2.52), (4.75, -1.7, 2.52), .12)
for x in (-4.4, 4.4): bois.rondin((x, -1.9, 2.52), (x, .0, 2.52), .11)
# garde-corps du balcon
for k in range(9):
    x = -4.6 + k * 1.15; bois.m('couleurs', 6).boite((x - .04, -1.88, 2.74), (x + .04, -1.80, 3.66))
for z in (3.2, 3.66): bois.boite((-4.64, -1.88, z - .035), (4.64, -1.80, z + .035))
for x in (-4.64, 4.56):
    for z in (3.2, 3.66): bois.boite((x, -1.88, z - .035), (x + .08, 0, z + .035))
# charpente visible de l'intérieur
bois.m('rondin').rondin((0, -2.25, FAITE - .22), (0, D + .55, FAITE - .22), .13)
for x in (-3.2, -1.6, 1.6, 3.2): bois.rondin((x, -2.25, toit_z(x) - .11), (x, D + .55, toit_z(x) - .11), .10)
for y in (1.8, 3.5): bois.rondin((LX, y, H + .02), (RX, y, H + .02), .13)
bois.objet('charpente', racine)
pierre = B()
for (a, b) in ((-4.72, -.72), (.72, 4.72)): pierre.m('pierre').boite((a, -.10, 0), (b, .02, .5))
pierre.boite((-4.72, D - .02, 0), (4.72, D + .12, .5)).boite((-4.72, 0, 0), (-4.5 + .02, D, .5)).boite((4.5 - .02, 0, 0), (4.72, D, .5))
# foyer et cheminée
pierre.boite((2.95, 1.6, 0), (4.2, 3.8, .15)).boite((3.3, 1.7, .15), (4.2, 2.2, 3.3)).boite((3.3, 3.2, .15), (4.2, 3.7, 3.3)).boite((3.3, 2.2, 1.0), (4.2, 3.2, 3.3)).boite((3.78, 2.2, .15), (4.2, 3.2, 1.0))
pierre.boite((3.45, 2.2, 3.0), (4.25, 3.2, 5.65)).boite((3.37, 2.12, 5.65), (4.33, 3.28, 5.78))
pierre.objet('pierre', racine)
foyer = B()
foyer.m('suie').poly([(3.775, 2.2, .15), (3.775, 3.2, .15), (3.775, 3.2, 1.0), (3.775, 2.2, 1.0)][::-1])
foyer.m('couleurs', 6).boite((3.12, 1.9, 1.25), (3.34, 3.5, 1.37))
foyer.objet('manteau_foyer', racine)
feu = B()
feu.m('suie').rondin((-.12, -.30, .06), (.02, .30, .06), .055, seg=6).rondin((.10, -.28, .07), (-.04, .26, .16), .05, seg=6)
feu.m('braise').boite((-.16, -.32, 0), (.14, .32, .035)).rondin((-.02, -.12, .03), (0, -.10, .34), .07, seg=5, r1=0).rondin((.02, .10, .03), (0, .12, .28), .06, seg=5, r1=0)
feu.objet('feu', racine, (3.55, 2.7, .15))

# ---------- toit et neige
toit = B(); neige = B()
Y0, Y1, XB = -2.35, D + .6, RX + .9
for sg in (1, -1):
    def P(x, y, dz): return (sg * x, y, FAITE - pente * x + dz)
    def face(b, pts, uvs=None): b.poly(pts if sg == 1 else pts[::-1], uvs if (uvs is None or sg == 1) else uvs[::-1])
    L = math.hypot(XB, pente * XB); e = ECH['bardeaux_toit']
    face(toit.m('bardeaux_toit'), [P(0, Y0, .18), P(XB, Y0, .18), P(XB, Y1, .18), P(0, Y1, .18)], [(Y0 * e, L * e), (Y0 * e, 0), (Y1 * e, 0), (Y1 * e, L * e)])
    face(toit.m('planches'), [P(0, Y1, 0), P(XB, Y1, 0), P(XB, Y0, 0), P(0, Y0, 0)])
    face(toit.m('couleurs', 6), [P(XB, Y0, 0), P(XB, Y1, 0), P(XB, Y1, .18), P(XB, Y0, .18)])
    face(toit, [P(0, Y0, 0), P(XB, Y0, 0), P(XB, Y0, .18), P(0, Y0, .18)]); face(toit, [P(XB, Y1, 0), P(0, Y1, 0), P(0, Y1, .18), P(XB, Y1, .18)])
    # couche de neige, un peu en retrait, plus épaisse vers le bas du toit
    n0, n1 = .19, .42; xa, xn = 0, XB - .06
    face(neige.m('neige'), [P(xa, Y0 + .05, n1 * .8), P(xn, Y0 + .05, n1), P(xn, Y1 - .05, n1), P(xa, Y1 - .05, n1 * .8)])
    face(neige, [P(xn, Y0 + .05, n0 - .06), P(xn, Y1 - .05, n0 - .06), P(xn, Y1 - .05, n1), P(xn, Y0 + .05, n1)])
    face(neige, [P(xa, Y0 + .05, n0), P(xn, Y0 + .05, n0 - .06), P(xn, Y0 + .05, n1), P(xa, Y0 + .05, n1 * .8)]); face(neige, [P(xn, Y1 - .05, n0 - .06), P(xa, Y1 - .05, n0), P(xa, Y1 - .05, n1 * .8), P(xn, Y1 - .05, n1)])
neige.m('neige').boite((3.33, 2.08, 5.78), (4.37, 3.32, 5.95))
toit.objet('toit', racine); neige.objet('neige_toit', racine)
# neige au sol autour du chalet : un grand rond irrégulier et quelques bancs de neige (noeud à part, on peut le cacher)
ns = B(); ns.m('neige'); CX, CY, DX, DY = 0, 2.55, 4.78, 4.52          # la neige fait le tour du chalet sans recouvrir ses planchers
angles = sorted([2 * math.pi * k / 28 for k in range(28)] + [math.atan2(sy * DY, sx * DX) % (2 * math.pi) for sx in (1, -1) for sy in (1, -1)])
def bord(a):
    c, s_ = math.cos(a), math.sin(a); t = min(DX / abs(c) if abs(c) > 1e-6 else 1e9, DY / abs(s_) if abs(s_) > 1e-6 else 1e9)
    return (CX + t * c, CY + t * s_, .03)
dehors = [(CX + (11.5 + random.uniform(-1.6, 1.6)) * math.cos(a), CY + .65 + (11.5 + random.uniform(-1.6, 1.6)) * .9 * math.sin(a), .03) for a in angles]
for k in range(len(angles)):
    n = (k + 1) % len(angles); ns.poly([bord(angles[k]), dehors[k], dehors[n], bord(angles[n])])
for (x, y, rx, ry, h) in ((-5.6, 2.5, 1.3, 3.2, .55), (5.6, 4.6, 1.2, 2.6, .5), (0.5, 8.0, 4.0, 1.2, .6), (-6.5, -3.0, 1.6, 1.3, .4), (6.2, -2.4, 1.4, 1.2, .35)):
    for i in range(10):
        a0, a1 = 2 * math.pi * i / 10, 2 * math.pi * (i + 1) / 10
        ns.poly([(x + rx * math.cos(a0), y + ry * math.sin(a0), .03), (x + rx * math.cos(a1), y + ry * math.sin(a1), .03), (x + .45 * rx * math.cos(a1), y + .45 * ry * math.sin(a1), h), (x + .45 * rx * math.cos(a0), y + .45 * ry * math.sin(a0), h)], lisse=True)
    ns.poly([(x + .45 * rx * math.cos(2 * math.pi * i / 10), y + .45 * ry * math.sin(2 * math.pi * i / 10), h) for i in range(10)], lisse=True)
ns.objet('neige_sol', racine)

# ---------- cloison de la cachette, bibliothèques
cl = B()
for (a, b, z0) in ((-4.2, -3.3, 0), (-2.1, 4.2, 0), (-3.3, -2.1, 2.05)): cl.m('planches').boite((a, 4.9, z0), (b, 5.1, H))
cl.objet('cloison', racine)
def bibliotheque(b, larg=1.3, haut=2.15, prof=.35):
    b.m('couleurs', 6).boite((0, -prof, 0), (.04, 0, haut)).boite((larg - .04, -prof, 0), (larg, 0, haut)).boite((0, -prof, haut - .04), (larg, 0, haut)).boite((0, -prof, 0), (larg, 0, .08)).boite((.04, -.03, .08), (larg - .04, 0, haut - .04))
    for i in range(5):
        z = .08 + i * .41
        if i: b.m('couleurs', 6).boite((.04, -prof, z - .03), (larg - .04, -.03, z))
        x = .06
        while x < larg - .12:
            w = random.uniform(.03, .065); h = random.uniform(.22, .33); p = random.uniform(.18, .26)
            if random.random() < .12: x += random.uniform(.04, .12); continue
            b.m('couleurs', random.choice((0, 1, 2, 3, 11, 13, 15, 4, 9))).boite((x, -prof + .04, z), (x + w, -prof + .04 + p, z + h)); x += w + .004
meubles = B()
for x in (-2.0, 1.2):
    b = B(); bibliotheque(b); b.objet('bibliotheque_fixe', racine, (x, 4.9, 0)); col.boite('bibliotheque_fixe', (x, 4.55, 0), (x + 1.3, 4.9, 2.15))
b = B(); bibliotheque(b); secrete = b.objet('bibliotheque_secrete', racine, (-3.35, 4.9, 0))
# table, bancs, fauteuil, tapis, lampe du salon
meubles.m('couleurs', 7).boite((-1.5, 1.5, .74), (.3, 2.5, .80))
for (x, y) in ((-1.42, 1.58), (.22, 1.58), (-1.42, 2.42), (.22, 2.42)): meubles.m('couleurs', 6).boite((x - .04, y - .04, 0), (x + .04, y + .04, .74))
for y in (1.15, 2.85):
    meubles.m('couleurs', 7).boite((-1.4, y - .15, .42), (.2, y + .15, .47))
    for x in (-1.3, .1): meubles.m('couleurs', 6).boite((x - .04, y - .12, 0), (x + .04, y + .12, .42))
meubles.m('couleurs', 3).boite((1.5, 2.2, 0), (2.4, 3.2, .42)).boite((1.5, 2.2, .42), (1.72, 3.2, 1.0)).boite((1.5, 2.2, .42), (2.4, 2.38, .68)).boite((1.5, 3.02, .42), (2.4, 3.2, .68))
meubles.m('couleurs', 0).boite((-1.9, 1.0, .02), (1.2, 3.1, .03)); meubles.m('couleurs', 11).boite((-1.75, 1.15, .03), (1.05, 2.95, .034)); meubles.m('couleurs', 0).boite((-1.6, 1.3, .034), (.9, 2.8, .038))
meubles.m('metal', 1).rondin((-.6, 2.0, 4.6), (-.6, 2.0, 2.45), .012, seg=6).rondin((-.6, 2.0, 2.45), (-.6, 2.0, 2.25), .16, seg=10, r1=.05)
meubles.objet('meubles', racine)
lampes = B(); lampes.m('ampoule').rondin((-.6, 2.0, 2.2), (-.6, 2.0, 2.3), .05, seg=8).rondin((0, 5.9, 2.25), (0, 5.9, 2.36), .045, seg=8)
lampes.objet('lampes', racine)

# ---------- la cachette : établi spécial, panneau à outils, caisses
et = B()
et.m('couleurs', 7).boite((-1.4, 0, .84), (1.4, .7, .90)); et.m('couleurs', 6).boite((-1.4, .05, .22), (1.4, .65, .26))
for (x, y) in ((-1.34, .06), (1.34, .06), (-1.34, .64), (1.34, .64)): et.boite((x - .05, y - .05, 0), (x + .05, y + .05, .84))
et.m('couleurs', 15).boite((-1.4, .66, .95), (1.4, .70, 2.05))
for k in range(7): et.m('metal', 1).rondin((-1.2 + k * .4, .66, 1.85), (-1.2 + k * .4, .60, 1.87), .008, seg=6)
et.m('metal', 1).rondin((0, -.3, 2.38), (0, -.3, 4.2), .01, seg=6).rondin((0, -.3, 2.38), (0, -.3, 2.22), .14, seg=10, r1=.045)
etabli = et.objet('etabli_special', racine, (0, 6.0, 0))
pose_outils(racine, (0, 6.30, .90), grossi=1.5)
ca = B()
for (x, z, c) in ((3.3, 0, 13), (3.3, .42, 13), (2.55, 0, 13), (-3.9, 0, 3)): ca.m('couleurs', c).boite((x - .34, 5.5, z), (x + .34, 6.1, z + .40)); ca.m('couleurs', 5).boite((x - .345, 5.49, z + .17), (x + .345, 6.11, z + .21))
ca.objet('caisses_cachette', racine)

# ---------- animations (30 images par seconde)
r = math.radians
anim('ouvrir_porte', {porte: [(0, {'rotation_euler': (0, 0, 0)}), (30, {'rotation_euler': (0, 0, r(100))})]})
anim('ouvrir_cachette', {secrete: [(0, {'rotation_euler': (0, 0, 0)}), (5, {'rotation_euler': (0, 0, r(-3))}), (9, {'rotation_euler': (0, 0, r(-3))}), (45, {'rotation_euler': (0, 0, r(-96))})]})

# ---------- collisions et repères pour Claude Code
for nom, a, b in (('mur_avant_gauche', (-4.5, 0, 0), (-.55, .3, H)), ('mur_avant_droit', (.55, 0, 0), (4.5, .3, H)), ('mur_arriere', (-4.5, D - .3, 0), (4.5, D, H)),
                  ('mur_gauche', (-4.5, 0, 0), (-4.2, D, H)), ('mur_droit', (4.2, 0, 0), (4.5, D, H)), ('cloison_gauche', (-4.2, 4.9, 0), (-3.3, 5.1, H)), ('cloison_droite', (-2.1, 4.9, 0), (4.2, 5.1, H)),
                  ('foyer', (2.95, 1.6, 0), (4.2, 3.8, H)), ('table', (-1.5, 1.5, 0), (.3, 2.5, .8)), ('banc_1', (-1.4, 1.0, 0), (.2, 1.3, .47)), ('banc_2', (-1.4, 2.7, 0), (.2, 3.0, .47)),
                  ('fauteuil', (1.5, 2.2, 0), (2.4, 3.2, 1.0)), ('etabli_special', (-1.4, 6.0, 0), (1.4, 6.7, .9)), ('caisses', (2.2, 5.5, 0), (3.65, 6.1, .82)), ('caisse_seule', (-4.2, 5.5, 0), (-3.55, 6.1, .4))):
    col.boite(nom, a, b)
for x in (-4.4, -1.5, 1.5, 4.4): col.boite('poteau', (x - .11, -1.81, 0), (x + .11, -1.59, 2.6))
col.boite('porte', (-.55, .12, 0), (.55, .18, 2.1), mobile=True); col.boite('bibliotheque_secrete', (-3.35, 4.55, 0), (-2.05, 4.9, 2.15), mobile=True)
for nom, p in (('entree', (0, -1.0, 0)), ('milieu_salon', (0, 2.6, 0)), ('devant_bibliotheque_secrete', (-2.7, 4.0, 0)), ('dans_la_cachette', (-2.7, 5.9, 0)), ('devant_etabli_special', (0, 5.55, 0)),
               ('lumiere_feu', (3.4, 2.7, .6)), ('lumiere_salon', (-.6, 2.0, 2.1)), ('lumiere_cachette', (0, 5.7, 2.1)), ('fumee_cheminee', (3.85, 2.7, 6.0))):
    col.point(nom, p)
for k, nom in enumerate(('outil_etau', 'outil_presse', 'outil_limes', 'outil_burin', 'outil_nettoyage')): col.point(nom, ((k - 2) * .52, 6.30, .90))
json.dump({'fichier': 'chalet_montagne.glb', 'repere': 'Godot : x à droite, y en haut, la façade regarde vers +z ; origine = seuil de la porte, au sol',
           'emprise': {'largeur_x': 10.5, 'profondeur_z': 10.0, 'hauteur_y': 6.0, 'degager_les_arbres_dans_un_rayon_de': 13},
           'animations': {'ouvrir_porte': '1,0 s (à l\'envers pour fermer)', 'ouvrir_cachette': '1,5 s : la bibliothèque secrète pivote'},
           'collisions': col.boites, 'reperes': col.points}, open('/home/claude/chalet/chalet_montagne.json', 'w'), ensure_ascii=False, indent=1)
exporte('/home/claude/chalet/chalet_montagne.glb')
