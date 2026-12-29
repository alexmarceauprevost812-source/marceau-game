VAR='elite'
exec(open('/home/claude/arme/outils.py').read())
M_tac=mat('tactique',(.016,.017,.018),(.20,.20,.20),.5,.4,wear=.3)
M_poly=mat('polymere',(.022,.021,.019),(.07,.065,.06),.72,0,edge_metal=0,edge_rough=.6,wear=.2)
M_white=mat('blanc2040',(.33,.35,.37),(.25,.26,.28),.35,.1,wear=.25)
def lens(n,c,a):
    m=emis(n,c,.25); p=m.node_tree.nodes['Principled BSDF']; p.inputs['Alpha'].default_value=a; p.inputs['Roughness'].default_value=.04; m.surface_render_method='BLENDED'; return m
L_red,L_gr,L_cy=lens('lentille_rouge',(.5,.05,.03),.22),lens('lentille_verte',(.05,.75,.18),.45),lens('lentille_cyan',(.05,.55,.75),.14)
G_red,G_cy=emis('point_rouge',(1,.02,.01),14),emis('reticule_cyan',(.05,.85,1),9)
R=.0195; A={}; X={}
def selle(y0,y1,h,w=.011):   # pince qui epouse le dessus du tube
    o=box('selle',(-w,y0,-.0045),(w,y1,h)); cut(o,cyl('t',R-.0002,y0-.1,y1+.1,z=-R)); return o
def grp(n,o,m,*ex): A[n]=setm(o,m); X[n]=ex

XR=lambda x,y,z:Matrix.Translation((x,y,z))@Matrix.Rotation(-math.pi/2,4,'Z')
def bx(n,x0,x1,y0,y1,z0,z1,bev=0): return box(n,(min(x0,x1),y0,z0),(max(x0,x1),y1,z1),bev)
def simple(n,col,met,ro):
    m=bpy.data.materials.new(n); m.use_nodes=True; p=m.node_tree.nodes['Principled BSDF']; p.inputs['Base Color'].default_value=(*col,1); p.inputs['Metallic'].default_value=met; p.inputs['Roughness'].default_value=ro; return m
OR=simple('or_elite',(.83,.52,.14),1,.28); CA=simple('caoutchouc',(.012,.012,.012),0,.85); L_am=lens('lentille_ambre',(.95,.38,.05),.5)
M_or=mat('laiton_elite',(.70,.42,.10),(.9,.66,.30),.28,1,wear=.2)
# 1. canon lourd (se pose sur attache_silencieux)
o=cyl('canon_lourd',.0135,-.030,.094); cut(o,cyl('s',.0080,-.04,.002),cyl('a',.0052,-.01,.11,seg=24))
for i in range(6): cut(o,turn(bx('f',.0112,.03,.004,.082,-.0024,.0024),Matrix.Rotation(i*math.pi/3,4,'Y')))
fr=cyl('frein',.0168,.092,.140); cut(fr,cyl('a',.0056,.08,.15,seg=24))
for y0 in (.100,.112,.124): cut(fr,bx('p',-.03,.03,y0,y0+.007,-.0062,.0062))
join(o,fr); bevel(o,.0008,2)
grp('canon_lourd',o,M_tac,setm(cyl('bague',.0142,-.030,-.022),OR),setm(cyl('bague2',.0174,.092,.096),OR))
# 2. detente rapide (origine = pivot de la detente)
o=prism('detente_rapide',[(-.006,0),(.004,0),(.0046,-.014),(.0072,-.030),(.0030,-.0315),(-.0012,-.017)],-.0036,.0036,.0010)
for y,z in ((.0014,-.0085),(.0030,-.0205)): cut(o,turn(cyl('h',.0019,-.01,.01,seg=16),XR(0,y,z)))
grp('detente_rapide',o,M_or)
# 3. lunette de precision (attache_viseur)
Z=.040
ob=cyl('ob',.0240,.125,.215,z=Z); cut(ob,cyl('t',.0218,.150,.23,z=Z)); oc=cyl('oc',.0185,-.130,-.085,z=Z); cut(oc,cyl('t',.0160,-.14,-.124,z=Z))
o=cyl('lunette_precision',.0135,-.086,.096,z=Z); join(o,cyl('cone',.0135,.095,.126,z=Z,r2=.0240),ob,oc,cyl('g',.0202,-.128,-.112,z=Z),cyl('bloc',.0160,-.012,.022,z=Z))
for M in (Matrix.Translation((0,.005,Z+.014)),Matrix.Translation((.014,.005,Z))@Matrix.Rotation(math.pi/2,4,'Y'),Matrix.Translation((-.014,.005,Z))@Matrix.Rotation(-math.pi/2,4,'Y')):
    join(o,turn(cyl('v',.0098,0,.015,seg=28),M@Matrix.Rotation(math.pi/2,4,'X')))
