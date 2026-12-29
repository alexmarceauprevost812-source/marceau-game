# Le livre de magie en vue du joueur : la main gauche tient le livre ouvert, la main droite fait l'incantation
# puis se lève pour ouvrir le bouclier du camp.
#   python3 livre.py   -> livre_magie_fps.glb
# Repère : la caméra est à l'origine et regarde vers +y (Blender), donc vers -z dans Godot. 30 images par seconde.
import bpy, math, sys
from mathutils import Vector, Matrix, Quaternion
sys.path.insert(0, '/home/claude/chalet')
import batir
from batir import mat, B, vide, exporte
batir.TEX = '/home/claude/magie/tex/'
exec(open('/home/claude/arme/poses.py').read())
bpy.ops.wm.open_mainfile(filepath='/home/claude/arme/mains/mains.blend'); S = bpy.context.scene; S.render.fps = 30; O = bpy.data.objects
G, D = O['bras_gauche'], O['bras_droit']
racine = vide('livre_magie_fps')
for A in (G, D):
    A.parent = racine; A.rotation_mode = 'QUATERNION'

# ---------- le livre, accroché à la main gauche (paume vers le haut)
mat('couverture', coul=(.17, .06, .035), rug=.55); mat('tranche', coul=(.80, .74, .58), rug=.9); mat('page', 'page.png', rug=.9)
mat('page_volante', 'page.png', rug=.9, deux_faces=True)
mat('lueur', 'lueur.png', rug=1, emis='tex', force=3.0, alpha='tex', deux_faces=True); mat('runes', 'runes.png', rug=1, emis='tex', force=4.0, alpha='tex', deux_faces=True)
mat('dorure', coul=(.85, .62, .18), rug=.35, metal=1.0)
livre = vide('livre', G, (-.004, .030, -.030)); livre.rotation_euler = (0, math.pi, 0)
T = math.tan(math.radians(10)); LW, LH = .125, .09
b = B()
for sg in (1, -1):
    def P(x, y, dz): return (sg * x, y, x * T + dz)
    def face(pts, uvs=None): b.poly(pts if sg == 1 else pts[::-1], uvs if (uvs is None or sg == 1) else uvs[::-1])
    b.m('couverture')
    face([P(0, -LH, 0), P(0, LH, 0), P(LW, LH, 0), P(LW, -LH, 0)]); face([P(0, -LH, .006), P(LW, -LH, .006), P(LW, LH, .006), P(0, LH, .006)])
    face([P(LW, -LH, 0), P(LW, LH, 0), P(LW, LH, .006), P(LW, -LH, .006)]); face([P(0, -LH, 0), P(LW, -LH, 0), P(LW, -LH, .006), P(0, -LH, .006)]); face([P(LW, LH, 0), P(0, LH, 0), P(0, LH, .006), P(LW, LH, .006)])
    x1, y1, z0, z1 = LW - .007, LH - .006, .006, .020
    b.m('tranche')
    face([P(x1, -y1, z0), P(x1, y1, z0), P(x1, y1, z1), P(x1, -y1, z1)]); face([P(0, -y1, z0), P(x1, -y1, z0), P(x1, -y1, z1), P(0, -y1, z1)]); face([P(x1, y1, z0), P(0, y1, z0), P(0, y1, z1), P(x1, y1, z1)])
    b.m('page'); u0, u1 = (.02, .98) if sg == 1 else (.98, .02)
    face([P(0, -y1, z1), P(x1, -y1, z1), P(x1, y1, z1), P(0, y1, z1)], [(u0, 0), (u1, 0), (u1, 1), (u0, 1)])
