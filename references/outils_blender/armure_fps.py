# mains + plaque d'armure : animation « poser_plaque » en vue du joueur (camera a l'origine, regarde vers +Y)
import bpy,math
from mathutils import Vector,Matrix,Quaternion
exec(open('/home/claude/arme/poses.py').read())
bpy.ops.wm.open_mainfile(filepath='/home/claude/arme/mains/mains.blend'); S=bpy.context.scene; O=bpy.data.objects
with bpy.data.libraries.load('/home/claude/arme/armure/plaque.blend') as (a,b): b.objects=['plaque_armure']
PL=b.objects[0]; S.collection.objects.link(PL)
G,D=O['bras_gauche'],O['bras_droit']; root=O.new('armure_fps',None); S.collection.objects.link(root); RX=Matrix.Rotation(math.pi/2,4,'X')
for A in (G,D): A.parent=root; A.rotation_mode='QUATERNION'
PL.parent=root; H=.001
def mk(f,x,y,z,yaw,pit,curl,th=None,roll=0):
    for A,s in ((G,1),(D,-1)):
        A.location=(-x*s,y,z); q=(Matrix.Rotation(math.radians(-yaw*s),4,'Z')@Matrix.Rotation(math.radians(pit),4,'X')@Matrix.Rotation(math.radians(roll*s),4,'Y')@RX).to_quaternion()
        if q.dot(A.rotation_quaternion)<0: q.negate()
        A.rotation_quaternion=q; A.keyframe_insert('location',frame=f); A.keyframe_insert('rotation_quaternion',frame=f); pose(A,curl,th,None,s); key(A,f)
def pk(f,y,z,inc,sc=1):
    PL.location=(0,y,z); PL.rotation_euler=(math.radians(inc),0,0); PL.scale=(sc,)*3
    for c in ('location','rotation_euler','scale'): PL.keyframe_insert(c,frame=f)
def push(n):
    for o in (G,D,PL):
        ad=o.animation_data; a=ad.action; a.name=n+'_'+o.name; sl=ad.action_slot
        if o is PL:
            pass
        t=ad.nla_tracks.new(); t.name=n; st=t.strips.new(n,0,a); st.action_slot=sl; ad.action=None; t.mute=True
C1=(26,30,22); PRISE=(38,46,34); T0=[(1,.12,-.1),(.95,.2,-.25),(.85,.3,-.4)]; TP=[(.9,.3,-.3),(.75,.45,-.5),(.55,.6,-.6)]
Y=.40
# poser une plaque : elle monte entre les mains, se montre, puis glisse dans la veste (vers le bas, contre le corps)
mk(0,.17,Y-.06,-.44,25,-25,C1,T0);  pk(0,Y-.04,-.50,-10,H)
mk(3,.165,Y-.05,-.42,45,-20,PRISE,TP); pk(3,Y-.04,-.48,-10,1)
mk(10,.150,Y,-.115,62,-10,PRISE,TP); pk(10,Y+.015,-.165,-16)
mk(15,.150,Y+.004,-.105,62,-8,PRISE,TP); pk(15,Y+.019,-.155,-13)
mk(23,.148,Y-.17,-.33,62,-34,PRISE,TP); pk(23,Y-.16,-.385,-46)
mk(27,.148,Y-.21,-.43,62,-40,PRISE,TP); pk(27,Y-.20,-.49,-50)
mk(29,.148,Y-.20,-.405,62,-38,PRISE,TP); pk(29,Y-.19,-.465,-50); pk(30,Y-.19,-.465,-50,H)
mk(36,.17,Y-.06,-.44,25,-25,C1,T0); pk(36,Y-.04,-.50,-10,H)
push('poser_plaque')
mk(0,.17,Y-.06,-.44,25,-25,C1,T0); pk(0,Y-.04,-.50,-10,H); mk(12,.17,Y-.06,-.44,25,-25,C1,T0); pk(12,Y-.04,-.50,-10,H); push('repos')
PL.scale=(H,)*3
bpy.ops.wm.save_as_mainfile(filepath='/home/claude/arme/armure/fps.blend')
for o in (G,D,PL):
    for t in o.animation_data.nla_tracks: t.mute=False
bpy.ops.object.select_all(action='SELECT'); bpy.ops.export_scene.gltf(filepath='/home/claude/arme/armure/armure_fps.glb',export_format='GLB',export_animations=True,export_animation_mode='NLA_TRACKS',export_image_format='JPEG',export_jpeg_quality=88,export_def_bones=False); print('ARMURE FPS OK')
