VAR='chargeurs'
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

def bx(n,x0,x1,y0,y1,z0,z1,bev=0): return box(n,(min(x0,x1),y0,z0),(max(x0,x1),y1,z1),bev)
PIV={}
for v in ('metal','pliante','perforee'):
    with bpy.data.libraries.load(f'/home/claude/arme/{v}/arme.blend') as (fa,fb): fb.objects=['chargeur']
    PIV[v]=fb.objects[0].location.copy(); bpy.data.objects.remove(fb.objects[0])
print('PIVOTS',PIV)
def tambour(n,cx,cz,yc,r=.058):
    o=cyl(n,r,yc-.020,yc+.020,x=cx,z=cz,seg=56); c=Vector((cx,yc,cz)); P=[cyl('r1',r+.0022,yc+.0155,yc+.020,x=cx,z=cz,seg=56),cyl('r2',r+.0022,yc-.020,yc-.0155,x=cx,z=cz,seg=56),cyl('hub',.017,yc+.020,yc+.0275,x=cx,z=cz,seg=32),cyl('hub2',.017,yc-.024,yc-.020,x=cx,z=cz,seg=32),bx('cle',cx-.013,cx+.013,yc+.0275,yc+.032,cz-.0032,cz+.0032,.001)]
    for i in range(8):
        P.append(turn(bx('n',cx+.022,cx+.052,yc+.020,yc+.0228,cz-.0022,cz+.0022),Matrix.Translation(c)@Matrix.Rotation(i*math.pi/4+.39,4,'Y')@Matrix.Translation(-c)))
    join(o,*P); return o
def fin(n,o,v,*parts):
    if parts: join(o,*parts)
    bevel(o,.0011,3); o.data.transform(Matrix.Translation(-PIV[v])); o.name=n; A[n]=setm(o,M_mag)
# mitraillette 1940 (bois et metal) : chargeur sur le cote
fin('chargeur_court_1940',bx('c',-.152,-.032,.2235,.2605,-.0088,.0088),'metal',bx('f',-.157,-.150,.2210,.2630,-.0108,.0108))
fin('chargeur_tambour_1940',bx('c',-.092,-.032,.2235,.2605,-.0088,.0088),'metal',tambour('t',-.130,0,.242))
# pliante : chargeur vers le bas
fin('chargeur_court_pliante',bx('c',-.0098,.0098,.2685,.2995,-.196,-.040),'pliante',bx('f',-.0112,.0112,.2665,.3015,-.202,-.195))
fin('chargeur_tambour_pliante',bx('c',-.0098,.0098,.2685,.2995,-.100,-.040),'pliante',tambour('t',0,-.152,.284,.060))
# perforee : chargeur courbe sur le cote
Rc,W=.32,.0158; th=[.33*i/9 for i in range(10)]
CP=lambda t,w:(.206+Rc*(1-math.cos(t))+w*math.cos(t), -.022-Rc*math.sin(t)+w*math.sin(t))
o=prism('c',[CP(t,W) for t in th]+[CP(t,-W) for t in reversed(th)],-.0086,.0086); turn(o,Matrix.Rotation(math.pi/2,4,'Y')); fin('chargeur_court_perforee',o,'perforee')
fin('chargeur_tambour_perforee',bx('c',-.092,-.022,.1902,.2218,-.0086,.0086),'perforee',tambour('t',-.130,0,.206))
CELL=[(0,0),(.34,0),(.68,0),(0,.5),(.34,.5),(.68,.5)]
for (n,o),(cx,cy) in zip(A.items(),CELL):
    o.data.shade_smooth(); o.data.set_sharp_from_angle(angle=math.radians(38))
    while o.data.uv_layers: o.data.uv_layers.remove(o.data.uv_layers[0])
    o.data.uv_layers.new(name='UVMap'); active(o); bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.smart_project(angle_limit=math.radians(60),island_margin=.006); bpy.ops.object.mode_set(mode='OBJECT')
    for l in o.data.uv_layers[0].data: l.uv=(cx+l.uv.x*.32,cy+l.uv.y*.32)
b=open('/home/claude/arme/build.py').read(); b=b[b.index("S.render.engine='CYCLES'"):b.index("# ---------- magie")]
PT=A; RES=2048
exec(b.replace("'mitraillette_1940'","'chargeurs'"))
for i,o in enumerate(A.values()): o.location=(i*.25,0,0)
for im in bpy.data.images:
    if im.has_data and im.filepath_raw: im.pack()
bpy.ops.wm.save_as_mainfile(filepath=OUT+'/arme.blend')
bpy.ops.object.select_all(action='SELECT')
bpy.ops.export_scene.gltf(filepath=OUT+'/chargeurs.glb',export_format='GLB',export_image_format='JPEG',export_jpeg_quality=90)
print('CHG OK')
