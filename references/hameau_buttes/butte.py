# La maison-butte : une maison bâtie dans une butte de gazon, façade de pierre des champs et porte en arche,
# dans l'esprit des vieux caveaux à patates du Québec. Et le puits du hameau.
#   python3 butte.py   -> maison_butte.glb, puits_hameau.glb, hameau_buttes.json
# Origine : devant la porte, au sol. La façade regarde vers -y dans Blender, donc vers +z dans Godot.
import sys, math, json, random
sys.path.insert(0, '/home/claude/chalet')
from batir import *
batir_ech = ECH; batir_ech['porte_butte'] = 1.1

def materiaux():
    mats_de_base(); mat('herbe', 'herbe.png', rug=.95); mat('porte_butte', 'porte_butte.png', rug=.7)

# ================= la maison
neuf(); materiaux(); random.seed(21)
racine = vide('maison_butte'); col = Collisions()
A, HH, AV, AR, CY = 6.0, 3.7, 2.6, 7.5, 2.6           # demi-largeur, hauteur, profondeur devant et derrière le centre, centre de la butte
FY, FW, FH = -0.25, 3.3, 2.9                           # plan de la façade, demi-largeur et hauteur de son arche
butte = B(); butte.m('herbe'); SEG, ANN = 40, 9
def pt(i, j):
    az = 2 * math.pi * (i % SEG) / SEG; el = math.pi / 2 * j / ANN; prof = AR if math.sin(az) >= 0 else AV
    random.seed(1000 + (i % SEG) * 31 + j); bosse = 0 if j == 0 else random.uniform(-.10, .14)
    return (A * math.cos(el) * math.cos(az) * (1 + bosse * .06), CY + prof * math.cos(el) * math.sin(az), HH * math.sin(el) + bosse)
for j in range(ANN):
    for i in range(SEG):
        if j == ANN - 1: butte.poly([pt(i, j), pt(i + 1, j), (0, CY, HH + .05)], lisse=True)
        else: butte.poly([pt(i, j), pt(i + 1, j), pt(i + 1, j + 1), pt(i, j + 1)], lisse=True)
# l'avancée couverte de gazon au-dessus de la façade
N = 20; arc = [(FW * math.cos(math.pi * k / N), FH * math.sin(math.pi * k / N)) for k in range(N + 1)]
for k in range(N):
    (x0, z0), (x1, z1) = arc[k], arc[k + 1]
    butte.poly([(x0, FY, z0), (x0, CY - .4, z0 + .25), (x1, CY - .4, z1 + .25), (x1, FY, z1)], lisse=True)
    butte.poly([(x0 * 1.04, FY - .22, z0 * 1.04 + .02), (x0, FY, z0), (x1, FY, z1), (x1 * 1.04, FY - .22, z1 * 1.04 + .02)], lisse=True)   # petit rebord de tourbe
butte.objet('butte', racine)
facade = B(); facade.m('pierre').poly([(x, FY - .02, z) for (x, z) in arc])
# murets de pierre qui s'avancent de chaque côté, et dalles du sentier
for sg in (1, -1):
    facade.boite((sg * 3.05, FY - 1.9, 0), (sg * 3.45, FY, .75)).boite((sg * 3.05, FY - 2.6, 0), (sg * 3.45, FY - 1.9, .5))
for k, (x, y, w) in enumerate(((0, -.75, .55), (.12, -1.75, .5), (-.1, -2.7, .55), (.1, -3.7, .5), (-.05, -4.7, .55))):
    facade.boite((x - w, FY + y - .42, 0), (x + w, FY + y + .42, .05))
