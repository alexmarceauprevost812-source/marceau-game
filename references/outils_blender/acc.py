VAR='accessoires'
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
# silencieux (forme exterieure seulement)
o=cyl('silencieux',.0165,-.030,.150); cut(o,cyl('a',.0080,-.04,.002),cyl('b',.0058,.135,.16))
for y in (.012,.030,.048,.066,.084,.102): 
    r=cyl('r',.03,y,y+.004); cut(r,cyl('i',.0153,y-.01,y+.01)); cut(o,r)
join(o,cyl('c',.0178,-.030,-.008)); cut(o,cyl('a',.0080,-.04,.002)); bevel(o,.0009,2); grp('silencieux',o,M_tac)
# point rouge
Z=.034
o=cyl('viseur_point_rouge',.0165,-.026,.026,z=Z); cut(o,cyl('t',.0142,-.04,.04,z=Z)); join(o,selle(-.017,.017,Z-.0150),cyl('m',.004,-.005,.005,x=.0,z=Z+.0185,seg=24))
join(o,turn(cyl('t',.0062,0,.010,seg=28),Matrix.Translation((.015,0,Z))@Matrix.Rotation(-math.pi/2,4,'Z'))); bevel(o,.0009,2)
l=setm(cyl('lentille',.0143,.0185,.0190,z=Z),L_red); d=setm(cyl('point',.0009,.0175,.0180,z=Z,seg=16),G_red); grp('viseur_point_rouge',o,M_tac,l,d)
# lunette a lentilles vertes
Z=.036
fb=cyl('b',.0200,.070,.112,z=Z); cut(fb,cyl('t1',.0178,.104,.13,z=Z)); fc=cyl('c',.0172,-.105,-.070,z=Z); cut(fc,cyl('t2',.0148,-.12,-.099,z=Z))
o=cyl('viseur_lunette',.0125,-.075,.075,z=Z); join(o,cyl('a',.0125,.045,.070,z=Z,r2=.0200),fb,fc)
join(o,cyl('v0',.0105,-.012,.012,z=Z)); 
for M in (Matrix.Translation((0,0,Z+.010)),Matrix.Translation((.010,0,Z))@Matrix.Rotation(math.pi/2,4,'Y')): join(o,turn(cyl('v',.0085,0,.013,seg=28),M@Matrix.Rotation(math.pi/2,4,'X')))
for y in (-.040,.030): 
    join(o,cyl('an',.0152,y-.006,y+.006,z=Z),selle(y-.008,y+.008,Z-.010,.008))
bevel(o,.0009,2)
l=setm(cyl('lentille',.0180,.1035,.1048,z=Z),L_gr); l2=setm(cyl('lentille2',.0150,-.0998,-.0985,z=Z),L_gr); grp('viseur_lunette',o,M_tac,l,l2)
# holographique 2040
zc=.0355
def ovale(nm,ax,az,y0,y1,z,n=2.5,seg=72):   # superellipse : coins tres arrondis
    bm=bmesh.new(); sg=lambda v:math.copysign(abs(v)**(2/n),v)
    f=bm.faces.new([bm.verts.new((ax*sg(math.cos(t*2*math.pi/seg)),y0,z+az*sg(math.sin(t*2*math.pi/seg)))) for t in range(seg)])
    r=bmesh.ops.extrude_face_region(bm,geom=[f]); bmesh.ops.translate(bm,vec=(0,y1-y0,0),verts=[v for v in r['geom'] if isinstance(v,bmesh.types.BMVert)])
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces); me=bpy.data.meshes.new(nm); bm.to_mesh(me); return obj(nm,me)
o=ovale('viseur_holo_2040',.0215,.0205,-.011,.011,zc); cut(o,ovale('t',.0172,.0162,-.03,.03,zc)); bevel(o,.0021,5)
q=ovale('base',.0150,.034,0,.0125,0,n=2.3); turn(q,Matrix.Translation((0,-.006,.0045))@Matrix.Rotation(math.pi/2,4,'X')@Matrix.Diagonal((1,1,1,1)))
bevel(q,.0040,6); join(o,q,selle(-.030,.018,.0075,.009))
p=setm(ovale('vitre',.0174,.0164,.0035,.0043,zc),L_cy); z=zc
rt=[tube('ret',[(math.cos(a*math.pi/20)*.0085,.0025,z+math.sin(a*math.pi/20)*.0085) for a in range(40)],.00035,cyclic=True,res=1,smooth=.01),cyl('pt',.0008,.002,.003,z=z,seg=12),
 tube('halo',[(math.copysign(abs(math.cos(t*math.pi/36))**.8,math.cos(t*math.pi/36))*.0193,-.0111,z+math.copysign(abs(math.sin(t*math.pi/36))**.8,math.sin(t*math.pi/36))*.0183) for t in range(72)],.0006,cyclic=True,res=2,smooth=.01)]
