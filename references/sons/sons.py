# Fabrique les sons du travail, du camp et de la ferme, par calcul (aucun enregistrement).
#   python3 sons.py   -> wav/*.wav (44 100 Hz, mono, 16 bits)
import numpy as np
from scipy import signal
from scipy.io import wavfile
SR = 44100; rng = np.random.default_rng(54)
T = lambda d: np.arange(int(d * SR)) / SR
def bruit(n): return rng.standard_normal(n)
def passe(x, bas=None, haut=None, ordre=2):
    if bas and haut: sos = signal.butter(ordre, [bas, haut], 'bandpass', fs=SR, output='sos')
    elif bas: sos = signal.butter(ordre, bas, 'highpass', fs=SR, output='sos')
    else: sos = signal.butter(ordre, haut, 'lowpass', fs=SR, output='sos')
    return signal.sosfilt(sos, x)
def place(dest, x, t0, gain=1.0):
    i = int(t0 * SR); n = min(len(x), len(dest) - i)
    if n > 0: dest[i:i + n] += x[:n] * gain
def modes(d, freqs, decs, amps=None):                      # un objet frappé : des notes qui s'éteignent
    t = T(d); out = np.zeros(len(t))
    for k, (f, dec) in enumerate(zip(freqs, decs)): out += (amps[k] if amps else 1.0) * np.sin(2 * np.pi * f * t + rng.uniform(0, 6.28)) * np.exp(-t / dec)
    return out
def clics(d, nombre, bas, haut, dec=.004, debut=0.0, tombe=.25):   # petits éclats au hasard, de plus en plus rares
    out = np.zeros(int(d * SR))
    for _ in range(nombre):
        t0 = debut + rng.exponential(tombe); c = passe(bruit(int(.03 * SR)) * np.exp(-T(.03) / dec), bas, haut); place(out, c, t0, rng.uniform(.3, 1))
    return out
def boucle_bruit(d, bas, haut):                            # bruit qui se referme sans raccord (fait en fréquences)
    n = int(d * SR); f = np.fft.rfftfreq(n, 1 / SR); sp = (rng.standard_normal(len(f)) + 1j * rng.standard_normal(len(f))) * ((f > bas) & (f < haut))
    x = np.fft.irfft(sp, n); return x / np.abs(x).max()
def ecris(nom, x, crete=.80, fondu=.004, boucle=False):
    x = np.asarray(x, float); x = x - x.mean()
    if not boucle:
        k = int(fondu * SR); x[:k] *= np.linspace(0, 1, k); x[-k:] *= np.linspace(1, 0, k)
    x = x / np.abs(x).max() * crete
    wavfile.write('wav/' + nom + '.wav', SR, (x * 32767).astype(np.int16))
    saut = abs(x[0] - x[-1]) if boucle else 0
    print(f'{nom:28s} {len(x) / SR:5.2f} s  crête {np.abs(x).max():.2f}  moyenne {np.sqrt((x ** 2).mean()):.3f}' + (f'  saut au raccord {saut:.4f} (voisins {np.abs(np.diff(x)).max():.4f})' if boucle else ''))

# ---------- hache dans le bois (3 variantes)
for k in range(3):
    v = 1 + rng.uniform(-.08, .08); d = .45; t = T(d)
    x = passe(bruit(len(t)) * np.exp(-t / .005), 1200, 6000) * 2.6
    x += modes(d, [185 * v, 420 * v, 740 * v, 1160 * v], [.075, .05, .035, .02], [.9, 1, .8, .6]) * 1.3
    x += np.sin(2 * np.pi * (72 - 40 * t) * t) * np.exp(-t / .07) * .45
    x += clics(d, 9, 1200, 7000, .003, .01, .06) * .35
    ecris(f'hache_bois_{k + 1}', x)
