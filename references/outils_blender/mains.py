import bpy,bmesh,math,os,numpy as np,cv2
from mathutils import Vector,Matrix,Quaternion
OUT='/home/claude/arme/mains'; k=.00037
bpy.ops.wm.read_factory_settings(use_empty=True); S=bpy.context.scene; S.render.fps=24
# --- image de reference : on etend le gant par-dessus le fond gris
im=cv2.imread('/mnt/user-data/uploads/ef1f7932-image.png'); L=im[:, :686].copy()
hsv=cv2.cvtColor(L,cv2.COLOR_BGR2HSV); fg=((hsv[...,1]>38)|(hsv[...,2]<120)).astype(np.uint8)
fg=cv2.morphologyEx(fg,cv2.MORPH_CLOSE,np.ones((5,5),np.uint8)); n,lb,st,_=cv2.connectedComponentsWithStats(fg); fg=(lb==1+np.argmax(st[1:,4])).astype(np.uint8); fg=cv2.erode(fg,np.ones((7,7),np.uint8))
_,idx=cv2.distanceTransformWithLabels(1-fg,cv2.DIST_L2,5,labelType=cv2.DIST_LABEL_PIXEL)
ys,xs=np.nonzero(fg); lut=np.zeros((idx.max()+1,3),np.uint8); lut[idx[ys,xs]]=L[ys,xs]; E=lut[idx]; E=np.where(fg[...,None]>0,L,cv2.GaussianBlur(E,(0,0),2)).astype(np.uint8)
cv2.imwrite(OUT+'/proj.png',cv2.resize(E,None,fx=2,fy=2,interpolation=cv2.INTER_CUBIC))
g=cv2.cvtColor(E,cv2.COLOR_BGR2GRAY).astype(np.float32); h=g-cv2.GaussianBlur(g,(0,0),9); cv2.imwrite(OUT+'/relief.png',cv2.resize(np.clip(128+h*2.2,0,255).astype(np.uint8),None,fx=2,fy=2,interpolation=cv2.INTER_CUBIC))
def flat(p):
    f=p.astype(np.float32); return np.clip(f-cv2.GaussianBlur(f,(0,0),18)+f.mean((0,1)),0,255).astype(np.uint8)
cv2.imwrite(OUT+'/suede.png',flat(im[488:535,560:645])); cv2.imwrite(OUT+'/manche.png',flat(im[668:766,40:300]))
Pt=lambda x,y,z=0:Vector(((x-385)*k,(440-y)*k,z))
def mesh_obj(n,bm):
    me=bpy.data.meshes.new(n); bm.to_mesh(me); o=bpy.data.objects.new(n,me); S.collection.objects.link(o); return o
def act(o): bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active=o
def modif(o):
    act(o)
    for m in list(o.modifiers): bpy.ops.object.modifier_apply(modifier=m.name)
def chain(bm,pts):
    for (x,y,z,r),(X,Y,Z,R) in zip(pts,pts[1:]):
        p,q=Pt(x,y,z),Pt(X,Y,Z); r_,R_=r*k,R*k; n=max(2,int((q-p).length/(min(r_,R_)*.3)))
        for i in range(n+1):
            t=i/n; bmesh.ops.create_icosphere(bm,subdivisions=3,radius=r_+(R_-r_)*t,matrix=Matrix.Translation(p.lerp(q,t)))