b.m('dorure').rondin((0, -LH - .004, -.002), (0, LH + .004, -.002), .008, seg=8)
b.objet('livre_corps', livre)
p = B(); p.m('page_volante').poly([(0, -.083, 0), (.114, -.083, 0), (.114, .083, 0), (0, .083, 0)], [(.02, 0), (.98, 0), (.98, 1), (.02, 1)])
page = p.objet('page_tournante', livre, (0, 0, .0215)); page.rotation_euler = (0, math.radians(-10), 0)
l = B(); l.m('lueur').poly([(-.17, -.15, 0), (.17, -.15, 0), (.17, .15, 0), (-.17, .15, 0)], [(0, 0), (1, 0), (1, 1), (0, 1)])
lueur = l.objet('lueur_livre', livre, (0, 0, .035))
runes = []
for k in range(3):
    r_ = B(); cu, cv = (k % 2) * .5, (k // 2) * .5
    r_.m('runes').poly([(-.028, 0, 0), (.028, 0, 0), (.028, 0, .056), (-.028, 0, .056)], [(cu, cv), (cu + .5, cv), (cu + .5, cv + .5), (cu, cv + .5)])
    runes.append(r_.objet('rune_%d' % (k + 1), livre, ((-.06, .05, .0)[k], (.02, -.03, .04)[k], .03)))

# ---------- poses des mains
avant = {}
def place(A, f, pos, F, N, curl, pouce=None, coude=None):
    s = 1 if A is G else -1
    Yl = Vector(F).normalized(); Zl = -Vector(N); Zl = (Zl - Zl.dot(Yl) * Yl).normalized(); Xl = Yl.cross(Zl)
    M = Matrix((Xl, Yl, Zl)).transposed(); q = M.to_quaternion()
    if A in avant and q.dot(avant[A]) < 0: q.negate()
    avant[A] = q.copy(); A.location = pos; A.rotation_quaternion = q
    A.keyframe_insert('location', frame=f); A.keyframe_insert('rotation_quaternion', frame=f)
    avb = None
    if coude is not None:                                      # l'avant-bras part du coude, sous l'écran, quelle que soit la pose de la main
        poignet = Vector(pos) + M @ Vector((-.023 * s, -.052, 0)); loc = M.transposed() @ (poignet - Vector(coude)).normalized(); avb = (loc.x * s, loc.y, loc.z)
    pose(A, curl, pouce, avb, s); key(A, f)
def cle(o, f, **v):
    for canal, val in v.items():
        setattr(o, canal, val); o.keyframe_insert(canal, frame=f)
def pousse(nom):
    for o in (G, D, page, lueur, *runes):
        ad = o.animation_data
        if not ad or not ad.action: continue
        a = ad.action; a.name = nom + '_' + o.name; slot = ad.action_slot
        t = ad.nla_tracks.new(); t.name = nom; st = t.strips.new(nom, 0, a); st.action_slot = slot; ad.action = None

OUV, DEMI, PLAT, TIENT = (14, 16, 10), (26, 30, 22), (3, 3, 2), (9, 12, 8)
P0 = [(1, .12, -.1), (.95, .2, -.25), (.85, .3, -.4)]; P3 = [(.95, .3, 0)] * 3
CG, CD = (-.34, -.04, -.60), (.44, -.02, -.62)                 # coudes
def gauche(f, tenu=1.0, dz=0.0):                                # 0 = main basse hors de l'écran, 1 = livre tenu devant soi
    bas, haut = Vector((-.20, .30, -.60)), Vector((-.12, .40, -.205 + dz))
    place(G, f, bas.lerp(haut, tenu), (.25, .9, .40 - .25 * (1 - tenu)), (.10, -.45, .89), TIENT, P0, CG)
def droite(f, sorte, dx=0, dy=0, dz=0):
    if sorte == 'bas':     place(D, f, (.22, .30, -.56), (-.2, .85, .3), (0, -.3, -1), DEMI, P0, CD)
    elif sorte == 'livre': place(D, f, (.035 + dx, .445 + dy, -.080 + dz), (-.45, .80, .10), (-.10, -.25, -.96), OUV, P0, CD)
    elif sorte == 'cote':  place(D, f, (.17, .37, -.25 + dz), (-.25, .85, .30), (-.45, -.25, -.85), DEMI, P0, CD)
    elif sorte == 'leve':  place(D, f, (.17 + dx, .44 + dy, .08 + dz), (-.05, .28, 1), (0, 1, -.15), PLAT, P3, (.42, -.02, -.58))
Z = 1e-3
def repos_objets(f, lu=Z):
    cle(page, f, rotation_euler=(0, math.radians(-10), 0)); cle(lueur, f, scale=(lu, lu, lu))
    for r_ in runes: cle(r_, f, scale=(Z, Z, Z), location=(r_.location.x, r_.location.y, .03))

# sortir_livre : 1,2 s
gauche(0, 0); gauche(22, 1.0, .012); gauche(30, 1.0); gauche(36, 1.0)
droite(0, 'bas'); droite(10, 'bas'); droite(34, 'livre'); droite(36, 'livre')
repos_objets(0); repos_objets(36); pousse('sortir_livre')
# incantation : 3,5 s. La main droite tourne au-dessus des pages, puis se lève et pousse vers le ciel à 2,9 s (image 86)
for f, dz in ((0, 0), (35, .006), (70, 0), (86, -.01), (105, 0)): gauche(f, 1.0, dz)
for f in range(0, 61, 6):
    a = 2 * math.pi * f / 30; droite(f, 'livre', .03 * math.sin(a), .025 * (math.cos(a) - 1), .012 * math.sin(a / 2) ** 2)
droite(72, 'leve', 0, -.03, -.06); droite(80, 'leve', 0, -.05, -.09); droite(86, 'leve', -.02, .08, .11); droite(105, 'leve', -.02, .06, .09)
cle(page, 0, rotation_euler=(0, math.radians(-10), 0))
for f0 in (8, 28, 48):
    cle(page, f0, rotation_euler=(0, math.radians(-10), 0)); cle(page, f0 + 12, rotation_euler=(0, math.radians(-170), 0)); cle(page, f0 + 19, rotation_euler=(0, math.radians(-170), 0)); cle(page, f0 + 20, rotation_euler=(0, math.radians(-10), 0))
cle(page, 105, rotation_euler=(0, math.radians(-10), 0))
for f, s_ in ((0, Z), (40, .6), (70, 1.0), (86, 1.7), (105, 1.0)): cle(lueur, f, scale=(s_, s_, s_))
for k, r_ in enumerate(runes):
    f0 = 50 + 10 * k; x, y = r_.location.x, r_.location.y
    cle(r_, 0, scale=(Z, Z, Z), location=(x, y, .03)); cle(r_, f0, scale=(Z, Z, Z), location=(x, y, .03)); cle(r_, f0 + 8, scale=(1, 1, 1), location=(x, y, .08))
    cle(r_, f0 + 26, scale=(1.2, 1.2, 1.2), location=(x, y, .22)); cle(r_, f0 + 34, scale=(Z, Z, Z), location=(x, y, .27)); cle(r_, 105, scale=(Z, Z, Z), location=(x, y, .03))
pousse('incantation')
# tenir_livre : 3 s en boucle, le livre ouvert et lumineux, la main droite sur le côté
for f, dz in ((0, 0), (45, .005), (90, 0)): gauche(f, 1.0, dz); droite(f, 'cote', dz=dz * .8)
for f, s_ in ((0, 1.0), (45, 1.12), (90, 1.0)): cle(lueur, f, scale=(s_, s_, s_))
cle(page, 0, rotation_euler=(0, math.radians(-10), 0)); cle(page, 90, rotation_euler=(0, math.radians(-10), 0))
for r_ in runes: cle(r_, 0, scale=(Z, Z, Z)); cle(r_, 90, scale=(Z, Z, Z))
pousse('tenir_livre')
# ranger_livre : 1 s
gauche(0, 1.0); gauche(8, 1.0, .01); gauche(30, 0); droite(0, 'cote'); droite(24, 'bas'); droite(30, 'bas')
cle(lueur, 0, scale=(1, 1, 1)); cle(lueur, 10, scale=(Z, Z, Z)); cle(lueur, 30, scale=(Z, Z, Z)); cle(page, 0, rotation_euler=(0, math.radians(-10), 0)); cle(page, 30, rotation_euler=(0, math.radians(-10), 0))
for r_ in runes: cle(r_, 0, scale=(Z, Z, Z)); cle(r_, 30, scale=(Z, Z, Z))
pousse('ranger_livre')
# repos : les mains baissées hors de l'écran, livre éteint. Piste posée en dernier pour que le fichier s'ouvre dans cet état.
gauche(0, 0); gauche(10, 0); droite(0, 'bas'); droite(10, 'bas'); repos_objets(0); repos_objets(10); pousse('repos')
bpy.ops.wm.save_as_mainfile(filepath='/home/claude/magie/livre.blend')
exporte('/home/claude/magie/livre_magie_fps.glb', boucles=('tenir_livre',))
