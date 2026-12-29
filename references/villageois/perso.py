# personnage 3D a partir d'une planche de face : sculpte, projette l'image, pose un squelette, anime
import bpy,bmesh,math,sys,os,numpy as np,cv2
from mathutils import Vector,Matrix,Quaternion
NOM=sys.argv[1]; D='/home/claude/perso/'; OUT=D+NOM; os.makedirs(OUT,exist_ok=True)
exec(open(D+f'cfg_{NOM}.py').read())
bpy.ops.wm.read_factory_settings(use_empty=True); S=bpy.context.scene; S.render.fps=24
im=cv2.imread(D+NOM+'.png'); H,W=im.shape[:2]
# --- decoupe du personnage, couleurs etendues au-dela du bord, image de dos
mk=np.zeros((H,W),np.uint8); cv2.grabCut(im,mk,RECT,np.zeros((1,65)),np.zeros((1,65)),6,cv2.GC_INIT_WITH_RECT); fg=((mk==1)|(mk==3)).astype(np.uint8)
fg=cv2.morphologyEx(fg,cv2.MORPH_CLOSE,np.ones((5,5),np.uint8)); hsv=cv2.cvtColor(im,cv2.COLOR_BGR2HSV); yy,xx=np.mgrid[0:H,0:W]
for (x0,y0,x1,y1,ex) in FOND:
    z=(xx>=x0)&(xx<x1)&(yy>=y0)&(yy<y1)&(hsv[...,1]<32)&(hsv[...,2]>150)
    if ex: z&=(((xx-ex[0])/ex[2])**2+((yy-ex[1])/ex[3])**2)>1
    fg[z]=0
cv2.imwrite(OUT+'/masque.png',fg*255); fg=cv2.erode(fg,np.ones((ERODE,ERODE),np.uint8))
def etend(a):
    _,idx=cv2.distanceTransformWithLabels(1-fg,cv2.DIST_L2,5,labelType=cv2.DIST_LABEL_PIXEL); ys,xs=np.nonzero(fg); lut=np.zeros((idx.max()+1,3),np.uint8); lut[idx[ys,xs]]=a[ys,xs]; e=lut[idx]
    return np.where(fg[...,None]>0,a,cv2.GaussianBlur(e,(0,0),2)).astype(np.uint8)
up=lambda a:cv2.resize(a,None,fx=2,fy=2,interpolation=cv2.INTER_CUBIC)
F=etend(im); f32=im.astype(np.float32); b,g,r=f32[...,0],f32[...,1],f32[...,2]
neon=(NEON(r,g,b)&(fg>0)).astype(np.uint8); neon=cv2.dilate(neon,np.ones((3,3),np.uint8))
E=np.zeros_like(im); E[neon>0]=im[neon>0]; E=cv2.GaussianBlur(E,(0,0),1.2)
bm_=np.zeros((H,W),np.uint8)
pl=[]
for (cx_,cy_,ax_,ay_,src) in DOS:
    z=np.zeros((H,W),np.uint8); cv2.ellipse(z,(cx_,cy_),(ax_,ay_),0,0,360,255,-1)
    if src: pl.append((z,np.percentile(im[src[1]:src[3],src[0]:src[2]].reshape(-1,3),30,axis=0)))
    else: bm_|=z
bm_=cv2.dilate(neon*255,np.ones((9,9),np.uint8))|bm_
B=cv2.inpaint(F,bm_,9,cv2.INPAINT_TELEA)
st=cv2.GaussianBlur(np.random.default_rng(5).normal(0,1,(H,W)).astype(np.float32),(0,0),sigmaX=1.2,sigmaY=14)
for z,c in pl:
    a=cv2.GaussianBlur(z,(0,0),5).astype(np.float32)[...,None]/255; B=(B*(1-a)+np.clip(c*(1+st[...,None]*STRIE),0,255)*a).astype(np.uint8); bm_|=z
