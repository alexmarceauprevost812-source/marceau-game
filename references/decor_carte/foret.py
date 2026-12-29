import bpy,bmesh,math,random
from mathutils import Vector
bpy.ops.wm.read_factory_settings(use_empty=True); S=bpy.context.scene
V0,V1=0.0,384/1024; B0,B1=386/1024,638/1024; G0,G1=642/1024,1.0          # regions de l'atlas (v depuis le haut)
def fini(n,bm):
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces); me=bpy.data.meshes.new(n); bm.to_mesh(me); o=bpy.data.objects.new(n,me); S.collection.objects.link(o)
    for p in me.polygons: p.use_smooth=True
    return o
def sapin(nom,H,R,etages,graine,maigre=1.0):
    random.seed(graine); bm=bmesh.new(); uv=bm.loops.layers.uv.new('UVMap'); SEG=8
    def bande(ra,rb,tu,v0,v1,dec=0.0):
        n=len(ra)
        for i in range(n):
            j=(i+1)%n; f=bm.faces.new((ra[i],ra[j],rb[j],rb[i]))
            for l,(k,v) in zip(f.loops,((i,v0),(i+1,v0),(i+1,v1),(i,v1))): l[uv].uv=(dec+tu*k/n,1-v)
    def anneau(r,z,seg=SEG,rot=0.0,var=0.0,cx=0.0,cy=0.0):
        return [bm.verts.new((cx+math.cos(rot+2*math.pi*i/seg)*r*(1+random.uniform(-var,var)),cy+math.sin(rot+2*math.pi*i/seg)*r*(1+random.uniform(-var,var)),z+random.uniform(-var,var)*.5)) for i in range(seg)]
    # tronc
    t0=anneau(.17*maigre+.05,0,6); t1=anneau(.035,H*.93,6); bande(t0,t1,1.0,B0,B1)
    bas=H*.16; pas=(H-bas)/etages
    for e in range(etages):
        t=e/(etages-1); z=bas+(H-bas-pas*.6)*t; r=R*(1-t)**.85+.22; rot=random.uniform(0,6.28); lon=pas*random.uniform(2.1,2.5)
        cx,cy=random.uniform(-.05,.05)*R,random.uniform(-.05,.05)*R
        a=anneau(r*.06,z+lon*.52,rot=rot,cx=cx,cy=cy); m=anneau(r*.72,z+lon*.26,rot=rot,var=.06,cx=cx,cy=cy); b=anneau(r,z-lon*.20*(1.2-t),rot=rot,var=.14,cx=cx,cy=cy)
        tu=2.0 if r>R*.55 else 1.0; d=random.random()
        bande(a,m,tu,V0+.004,V0+(V1-V0)*.42,d); bande(m,b,tu,V0+(V1-V0)*.42,V1-.004,d)
    # fleche du haut
    a=anneau(.01,H,5); b=anneau(.20,H-pas*1.5,5,var=.1); bande(a,b,1.0,V0+.004,V0+(V1-V0)*.8,random.random())
    return fini(nom,bm)
def touffe(nom,larg,haut,plans=3):
    bm=bmesh.new(); uv=bm.loops.layers.uv.new('UVMap')
    for k in range(plans):
        a=k*math.pi/plans+.3; dx,dy=math.cos(a)*larg/2,math.sin(a)*larg/2; u0=.02+.32*k; u1=u0+.32
        vs=[bm.verts.new(p) for p in ((-dx,-dy,0),(dx,dy,0),(dx*1.15,dy*1.15,haut),(-dx*1.15,-dy*1.15,haut))]; f=bm.faces.new(vs)
        for l,(u,v) in zip(f.loops,((u0,G1-.002),(u1,G1-.002),(u1,G0),(u0,G0))): l[uv].uv=(u,1-v)
    return fini(nom,bm)
def roche(nom,taille,graine):
    random.seed(graine); bm=bmesh.new(); bmesh.ops.create_icosphere(bm,subdivisions=2,radius=1)
    ax=[Vector((random.uniform(-1,1),random.uniform(-1,1),random.uniform(-1,1))).normalized() for _ in range(7)]
    for v in bm.verts:
        d=v.co.normalized(); k=1+sum(.16*math.copysign(abs(d.dot(a))**3,d.dot(a)) for a in ax)+random.uniform(-.05,.05)
        v.co=Vector((d.x*k*taille[0],d.y*k*taille[1],max(-.25*taille[2],d.z*k*taille[2])+.2*taille[2]))
    uv=bm.loops.layers.uv.new('UVMap')
    for f in bm.faces:
        for l in f.loops: l[uv].uv=(l.vert.co.x*.4+l.vert.co.z*.2,l.vert.co.y*.4+l.vert.co.z*.2)
    return fini(nom,bm)
sapin('sapin_a',8.6,2.3,10,1); sapin('sapin_b',10.8,2.0,13,2,1.1); sapin('sapin_c',5.6,1.7,8,3,.8); sapin('sapin_d',7.4,2.7,9,4)
touffe('touffe_herbe',.5,.26); touffe('touffe_haute',.6,.5)
roche('roche_a',(1.1,.8,.6),5); roche('roche_b',(.6,.75,.45),6); roche('roche_c',(2.2,1.7,1.5),7)
x=0
for o in S.objects: o.location=(x,0,0); x+=5; print(o.name,len(o.data.polygons)*2,'tri')
bpy.ops.object.select_all(action='SELECT'); bpy.ops.export_scene.gltf(filepath='/home/claude/decor/foret/foret.glb',export_format='GLB',export_materials='NONE'); print('FORET OK')
