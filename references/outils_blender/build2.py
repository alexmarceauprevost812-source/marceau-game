import bpy, bmesh, math, sys, os
from mathutils import Vector, Matrix
VAR = sys.argv[-1]            # metal | bois
OUT = f"/home/claude/arme/{VAR}"; os.makedirs(OUT, exist_ok=True)
FPS = 24
bpy.ops.wm.read_factory_settings(use_empty=True)
S = bpy.context.scene; S.render.fps = FPS
C = S.collection
# ---------- outils ----------
def obj(name, me):
    o = bpy.data.objects.new(name, me); C.objects.link(o); return o
def active(o):
    bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active = o
def cyl(name, r, y0, y1, x=0, z=0, seg=48, r2=None):
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=seg, radius1=r, radius2=r2 if r2 else r, depth=y1-y0)
    bm.transform(Matrix.Translation((x,(y0+y1)/2,z)) @ Matrix.Rotation(-math.pi/2,4,'X'))
    me = bpy.data.meshes.new(name); bm.to_mesh(me); return obj(name, me)
def box(name, a, b, bev=0):
    bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1)
    a,b=Vector(a),Vector(b)
    bm.transform(Matrix.Translation((a+b)/2) @ Matrix.Diagonal((*(b-a),1)))
    me = bpy.data.meshes.new(name); bm.to_mesh(me); o=obj(name,me)
    if bev: bevel(o,bev)
    return o
def prism(name, pts, x0, x1, bev=0):      # profil (y,z) extrude en x
    bm = bmesh.new()
    f = bm.faces.new([bm.verts.new((x0,y,z)) for y,z in pts])
    r = bmesh.ops.extrude_face_region(bm, geom=[f])
    bmesh.ops.translate(bm, vec=(x1-x0,0,0), verts=[v for v in r['geom'] if isinstance(v,bmesh.types.BMVert)])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new(name); bm.to_mesh(me); o=obj(name,me)
    if bev: bevel(o,bev)
    return o
def tube(name, pts, r, cyclic=False, res=6, smooth=.35):
    cu = bpy.data.curves.new(name,'CURVE'); cu.dimensions='3D'; cu.bevel_depth=r; cu.bevel_resolution=res; cu.use_fill_caps=True; cu.resolution_u=8
    # coins arrondis
    P=[Vector(p) for p in pts]; Q=[]
    n=len(P)
    for i,p in enumerate(P):
        if not cyclic and i in (0,n-1): Q.append(p); continue
        a,b=P[i-1],P[(i+1)%n]
        d=min((a-p).length,(b-p).length)*smooth; d=min(d,.022)
        s=p+(a-p).normalized()*d; e=p+(b-p).normalized()*d
        for k in range(7):
            t=k/6; Q.append(s*(1-t)**2+p*2*t*(1-t)+e*t*t)
    sp=cu.splines.new('POLY'); sp.points.add(len(Q)-1); sp.use_cyclic_u=cyclic
    for q,v in zip(sp.points,Q): q.co=(*v,1)
    o=obj(name,cu); active(o); bpy.ops.object.convert(target='MESH'); return bpy.context.object
def apply(o):
    active(o)
    for m in list(o.modifiers): bpy.ops.object.modifier_apply(modifier=m.name)
def bevel(o,w,seg=3):
    m=o.modifiers.new('b','BEVEL'); m.width=w; m.segments=seg; m.limit_method='ANGLE'; m.angle_limit=math.radians(35); apply(o)
def cut(o,*cs):
    for c in cs:
        m=o.modifiers.new('c','BOOLEAN'); m.object=c; m.operation='DIFFERENCE'; m.solver='EXACT'; apply(o)
        bpy.data.objects.remove(c)
def join(o,*os_):
    active(o)
    for x in os_: x.select_set(True)
    bpy.ops.object.join(); return o