nz=cv2.GaussianBlur(np.random.default_rng(2).normal(0,9,(H,W)).astype(np.float32),(0,0),.8)[...,None]; B=np.clip(B+nz*(bm_[...,None]>0),0,255).astype(np.uint8)
gr=cv2.cvtColor(F,cv2.COLOR_BGR2GRAY).astype(np.float32); rl=np.clip(128+(gr-cv2.GaussianBlur(gr,(0,0),7))*2.2,0,255).astype(np.uint8)
fl=lambda a:np.clip(cv2.GaussianBlur(a,(0,0),10).astype(np.float32)+cv2.GaussianBlur(np.random.default_rng(7).normal(0,7,(H,W)).astype(np.float32),(0,0),.7)[...,None],0,255).astype(np.uint8)
for n,a in (('face',F),('dos',B),('neon',E),('relief',rl),('face_flou',fl(F)),('dos_flou',fl(B))): cv2.imwrite(f'{OUT}/p_{n}.png',up(a))
Pt=lambda x,y,d=0:Vector(((x-CX)*K,d,(YB-y)*K))
def mesh_obj(n,bm):
    me=bpy.data.meshes.new(n); bm.to_mesh(me); o=bpy.data.objects.new(n,me); S.collection.objects.link(o); return o
def act(o): bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active=o
bm=bmesh.new()
for ch in CHAINES:
    for (x,y,d,r),(X,Y,D2,R2) in zip(ch,ch[1:]):
        p,q=Pt(x,y,d),Pt(X,Y,D2); r_,R_=r*K,R2*K; n=max(2,int((q-p).length/(min(r_,R_)*.3)))
        for i in range(n+1):
            t=i/n; bmesh.ops.create_icosphere(bm,subdivisions=3,radius=r_+(R_-r_)*t,matrix=Matrix.Translation(p.lerp(q,t)))
o=mesh_obj(NOM,bm); m=o.modifiers.new('r','REMESH'); m.mode='VOXEL'; m.voxel_size=.007; m=o.modifiers.new('s','SMOOTH'); m.iterations=8; m.factor=.5
act(o); [bpy.ops.object.modifier_apply(modifier=x.name) for x in list(o.modifiers)]
# sol plat sous les bottes
bm=bmesh.new(); bm.from_mesh(o.data)
for v in bm.verts:
    if v.co.z<.012: v.co.z=0 if v.co.z<.006 else (v.co.z-.006)*2
bm.to_mesh(o.data); bm.free()
m=o.modifiers.new('d','DECIMATE'); m.ratio=min(1,16000/len(o.data.polygons)/2); act(o); bpy.ops.object.modifier_apply(modifier='d'); o.data.shade_smooth(); print('TRI',len(o.data.polygons))
# --- materiau de projection
M=bpy.data.materials.new('proj'); M.use_nodes=True; nt=M.node_tree; N,L=nt.nodes,nt.links; p=N['Principled BSDF']; em=N.new('ShaderNodeEmission'); em.name='EM'
tc=N.new('ShaderNodeTexCoord'); sx=N.new('ShaderNodeSeparateXYZ'); L.new(tc.outputs['Object'],sx.inputs[0])
def lin(src,a,b):
    n=N.new('ShaderNodeMath'); n.operation='MULTIPLY_ADD'; n.inputs[1].default_value=a; n.inputs[2].default_value=b; L.new(src,n.inputs[0]); return n.outputs[0]
def mth(op,a,b=None,c=None):
    n=N.new('ShaderNodeMath'); n.operation=op
    for i,v in enumerate((a,b,c)):
        if v is None: continue
        if isinstance(v,(int,float)): n.inputs[i].default_value=v
        else: L.new(v,n.inputs[i])
    return n.outputs[0]
g0=N.new('ShaderNodeNewGeometry'); s0=N.new('ShaderNodeSeparateXYZ'); L.new(g0.outputs['Normal'],s0.inputs[0])
w0=N.new('ShaderNodeMapRange'); w0.interpolation_type='SMOOTHSTEP'; w0.inputs[1].default_value=.50; w0.inputs[2].default_value=.88; L.new(mth('ABSOLUTE',s0.outputs[0]),w0.inputs[0])
dec=mth('MULTIPLY',mth('MULTIPLY',mth('SIGN',s0.outputs[0]),w0.outputs[0]),mth('MULTIPLY',mth('ABSOLUTE',sx.outputs[1]),.75))
uv=N.new('ShaderNodeCombineXYZ'); L.new(lin(sx.outputs[0],1/(K*W),CX/W),uv.inputs[0]); L.new(lin(sx.outputs[2],1/(K*H),1-YB/H),uv.inputs[1])
def T(f,cs='sRGB'):
    t=N.new('ShaderNodeTexImage'); t.image=bpy.data.images.load(f'{OUT}/p_{f}.png'); t.image.colorspace_settings.name=cs; t.extension='EXTEND'; L.new(uv.outputs[0],t.inputs[0]); return t.outputs[0]