# ---------- pioche sur la roche (3 variantes)
for k in range(3):
    v = 1 + rng.uniform(-.06, .06); d = .7; t = T(d)
    x = modes(d, [830 * v, 1940 * v, 3120 * v, 4490 * v, 6060 * v], [.22, .16, .11, .08, .05], [.8, 1, .7, .45, .3])
    x += passe(bruit(len(t)) * np.exp(-t / .03), 300, 3200) * 1.3
    x += clics(d, 14, 900, 6000, .005, .03, .14) * .5
    ecris(f'pioche_roche_{k + 1}', x)
# ---------- l'arbre craque, tombe et s'écrase : calé sur l'animation « tomber » (le choc à 1,47 s)
d = 3.2; t = T(d); x = np.zeros(len(t)); tt = 0.0
while tt < 1.25:                                           # craquements de plus en plus rapprochés
    c = modes(.06, [rng.uniform(260, 420), rng.uniform(520, 880), rng.uniform(1100, 1900)], [.012, .008, .005]) + passe(bruit(int(.06 * SR)) * np.exp(-T(.06) / .003), 800, 5000) * .6
    place(x, c, tt, .25 + .6 * (tt / 1.25) ** 2); tt += max(.012, .11 * (1 - tt / 1.3) ** 1.6 + rng.uniform(0, .02))
souffle = passe(bruit(len(t)), 150, 1800) * np.clip((t - .6) / .85, 0, 1) ** 2 * (t < 1.47); x += souffle * .5
ch = int(1.47 * SR); tc = T(d - 1.47)
choc = passe(bruit(len(tc)), 70, 5000) * np.exp(-tc / .28) * 1.6 + np.sin(2 * np.pi * 46 * tc) * np.exp(-tc / .22) * 1.8 + clics(d - 1.47, 120, 900, 8000, .004, 0, .35) * .8
x[ch:] += choc[:len(x) - ch]
ecris('arbre_tombe', x, fondu=.02)
# ---------- pas dans l'herbe (4 variantes)
for k in range(4):
    d = .24; t = T(d); e = np.exp(-((t - .03) / .018) ** 2) + .7 * np.exp(-((t - .10) / .035) ** 2)
    x = passe(bruit(len(t)), 350 + 80 * k, 3600) * e + np.sin(2 * np.pi * 85 * t) * np.exp(-t / .03) * .5
    ecris(f'pas_herbe_{k + 1}', x, crete=.55)