def turn(o,M): o.data.transform(M); return o
# ---------- materiaux proceduraux (cuits ensuite) ----------
def mat(name, base, edge, rough, metal, edge_rough=.32, edge_metal=1, wear=.5, wood=False, rust=0):
    m=bpy.data.materials.new(name); m.use_nodes=True; nt=m.node_tree; N=nt.nodes; L=nt.links; N.clear()
    out=N.new('ShaderNodeOutputMaterial'); em=N.new('ShaderNodeEmission'); em.name='EM'; L.new(em.outputs[0],out.inputs[0])
    tc=N.new('ShaderNodeTexCoord'); P=tc.outputs['Object']
    def noise(s,d=6,r=.6,vec=P):
        n=N.new('ShaderNodeTexNoise'); n.inputs['Scale'].default_value=s; n.inputs['Detail'].default_value=d; n.inputs['Roughness'].default_value=r; L.new(vec,n.inputs['Vector']); return n.outputs[0]
    def ramp(v,a,b):
        n=N.new('ShaderNodeMapRange'); n.inputs[1].default_value=a; n.inputs[2].default_value=b; L.new(v,n.inputs[0]); return n.outputs[0]
    def math_(op,a,b):
        n=N.new('ShaderNodeMath'); n.operation=op; n.use_clamp=True
        for i,v in enumerate((a,b)):
            if isinstance(v,(int,float)): n.inputs[i].default_value=v
            else: L.new(v,n.inputs[i])
        return n.outputs[0]
    def mix(f,a,b):
        n=N.new('ShaderNodeMix'); n.data_type='RGBA'; L.new(f,n.inputs[0])
        for s,v in ((n.inputs[6],a),(n.inputs[7],b)):
            if isinstance(v,tuple): s.default_value=(*v,1)
            else: L.new(v,s)
        return n.outputs[2]
    g=lambda v:(v,v,v)
    # usure des aretes
    bv=N.new('ShaderNodeBevel'); bv.samples=8; bv.inputs[0].default_value=.0022
    ge=N.new('ShaderNodeNewGeometry'); dt=N.new('ShaderNodeVectorMath'); dt.operation='DOT_PRODUCT'
    L.new(bv.outputs[0],dt.inputs[0]); L.new(ge.outputs['Normal'],dt.inputs[1])
    e=ramp(dt.outputs['Value'],.995,.86)
    e=math_('MULTIPLY',e,ramp(noise(90),.38,.56))
    chips=ramp(noise(38,8,.72),.655-.05*wear,.675-.05*wear)
    w=math_('MAXIMUM',e,math_('MULTIPLY',chips,wear))
    if wood:
        mp=N.new('ShaderNodeMapping'); mp.inputs['Scale'].default_value=(1,.09,1); L.new(P,mp.inputs[0])
        gr=noise(150,8,.65,mp.outputs[0]); gr2=noise(34,4,.5,mp.outputs[0])
        col=mix(ramp(gr,.35,.65),base,tuple(c*.38 for c in base)); col=mix(ramp(gr2,.4,.7),col,tuple(c*.55 for c in base))
        ro=mix(ramp(gr,.3,.7),g(rough),g(rough+.16))
    else:
        col=mix(ramp(noise(16),.3,.7),base,tuple(c*1.7 for c in base)); ro=mix(ramp(noise(60),.3,.7),g(rough),g(min(1,rough+.18)))
    if rust:
        ru=math_('MULTIPLY',ramp(noise(24,8,.7),.56,.66),rust); col=mix(ru,col,(.17,.062,.022)); ro=mix(ru,ro,g(.85))
    col=mix(w,col,edge); ro=mix(w,ro,g(edge_rough)); me_=mix(w,g(metal),g(edge_metal))
    m['s']=0
    PASS[m.name]={'color':col,'rough':ro,'metal':me_}
    return m
PASS={}
M_paint=mat('peinture',(.012,.013,.015),(.30,.29,.28),.42,.35,wear=.55,rust=.35)
M_steel=mat('acier',(.085,.088,.095),(.42,.42,.43),.34,1,wear=.3,rust=.25)
M_mag=mat('chargeur',(.028,.027,.027),(.34,.31,.28),.45,.6,wear=.8,rust=.75)
M_wood=mat('bois',(.17,.062,.024),(.30,.15,.075),.46,0,edge_rough=.6,edge_metal=0,wear=.25,wood=True)
M_brass=mat('laiton',(.62,.38,.12),(.8,.56,.24),.25,1,wear=.2)
def emis(name,col,st):
    m=bpy.data.materials.new(name); m.use_nodes=True; p=m.node_tree.nodes['Principled BSDF']
    p.inputs['Base Color'].default_value=(*col,1); p.inputs['Emission Color'].default_value=(*col,1); p.inputs['Emission Strength'].default_value=st; return m
