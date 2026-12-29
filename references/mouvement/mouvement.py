# Fabrique mouvement_fps.glb : un seul noeud « mouvement » avec les animations de course et de sprint
# de la vue du joueur. Tout ce qu'on accroche dessous (arme + mains) bouge avec lui : ça marche pour toutes les armes.
#   python3 mouvement.py [sortie.glb]
# Repère : celui de la caméra de Godot (x à droite, y en haut, -z devant). Angles en degrés.
import bpy, math, sys
from mathutils import Matrix, Vector, Quaternion
OUT = sys.argv[1] if len(sys.argv) > 1 else 'mouvement_fps.glb'
IPS = 30
s, c, P = math.sin, math.cos, math.pi

# Chaque animation : durée d'une boucle (2 pas), point autour duquel l'arme tourne (la main droite), et le mouvement.
# f va de 0 à 2*pi sur la boucle. Un pied touche le sol au quart et aux trois quarts de la boucle.
def repos(f):       return (.0008 * s(2 * f), .0025 * s(f), 0), (0, .25 * s(f + .5), .2 * s(2 * f))
def course(f, k=1): return (.011 * s(f) * k, (-.006 + .008 * c(2 * f)) * k, .004 * s(2 * f + 1) * k), (.9 * s(f + .5) * k, (.8 * c(2 * f + .7) - .3) * k, -1.8 * s(f) * k)
def sprint(f):      return (-.040 + .026 * s(f), -.072 + .020 * c(2 * f), .040 + .010 * s(2 * f + .8)), (38 + 3.0 * s(f + .4), 7 + 2.2 * c(2 * f + .5), 15 - 4.0 * s(f))
def sprint_poing(f):return (-.035 + .022 * s(f), -.060 + .018 * c(2 * f), .10 + .008 * s(2 * f + .8)), (8 + 2.5 * s(f + .4), 40 + 2.5 * c(2 * f + .5), 6 - 3.5 * s(f))
LONG, POING = Vector((.13, -.20, -.25)), Vector((.12, -.16, -.42))
ANIMS = [('repos', 3.6, LONG, repos), ('course', .70, LONG, course), ('course_visee', .70, LONG, lambda f: course(f, .3)),
         ('sprint', .5667, LONG, sprint), ('sprint_poing', .5667, POING, sprint_poing)]

bpy.ops.wm.read_factory_settings(use_empty=True); S = bpy.context.scene; S.render.fps = IPS
o = bpy.data.objects.new('mouvement', None); S.collection.objects.link(o); o.rotation_mode = 'QUATERNION'; o.empty_display_size = .05
C = Matrix(((1, 0, 0), (0, 0, -1), (0, 1, 0)))             # Godot (x, y, z) -> Blender (x, -z, y)
def pose(pos, ang, piv):
    yaw, pitch, roll = (math.radians(a) for a in ang)
    R = Matrix.Rotation(yaw, 3, 'Y') @ Matrix.Rotation(pitch, 3, 'X') @ Matrix.Rotation(roll, 3, 'Z')
    t = Vector(pos) + piv - R @ piv                           # tourne autour de la main, pas autour de l'oeil
    return C @ t, (C @ R @ C.transposed()).to_quaternion()
for nom, duree, piv, f in ANIMS:
    n = round(duree * IPS); avant = None
    for i in range(n + 1):
        loc, q = pose(*f(2 * P * (i % n) / n), piv)
        if avant is not None and q.dot(avant) < 0: q.negate()
        avant = q.copy(); o.location, o.rotation_quaternion = loc, q
        o.keyframe_insert('location', frame=i); o.keyframe_insert('rotation_quaternion', frame=i)
    ad = o.animation_data; a = ad.action; a.name = nom; slot = ad.action_slot
    for l in a.layers:
        for st in l.strips:
            for cb in st.channelbags:
                for fc in cb.fcurves:
                    for k in fc.keyframe_points: k.interpolation = 'LINEAR'
    t = ad.nla_tracks.new(); t.name = nom; st = t.strips.new(nom, 0, a); st.action_slot = slot; ad.action = None
    print(nom, n, 'images,', round(n / IPS, 3), 's')
o.location, o.rotation_quaternion = (0, 0, 0), Quaternion()
bpy.ops.object.select_all(action='SELECT')
bpy.ops.export_scene.gltf(filepath=OUT, export_format='GLB', export_animations=True, export_animation_mode='NLA_TRACKS', export_yup=True)
# Le nom de chaque animation reçoit « -loop » : Godot la met alors en boucle tout seul et enlève ce bout du nom.
import json, struct
d = open(OUT, 'rb').read(); n = struct.unpack('<I', d[12:16])[0]; j = json.loads(d[20:20 + n]); reste = d[20 + n:]
for a in j['animations']:
    a['name'] += '-loop'; print(a['name'], round(max(j['accessors'][x['input']]['max'][0] for x in a['samplers']), 3), 's')
t = json.dumps(j, separators=(',', ':')).encode(); t += b' ' * (-len(t) % 4)
open(OUT, 'wb').write(d[:8] + struct.pack('<I', 12 + 8 + len(t) + len(reste)) + struct.pack('<I', len(t)) + b'JSON' + t + reste)
print('ecrit', OUT)
