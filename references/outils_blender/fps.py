# arme + vraies mains animees -> un seul GLB pret pour la vue du joueur
import bpy,math,sys
from mathutils import Vector,Matrix,Quaternion
exec(open('/home/claude/arme/poses.py').read())
VAR=sys.argv[1]
bpy.ops.wm.open_mainfile(filepath=f'/home/claude/arme/{VAR}/arme.blend'); S=bpy.context.scene; O=bpy.data.objects
with bpy.data.libraries.load('/home/claude/arme/mains/mains.blend') as (a,b): b.objects=[n for n in a.objects if n.startswith(('bras_','gant_'))]
for o in b.objects: S.collection.objects.link(o)
G,D=O['bras_gauche'],O['bras_droit']; F=Matrix.Diagonal((-1,1,1))
R=Matrix(((0,0,-1),(0,1,0),(1,0,0))); bar=Vector((-.006,.016,-.029))
G.parent=O['main_gauche']; G.rotation_mode='QUATERNION'; G.rotation_quaternion=R.to_quaternion(); G.location=-(R@bar)
D.parent=O['main_droite']; D.rotation_mode='QUATERNION'; D.rotation_quaternion=(F@R@F).to_quaternion(); D.location=F@(-(R@bar))
OUV=(24,30,20); PO=[(.95,.2,-.15),(.92,.28,-.25),(.85,.35,-.35)]
DET={'index':(40,58,34),'majeur':POING,'annulaire':POING,'auriculaire':POING}
def put(A,f,m):
    s=1 if A is G else -1
    if m=='p': pose(A,DET if A is D else POING,PP,GRIP_AVB,s)
    elif m=='f': pose(A,POING,PP,GRIP_AVB,s)
    else: pose(A,OUV,PO,GRIP_AVB,s)
    key(A,f)
def push(n):
    for A in (G,D):
        ad=A.animation_data; a=ad.action; a.name=f'{n}_{A.name}'; sl=ad.action_slot; t=ad.nla_tracks.new(); t.name=n; st=t.strips.new(n,0,a); st.action_slot=sl; ad.action=None; t.mute=True
for A in (G,D):
    for f in (0,4): put(A,f,'p')
push('tir')
FIXE=len(sys.argv)>3 and sys.argv[3]=='droite_fixe'
AUTRES={}
for o in O:
    if o.animation_data:
        for t in o.animation_data.nla_tracks:
            if t.name not in ('tir','assemblage','recharge_speciale','recharge_combat'): AUTRES[t.name]=max(AUTRES.get(t.name,0),int(t.strips[0].frame_end))
for n,fin in AUTRES.items():      # animations en plus (pompe, cartouche...) : les mains gardent leur prise
    for f in (0,fin): put(G,f,'f' if ('cartouche' in n or 'debut' in n) else 'p'); put(D,f,'p')
    if 'fin' in n: put(G,0,'f')
    push(n)
for n,X in (('recharge_speciale',0),('recharge_combat',30)):
    for f,m in ((0,'p'),(3,'p'),(8,'o'),(12,'o'),(14,'f'),(55,'f'),(58,'o'),(64,'o'),(68,'p'),(100+X,'p')): put(G,f,m)
    for f,m in (((0,'p'),(100+X,'p')) if FIXE else ((0,'p'),(66+X,'p'),(70+X,'o'),(74+X,'o'),(76+X,'f'),(81+X,'f'),(83+X,'o'),(89+X,'o'),(93+X,'p'),(100+X,'p'))): put(D,f,m)
    push(n)
put(G,0,'p'); put(D,0,'p')
for A in (G,D): A.animation_data.action=None
bpy.ops.wm.save_as_mainfile(filepath=f'/home/claude/arme/{VAR}/fps.blend')
for o in O:
    if o.animation_data:
        for t in list(o.animation_data.nla_tracks):
            t.mute=False
            if t.name=='assemblage': o.animation_data.nla_tracks.remove(t)
bpy.ops.object.select_all(action='SELECT')
bpy.ops.export_scene.gltf(filepath=f'/home/claude/arme/{VAR}/'+(sys.argv[2] if len(sys.argv)>2 else f'arme_1940_mitraillette_{VAR}')+'_fps.glb',export_format='GLB',export_animations=True,export_animation_mode='NLA_TRACKS',export_image_format='JPEG',export_jpeg_quality=88); print('FPS OK')
