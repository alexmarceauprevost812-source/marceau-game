# Les cinq outils spéciaux de la cachette du chalet. Chaque fonction remplit un maillage B, origine au centre de la base.
#   python3 outils_speciaux.py   -> outils_speciaux.glb (les cinq, côte à côte, un noeud chacun)
import sys, math
sys.path.insert(0, '/home/claude/chalet')
from batir import *

def etau(b):
    b.m('metal', 1).boite((-.09, -.06, 0), (.09, .06, .015))
    b.m('couleurs', 9).boite((-.045, -.04, .015), (.045, .04, .075)).boite((-.05, .02, .075), (.05, .05, .13)).boite((-.05, -.06, .075), (.05, -.03, .13))
    b.boite((-.02, -.12, .03), (.02, .02, .065)).boite((-.03, .05, .075), (.03, .085, .092))
    b.m('metal', 0).boite((-.05, .012, .10), (.05, .02, .13)).boite((-.05, -.03, .10), (.05, -.022, .13))
    b.rondin((0, -.19, .048), (0, -.06, .048), .009).rondin((-.06, -.185, .048), (.06, -.185, .048), .005, seg=6)
    b.rondin((-.068, -.185, .048), (-.06, -.185, .048), .009, seg=6).rondin((.06, -.185, .048), (.068, -.185, .048), .009, seg=6)

def presse(b):
    b.m('couleurs', 8).boite((-.07, -.05, 0), (.07, .05, .02)).boite((-.065, -.03, .24), (.065, .03, .28)).boite((-.02, -.055, .02), (.02, -.035, .09))
    b.m('metal', 0).rondin((-.045, 0, .02), (-.045, 0, .24), .008, seg=8).rondin((.045, 0, .02), (.045, 0, .24), .008, seg=8).rondin((0, 0, .02), (0, 0, .12), .012, seg=8)
    b.m('metal', 1).rondin((0, 0, .20), (0, 0, .31), .014, seg=8).rondin((0, -.045, .05), (0, -.20, .21), .007, seg=6).boite((-.018, -.014, .12), (.018, .014, .128))
    b.m('metal', 2).rondin((0, 0, .128), (0, 0, .172), .006, seg=8)
    b.m('couleurs', 5).rondin((0, -.195, .205), (0, -.225, .236), .017, seg=8)

def limes(b):
    b.m('couleurs', 3).boite((-.14, -.09, 0), (.14, .09, .006))
    b.m('couleurs', 6).boite((-.14, -.012, .006), (.14, .012, .0085))
    for x, l in ((-.085, .10), (0, .115), (.085, .09)):
        b.m('metal', 1).boite((x - .008, -.075, .009), (x + .008, -.075 + l, .013))
        b.m('couleurs', 7).rondin((x, -.075 + l, .012), (x, -.075 + l + .055, .012), .010, seg=8)

def burin(b):
    b.m('couleurs', 7).rondin((-.10, -.03, .012), (.06, -.03, .012), .008, seg=8)
    b.m('metal', 0).boite((.06, -.055, 0), (.085, -.005, .028))
    b.m('metal', 2).boite((.02, .02, 0), (.12, .09, .003))
    for y in (.035, .070):
        b.m('metal', 0).rondin((-.085, y, .008), (.015, y, .004), .003, seg=6)
        b.m('couleurs', 6).rondin((-.115, y, .012), (-.085, y, .010), .013, seg=8)

def nettoyage(b):
    b.m('couleurs', 13).boite((-.12, -.05, 0), (.02, .05, .035))
    b.m('couleurs', 5).boite((-.115, -.045, .035), (.015, .045, .037))
    b.m('metal', 2).rondin((-.16, .075, .006), (.16, .075, .006), .003, seg=6)
    b.m('couleurs', 6).rondin((-.19, .075, .006), (-.16, .075, .006), .009, seg=8)
    b.m('metal', 3).rondin((.07, 0, 0), (.07, 0, .06), .018, seg=10).rondin((.07, 0, .06), (.07, 0, .088), .004, seg=6)
    b.m('couleurs', 12).rondin((.10, -.055, .008), (.145, -.055, .008), .008, seg=8)
    b.m('couleurs', 4).boite((.04, -.10, 0), (.15, -.07, .004))

OUTILS = [('outil_etau', etau), ('outil_presse', presse), ('outil_limes', limes), ('outil_burin', burin), ('outil_nettoyage', nettoyage)]

def pose_outils(parent, origine, pas=.52, grossi=1.0):
    # grossi : dans le jeu on les montre une fois et demie plus gros que nature, pour bien les voir sur l'établi
    for k, (nom, f) in enumerate(OUTILS):
        b = B(); f(b); o = b.objet(nom, parent, (origine[0] + (k - 2) * pas, origine[1], origine[2])); o.scale = (grossi,) * 3

if __name__ == '__main__':
    neuf(); mats_de_base(); r = vide('outils_speciaux')
    pose_outils(r, (0, 0, 0), .55, grossi=1.5)
    exporte('/home/claude/chalet/outils_speciaux.glb')