ge=N.new('ShaderNodeNewGeometry'); sn=N.new('ShaderNodeSeparateXYZ'); L.new(ge.outputs['Normal'],sn.inputs[0]); fr=N.new('ShaderNodeMapRange'); fr.inputs[1].default_value=.12; fr.inputs[2].default_value=-.12; L.new(sn.outputs[1],fr.inputs[0])
def mixc(f,a,b):
    n=N.new('ShaderNodeMix'); n.data_type='RGBA'; L.new(f,n.inputs[0])
    for sk,v in ((n.inputs[6],a),(n.inputs[7],b)):
        if isinstance(v,tuple): sk.default_value=v
        else: L.new(v,sk)
    return n
mx=mixc(fr.outputs[0],mixc(w0.outputs[0],T('dos'),T('dos_flou')).outputs[2],mixc(w0.outputs[0],T('face'),T('face_flou')).outputs[2])
me_=mixc(fr.outputs[0],(0,0,0,1),mixc(w0.outputs[0],T('neon'),(0,0,0,1)).outputs[2])
bp=N.new('ShaderNodeBump'); bp.inputs['Distance'].default_value=.003; bp.inputs['Strength'].default_value=.7; L.new(T('relief','Non-Color'),bp.inputs['Height']); L.new(bp.outputs[0],p.inputs['Normal'])
o.data.materials.append(M); o.data.uv_layers.new(name='UVMap'); act(o); bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.smart_project(angle_limit=math.radians(66),island_margin=.003); bpy.ops.object.mode_set(mode='OBJECT')
S.render.engine='CYCLES'; S.cycles.samples=4; S.render.bake.margin=8; RES=2048; IM={}
for ps,src in (('couleur',mx.outputs[2]),('neon',me_.outputs[2]),('normale',None)):
    i=bpy.data.images.new(f'{NOM}_{ps}',RES,RES); i.colorspace_settings.name='Non-Color' if ps=='normale' else 'sRGB'; IM[ps]=i
    t=N.get('BK') or N.new('ShaderNodeTexImage'); t.name='BK'; t.image=i; N.active=t
    if src: L.new(src,em.inputs[0]); L.new(em.outputs[0],N['Material Output'].inputs[0]); bpy.ops.object.bake(type='EMIT')
    else: L.new(p.outputs[0],N['Material Output'].inputs[0]); bpy.ops.object.bake(type='NORMAL')
    i.filepath_raw=f'{OUT}/tex_{ps}.png'; i.file_format='PNG'; i.save(); i.pack()
G=bpy.data.materials.new(NOM); G.use_nodes=True; nt=G.node_tree; p=nt.nodes['Principled BSDF']; p.inputs['Roughness'].default_value=RUG; p.inputs['Specular IOR Level'].default_value=.35
def TI(i):
    t=nt.nodes.new('ShaderNodeTexImage'); t.image=i; return t.outputs[0]
nt.links.new(TI(IM['couleur']),p.inputs['Base Color']); nt.links.new(TI(IM['neon']),p.inputs['Emission Color']); p.inputs['Emission Strength'].default_value=4
nm=nt.nodes.new('ShaderNodeNormalMap'); nt.links.new(TI(IM['normale']),nm.inputs[1]); nt.links.new(nm.outputs[0],p.inputs['Normal'])
o.data.materials.clear(); o.data.materials.append(G)
# --- squelette
ar=bpy.data.armatures.new('squelette'); A=bpy.data.objects.new('squelette_'+NOM,ar); S.collection.objects.link(A); act(A); bpy.ops.object.mode_set(mode='EDIT'); eb=ar.edit_bones
for n,h,t,par,con in OS:
    e=eb.new(n); e.head=Pt(*h); e.tail=Pt(*t); e.parent=eb.get(par) if par else None; e.use_connect=con
e=eb.new('arme'); e.head=Pt(CX,YB-1.25/K,-.28); e.tail=Pt(CX,YB-1.25/K,-.48); e.use_deform=False
if 'OS_DOS' in globals():      # os du dos : pour y accrocher l'arme portée en bandoulière
    e=eb.new('dos'); e.head=Vector(OS_DOS[0]); e.tail=Vector(OS_DOS[1]); e.parent=eb['poitrine']; e.use_deform=False
