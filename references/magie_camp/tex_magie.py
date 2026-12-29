# Textures de la magie du camp : cercle du bouclier (image faite avec 3-2-1 Action, rendue transparente), alvéoles du dôme,
# pages du livre, runes qui s'envolent, lueur. Tout est doré ; le noir devient transparent.
import cv2, numpy as np
from scipy.spatial import cKDTree
O = 'tex/'; OR = np.array([.28, .72, 1.0], np.float32)          # doré, en B V R
def rgba(lum, coul=OR, gain=1.0, blanc=.35):
    # la couleur tire vers le blanc là où c'est le plus lumineux ; la transparence suit la lumière
    l = np.clip(lum * gain, 0, 1)[..., None]; c = coul * (1 - blanc * l) + blanc * l
    return np.dstack([np.broadcast_to(c * 255, l.shape[:2] + (3,)), l * 255]).astype(np.uint8)
# 1) cercle magique : le fond noir de l'image devient transparent
c = cv2.imread('cercle_brut.png').astype(np.float32) / 255; lum = c.max(2); lum = np.clip((lum - .06) / .80, 0, 1)
yy, xx = np.mgrid[0:1024, 0:1024]; rr = np.hypot(xx - 512, yy - 512) / 512; lum *= np.clip((1.0 - rr) / .03, 0, 1)
cv2.imwrite(O + 'cercle.png', rgba(lum, gain=1.1))
# 2) alvéoles du dôme : tuile qui se répète (4 alvéoles de large, 2 rangées doubles de haut)
N = 512; a = 1.0; larg, haut = 4 * a, 2 * a * np.sqrt(3)
P = np.array([(i * a + (j % 2) * a / 2, j * a * np.sqrt(3) / 2) for j in range(4) for i in range(4)])
tous = np.vstack([P + (dx * larg, dy * haut) for dx in (-1, 0, 1) for dy in (-1, 0, 1)]); arbre = cKDTree(tous)
yy, xx = np.mgrid[0:N, 0:N]; pts = np.dstack([(xx + .5) / N * larg, (yy + .5) / N * haut]).reshape(-1, 2)
d, _ = arbre.query(pts, k=2); bord = (d[:, 1] - d[:, 0]).reshape(N, N)
ligne = np.clip(1 - bord / .045, 0, 1) ** 1.5; halo = np.clip(1 - bord / .22, 0, 1) ** 2 * .35
cv2.imwrite(O + 'alveoles.png', rgba(np.maximum(ligne, halo) + .07))
# 3) runes inventées : petits traits droits tirés au hasard dans une case
rng = np.random.default_rng(12)
def rune(taille, ep):
    im = np.zeros((taille, taille), np.float32); n = [(rng.integers(1, 4) / 4, k / 3) for k in range(4)] + [(rng.integers(1, 4) / 4, rng.integers(0, 4) / 3) for _ in range(2)]
    for k in range(len(n) - 1):
        if rng.random() < .8:
            p = [(int(taille * (.18 + .64 * x)), int(taille * (.12 + .76 * y))) for x, y in (n[k], n[k + 1])]; cv2.line(im, p[0], p[1], 1.0, ep, cv2.LINE_AA)
    return im
g = np.zeros((512, 512), np.float32)
for k in range(4):
    r = rune(256, 14); r = np.maximum(r, cv2.GaussianBlur(r, (0, 0), 10) * .8); g[(k // 2) * 256:(k // 2) * 256 + 256, (k % 2) * 256:(k % 2) * 256 + 256] = r
cv2.imwrite(O + 'runes.png', rgba(g, gain=1.2))
# 4) page du livre : papier jauni, lignes de runes à l'encre brune, un petit cercle
page = np.full((512, 384, 3), (150, 196, 222), np.float32) + rng.normal(0, 5, (512, 384, 1)); tache = cv2.GaussianBlur(rng.normal(0, 1, (512, 384)).astype(np.float32), (0, 0), 40)
page += tache[..., None] * 160; encre = np.zeros((512, 384), np.float32)
for ligne_ in range(11):
    y = 46 + ligne_ * 38
    if 4 <= ligne_ <= 7:
        xs = range(40, 190, 26)
    else:
        xs = range(40, 340, 26)
    for x in xs:
        if rng.random() < .9: encre[y:y + 24, x:x + 24] = np.maximum(encre[y:y + 24, x:x + 24], rune(24, 2))
cv2.circle(encre, (272, 248), 62, 1.0, 2, cv2.LINE_AA); cv2.circle(encre, (272, 248), 44, 1.0, 1, cv2.LINE_AA)
for k in range(6):
    an = k * np.pi / 3; cv2.line(encre, (272, 248), (int(272 + 62 * np.cos(an)), int(248 + 62 * np.sin(an))), 1.0, 1, cv2.LINE_AA)
page = page * .80; page = page * (1 - encre[..., None] * .95) + np.array([12, 18, 40], np.float32) * encre[..., None] * .95
bordure = np.clip(np.minimum.reduce([np.arange(384)[None, :] + 0 * page[..., 0], 383 - np.arange(384)[None, :] + 0 * page[..., 0], np.arange(512)[:, None] + 0 * page[..., 0], 511 - np.arange(512)[:, None] + 0 * page[..., 0]]) / 40, 0, 1)
cv2.imwrite(O + 'page.png', np.clip(page * (.78 + .22 * bordure[..., None]), 0, 255).astype(np.uint8))
# 5) lueur ronde
yy, xx = np.mgrid[0:256, 0:256]; r = np.hypot(xx - 127.5, yy - 127.5) / 128
cv2.imwrite(O + 'lueur.png', rgba(np.clip(1 - r, 0, 1) ** 2.2, gain=1.0, blanc=.6))
print('textures de magie faites')