# cheminée de pierre qui sort de la butte
facade.rondin((2.3, CY + .8, 2.2), (2.3, CY + .8, 4.5), .36, seg=10, r1=.30).rondin((2.3, CY + .8, 4.5), (2.3, CY + .8, 4.62), .42, seg=10)
facade.objet('pierres', racine)
# porte en arche : planches orange, cadre de bois rond, pentures de fer, poignée sur le côté
PW, PR, PH = .65, .65, 1.35; YP = FY - .05
contour = [(-PW, 0), (PW, 0)] + [(PR * math.cos(math.pi * k / 12), PH + PR * math.sin(math.pi * k / 12)) for k in range(13)]
porte = B(); e = ECH['porte_butte']
porte.m('porte_butte').poly([(x, YP, z) for (x, z) in contour], [(z * e, x * e) for (x, z) in contour])
porte.m('metal', 1).boite((-PW + .04, YP - .02, .42), (PW - .12, YP, .50)).boite((-PW + .04, YP - .02, 1.30), (PW - .12, YP, 1.38))
porte.rondin((PW - .2, YP - .07, 1.0), (PW - .2, YP, 1.0), .035, seg=8).rondin((PW - .2, YP - .07, 1.0), (PW - .2, YP - .07, .86), .012, seg=6)
porte.objet('porte', racine)
bois = B(); bois.m('rondin')
cadre = [(-PW - .06, 0)] + [((PR + .06) * math.cos(math.pi * k / 12), PH + (PR + .06) * math.sin(math.pi * k / 12)) for k in range(12, -1, -1)] + [(PW + .06, 0)]
for k in range(len(cadre) - 1): bois.rondin((cadre[k][0], YP - .03, cadre[k][1]), (cadre[k + 1][0], YP - .03, cadre[k + 1][1]), .08, seg=8)
vitres = B()
for sg in (1, -1):                                     # deux petites fenêtres carrées à volets
    x0, x1, z0, z1 = sg * 2.0 - .36, sg * 2.0 + .36, 1.0, 1.7; y = FY - .04
    vitres.m('vitre').poly([(x0, y, z0), (x1, y, z0), (x1, y, z1), (x0, y, z1)])
    bois.m('couleurs', 6)
    for (a, b, c, d) in ((x0 - .07, x1 + .07, z1, z1 + .07), (x0 - .07, x1 + .07, z0 - .07, z0), (x0 - .07, x0, z0, z1), (x1, x1 + .07, z0, z1), ((x0 + x1) / 2 - .02, (x0 + x1) / 2 + .02, z0, z1), (x0, x1, 1.33, 1.37)):
        bois.boite((a, y - .05, c), (b, y + .02, d))
    for vx in (x0 - .43, x1 + .07): bois.m('porte_butte').boite((vx, y - .04, z0 - .03), (vx + .36, y, z1 + .03))
    bois.m('rondin')
# banc, corde de bois, clôture de piquets, lanterne sur son poteau
bois.m('couleurs', 7).boite((-2.7, FY - .75, .40), (-1.3, FY - .35, .46)); bois.m('couleurs', 6)
for x in (-2.6, -1.4): bois.boite((x - .05, FY - .7, 0), (x + .05, FY - .4, .40))
bois.m('rondin')
for rang in range(4):
    for k in range(6 - rang): bois.rondin((1.25 + .11 * rang + k * .22, FY - .62, .11 + rang * .19), (1.25 + .11 * rang + k * .22, FY - .08, .11 + rang * .19), .105, seg=8)
for k in range(7):
    x = -3.25 - k * .0; y = FY - 2.6 - k * .48; bois.m('couleurs', 7).boite((-3.31, y - .05, 0), (-3.19, y + .05, .85 + .06 * (k % 2)))
bois.boite((-3.29, FY - 5.55, .55), (-3.21, FY - 2.55, .62)).boite((-3.29, FY - 5.55, .25), (-3.21, FY - 2.55, .32))
bois.m('rondin').rondin((1.9, FY - 3.2, 0), (1.9, FY - 3.2, 2.0), .06, seg=8).rondin((1.9, FY - 3.2, 1.95), (1.5, FY - 3.2, 1.95), .035, seg=6)
bois.m('metal', 1).boite((1.40, FY - 3.3, 1.62), (1.60, FY - 3.1, 1.66)).boite((1.40, FY - 3.3, 1.88), (1.60, FY - 3.1, 1.92)).rondin((1.5, FY - 3.2, 1.92), (1.5, FY - 3.2, 1.96), .01, seg=6)
bois.objet('boiseries', racine); vitres.objet('vitres', racine)
la = B(); la.m('ampoule').boite((1.43, FY - 3.27, 1.66), (1.57, FY - 3.13, 1.88)).boite((-.08, FY - .16, 2.2), (.08, FY - .04, 2.42))
la.objet('lanternes', racine)
# collisions : trois étages de boîtes pour la butte, les murets, le poteau
for nom, a, b in (('butte_bas', (-A * .93, CY - AV * .9, 0), (A * .93, CY + AR * .9, 1.3)), ('butte_milieu', (-A * .72, CY - AV * .68, 1.3), (A * .72, CY + AR * .72, 2.6)), ('butte_haut', (-A * .42, CY - AV * .35, 2.6), (A * .42, CY + AR * .42, 3.7)),
                  ('facade', (-FW, FY - .1, 0), (FW, CY, 2.5)), ('muret_droit', (3.05, FY - 2.6, 0), (3.45, FY, .75)), ('muret_gauche', (-3.45, FY - 2.6, 0), (-3.05, FY, .75)),
                  ('banc', (-2.7, FY - .75, 0), (-1.3, FY - .35, .46)), ('corde_de_bois', (1.15, FY - .65, 0), (2.5, FY - .05, .85)), ('cloture', (-3.31, FY - 5.55, 0), (-3.19, FY - 2.55, .9)), ('poteau_lanterne', (1.84, FY - 3.26, 0), (1.96, FY - 3.14, 2.0))):
    col.boite(nom, a, b)