for (n_,h_,t_,p_) in globals().get('OS_EN_PLUS',[]):      # autres os pour accrocher des objets (ex. un billot sur l'épaule)
    e=eb.new(n_); e.head=Vector(h_); e.tail=Vector(t_); e.parent=eb[p_]; e.use_deform=False
bpy.ops.object.mode_set(mode='OBJECT'); act(A); o.select_set(True); bpy.ops.object.parent_set(type='ARMATURE_AUTO')
print('SANS POIDS',sum(1 for v in o.data.vertices if sum(g.weight for g in v.groups)<.01))
for pb in A.pose.bones: pb.rotation_mode='QUATERNION'
ORD=[n for n,*_ in OS]; BO=ar.bones; REST={n:(BO[n].tail_local-BO[n].head_local).normalized() for n in ORD}
RX=lambda a:Matrix.Rotation(math.radians(a),3,'X'); RY=lambda a:Matrix.Rotation(math.radians(a),3,'Y'); RZ=lambda a:Matrix.Rotation(math.radians(a),3,'Z')
def pose(f,d=None,dz=0,dy=0):
    d=d or {}; tot={}
    for n in ORD:
        b=BO[n]; par=tot[b.parent.name] if b.parent else Quaternion(); t=d.get(n)
        if t is None: q=par
        else:
            t=(t@REST[n]) if isinstance(t,Matrix) else Vector(t); q=REST[n].rotation_difference(t.normalized())
        tot[n]=q; rq=b.matrix_local.to_quaternion(); pb=A.pose.bones[n]; l=rq.inverted()@(par.inverted()@q)@rq
        if l.dot(pb.rotation_quaternion)<0: l.negate()
        pb.rotation_quaternion=l; pb.keyframe_insert('rotation_quaternion',frame=f)
    pb=A.pose.bones[ORD[0]]; pb.location=BO[ORD[0]].matrix_local.to_3x3().inverted()@Vector((0,dy,dz)); pb.keyframe_insert('location',frame=f)
    # l'os 'arme' suit les mains : origine = main droite, axe Y vers la main gauche
    bpy.context.view_layer.update(); md,mg=A.pose.bones['main_d'],A.pose.bones['main_g']; a=md.head.lerp(md.tail,.55); b=mg.head.lerp(mg.tail,.55)
    y=(b-a).normalized(); x=y.cross(Vector((0,0,1))); x=x.normalized() if x.length>.05 else Vector((1,0,0)); z=x.cross(y)
    Mw=Matrix((x,y,z)).transposed().to_4x4(); Mw.translation=a; bs=BO['arme'].matrix_local.inverted()@Mw; pa=A.pose.bones['arme']; q=bs.to_quaternion()
    if q.dot(pa.rotation_quaternion)<0: q.negate()
    pa.location=bs.translation; pa.rotation_quaternion=q; pa.keyframe_insert('location',frame=f); pa.keyframe_insert('rotation_quaternion',frame=f)
def push(n,lin=False):
    ad=A.animation_data; a=ad.action; a.name=n; sl=ad.action_slot
    if lin:
        for l in a.layers:
            for s in l.strips:
                for cb in s.channelbags:
                    for fc in cb.fcurves:
                        for k in fc.keyframe_points: k.interpolation='LINEAR'
    t=ad.nla_tracks.new(); t.name=n; st=t.strips.new(n,0,a); st.action_slot=sl; ad.action=None; t.mute=True
    for pb in A.pose.bones: pb.rotation_quaternion=Quaternion(); pb.location=(0,0,0)
HANCHE=BO[ORD[0]].head_local.z
exec(open(D+f'anim_{NOM}.py').read())
bpy.ops.wm.save_as_mainfile(filepath=OUT+'/perso.blend')
for t in A.animation_data.nla_tracks: t.mute=False
bpy.ops.object.select_all(action='SELECT'); bpy.ops.export_scene.gltf(filepath=f'{OUT}/{FICHIER}.glb',export_format='GLB',export_animations=True,export_animation_mode='NLA_TRACKS',export_image_format='JPEG',export_jpeg_quality=90); print('PERSO OK')
