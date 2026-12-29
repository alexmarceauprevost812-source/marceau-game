# mains + magie : animations dans un seul fichier
import bpy,math,random
from mathutils import Vector,Matrix,Quaternion
exec(open('/home/claude/arme/poses.py').read())
bpy.ops.wm.open_mainfile(filepath='/home/claude/arme/mains/mains.blend'); S=bpy.context.scene; O=bpy.data.objects
G,D=O['bras_gauche'],O['bras_droit']
root=O.new('mains_fps',None); S.collection.objects.link(root)
RX=Matrix.Rotation(math.pi/2,4,'X')
for A in (G,D): A.parent=root; A.rotation_mode='QUATERNION'
orb=O.new('boule_feu',None); S.collection.objects.link(orb); orb.parent=root
Q=[]
for i,(t,s) in enumerate((('etincelle',1.5),('moyenne',1.5),('grosse',1.2),('explosion',1.0))):
    bpy.ops.mesh.primitive_plane_add(size=2*s); q=bpy.context.object; q.name='feu_'+t; q.data.transform(RX); q.parent=orb
    m=bpy.data.materials.new('feu_'+t); m.use_nodes=True; nt=m.node_tree; p=nt.nodes['Principled BSDF']; tx=nt.nodes.new('ShaderNodeTexImage'); tx.image=bpy.data.images.load(f'/home/claude/arme/feu_{t}.png'); tx.image.pack()
    nt.links.new(tx.outputs[0],p.inputs['Emission Color']); p.inputs['Base Color'].default_value=(0,0,0,1); nt.links.new(tx.outputs[1],p.inputs['Alpha']); p.inputs['Emission Strength'].default_value=3.2; p.inputs['Roughness'].default_value=1; p.inputs['Specular IOR Level'].default_value=0; m.surface_render_method='BLENDED'
    q.data.materials.append(m); Q.append(q)
H=.001
def mk(f,x,y,z,yaw,pit,curl,th=None,roll=0):
    for A,s in ((G,1),(D,-1)):
        A.location=(-x*s,y,z); M=Matrix.Rotation(math.radians(-yaw*s),4,'Z')@Matrix.Rotation(math.radians(pit),4,'X')@Matrix.Rotation(math.radians(roll*s),4,'Y')@RX
        q=M.to_quaternion(); 
        if q.dot(A.rotation_quaternion)<0: q.negate()
        A.rotation_quaternion=q; A.keyframe_insert('location',frame=f); A.keyframe_insert('rotation_quaternion',frame=f); pose(A,curl,th,None,s); key(A,f)
def ork(f,loc,sc,lv,rot=0):
    orb.location=loc; orb.scale=(sc,)*3; orb.rotation_euler=(0,math.radians(rot),0)
    for c in('location','scale','rotation_euler'): orb.keyframe_insert(c,frame=f)
    for i,q in enumerate(Q): q.scale=(1 if i==lv else H,)*3; q.keyframe_insert('scale',frame=f)
def push(n):
    for o in (G,D,orb,*Q):
        ad=o.animation_data
        if not ad or not ad.action: continue
        a=ad.action; a.name=n+'_'+o.name; sl=ad.action_slot
        if o in Q:
            for l in a.layers:
                for s in l.strips:
                    for cb in s.channelbags:
                        for fc in cb.fcurves:
                            for k in fc.keyframe_points: k.interpolation='CONSTANT'
        t=ad.nla_tracks.new(); t.name=n; st=t.strips.new(n,int(a.frame_range[0]),a); st.action_slot=sl; ad.action=None; t.mute=True
C0,C1,C2,C3=(14,16,10),(26,30,22),(34,40,30),(4,4,2)
T0=[(1,.12,-.1),(.95,.2,-.25),(.85,.3,-.4)]; T1=[(.9,.3,-.3),(.75,.45,-.5),(.55,.6,-.6)]; T3=[(.95,.3,0),(.95,.3,0),(.95,.3,0)]
Y=.40; Zc=-.055
def charge(f0):
    ork(f0,(0,Y+.01,Zc+.02),H,0); ork(f0+13,(0,Y+.01,Zc+.02),H,0)
    mk(f0,.17,Y-.06,-.42,25,-25,C1,T0); mk(f0+12,.115,Y,Zc,52,-14,C0,T0)
    lv=[(17,.012,0),(22,.022,0),(27,.030,1),(33,.045,1),(39,.056,2),(45,.066,2),(50,.070,2)]
    for i,(f,s,l) in enumerate(lv): ork(f0+f,(0,Y+.01,Zc+.02),s,l,i*38)
    random.seed(3)
    for f,x,c,t in ((20,.118,C1,T1),(30,.135,C2,T1),(40,.150,C2,T1)): mk(f0+f,x,Y,Zc,56,-16,c,t)
    for i in range(5): mk(f0+42+i*2,.150+(.003 if i%2 else -.001),Y+random.uniform(-.002,.002),Zc+random.uniform(-.003,.003),56,-16,C2,T1)
def lance(f0):
    mk(f0,.150,Y,Zc,56,-16,C2,T1); mk(f0+5,.128,Y-.075,Zc-.01,60,-8,C2,T1); mk(f0+9,.108,Y+.12,Zc+.005,4,12,C3,T3); mk(f0+18,.112,Y+.10,Zc,8,8,C0,T0); mk(f0+36,.17,Y-.06,-.42,25,-25,C1,T0)
    ork(f0,(0,Y+.01,Zc+.02),.070,2,228); ork(f0+5,(0,Y-.05,Zc+.015),.062,2,260); ork(f0+8,(0,Y+.17,Zc+.03),.085,2,290); ork(f0+20,(0,6.0,.10),.22,2,420)
    ork(f0+21,(0,6.0,.10),.7,3,420); ork(f0+26,(0,6.0,.10),1.9,3,440); ork(f0+30,(0,6.0,.10),2.1,3,450); ork(f0+33,(0,6.0,.10),H,3,455); ork(f0+36,(0,Y,Zc),H,3,455)
mk(0,.17,Y-.06,-.42,25,-25,C1,T0); mk(24,.17,Y-.06,-.425,25,-25,C1,T0); mk(48,.17,Y-.06,-.42,25,-25,C1,T0); ork(0,(0,Y,Zc),H,0); ork(48,(0,Y,Zc),H,0); push('repos')
charge(0); push('sort_charge'); lance(0); push('sort_lance'); charge(0); lance(52); push('sort_complet')
bpy.ops.wm.save_as_mainfile(filepath='/home/claude/arme/mains/sort.blend')
for o in (G,D,orb,*Q):
    for t in o.animation_data.nla_tracks: t.mute=False
bpy.ops.object.select_all(action='SELECT')
bpy.ops.export_scene.gltf(filepath='/home/claude/arme/mains/mains_magie_fps.glb',export_format='GLB',export_animations=True,export_animation_mode='NLA_TRACKS',export_image_format='AUTO',export_yup=True,export_def_bones=False); print('SORT OK')