for nom, p in (('devant_la_porte', (0, FY - 1.2, 0)), ('lumiere_lanterne', (1.5, FY - 3.2, 1.77)), ('lumiere_porte', (0, FY - .3, 2.3)), ('fumee_cheminee', (2.3, CY + .8, 4.8)), ('sommet_de_la_butte', (0, CY, HH))):
    col.point(nom, p)
exporte('/home/claude/chalet/maison_butte.glb')
maison = {'fichier': 'maison_butte.glb', 'emprise': {'largeur_x': 12.0, 'profondeur_z': 13.0, 'hauteur_y': 4.7}, 'collisions': col.boites, 'reperes': col.points}

# ================= le puits du hameau
neuf(); materiaux(); r = vide('puits_hameau'); p = B(); col = Collisions()
for k in range(12):
    a0 = 2 * math.pi * k / 12; a1 = 2 * math.pi * (k + 1) / 12
    for (r0, r1, z0, z1) in ((.75, 1.0, 0, .85),):
        q = lambda rr, a, z: (rr * math.cos(a), rr * math.sin(a), z)
        p.m('pierre').poly([q(r1, a0, z0), q(r1, a1, z0), q(r1, a1, z1), q(r1, a0, z1)]); p.poly([q(r0, a1, z0), q(r0, a0, z0), q(r0, a0, z1), q(r0, a1, z1)]); p.poly([q(r0, a0, z1), q(r1, a0, z1), q(r1, a1, z1), q(r0, a1, z1)])
p.m('suie').poly([(.75 * math.cos(2 * math.pi * k / 12), .75 * math.sin(2 * math.pi * k / 12), .25) for k in range(12)])
for sg in (1, -1): p.m('rondin').rondin((sg * .9, 0, 0), (sg * .9, 0, 2.3), .07, seg=8)
p.rondin((-.98, 0, 1.55), (.98, 0, 1.55), .05, seg=8); p.m('metal', 1).rondin((.98, 0, 1.55), (1.2, 0, 1.55), .015, seg=6).rondin((1.2, 0, 1.55), (1.2, 0, 1.35), .015, seg=6)
p.m('couleurs', 4).rondin((0, 0, 1.55), (0, 0, 1.05), .012, seg=6); p.m('couleurs', 7).rondin((0, 0, 1.05), (0, 0, .78), .16, seg=10, r1=.13)
for sg in (1, -1):
    pts = [(-1.25, 0, 2.75), (1.25, 0, 2.75), (1.25, sg * .85, 2.2), (-1.25, sg * .85, 2.2)]
    p.m('bardeaux_toit').poly(pts if sg == -1 else pts[::-1]); p.m('planches').poly(pts[::-1] if sg == -1 else pts)
p.objet('puits', r)
col.boite('puits', (-1.0, -1.0, 0), (1.0, 1.0, .9)); col.point('seau', (0, 0, .9))
exporte('/home/claude/chalet/puits_hameau.glb')

# ================= le plan du hameau : sept maisons en croissant autour du puits, façades tournées vers lui
maisons = []
for k in range(7):
    a = math.radians(-108 + 36 * k); R = 24 + (2.5 if k % 2 else 0)
    maisons.append({'position': [round(R * math.sin(a), 1), 0, round(-R * math.cos(a), 1)], 'rotation_y_degres': round(-math.degrees(a), 1), 'grosseur': [1.0, 0.9, 1.1, 1.0, 0.92, 1.08, 0.95][k]})
json.dump({'nom_propose': 'Les Buttes-Vertes', 'repere': 'Godot : positions (x, y, z) en mètres à partir du centre du hameau ; rotation autour de y ; la façade d\'une maison regarde vers +z quand la rotation est 0',
           'degager_les_arbres_dans_un_rayon_de': 42, 'puits': {'fichier': 'puits_hameau.glb', 'position': [0, 0, 0], 'collisions': col.boites, 'reperes': col.points},
           'maison': maison, 'maisons': maisons, 'entree_du_hameau': [0, 0, 34], 'note': 'Le côté sud (+z) reste ouvert : c\'est par là qu\'on arrive.'},
          open('/home/claude/chalet/hameau_buttes.json', 'w'), ensure_ascii=False, indent=1)
print('plan du hameau ecrit')