def setm(o,m): o.data.materials.clear(); o.data.materials.append(m); return o
CUL=.080; RECH='chargeur'; RACK=True; DOUILLE=True; R_DO=.0044; L_DO=.0085
exec(open(f'/home/claude/arme/armes_{VAR}.py').read())
for o in PT.values():
    o.data.shade_smooth(); o.data.set_sharp_from_angle(angle=math.radians(38))
# ---------- UV + cuisson des textures ----------
bpy.ops.object.select_all(action='DESELECT')
for o in PT.values(): o.select_set(True)
bpy.context.view_layer.objects.active=PT['corps']
for o in PT.values():
    while o.data.uv_layers: o.data.uv_layers.remove(o.data.uv_layers[0])
    o.data.uv_layers.new(name='UVMap')
bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT')
bpy.ops.uv.smart_project(angle_limit=math.radians(60),island_margin=.002); bpy.ops.object.mode_set(mode='OBJECT')
S.render.engine='CYCLES'; S.cycles.device='CPU'; S.cycles.samples=6; S.render.bake.margin=6; S.render.bake.use_clear=False
S.world=bpy.data.worlds.new('w'); IM={}
RES=2048
for ps in ('color','rough','metal'):
    fp=f'{OUT}/tex_{ps}.png'
    if VAR!='accessoires' and os.path.exists(fp):
        im=bpy.data.images.load(fp); im.colorspace_settings.name='sRGB' if ps=='color' else 'Non-Color'; IM[ps]=im; continue
    im=bpy.data.images.new(f'{VAR}_{ps}',RES,RES); im.colorspace_settings.name='sRGB' if ps=='color' else 'Non-Color'; IM[ps]=im
    for n,d in PASS.items():
        nt=bpy.data.materials[n].node_tree; nt.links.new(d[ps],nt.nodes['EM'].inputs[0])
        t=nt.nodes.get('BK') or nt.nodes.new('ShaderNodeTexImage'); t.name='BK'; t.image=im; nt.nodes.active=t
    for o in PT.values():
        active(o); bpy.ops.object.bake(type='EMIT')
    im.filepath_raw=f'{OUT}/tex_{ps}.png'; im.file_format='PNG'; im.save(); print('cuit',ps,flush=True)
# ORM
import numpy as np
r=np.array(IM['rough'].pixels[:]).reshape(-1,4); m=np.array(IM['metal'].pixels[:]).reshape(-1,4)
orm=np.ones_like(r); orm[:,1]=r[:,0]; orm[:,2]=m[:,0]
io=bpy.data.images.new(f'{VAR}_orm',RES,RES); io.colorspace_settings.name='Non-Color'; io.pixels=orm.ravel(); io.filepath_raw=f'{OUT}/tex_orm.png'; io.file_format='PNG'; io.save()
F=bpy.data.materials.new(N_MAT); F.use_nodes=True; nt=F.node_tree; p=nt.nodes['Principled BSDF']
t=nt.nodes.new('ShaderNodeTexImage'); t.image=IM['color']; nt.links.new(t.outputs[0],p.inputs['Base Color'])
t=nt.nodes.new('ShaderNodeTexImage'); t.image=io; sp=nt.nodes.new('ShaderNodeSeparateColor'); nt.links.new(t.outputs[0],sp.inputs[0]); nt.links.new(sp.outputs[1],p.inputs['Roughness']); nt.links.new(sp.outputs[2],p.inputs['Metallic'])
for o in PT.values(): setm(o,F)
# ---------- magie, flash, douille ----------
if VAR=='bois':
    gl=[[(0,-1),(0,1),(.7,.4),(0,0)],[(-.6,-1),(0,1),(.6,-1)],[(-.5,1),(.5,.3),(-.5,-.3),(.5,-1)],[(0,-1),(0,1)],[(-.6,.2),(0,1),(.6,.2),(0,-.6),(-.6,.2)],[(-.5,-1),(-.5,1),(.5,0),(-.5,-.2)]]
    ob=[]
    for i,g in enumerate(gl):
        pts=[]
        for (a,b),(c,d) in zip(g,g[1:]):
            for k in range(6):
                u=a+(c-a)*k/5; v=b+(d-b)*k/5; y=.052+i*.025+u*.0065; an=math.pi/2+.62+v*.27
                pts.append((math.cos(an)*(R+.0002),y,math.sin(an)*(R+.0002)))
        ob.append(tube(f'r{i}',pts,.0007,res=1,smooth=.01))
    o=join(ob[0],*ob[1:]); o.name='runes_magiques'; PT['runes_magiques']=setm(o,emis('rune_orange',(1,.28,.03),9))