for y in (-.050,.052): join(o,cyl('an',.0162,y-.007,y+.007,z=Z),selle(y-.009,y+.009,Z-.011,.009))
bevel(o,.0009,2)
grp('lunette_precision',o,M_tac,setm(cyl('lentille',.0219,.1505,.1518,z=Z),L_am),setm(cyl('lentille2',.0161,-.1250,-.1238,z=Z),L_am),setm(cyl('bague',.0246,.126,.131,z=Z),OR),setm(cyl('bague2',.0190,-.090,-.086,z=Z),OR))
# 4. crosse renforcee (origine = arriere du tube, au centre)
o=prism('crosse_renforcee',[(-.016,.016),(-.150,.020),(-.250,.020),(-.262,.012),(-.262,-.110),(-.250,-.118),(-.215,-.118),(-.120,-.050),(-.016,-.030)],-.0125,.0125)
cut(o,prism('t',[(-.160,-.004),(-.238,-.004),(-.238,-.090),(-.205,-.090),(-.160,-.045)],-.05,.05)); bevel(o,.0045,3)
join(o,cyl('col',R+.0036,-.024,.014),bx('joue',-.0105,.0105,-.215,-.095,.018,.033,.004))
grp('crosse_renforcee',o,M_poly,setm(bx('plaque',-.0138,.0138,-.276,-.262,-.118,.020,.004),CA),setm(turn(cyl('boulon',.0042,-.0135,.0135,seg=16),XR(0,-.060,-.006)),OR),setm(turn(cyl('boulon2',.0042,-.0135,.0135,seg=16),XR(0,-.110,-.012)),OR),setm(cyl('bague',R+.0042,.008,.014),OR))
CELL={'canon_lourd':(0,0,.42),'detente_rapide':(.44,0,.14),'lunette_precision':(0,.44,.55),'crosse_renforcee':(.56,.30,.44)}
for n,o in A.items():
    for q in (o,*X[n]): q.data.shade_smooth(); q.data.set_sharp_from_angle(angle=math.radians(38))
    while o.data.uv_layers: o.data.uv_layers.remove(o.data.uv_layers[0])
    o.data.uv_layers.new(name='UVMap'); active(o); bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.smart_project(angle_limit=math.radians(60),island_margin=.006); bpy.ops.object.mode_set(mode='OBJECT')
    cx,cy,cs=CELL[n]
    for l in o.data.uv_layers[0].data: l.uv=(cx+l.uv.x*cs,cy+l.uv.y*cs)
# cuisson : on reprend le bloc de build.py
b=open('/home/claude/arme/build.py').read(); b=b[b.index("S.render.engine='CYCLES'"):b.index("# ---------- magie")]
PT=A; RES=2048
# chaque piece seule pour que les objets superposes ne se genent pas
exec(b.replace("'mitraillette_1940'","'ameliorations_elite'"))
POSE={'canon_lourd':((0,.16,0),(0,540,0)),'detente_rapide':((0,0,-.10),(0,0,0)),'lunette_precision':((0,-.02,.14),(0,0,0)),'crosse_renforcee':((0,-.20,0),(0,0,0))}
for n,o in A.items():
    for q in X[n]: q.parent=o; q.name=f'{n}_{q.name.split(".")[0]}'
    d,r=POSE[n]
    mid=[c*.12 for c in d]
    for f,l,ro in ((0,d,r),(10,mid,r if n!='canon_lourd' else (0,540,0)),(20,(0,0,0),(0,0,0)),(24,(0,0,0),(0,0,0))):
        o.location=l; o.rotation_euler=[math.radians(a) for a in ro]; o.keyframe_insert('location',frame=f); o.keyframe_insert('rotation_euler',frame=f)
    ad=o.animation_data; a=ad.action; sl=ad.action_slot; t=ad.nla_tracks.new(); t.name='poser_'+n; st=t.strips.new(t.name,0,a); st.action_slot=sl; ad.action=None; t.mute=True
for im in bpy.data.images:
    if im.has_data and im.filepath_raw: im.pack()
bpy.ops.wm.save_as_mainfile(filepath=OUT+'/arme.blend')
for o in A.values(): o.animation_data.nla_tracks[0].mute=False
bpy.ops.object.select_all(action='SELECT')
bpy.ops.export_scene.gltf(filepath=OUT+'/ameliorations_elite.glb',export_format='GLB',export_animations=True,export_animation_mode='NLA_TRACKS',export_image_format='JPEG',export_jpeg_quality=90)
print('ACC OK')
