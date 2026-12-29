# Textures du chalet : celles du décor (bois, bardeaux, roche) teintées, un mur de pierres fait par calcul, et deux palettes de couleurs unies.
import cv2, numpy as np
from scipy.spatial import cKDTree
B = '/home/claude/decor/textures/'; O = 'tex/'
def teinte(src, nom, rvb, gain=1.0):
    a = cv2.imread(B + src + '.png').astype(np.float32) / 255
    a = a / a.mean() * 0.62 * gain                     # même clarté de départ pour toutes
    cv2.imwrite(O + nom + '.png', np.clip(a * np.array(rvb[::-1], np.float32) * 255 / 0.62, 0, 255).astype(np.uint8))
teinte('bois_planches', 'rondin', (.56, .37, .20)); teinte('bois_planches', 'planches', (.47, .32, .19)); teinte('bois_planches', 'plancher', (.40, .27, .16))
teinte('bardeaux', 'bardeaux_toit', (.26, .21, .19))
# Mur de pierres des champs : cellules de Voronoï sur une tuile qui se répète, joints sombres
N = 512; rng = np.random.default_rng(8); P = rng.uniform(0, N, (70, 2))
tous = np.vstack([P + (dx, dy) for dx in (-N, 0, N) for dy in (-N, 0, N)]); arbre = cKDTree(tous)
yy, xx = np.mgrid[0:N, 0:N]; d, i = arbre.query(np.dstack([xx, yy]).reshape(-1, 2).astype(np.float32), k=2)
joint = np.clip((d[:, 1] - d[:, 0]) / 7.0, 0, 1).reshape(N, N); cell = (i[:, 0] % 70).reshape(N, N)
clair = rng.uniform(.72, 1.12, 70)[cell]; ton = rng.uniform(-.05, .05, (70, 3))[cell]
r = cv2.imread(B + 'roche.png').astype(np.float32) / 255; r = r / r.mean() * .55
bombe = 0.80 + 0.20 * cv2.GaussianBlur(joint.astype(np.float32), (0, 0), 3)
img = r * clair[..., None] * (np.array([.70, .76, .80], np.float32) + ton) / .76 * bombe[..., None]
img = img * (0.30 + 0.70 * joint[..., None])
cv2.imwrite(O + 'pierre.png', np.clip(img * 255, 0, 255).astype(np.uint8))
def palette(nom, couleurs):                           # grille 4 x 4, une couleur unie par case
    im = np.zeros((64, 64, 3), np.uint8)
    for k, c in enumerate(couleurs): im[(k // 4) * 16:(k // 4) * 16 + 16, (k % 4) * 16:(k % 4) * 16 + 16] = [int(v * 255) for v in c[::-1]]
    cv2.imwrite(O + nom + '.png', im)
palette('couleurs', [(.55, .10, .08), (.10, .28, .14), (.10, .16, .36), (.36, .20, .10), (.78, .72, .58), (.03, .03, .03), (.22, .13, .07), (.52, .36, .20),
                     (.75, .08, .06), (.28, .36, .45), (.40, .40, .40), (.75, .56, .15), (.88, .86, .80), (.20, .28, .14), (.90, .40, .08), (.13, .14, .15)])
palette('metal', [(.72, .73, .75), (.22, .23, .25), (.80, .62, .25), (.72, .42, .25)] + [(.5, .5, .5)] * 12)
print('textures faites')
# Pour les maisons-buttes : gazon proche de celui du jeu, et planches orange pour la porte
h = cv2.imread(B + 'herbe.png').astype(np.float32) / 255; h = h / h.mean((0, 1)) * np.array([.20, .52, .31], np.float32)
cv2.imwrite(O + 'herbe.png', np.clip(h * 255, 0, 255).astype(np.uint8))
teinte('bois_planches', 'porte_butte', (.86, .36, .09))
# Pour la ferme : planches rouges de la grange, tôle du toit
teinte('bois_planches', 'planches_rouges', (.52, .10, .07)); teinte('tole', 'tole_toit', (.40, .42, .45))