bm=bmesh.new()
for i in range(8):
    a=i*math.pi/4; l=.055 if i%2==0 else .032
    d=Vector((math.cos(a),0,math.sin(a))); n=Vector((-d.z,0,d.x))*.007
    v=[bm.verts.new(c) for c in (Vector((0,-.004,0)),d*l*.4+n+Vector((0,.012,0)),d*l+Vector((0,.022,0)),d*l*.4-n+Vector((0,.012,0)))]; bm.faces.new(v)
bmesh.ops.create_cone(bm,segments=12,radius1=.011,radius2=.001,depth=.085,cap_ends=True,matrix=Matrix.Translation((0,.042,0))@Matrix.Rotation(-math.pi/2,4,'X'))
me=bpy.data.meshes.new('flash_tir'); bm.to_mesh(me); FL=setm(obj('flash_tir',me),emis('flash',(1,.55,.15),14)); FL.data.materials[0].use_backface_culling=False
DO=cyl('douille',R_DO,-L_DO,L_DO,seg=16); setm(DO,F); DO.data.uv_layers.new(name='UVMap')
bu=[l.uv.copy() for l in PT['balle'].data.uv_layers[0].data][:1][0]
for l in DO.data.uv_layers[0].data: l.uv=bu
DO.data.shade_smooth(); DO.data.set_sharp_from_angle(angle=.7)
# pivots au centre de chaque piece
def pivot(o,c):
    c=Vector(c); o.data.transform(Matrix.Translation(-c)); o.location=c
for n,o in PT.items():
    bb=[Vector(b) for b in o.bound_box]; c=sum(bb,Vector())/8
    if n=='detente': c=Vector(P_DET)
    if n=='ressort': c=Vector(P_RES)
    pivot(o,c)
FL.location=P_FL; DO.location=P_DO
root=bpy.data.objects.new(N_ROOT,None); C.objects.link(root); root.empty_display_size=.05
for o in [*PT.values(),FL,DO]: o.parent=root
PT['balle'].parent=PT['chargeur']; PT['balle'].location-=PT['chargeur'].location
def empty(n,loc,q=None):
    e=bpy.data.objects.new(n,None); C.objects.link(e); e.empty_display_size=.02; e.location=loc; e.parent=root; e.rotation_mode='QUATERNION'
    if q: e.rotation_quaternion=q
    return e
empty('attache_silencieux',A_SIL); empty('attache_viseur',A_VIS); empty('attache_poignee',A_POI)
def Q(x,y,z): return Matrix((x,y,z)).transposed().to_quaternion()   # images des axes locaux
ID=Q((1,0,0),(0,1,0),(0,0,1)); Q_SH=Q((0,0,1),(1,0,0),(0,1,0)); Q_MAG=Q((0,1,0),(0,0,1),(1,0,0)); Q_CUL=Q((0,-1,0),(0,0,1),(-1,0,0))
HR=eval(S_HR)
HL=eval(S_HL)
MG=empty('main_gauche',*HL); MD=empty('main_droite',*HR)
def hand(e,f,loc,q):
    e.location=loc; e.keyframe_insert('location',frame=f); q=q.copy()
    if q.dot(e.rotation_quaternion)<0: q.negate()
    e.rotation_quaternion=q; e.keyframe_insert('rotation_quaternion',frame=f)
ALL={**PT,'main_gauche':MG,'main_droite':MD,'flash_tir':FL,'douille':DO,'root':root}
REST={n:(o.location.copy(),(o.rotation_quaternion if o.rotation_mode=='QUATERNION' else o.rotation_euler).copy(),o.scale.copy()) for n,o in ALL.items()}
# ---------- animations ----------
def reset():
    for n,o in ALL.items(): 
        o.location,o.scale=REST[n][0].copy(),REST[n][2].copy()
        if o.rotation_mode=='QUATERNION': o.rotation_quaternion=REST[n][1].copy()
        else: o.rotation_euler=REST[n][1].copy()