bm=bmesh.new()
chain(bm,[(452,385,0,33),(468,328,.001,29),(490,283,.001,28.5),(520,215,-.001,27.5),(543,170,-.003,26.5)])
chain(bm,[(385,375,.003,32),(395,312,.004,26),(414,262,.004,25.5),(452,196,.002,25.5),(488,143,-.001,25)])
chain(bm,[(332,375,.002,31),(343,308,.002,23),(357,262,.002,22.5),(390,200,0,22),(422,157,-.002,20.5)])
chain(bm,[(293,390,-.001,28),(302,325,-.003,20.5),(312,280,-.003,20),(334,240,-.005,18.5),(351,217,-.007,17)])
chain(bm,[(405,565,-.006,44),(490,510,-.013,43),(580,507,-.014,35),(625,503,-.014,31),(650,500,-.015,28)])
chain(bm,[(452,385,0,36),(425,460,.0,42),(385,565,0,42)]); chain(bm,[(385,375,.002,37),(370,460,.003,42),(355,565,.001,42)])
chain(bm,[(332,375,.001,37),(318,460,.003,42),(318,560,0,42)]); chain(bm,[(300,392,-.002,33),(283,480,0,41),(290,545,-.001,42)])
chain(bm,[(300,480,-.010,36),(330,560,-.006,38)]); chain(bm,[(460,440,-.010,33),(480,500,-.012,36)])
chain(bm,[(462,375,.000,33),(388,368,.002,34),(335,370,.002,32),(298,385,-.001,27)]); chain(bm,[(436,342,.0005,26),(410,335,.002,25)]); chain(bm,[(372,328,.002,24),(355,328,.002,24)])
chain(bm,[(438,440,-.002,40),(432,500,-.003,42),(425,560,-.005,44)])
hand=mesh_obj('gant',bm); m=hand.modifiers.new('r','REMESH'); m.mode='VOXEL'; m.voxel_size=.0010
m=hand.modifiers.new('s','CORRECTIVE_SMOOTH' if 0 else 'SMOOTH'); m.iterations=5; m.factor=.5; modif(hand)
m=hand.modifiers.new('d','DECIMATE'); m.ratio=min(1,15000/len(hand.data.polygons)/2); modif(hand); print('gant tri',len(hand.data.polygons))
# --- poignet, peau, manche : sections ovales le long du bras
ax=Vector((-.5,-.86,0)).normalized(); sd=Vector((.86,-.5,0)).normalized(); up=Vector((0,0,1))
def loft(n,secs,seg=64,wr=0,close=False):
    bm=bmesh.new(); R=[]
    for d,w,h,(ox) in secs:
        c=Pt(330,565)+ax*d*k+sd*ox*k
        R.append([bm.verts.new(c+sd*math.cos(a)*w*k*(1+wr*math.sin(9*a+d*.13)*math.sin(d*.09))+up*math.sin(a)*h*k*(1+wr*math.sin(7*a-d*.11))) for a in [2*math.pi*i/seg for i in range(seg)]])
    for a,b in zip(R,R[1:]):
        for i in range(seg): bm.faces.new((a[i],a[(i+1)%seg],b[(i+1)%seg],b[i]))
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces); return mesh_obj(n,bm)
cuff=loft('poignet',[(-14,84,46,2),(-6,93,56,2),(4,98,60,2),(40,101,63,3),(84,104,66,3),(100,105,67,3),(106,102,65,3),(104,95,59,3),(80,90,55,3)],wr=.008)
skin=loft('peau',[(60,80,50,2),(100,82,52,2),(150,86,56,0)])
sleeve=loft('manche',[(150,84,56,0),(118,96,68,-4),(112,106,78,-6),(118,114,84,-6),(140,116,86,-6),(152,113,83,-6),(166,122,92,-8),(230,130,102,-10),(300,136,108,-12),(420,146,118,-14),(600,160,130,-16),(900,180,150,-20),(1400,205,175,-30)],seg=72,wr=.022)
strap=loft('sangle',[(18,60,30,-46),(22,64,34,-46),(62,66,36,-46),(66,62,32,-46)])
P4=[hand,cuff,skin,sleeve,strap]
# --- materiaux de cuisson
def T(nt,f,cs='sRGB',box=False,ext='EXTEND'):
    t=nt.nodes.new('ShaderNodeTexImage'); t.image=bpy.data.images.load(f'{OUT}/{f}',check_existing=True); t.image.colorspace_settings.name=cs; t.extension=ext
    if box: t.projection='BOX'; t.projection_blend=.3
    return t
