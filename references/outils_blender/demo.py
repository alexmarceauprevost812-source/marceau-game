import sys,math,bpy,bmesh
VAR,ANIM,RNG,VIEW,ACCS,OUTD=sys.argv[1:7]; STEP=int(sys.argv[7]) if len(sys.argv)>7 else 1
src=open('/home/claude/arme/render.py').read(); src=src[:src.index("d=f'/home")].replace("VAR,MODE=sys.argv[-2:]","")
src=src.replace("/{VAR}/arme.blend","/{VAR}/fps.blend") if VIEW=='fps' else src
exec(src)
from mathutils import Matrix
S.cycles.samples=10; S.render.film_transparent=VIEW=='fps'; S.render.resolution_x,S.render.resolution_y=854,480
def M(n,c,r,s=None):
    m=bpy.data.materials.new(n); m.use_nodes=True; nt=m.node_tree; p=nt.nodes['Principled BSDF']; p.inputs['Roughness'].default_value=r
    t=nt.nodes.new('ShaderNodeTexNoise'); t.inputs['Scale'].default_value=s or 60; t.inputs['Detail'].default_value=6
    mx=nt.nodes.new('ShaderNodeMix'); mx.data_type='RGBA'; mx.inputs[6].default_value=(*[k*.6 for k in c],1); mx.inputs[7].default_value=(*[k*1.25 for k in c],1)
    nt.links.new(t.outputs[0],mx.inputs[0]); nt.links.new(mx.outputs[2],p.inputs['Base Color'])
    b=nt.nodes.new('ShaderNodeBump'); b.inputs['Strength'].default_value=.6; b.inputs['Distance'].default_value=.002; nt.links.new(t.outputs[0],b.inputs['Height']); nt.links.new(b.outputs[0],p.inputs['Normal']); return m
GL,SL,ST=M('gant',(.23,.155,.08),.85,45),M('manche',(.05,.058,.034),.95,60),M('sangle',(.012,.012,.012),.6)
def blob(name,chains,vox,mat,sm=6):
    bm=bmesh.new()
    for ch in chains:
        for (p,r),(q,s) in zip(ch,ch[1:]):
            p,q=Vector(p),Vector(q); n=max(2,int((q-p).length/(min(r,s)*.35)))
            for i in range(n+1):
                t=i/n; bmesh.ops.create_icosphere(bm,subdivisions=2,radius=r+(s-r)*t,matrix=Matrix.Translation(p.lerp(q,t)))
    me=bpy.data.meshes.new(name); bm.to_mesh(me); o=bpy.data.objects.new(name,me); S.collection.objects.link(o)
    m=o.modifiers.new('r','REMESH'); m.mode='VOXEL'; m.voxel_size=vox; m.use_smooth_shade=True
    m=o.modifiers.new('s','SMOOTH'); m.iterations=sm; m.factor=.5; o.data.materials.append(mat); return o
def main(e,mx):
    ch=[]
    for i,z in enumerate((.031,.011,-.009,-.028)):
        k=(1,1.05,1,.88)[i]; r=.0092*k
        ch.append([((.030,-.012,z),r*1.1),((.029,.014,z*1.02),r*1.08),((.012,.0285*k,z),r),((-.012,.0275*k,z),r*.96),((-.0255,.011,z),r*.9),((-.0225,-.006,z),r*.82)])
    for z in (.026,.008,-.010,-.026): ch.append([((.030,-.012,z),.0112),((.026,-.040,z*.85),.0125),((.024,-.062,z*.6),.0135)])
    ch.append([((.022,-.050,.018),.0135),((.006,-.044,.036),.0115),((-.014,-.032,.040),.0100),((-.027,-.014,.037),.0088)])
    f=lambda c:[[((mx*p[0],p[1],p[2]),r) for p,r in l] for l in c]
    d=Vector((.004,-.72,-.68)).normalized(); w=Vector((.024,-.058,-.004))
    at=lambda t:tuple(w+d*t)
    os_=[blob('gant',f(ch),.0016,GL),blob('poignet',f([[(at(0),.024),(at(.05),.027)]]),.003,GL),blob('sangle',f([[(at(.026),.0285),(at(.036),.0290)]]),.003,ST,2),blob('manche',f([[(at(.050),.034),(at(.075),.0375),(at(.75),.062)]]),.005,SL)]
    # jointures renforcees
    os_.append(blob('coque',f([[((.0385,.001,.031),.0075),((.0395,.001,-.028),.0070)]]),.0016,ST,4))
    for o in os_: o.parent=e; 
O=bpy.data.objects

ACC=[a for a in ACCS.split('+') if a and a!='-']
if ACC:
    with bpy.data.libraries.load('/home/claude/arme/accessoires/arme.blend') as (a,b): b.objects=list(a.objects)
    names={o.name for o in b.objects}
    slot={'s':'attache_silencieux','v':'attache_viseur','p':'attache_poignee'}
    for i,a in enumerate(ACC):
        o=O[a]
        S.collection.objects.link(o)
        for c in o.children: S.collection.objects.link(c)
        o.parent=O[slot[a[0]]]; 
        tr=o.animation_data.nla_tracks[0]; tr.mute=False
        if ANIM=='montage': tr.strips[0].frame_start_ui=10+i*22; tr.strips[0].extrapolation='HOLD'
        else: tr.mute=True; o.location=(0,0,0); o.rotation_euler=(0,0,0)
        if a.startswith('poignee') and 'poignee_avant' in O:
            O['poignee_avant'].hide_render=True
    if 'silencieux' in ACC: O['flash_tir'].hide_render=True
    if any(a[0]=='v' for a in ACC): pass
for o in S.objects:
    if o.animation_data and o.name not in ACC:
        for t in o.animation_data.nla_tracks: t.mute=t.name!=ANIM
if VIEW=='fps':
    c=cam.data; c.type='PERSP'; c.lens=20; c.clip_start=.02; cam.location=(-.135,-.36,.185); look(cam,(-.06,.75,-.01))
    w.node_tree.nodes['Background'].inputs[0].default_value=(.10,.115,.14,1)
    light((-.5,-.6,.9),(0,.1,0),9,.7)
elif VIEW=='objet':
    c=cam.data; c.type='PERSP'; c.lens=42; cam.location=(.62,-.36,.36); look(cam,(-.01,.17,-.02))
elif VIEW=='assemblage':
    c=cam.data; c.type='PERSP'; c.lens=36; cam.location=(.86,-.25,.46); look(cam,(-.06,.09,-.03))
import os; os.makedirs(OUTD,exist_ok=True)
if ',' in RNG: fr=[int(x) for x in RNG.split(',') if x]
else: a,b_=map(int,RNG.split('-')); fr=range(a,b_+1,STEP)
for f in fr:
    S.frame_set(f); S.render.filepath=f'{OUTD}/{f:04d}.png'
    if os.path.exists(S.render.filepath): continue
    bpy.ops.render.render(write_still=True)