# ---------- canne de peinture : la bille qui cogne, puis le jet
d = 1.0; t = T(d); x = np.zeros(len(t))
for t0 in (.02, .10, .17, .25): place(x, modes(.05, [2400, 3900, 5600], [.012, .008, .006]), t0, .8)
x += passe(bruit(len(t)), 3000, 9000) * np.clip((t - .34) / .04, 0, 1) * np.clip((.95 - t) / .06, 0, 1) * .9
ecris('canne_peinture', x, crete=.6)
# ---------- le bouclier du camp : ouverture (2,5 s), bourdonnement en boucle (4 s), fermeture (2 s)
def choeur(f, t, n=5): return sum(np.sin(2 * np.pi * np.cumsum(f * (1 + .004 * (k - n // 2))) / SR + k) for k in range(n)) / n
d = 2.6; t = T(d); f = 110 * 2 ** (2 * np.clip(t / 2.0, 0, 1) ** 1.5)
x = (choeur(f, t) + .5 * choeur(f * 1.5, t) + .3 * choeur(f * 2, t)) * np.clip(t / .5, 0, 1) * np.clip((2.6 - t) / .5, 0, 1)
for _ in range(26):
    t0 = rng.uniform(.5, 2.2); place(x, modes(.5, [rng.choice([1320, 1760, 1980, 2640, 3520])], [.16]), t0, .18 * (t0 / 2.2))
x += passe(bruit(len(t)), 2500, 9000) * np.exp(-((t - 2.05) / .25) ** 2) * .35 + np.sin(2 * np.pi * 55 * t) * np.exp(-((t - 2.05) / .3) ** 2) * .9
ecris('bouclier_ouvre', x, fondu=.03)
d = 4.0; t = T(d); x = np.zeros(len(t))
for f, a, lfo in ((110, 1, .25), (165, .6, .5), (220.5, .5, .25), (330, .3, .75), (440.25, .18, .5)):   # toutes les notes font un nombre entier de tours en 4 s
    x += a * np.sin(2 * np.pi * f * t) * (1 + .35 * np.sin(2 * np.pi * lfo * t + f))
x += boucle_bruit(d, 2500, 7000) * .12 * (1 + .5 * np.sin(2 * np.pi * .5 * t))
ecris('bouclier_bourdonne_boucle', x, crete=.45, boucle=True)
d = 2.0; t = T(d); f = 440 * 2 ** (-2.4 * (t / 2.0) ** .8)
x = (choeur(f, t) + .4 * choeur(f * 2, t)) * np.clip((2.0 - t) / 1.6, 0, 1) ** 1.2 + passe(bruit(len(t)), 1500, 8000) * np.exp(-t / .5) * .3
ecris('bouclier_ferme', x, fondu=.03)
# ---------- le camion : moteur au ralenti en boucle (2 s), 28 explosions par seconde
d = 2.0; t = T(d); x = np.zeros(len(t)); n = int(d * 28)
for k in range(n):
    tp = T(1 / 28 * 1.0); p = np.sin(2 * np.pi * (95 + 12 * ((k * 7) % 4)) * tp) * np.exp(-tp / .012) * (1 + .25 * ((k * 5) % 3))
    i = int(round(k * SR / 28)); m = min(len(p), len(x) - i); x[i:i + m] += p[:m]
    if m < len(p): x[:len(p) - m] += p[m:]                # la dernière explosion finit au début : la boucle se referme
x += boucle_bruit(d, 60, 900) * .35 * (1 + .6 * np.sin(2 * np.pi * 28 * t)) + .5 * np.sin(2 * np.pi * 56 * t) + .25 * np.sin(2 * np.pi * 84 * t)
ecris('camion_moteur_boucle', x, crete=.6, boucle=True)
# ---------- les animaux
def voix(f0, t, formants, souffle=.03):                    # une voix : un bourdon riche passé dans des résonances
    ph = 2 * np.pi * np.cumsum(f0) / SR; src = signal.sawtooth(ph) + souffle * bruit(len(t)); out = np.zeros(len(t))
    for f, q, a in formants: out += a * signal.sosfilt(signal.butter(1, [f / (1 + 1 / q), f * (1 + 1 / q)], 'bandpass', fs=SR, output='sos'), src)
    return out
d = 1.8; t = T(d); f0 = 96 + 26 * np.exp(-((t - .55) / .45) ** 2) - 12 * np.clip((t - 1.1) / .7, 0, 1) + 1.5 * np.sin(2 * np.pi * 5 * t)
x = voix(f0, t, [(270, 4, 1), (760, 5, .55), (1150, 6, .25), (2300, 6, .12)]) * np.clip(t / .25, 0, 1) * np.clip((1.8 - t) / .45, 0, 1)
ecris('vache_meugle', x, fondu=.02)
d = .75; t = T(d); x = np.zeros(len(t))
for t0, f1, f2, a in ((.02, 430, 620, 1), (.17, 450, 640, .8), (.30, 440, 600, .75), (.47, 470, 760, 1)):
    tc = T(.085 if t0 < .4 else .16); f0 = f1 + (f2 - f1) * (tc / tc[-1]) ** .6
    place(x, voix(f0, tc, [(1700, 5, 1), (3100, 6, .5)], .02) * np.sin(np.pi * tc / tc[-1]) ** .7, t0, a)
ecris('poule_glousse', x, crete=.6)
d = .9; t = T(d); x = np.zeros(len(t))
for t0, dur, a in ((.03, .16, .8), (.25, .14, .7), (.45, .34, 1)):
    tc = T(dur); f0 = 44 + 14 * np.sin(np.pi * tc / dur) + 6 * bruit(len(tc)).cumsum() / 60
    place(x, (voix(np.abs(f0), tc, [(260, 3, 1), (900, 4, .6), (1900, 5, .2)], .25)) * np.sin(np.pi * tc / dur) ** .6, t0, a)
ecris('cochon_grogne', x, crete=.65)