def bm_mat(n,kind):
    m=bpy.data.materials.new(n); m.use_nodes=True; nt=m.node_tree; N,Lk=nt.nodes,nt.links; p=N['Principled BSDF']; out=N['Material Output']
    em=N.new('ShaderNodeEmission'); em.name='EM'
    tc=N.new('ShaderNodeTexCoord'); mp=N.new('ShaderNodeMapping'); mp.inputs['Scale'].default_value=(1/(686*k),1/(768*k),0); mp.inputs['Location'].default_value=(385/686,(768-440)/768,0); Lk.new(tc.outputs['Object'],mp.inputs[0])
    b=N.new('ShaderNodeBump'); b.inputs['Distance'].default_value=.0009; b.inputs['Strength'].default_value=.8
    def tile(f,sc):
        q=N.new('ShaderNodeMapping'); q.inputs['Scale'].default_value=(sc,)*3; Lk.new(tc.outputs['Object'],q.inputs[0]); t=T(nt,f,box=True,ext='MIRROR'); Lk.new(q.outputs[0],t.inputs[0]); return t.outputs[0]
    def tissu(col,sc,amp):
        n1=N.new('ShaderNodeTexNoise'); n1.inputs['Scale'].default_value=sc; n1.inputs['Detail'].default_value=8; n1.inputs['Roughness'].default_value=.7; n2=N.new('ShaderNodeTexNoise'); n2.inputs['Scale'].default_value=28; n2.inputs['Detail'].default_value=3
        for q in(n1,n2): Lk.new(tc.outputs['Object'],q.inputs['Vector'])
        a_=N.new('ShaderNodeMath'); a_.operation='MULTIPLY_ADD'; a_.inputs[1].default_value=.55; Lk.new(n1.outputs[0],a_.inputs[0]); m2=N.new('ShaderNodeMath'); m2.operation='MULTIPLY'; m2.inputs[1].default_value=.45; Lk.new(n2.outputs[0],m2.inputs[0]); Lk.new(m2.outputs[0],a_.inputs[2])
        r=N.new('ShaderNodeMapRange'); r.inputs[1].default_value=.32; r.inputs[2].default_value=.68; Lk.new(a_.outputs[0],r.inputs[0])
        x=N.new('ShaderNodeMix'); x.data_type='RGBA'; Lk.new(r.outputs[0],x.inputs[0]); x.inputs[6].default_value=(*[c*(1-amp) for c in col],1); x.inputs[7].default_value=(*[c*(1+amp) for c in col],1); return x.outputs[2],a_.outputs[0]
    if kind in('proj',):
        a=T(nt,'proj.png'); r=T(nt,'relief.png','Non-Color'); Lk.new(mp.outputs[0],a.inputs[0]); Lk.new(mp.outputs[0],r.inputs[0])
        g=N.new('ShaderNodeNewGeometry'); s=N.new('ShaderNodeSeparateXYZ'); Lk.new(g.outputs['Normal'],s.inputs[0]); mr=N.new('ShaderNodeMapRange'); mr.inputs[1].default_value=-.25; mr.inputs[2].default_value=.15; Lk.new(s.outputs[2],mr.inputs[0])
        mx=N.new('ShaderNodeMix'); mx.data_type='RGBA'; Lk.new(mr.outputs[0],mx.inputs[0]); sc_,sh_=tissu((.165,.105,.052),420,.38); Lk.new(sc_,mx.inputs[6]); Lk.new(a.outputs[0],mx.inputs[7]); c=mx.outputs[2]
        ml=N.new('ShaderNodeMix'); ml.data_type='FLOAT'; Lk.new(mr.outputs[0],ml.inputs[0]); Lk.new(sh_,ml.inputs[2]); Lk.new(r.outputs[0],ml.inputs[3]); Lk.new(ml.outputs[0],b.inputs['Height'])
    elif kind=='manche':
        c,sh_=tissu((.066,.066,.050),260,.32); Lk.new(sh_,b.inputs['Height'])
    else:
        rgb=N.new('ShaderNodeRGB'); rgb.outputs[0].default_value=kind; c=rgb.outputs[0]
    Lk.new(c,em.inputs[0]); Lk.new(b.outputs[0],p.inputs['Normal']); m['x']=1; return m
for o,kk in zip(P4,('proj','proj',(.48,.24,.17,1),'manche',(.012,.012,.013,1))): o.data.materials.append(bm_mat(o.name,kk)); o.data.shade_smooth()
for o,(cx,cy,cs) in zip(P4,((0,0,.745),(0,.752,.246),(.75,.25,.12),(.252,.752,.246),(.88,.25,.1))):
    o.data.uv_layers.new(name='UVMap'); act(o); bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.smart_project(angle_limit=math.radians(66),island_margin=.004); bpy.ops.object.mode_set(mode='OBJECT')
    for l in o.data.uv_layers[0].data: l.uv=(cx+l.uv.x*cs,cy+l.uv.y*cs)
