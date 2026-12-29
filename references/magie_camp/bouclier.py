# Le bouclier du camp de nuit : un dôme d'alvéoles dorées, le cercle magique au sol et une colonne de lumière.
#   python3 bouclier.py   -> bouclier_camp.glb   (rayon 1 m : on grossit le noeud au rayon voulu dans le jeu)
import sys, math
sys.path.insert(0, '/home/claude/chalet')
import batir
from batir import *
batir.TEX = '/home/claude/magie/tex/'
neuf()
mat('alveoles', 'alveoles.png', rug=1, emis='tex', force=2.2, alpha='tex', deux_faces=True)
mat('cercle', 'cercle.png', rug=1, emis='tex', force=2.5, alpha='tex', deux_faces=True)
mat('colonne', coul=(1, .78, .35), emis=(1.0, .72, .28), force=4.0, alpha=.6, deux_faces=True)
racine = vide('bouclier_camp')
# dôme : demi-sphère de rayon 1, alvéoles répétées 6 fois autour
d = B(); d.m('alveoles'); SEG, ANN = 48, 14
def pt(i, j):
    az = 2 * math.pi * i / SEG; el = math.pi / 2 * j / ANN
    return (math.cos(el) * math.cos(az), math.cos(el) * math.sin(az), math.sin(el))
for j in range(ANN):
    for i in range(SEG):
        uv = lambda a, b: (a / SEG * 6, b / ANN * 1.75)
        if j == ANN - 1:
            d.poly([pt(i, j), pt(i + 1, j), (0, 0, 1)], [uv(i, j), uv(i + 1, j), uv(i + .5, j + 1)], lisse=True)
        else:
            d.poly([pt(i, j), pt(i + 1, j), pt(i + 1, j + 1), pt(i, j + 1)], [uv(i, j), uv(i + 1, j), uv(i + 1, j + 1), uv(i, j + 1)], lisse=True)
dome = d.objet('dome', racine)
a = B(); a.m('cercle').poly([(-1.12, -1.12, .02), (1.12, -1.12, .02), (1.12, 1.12, .02), (-1.12, 1.12, .02)], [(0, 0), (1, 0), (1, 1), (0, 1)])
anneau = a.objet('anneau_sol', racine)
c = B(); c.m('colonne').rondin((0, 0, 0), (0, 0, 1.0), .008, seg=10, bouts=False)
colonne = c.objet('colonne', racine)
r = math.radians; Z = 1e-3
anim('ouvrir', {
    colonne: [(0, {'scale': (1, 1, Z)}), (12, {'scale': (1, 1, 1)}), (55, {'scale': (1, 1, 1)}), (75, {'scale': (.6, .6, 1)})],
    anneau: [(0, {'scale': (Z, Z, Z), 'rotation_euler': (0, 0, r(100))}), (4, {'scale': (Z, Z, Z), 'rotation_euler': (0, 0, r(100))}), (36, {'scale': (1, 1, 1), 'rotation_euler': (0, 0, r(15))}), (75, {'scale': (1, 1, 1), 'rotation_euler': (0, 0, 0)})],
    dome: [(0, {'scale': (Z, Z, Z)}), (18, {'scale': (Z, Z, Z)}), (60, {'scale': (1.04, 1.04, 1.04)}), (75, {'scale': (1, 1, 1)})]})
N = 600                                                       # 20 s en boucle : le dôme tourne d'un tiers de tour, le cercle d'un tour, et tout respire
anim('tenir', {
    dome: [(f, {'rotation_euler': (0, 0, r(120 * f / N)), 'scale': (1 + .008 * math.sin(2 * math.pi * f / 120),) * 3}) for f in range(0, N + 1, 15)],
    anneau: [(f, {'rotation_euler': (0, 0, r(-360 * f / N)), 'scale': (1, 1, 1)}) for f in range(0, N + 1, 15)],
    colonne: [(0, {'scale': (.6, .6, 1)}), (N, {'scale': (.6, .6, 1)})]}, lineaire=True)
anim('fermer', {
    colonne: [(0, {'scale': (.6, .6, 1)}), (8, {'scale': (2.2, 2.2, 1)}), (30, {'scale': (Z, Z, 1)}), (60, {'scale': (Z, Z, Z)})],
    dome: [(0, {'scale': (1, 1, 1)}), (40, {'scale': (1.06, 1.06, .02)}), (60, {'scale': (Z, Z, Z)})],
    anneau: [(0, {'scale': (1, 1, 1), 'rotation_euler': (0, 0, 0)}), (30, {'scale': (1, 1, 1), 'rotation_euler': (0, 0, r(-40))}), (60, {'scale': (Z, Z, Z), 'rotation_euler': (0, 0, r(-140))})]})
# « repos » : le bouclier fermé (invisible). Cette piste est posée en dernier pour que le fichier s'ouvre dans cet état.
anim('repos', {o: [(0, {'scale': (Z, Z, Z), 'rotation_euler': (0, 0, 0)}), (10, {'scale': (Z, Z, Z), 'rotation_euler': (0, 0, 0)})] for o in (dome, anneau, colonne)})
exporte('/home/claude/magie/bouclier_camp.glb', boucles=('tenir',))