def key(n,f,dl=(0,0,0),rot=None,sc=None,interp='BEZIER'):
    o=ALL[n]; o.location=REST[n][0]+Vector(dl); o.keyframe_insert('location',frame=f)
    if rot is not None: o.rotation_euler=[math.radians(a) for a in rot]; o.keyframe_insert('rotation_euler',frame=f)
    if sc is not None: o.scale=(sc,)*3; o.keyframe_insert('scale',frame=f)
def fcs(a):
    for l in a.layers:
        for s in l.strips:
            for cb in s.channelbags: yield from cb.fcurves
def push(name,linear=()):
    for n,o in ALL.items():
        ad=o.animation_data
        if not ad or not ad.action: continue
        a=ad.action; a.name=f'{name}_{n}'; slot=ad.action_slot
        for fc in fcs(a):
            for k in fc.keyframe_points: k.interpolation='CONSTANT' if n=='flash_tir' else 'LINEAR' if n in linear else 'BEZIER'; 
        t=ad.nla_tracks.new(); t.name=name; st=t.strips.new(name,int(a.frame_range[0]),a); st.action_slot=slot; ad.action=None; t.mute=True
    reset()
H=.001
def hide(end):
    key('flash_tir',0,sc=H); key('flash_tir',end,sc=H); key('douille',0,sc=H); key('douille',end,sc=H)
# assemblage : chaque piece arrive a son tour
order=ORDER
order=[x for x in order if x[0] in PT]; f=12
for n,d,ro in order:
    sc=H if n=='runes_magiques' else None
    key(n,0,d,(0,ro,0),sc); key(n,f,d,(0,ro,0),sc); key(n,f+12,(0,0,0),(0,0,0),1 if sc else None); f+=6
END=f+12
key('culasse',END); key('culasse',END+5,(0,-CUL,0)); key('culasse',END+8); LEN_A=END+20
for n in ('root',): key(n,0); key(n,END+8); key(n,END+10,(0,.004,0)); key(n,LEN_A)
hide(LEN_A); push('assemblage')
# tir : 1 coup, bouclable en automatique (~0,17 s)
if 'anim_tir' in globals():
    anim_tir()
else:
    key('root',0,rot=(0,0,0)); key('root',1,(0,-.010,.0015),rot=(1.3,0,0)); key('root',4,rot=(0,0,0))
    key('culasse',0); key('culasse',2,(0,-CUL,0)); key('culasse',4)
    key('ressort',0,sc=1); 
    for fr,s in ((0,1),(2,.25),(4,1)):
        PT['ressort'].scale=(1,s,1); PT['ressort'].keyframe_insert('scale',frame=fr)
    key('detente',0,rot=(-14,0,0)); key('detente',4,rot=(-14,0,0))
    key('flash_tir',0,sc=1,rot=(0,0,0)); key('flash_tir',1,sc=.6,rot=(0,25,0)); key('flash_tir',2,sc=H,rot=(0,25,0)); key('flash_tir',4,sc=H,rot=(0,0,0))
    if DOUILLE:
        key('douille',0,sc=H,rot=(0,0,0)); key('douille',1,(.01,0,0),sc=1,rot=(0,0,20)); key('douille',3,(.13,-.03,.05),sc=1,rot=(80,0,200)); key('douille',4,(.17,-.05,.04),sc=H,rot=(120,0,280))
    else:
        key('douille',0,sc=H); key('douille',4,sc=H); key('chargeur',0,rot=(0,0,0)); key('chargeur',4,rot=(0,60,0))