grp('viseur_holo_2040',o,M_white,p,setm(join(rt[0],*rt[1:]),G_cy))
# poignees de stabilite
pr=[(.016,.004),(.016,-.014),(.0135,-.022)]+[(.0150 if i%2 else .0128,-.026-.006*i) for i in range(9)]+[(.0165,-.086),(.014,-.092),(-.014,-.092),(-.0165,-.086)]+[(-.0128 if i%2 else -.0150,-.074+.006*i) for i in range(9)]+[(-.016,-.014),(-.016,.004)]
o=prism('poignee_verticale',pr,-.0125,.0125); cut(o,cyl('t',.0171,-.1,.1,z=.0172)); bevel(o,.0028,3); grp('poignee_verticale',o,M_poly)
o=prism('poignee_inclinee',[(-.045,.003),(.050,.003),(.048,-.008),(.020,-.030),(.004,-.040),(-.012,-.036),(-.030,-.018),(-.045,-.008)],-.0125,.0125); cut(o,cyl('t',.0171,-.1,.1,z=.0172)); bevel(o,.0035,3); grp('poignee_inclinee',o,M_poly)
for n,o in A.items():
    for q in (o,*X[n]): q.data.shade_smooth(); q.data.set_sharp_from_angle(angle=math.radians(38))
    while o.data.uv_layers: o.data.uv_layers.remove(o.data.uv_layers[0])
    o.data.uv_layers.new(name='UVMap')
bpy.ops.object.select_all(action='DESELECT')
for o in A.values(): o.select_set(True)
bpy.context.view_layer.objects.active=A['silencieux']
bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.smart_project(angle_limit=math.radians(60),island_margin=.003); bpy.ops.object.mode_set(mode='OBJECT')
# cuisson : on reprend le bloc de build.py
b=open('/home/claude/arme/build.py').read(); b=b[b.index("S.render.engine='CYCLES'"):b.index("# ---------- magie")]
PT=A; RES=2048
# chaque piece seule pour que les objets superposes ne se genent pas
exec(b.replace("'mitraillette_1940'","'accessoires'"))
POSE={'silencieux':((0,.16,0),(0,540,0)),'viseur_point_rouge':((0,-.02,.14),(0,0,0)),'viseur_lunette':((0,-.02,.14),(0,0,0)),'viseur_holo_2040':((0,-.02,.14),(0,0,0)),'poignee_verticale':((0,0,-.14),(0,0,90)),'poignee_inclinee':((0,0,-.14),(0,0,0))}
for n,o in A.items():
    for q in X[n]: q.parent=o; q.name=f'{n}_{q.name.split(".")[0]}'
    d,r=POSE[n]
    mid=[c*.12 for c in d]
    for f,l,ro in ((0,d,r),(10,mid,r if n!='silencieux' else (0,540,0)),(20,(0,0,0),(0,0,0)),(24,(0,0,0),(0,0,0))):
        o.location=l; o.rotation_euler=[math.radians(a) for a in ro]; o.keyframe_insert('location',frame=f); o.keyframe_insert('rotation_euler',frame=f)
    ad=o.animation_data; a=ad.action; sl=ad.action_slot; t=ad.nla_tracks.new(); t.name='poser_'+n; st=t.strips.new(t.name,0,a); st.action_slot=sl; ad.action=None; t.mute=True
for im in bpy.data.images:
    if im.has_data and im.filepath_raw: im.pack()
bpy.ops.wm.save_as_mainfile(filepath=OUT+'/arme.blend')
for o in A.values(): o.animation_data.nla_tracks[0].mute=False
bpy.ops.object.select_all(action='SELECT')
bpy.ops.export_scene.gltf(filepath=OUT+'/accessoires_armes.glb',export_format='GLB',export_animations=True,export_animation_mode='NLA_TRACKS',export_image_format='JPEG',export_jpeg_quality=90)
print('ACC OK')