S.render.engine='CYCLES'; S.cycles.samples=4; S.render.bake.margin=8; S.render.bake.use_clear=False; RES=3072; IM={}
for ps in ('color','normal'):
    i=bpy.data.images.new('gant_'+ps,RES,RES); i.colorspace_settings.name='sRGB' if ps=='color' else 'Non-Color'; IM[ps]=i
    if ps=='normal': i.generated_color=(.5,.5,1,1)
    for o in P4:
        nt=o.data.materials[0].node_tree; t=nt.nodes.get('BK') or nt.nodes.new('ShaderNodeTexImage'); t.name='BK'; t.image=i; nt.nodes.active=t; t.select=True
        nt.links.new((nt.nodes['EM'] if ps=='color' else nt.nodes['Principled BSDF']).outputs[0],nt.nodes['Material Output'].inputs[0])
        act(o); bpy.ops.object.bake(type='EMIT' if ps=='color' else 'NORMAL')
    i.filepath_raw=f'{OUT}/tex_{ps}.png'; i.file_format='PNG'; i.save(); i.pack()
G=bpy.data.materials.new('gant_tactique'); G.use_nodes=True; nt=G.node_tree; p=nt.nodes['Principled BSDF']; p.inputs['Roughness'].default_value=.82; p.inputs['Specular IOR Level'].default_value=.3
t=nt.nodes.new('ShaderNodeTexImage'); t.image=IM['color']; nt.links.new(t.outputs[0],p.inputs['Base Color']); t=nt.nodes.new('ShaderNodeTexImage'); t.image=IM['normal']; nm=nt.nodes.new('ShaderNodeNormalMap'); nt.links.new(t.outputs[0],nm.inputs[1]); nt.links.new(nm.outputs[0],p.inputs['Normal'])
for o in P4: o.data.materials.clear(); o.data.materials.append(G)
# --- os
J={'index':[(452,372,0),(487,285,.001),(520,215,-.001),(550,152,-.003)],'majeur':[(385,362,.003),(410,272,.004),(450,199,.002),(498,126,-.001)],'annulaire':[(332,364,.002),(353,275,.002),(388,203,0),(429,145,-.002)],'auriculaire':[(292,378,-.001),(309,292,-.003),(331,244,-.005),(357,206,-.007)],'pouce':[(425,560,-.007),(502,511,-.013),(585,506,-.014),(678,498,-.015)]}
W=Pt(322,580); FA=W+ax*.45
def rig(name,src,sx):
    F=lambda v:Vector((v.x*sx,v.y,v.z))
    ar=bpy.data.armatures.new(name); A=bpy.data.objects.new(name,ar); S.collection.objects.link(A); act(A); bpy.ops.object.mode_set(mode='EDIT'); eb=ar.edit_bones
    def b(n,h,t,par,con=False):
        e=eb.new(n); e.head=F(h); e.tail=F(t); e.parent=eb.get(par) if par else None; e.use_connect=con; return e
    b('avant_bras',FA,W,None); b('main',W,Pt(380,410),'avant_bras',True)
    for f,js in J.items():
        q=[Pt(*j) for j in js]
        for i in range(3): b(f'{f}_{i+1}',q[i],q[i+1],'main' if i==0 else f'{f}_{i}',i>0)
    bpy.ops.object.mode_set(mode='OBJECT'); os_=[]
    for o in src:
        c=o.copy(); c.data=o.data.copy(); c.name=f'{o.name}_{name[5:]}'; S.collection.objects.link(c)
        if sx<0:
            c.data.transform(Matrix.Diagonal((-1,1,1,1))); c.data.flip_normals()
        os_.append(c)
    act(A); os_[0].select_set(True); eb=ar.bones['avant_bras']; eb.use_deform=False
    bpy.ops.object.parent_set(type='ARMATURE_AUTO'); eb.use_deform=True
    nw=sum(1 for v in os_[0].data.vertices if sum(g.weight for g in v.groups)<.01); print(name,'sommets sans poids',nw)
    for o,bn in zip(os_[1:],('main','avant_bras','avant_bras','main')):
        vg=o.vertex_groups.new(name=bn); vg.add(range(len(o.data.vertices)),1,'REPLACE'); m=o.modifiers.new('a','ARMATURE'); m.object=A; o.parent=A
    act(os_[0])
    for o in os_: o.select_set(True)
    bpy.ops.object.join(); os_[0].name='gant_'+name[5:]
    for pb in A.pose.bones: pb.rotation_mode='QUATERNION'
    return A
GA=rig('bras_gauche',P4,1); DR=rig('bras_droit',P4,-1)
for o in P4: bpy.data.objects.remove(o)
bpy.ops.wm.save_as_mainfile(filepath=OUT+'/mains.blend'); print('MAINS OK')
