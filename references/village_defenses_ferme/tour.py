# La tour du tireur d'élite : une cabane de planches sur quatre pattes de rondins, avec balcon et échelle.
#   python3 tour.py   -> tour_sniper.glb + tour_sniper.json
# Le balcon et la porte regardent vers -y dans Blender, donc vers +z dans Godot (le côté à tourner vers l'ennemi).
import sys, math, json
sys.path.insert(0, '/home/claude/chalet')
from batir import *
neuf(); mats_de_base(); R = vide('tour_sniper'); col = Collisions()
H = 4.6; b = B()
# quatre pattes écartées vers le bas, croisillons sur les quatre faces, ceinture à mi-hauteur
BAS, HAUT = 1.75, 1.15
coins = [(-1, -1), (1, -1), (1, 1), (-1, 1)]
for (sx, sy) in coins: b.m('rondin').rondin((sx * BAS, sy * BAS, 0), (sx * HAUT, sy * HAUT, H), .12, seg=8)
def pt(sx, sy, z): k = BAS + (HAUT - BAS) * z / H; return (sx * k, sy * k, z)
for i in range(4):
    a, c = coins[i], coins[(i + 1) % 4]
    b.rondin(pt(*a, .35), pt(*c, 2.15), .055, seg=6).rondin(pt(*c, .35), pt(*a, 2.15), .055, seg=6)
    b.rondin(pt(*a, 2.45), pt(*c, 4.25), .055, seg=6).rondin(pt(*c, 2.45), pt(*a, 4.25), .055, seg=6)
    b.rondin(pt(*a, 2.3), pt(*c, 2.3), .06, seg=6)
b.objet('pattes', R)
# plancher : la cabane est au fond, le balcon devant et sur le côté droit
c = B(); c.m('planches').boite((-1.5, -2.1, H), (2.0, 1.5, H + .08))
for (x, y) in ((-1.5, -2.1), (2.0, -2.1), (2.0, 1.5), (.25, -2.1)): c.m('rondin').rondin((x, y, H + .08), (x, y, H + 1.15), .045, seg=6)
for z in (H + .6, H + 1.1):
    c.m('planches').boite((-1.5, -2.13, z - .05), (.25, -2.07, z + .05)).boite((1.2, -2.13, z - .05), (2.0, -2.07, z + .05)).boite((1.97, -2.1, z - .05), (2.03, 1.5, z + .05)).boite((-1.53, -2.1, z - .05), (-1.47, -1.0, z + .05))
# cabane : 2,4 × 2,4 m, murs avec de vraies fentes de tir (on voit et on tire au travers)
X0, X1, Y0, Y1, Z0, Z1 = -1.45, .95, -1.0, 1.45, H + .08, H + 2.1
F0, F1 = H + 1.15, H + 1.50                                   # hauteur de la fente
def mur_x(y, x0, x1, fente=None, porte=None):                 # mur le long de x, avec une fente ou une porte
    t = .06
    if porte:
        c.m('planches').boite((x0, y - t, Z0), (porte[0], y + t, Z1)).boite((porte[1], y - t, Z0), (x1, y + t, Z1)).boite((porte[0], y - t, H + 1.95), (porte[1], y + t, Z1))
    elif fente:
        c.m('planches').boite((x0, y - t, Z0), (x1, y + t, F0)).boite((x0, y - t, F1), (x1, y + t, Z1)).boite((x0, y - t, F0), (fente[0], y + t, F1)).boite((fente[1], y - t, F0), (x1, y + t, F1))
    else: c.m('planches').boite((x0, y - t, Z0), (x1, y + t, Z1))
def mur_y(x, y0, y1, fente):
    t = .06; c.m('planches').boite((x - t, y0, Z0), (x + t, y1, F0)).boite((x - t, y0, F1), (x + t, y1, Z1)).boite((x - t, y0, F0), (x + t, fente[0], F1)).boite((x - t, fente[1], F0), (x + t, y1, F1))
mur_x(Y0, -.05, X1, porte=(-.05, .70)); mur_x(Y0, X0, -.05, fente=(-1.25, -.30)); mur_x(Y1, X0, X1, fente=(-1.05, .55)); mur_y(X0, Y0, Y1, (-.6, 1.05)); mur_y(X1, Y0, Y1, (-.25, 1.05))
# (la fente de tir du côté du balcon est à gauche de la porte)
# toit à deux pentes, débord devant pour abriter le balcon
for sg in (1, -1):
    pts = [(-1.75, 0.22, H + 2.95), (1.25, 0.22, H + 2.95), (1.25, .22 + sg * 2.05, H + 2.0), (-1.75, .22 + sg * 2.05, H + 2.0)]
    c.m('bardeaux_toit').poly(pts if sg == -1 else pts[::-1]); c.m('planches').poly(pts[::-1] if sg == -1 else pts)
for x in (X0, X1):
    for sens in (1, -1):
        pts = [(x + sens * .061, Y0, Z1), (x + sens * .061, Y1, Z1), (x + sens * .061, .22, H + 2.86)]; c.m('planches').poly(pts if sens == 1 else pts[::-1])
c.objet('cabane', R)
# échelle sur le côté droit, jusqu'au balcon
e = B()
for dy in (-.24, .24): e.m('rondin').rondin((3.35, -1.6 + dy, 0), (2.02, -1.6 + dy, H + 1.2), .045, seg=6)
for k in range(15):
    z = .3 + k * .31; x = 3.35 + (2.02 - 3.35) * z / (H + 1.2); e.m('rondin').rondin((x, -1.86, z), (x, -1.34, z), .028, seg=6)
e.objet('echelle', R)
for (sx, sy) in coins: col.boite('patte', (sx * 1.45 - .2, sy * 1.45 - .2, 0), (sx * 1.45 + .2, sy * 1.45 + .2, H))
col.boite('plancher', (-1.5, -2.1, H), (2.0, 1.5, H + .08)); col.boite('echelle', (2.0, -1.9, 0), (3.4, -1.3, .3))
for nom, a, d in (('mur_fond', (X0, Y1 - .06, Z0), (X1, Y1 + .06, Z1)), ('mur_gauche', (X0 - .06, Y0, Z0), (X0 + .06, Y1, Z1)), ('mur_droit', (X1 - .06, Y0, Z0), (X1 + .06, Y1, Z1)), ('mur_avant', (X0, Y0 - .06, Z0), (-.05, Y0 + .06, Z1))): col.boite(nom, a, d)
for nom, p in (('tireur_dans_la_cabane', (-.6, .3, H + .08)), ('tireur_au_balcon', (-.6, -1.6, H + .08)), ('pied_de_l_echelle', (3.6, -1.6, 0)), ('haut_de_l_echelle', (1.6, -1.6, H + .08)), ('lumiere_cabane', (-.25, .2, H + 1.9))): col.point(nom, p)
exporte('/home/claude/travail/tour_sniper.glb')
json.dump({'fichier': 'tour_sniper.glb', 'repere': 'Godot : le balcon regarde vers +z ; origine au sol, au centre des pattes', 'hauteur_du_plancher': H, 'hauteur_totale': round(H + 2.95, 2),
           'autour_du_village': {'nombre': 6, 'rayon_propose_m': 60, 'formule': 'angle = TAU * k / nombre ; position = centre + Vector3(sin(angle), 0, cos(angle)) * rayon ; rotation.y = angle (le balcon regarde vers dehors)'},
           'collisions': col.boites, 'reperes': col.points}, open('/home/claude/travail/tour_sniper.json', 'w'), ensure_ascii=False, indent=1)
