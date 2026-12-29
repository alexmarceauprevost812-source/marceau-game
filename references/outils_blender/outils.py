import bpy, bmesh, math, sys, os
from mathutils import Vector, Matrix
VAR=globals().get('VAR') or sys.argv[-1]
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