push('tir',linear=('culasse','ressort','douille'))
# recharges : chargeur vide -> poche, chargeur plein, arme vers le ciel, culasse claquee a droite
MR=Vector(P_MR); QM=eval(S_QM); DM=Vector(D_MAG)      # prise de la main sur le chargeur
def recharge(nom,combat):
    X=30 if combat else 0       # temps du cri, arme levee
    k=lambda f,dl,r: key('root',f,dl,rot=r)
    z=(0,0,0); incl=(8,22,0); ciel=(58,6,8)
    k(0,z,z); k(10,(0,-.01,.01),incl); k(50,(0,-.01,.01),incl); k(53,(.006,-.01,.006),(7,18,0)); k(56,(0,-.01,.01),incl); k(68,(.0,.03,.04),ciel)
    if combat:
        for q in range(X//3): k(72+q*3,(.003*(-1)**q,.03,.055+.004*(q%2)),(62+1.5*(-1)**q,6,8+1.2*(-1)**q))
    k(76+X,(0,.03,.04),ciel); k(80+X,(0,.018,.035),(55,6,8)); k(83+X,(0,.036,.044),(61,6,8)); k(87+X,(0,.03,.04),ciel); L=100+X; k(L,z,z)
    seq=[(0,z,1),(14,z,1),(20,tuple(DM*.10),1),(33,(-.16,-.20,-.34),1),(34,(-.16,-.20,-.34),H),(37,(-.14,-.16,-.34),H),(38,(-.14,-.16,-.34),1),(47,tuple(DM*.105),1),(52,tuple(DM*.012),1),(54,z,1),(L,z,1)]
    if RECH=='barillet': seq=[(0,z,1),(14,z,1),(20,SORTI,1),(47,SORTI,1),(54,z,1),(L,z,1)]
    for f,d,sc in seq: key('chargeur',f,d,rot=z,sc=sc)
    for f,sc in (((0,1),(25,1),(26,H),(38,H),(40,1),(L,1)) if RECH=='barillet' else ((0,H),(34,H),(37,1),(L,1))): key('balle',f,sc=sc)
    hand(MG,0,*HL); hand(MG,5,*HL); hand(MG,13,MR,QM)
    for f,d,sc in seq[1:-1]: hand(MG,f,MR+Vector(d),QM)
    hand(MG,57,MR,QM); hand(MG,67,*HL); hand(MG,L,*HL)
    cu=Vector(P_CU)
    if RACK:
        hand(MD,0,*HR); hand(MD,66+X,*HR); hand(MD,74+X,cu+Vector((.004,.004,0)),Q_CUL); hand(MD,76+X,cu,Q_CUL); hand(MD,81+X,cu+Vector((0,-CUL,0)),Q_CUL); hand(MD,83+X,cu+Vector((.03,-CUL-.005,-.01)),Q_CUL); hand(MD,93+X,*HR); hand(MD,L,*HR)
    else:
        hand(MD,0,*HR); hand(MD,L,*HR)
    for f,d in (((0,0),(76+X,0),(81+X,-CUL),(82+X,-CUL),(84+X,0),(L,0)) if RACK else ((0,0),(L,0)) if RECH=='barillet' else ((0,0),(2,-CUL),(80+X,-CUL),(83+X,0),(L,0))): key('culasse',f,(0,d,0))
    for f,q in ((0,1),(76+X,1),(81+X,.25),(82+X,.25),(84+X,1),(L,1)):
        PT['ressort'].scale=(1,q,1); PT['ressort'].keyframe_insert('scale',frame=f)
    hide(L); push(nom)
if 'anim_recharge' in globals():
    anim_recharge('recharge_speciale',False); anim_recharge('recharge_combat',True)
else:
    recharge('recharge_speciale',False); recharge('recharge_combat',True)
if 'anim_extra' in globals(): anim_extra()
reset(); FL.scale=DO.scale=(H,)*3
S['len']=[LEN_A,4,100,130]
tri=0
for o in [*PT.values(),FL,DO]: o.data.calc_loop_triangles(); tri+=len(o.data.loop_triangles)
print('TRI',tri,'PIECES',len(PT),'LEN',LEN_A)
for im in bpy.data.images:
    if im.has_data and im.filepath_raw: im.pack()
bpy.ops.wm.save_as_mainfile(filepath=f'{OUT}/arme.blend')
for o in ALL.values():
    for t in (o.animation_data.nla_tracks if o.animation_data else []): t.mute=False
bpy.ops.object.select_all(action='SELECT')
bpy.ops.export_scene.gltf(filepath=f'{OUT}/{N_FILE}.glb',export_format='GLB',export_animations=True,export_animation_mode='NLA_TRACKS',export_image_format='JPEG',export_jpeg_quality=90,export_yup=True,export_apply=False)
