# Fabrique textures/nuages.png : les nuages seuls sur fond noir (noir = ciel du jeu), pour ProceduralSkyMaterial.sky_cover.
# Les nuages sont calculés sur un plafond plat au-dessus du joueur, puis vus en perspective : ils rapetissent vers l'horizon
# et l'image fait le tour complet sans aucun raccord (pas de photo, pas de bord à recoller).
#   python3 nuages.py [sortie.png] [graine]
import cv2, numpy as np, sys
OUT = sys.argv[1] if len(sys.argv) > 1 else 'textures/nuages.png'
GRAINE = int(sys.argv[2]) if len(sys.argv) > 2 else 54
W, H, SS = 2048, 1024, 3        # l'horizon est à la rangée 512, le zénith à la rangée 0 ; SS = calcul plus fin puis réduit
T, PER = 1024, 22.0             # tuile de bruit qui se répète tous les 22 « plafonds » de large
rng = np.random.default_rng(GRAINE)
ky, kx = np.meshgrid(np.fft.fftfreq(T) * T, np.fft.fftfreq(T) * T, indexing='ij'); k = np.hypot(kx, ky); k[0, 0] = 1
def bruit(pente, coupe):        # bruit en nuage, qui se répète sans couture
    n = np.real(np.fft.ifft2(np.fft.fft2(rng.normal(size=(T, T))) * k ** -pente * (1 - np.exp(-(k / coupe) ** 2))))
    return ((n - n.mean()) / n.std()).astype(np.float32)
forme, zones = bruit(1.9, 7.0), bruit(2.6, 2.0)      # la forme des nuages, et de grandes zones plus ou moins couvertes
h = 512 * SS; w = W * SS
phi = (np.arange(w, dtype=np.float32) + 0.5) / w * 2 * np.pi
theta = np.radians(90.0 * (1 - (np.arange(h, dtype=np.float32) + 0.5) / h))
dist = (1 / np.tan(np.maximum(theta, np.radians(1.0))))[:, None]
rx = np.cos(phi)[None, :] * dist / PER * T; ry = np.sin(phi)[None, :] * dist / PER * T      # où le regard touche le plafond
lire = lambda img, e: cv2.remap(img, ((rx * e) % T).astype(np.float32), ((ry * e) % T).astype(np.float32), cv2.INTER_LINEAR, borderMode=cv2.BORDER_WRAP)
d = lire(forme, 1.0) + 0.75 * lire(zones, 1.0)
pas = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
seuil = float(np.quantile(d[: h // 2], 0.70))        # environ 30 % du ciel couvert
alpha = pas(seuil, seuil + 0.32, d)
lum = 0.70 + 0.30 * pas(seuil + 0.1, seuil + 1.3, d)  # le coeur épais du nuage est plus blanc que son bord
deg = np.degrees(theta)[:, None]
m = alpha * lum * pas(3.0, 11.0, deg) * (0.72 + 0.28 * pas(5.0, 35.0, deg))   # s'efface dans la brume de l'horizon
m = cv2.resize(m.astype(np.float32), (W, 512), interpolation=cv2.INTER_AREA)
out = np.zeros((H, W), np.float32); out[:512] = m
cv2.imwrite(OUT, (np.dstack([out * .80, out * .80, out * .82]) * 255).astype(np.uint8))
g = cv2.imread(OUT, 0).astype(np.float32)
print('ecrit', OUT, '| part du ciel couverte:', round(float((g[:512] > 20).mean()), 3), '| plus gros saut au raccord gauche-droite:', round(float(np.abs(g[:, 0] - g[:, -1]).max()), 1), '| plus gros saut entre deux colonnes voisines ailleurs:', round(float(np.abs(np.diff(g, axis=1)).max()), 1))
