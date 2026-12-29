import sys
SORTE=sys.argv[-1]; VAR=SORTE
exec(open('/home/claude/arme/outils.py').read())
def bx(n,x0,x1,y0,y1,z0,z1,bev=0): return box(n,(min(x0,x1),y0,z0),(max(x0,x1),y1,z1),bev)
LX,LY,HB=.40,.25,.34          # demi-largeur, demi-profondeur, hauteur de la base ; l'avant est a -Y
BOIS=SORTE=='coffre'
if BOIS: M_c=M_wood; M_f=mat('ferrure',(.060,.062,.068),(.40,.40,.42),.42,1,wear=.6,rust=.6); LUEUR=(1,.68,.18)
elif SORTE=='caisse_ravitaillement': M_c=mat('blanc',(.62,.62,.58),(.20,.17,.13),.55,.1,edge_metal=.3,wear=.9,rust=.35); M_f=mat('acier_peint',(.30,.30,.29),(.40,.40,.42),.45,.8,wear=.6,rust=.4); M_x=mat('rouge',(.52,.025,.02),(.62,.62,.58),.5,.1,edge_metal=.1,wear=.7); LUEUR=(1,.45,.40)
else: M_c=mat('vert',(.075,.115,.05),(.24,.22,.16),.55,.2,edge_metal=.5,wear=.9,rust=.4); M_f=mat('acier_peint',(.05,.07,.04),(.40,.40,.42),.45,.8,wear=.7,rust=.4); M_x=mat('jaune',(.72,.50,.04),(.075,.115,.05),.5,.1,edge_metal=.1,wear=.7); LUEUR=(1,.82,.25)
PT={}
# base
o=bx('base',-LX,LX,-LY,LY,0,HB); cut(o,bx('t',-LX+.022,LX-.022,-LY+.022,LY-.022,.024,HB+.1)); bevel(o,.004,2)
if BOIS:
    for z in (.085,.170,.255): cut(o,bx('r',-LX-.01,LX+.01,-LY-.01,LY+.01,z-.0015,z+.0015)), None
    o2=bx('r',-LX+.0008,LX-.0008,-LY+.0008,LY-.0008,0,HB); 
    bpy.data.objects.remove(o2)
PT['base']=setm(o,M_c)
fer=[]
for x in ((-.27,.27) if BOIS else (-.30,.30)):
    f=bx('f',x-.028,x+.028,-LY-.005,LY+.005,-.003,HB); cut(f,bx('t',x-.05,x+.05,-LY,LY,.0,HB+.1)); fer.append(f)
for sx in (-1,1):
    for sy in (-1,1): fer.append(bx('coin',sx*(LX+.004),sx*(LX-.05),sy*(LY+.004),sy*(LY-.05),-.003,.055,.002)); fer.append(bx('coin2',sx*(LX+.004),sx*(LX-.05),sy*(LY+.004),sy*(LY-.05),HB-.05,HB,.002))
for sx in (-1,1):
    fer.append(tube('poignee',[(sx*(LX+.002),-.085,.215),(sx*(LX+.040),-.075,.185),(sx*(LX+.040),.075,.185),(sx*(LX+.002),.085,.215)],.0075,res=4)); fer.append(bx('pp',sx*(LX+.006),sx*LX,-.105,.105,.200,.235,.002))
fer.append(bx('gache',-.035,.035,-LY-.010,-LY,HB-.085,HB-.012,.002)); fer.append(turn(cyl('anneau',.011,-.006,.006,seg=20),Matrix.Translation((0,-LY-.016,HB-.050))@Matrix.Rotation(math.pi/2,4,'Z')))
for x in (-.27,.27): fer.append(turn(cyl('ch',.011,-.045,.045,seg=20),Matrix.Translation((x,LY+.008,HB))@Matrix.Rotation(math.pi/2,4,'Z')))
o=join(fer[0],*fer[1:]); o.name='ferrures_base'; bevel(o,.0012,2); PT['ferrures_base']=setm(o,M_f)
# couvercle
if BOIS:
    n=14; arc=[(-LY+2*LY*i/n, HB+.004+.150*math.sin(math.pi*i/n)**.75) for i in range(n+1)]
    o=prism('couvercle',[(-LY,HB+.002)]+arc+[(LY,HB+.002)],-LX,LX); inn=[(-LY+.022+2*(LY-.022)*i/n, HB+.004+.128*math.sin(math.pi*i/n)**.75) for i in range(n+1)]
    cut(o,prism('t',[(-LY+.022,HB-.01)]+inn+[(LY-.022,HB-.01)],-LX+.022,LX-.022)); bevel(o,.004,2); HT=.156
else:
    o=bx('couvercle',-LX-.004,LX+.004,-LY-.004,LY+.004,HB+.002,HB+.075); cut(o,bx('t',-LX+.02,LX-.02,-LY+.02,LY-.02,HB-.01,HB+.055)); bevel(o,.005,2); HT=.075
PT['couvercle']=setm(o,M_c)
fc=[]
for x in ((-.27,.27) if BOIS else (-.30,.30)):
    if BOIS: f=prism('f',[(-LY-.004,HB+.002)]+[(a,b+.005) for a,b in arc]+[(LY+.004,HB+.002)],x-.028,x+.028); cut(f,prism('t',[(-LY,HB-.01)]+arc+[(LY,HB-.01)],x-.05,x+.05))
    else: f=bx('f',x-.028,x+.028,-LY-.009,LY+.009,HB+.002,HB+.080); cut(f,bx('t',x-.05,x+.05,-LY-.004,LY+.004,HB-.01,HB+.075))
    fc.append(f)
fc.append(bx('moraillon',-.026,.026,-LY-.014,-LY-.004,HB+.004,HB+.050,.002))
o=join(fc[0],*fc[1:]); o.name='ferrures_couvercle'; bevel(o,.0012,2); PT['ferrures_couvercle']=setm(o,M_f)
if not BOIS:
    if SORTE=='caisse_ravitaillement':
        o=bx('marque',-.045,.045,-.150,.150,HB+.0745,HB+.0775); join(o,bx('m',-.150,-.045,-.045,.045,HB+.0745,HB+.0775),bx('m',.045,.150,-.045,.045,HB+.0745,HB+.0775))
        m2=bx('marque_avant',-.030,.030,-LY-.0025,-LY+.001,.085,.265); join(m2,bx('m',-.090,-.030,-LY-.0025,-LY+.001,.145,.205),bx('m',.030,.090,-LY-.0025,-LY+.001,.145,.205))
    else:
        o=bx('marque',-LX-.0055,LX+.0055,-.060,.060,HB+.0745,HB+.0775); cut(o,bx('t',-.33,.33,-.1,.1,HB,HB+.2)) if False else None
        m2=bx('marque_avant',-LX-.0025,LX+.0025,-LY-.0025,-LY+.001,.130,.215); cut(m2,bx('t',-.33,-.27,-LY-.01,-LY+.01,0,HB),bx('t',.27,.33,-LY-.01,-LY+.01,0,HB),bx('t',-.04,.04,-LY-.01,-LY+.01,HB-.09,HB))
    PT['marque']=setm(o,M_x); PT['marque_avant']=setm(m2,M_x)
# loquet (bascule vers le haut)
o=bx('loquet',-.020,.020,-LY-.024,-LY-.014,HB-.075,HB+.030,.002); join(o,turn(cyl('axe',.006,-.024,.024,seg=16),Matrix.Translation((0,-LY-.019,HB+.030))@Matrix.Rotation(math.pi/2,4,'Z'))); cut(o,bx('t',-.009,.009,-LY-.03,-LY,HB-.064,HB-.036)); PT['loquet']=setm(o,M_brass if BOIS else M_f)
for o in PT.values(): o.data.shade_smooth(); o.data.set_sharp_from_angle(angle=math.radians(38))
bpy.ops.object.select_all(action='DESELECT')
for o in PT.values():
    o.select_set(True)
    while o.data.uv_layers: o.data.uv_layers.remove(o.data.uv_layers[0])
    o.data.uv_layers.new(name='UVMap')
bpy.context.view_layer.objects.active=PT['base']; bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.smart_project(angle_limit=math.radians(60),island_margin=.003); bpy.ops.object.mode_set(mode='OBJECT')
b=open('/home/claude/arme/build.py').read(); b=b[b.index("S.render.engine='CYCLES'"):b.index("# ---------- magie")]; RES=2048
exec(b.replace("'mitraillette_1940'","SORTE"))
# lueur + point pour poser le contenu
bm=bmesh.new(); bmesh.ops.create_grid(bm,x_segments=1,y_segments=1,size=.5); me=bpy.data.meshes.new('lueur'); bm.to_mesh(me); LU=obj('lueur',me); LU.scale=(2*(LX-.03),2*(LY-.03),1); LU.location=(0,0,HB-.07)
m=bpy.data.materials.new('lueur_'+SORTE); m.use_nodes=True; p=m.node_tree.nodes['Principled BSDF']; p.inputs['Base Color'].default_value=(0,0,0,1); p.inputs['Emission Color'].default_value=(*LUEUR,1); p.inputs['Emission Strength'].default_value=6; LU.data.materials.append(m)
root=bpy.data.objects.new(SORTE,None); C.objects.link(root); ct=bpy.data.objects.new('contenu',None); C.objects.link(ct); ct.location=(0,0,HB*.55); ct.parent=root
def pivot(o,c):
    c=Vector(c); o.data.transform(Matrix.Translation(-c)); o.location=c
CH=(0,LY+.008,HB); pivot(PT['couvercle'],CH); pivot(PT['ferrures_couvercle'],CH); pivot(PT['loquet'],(0,-LY-.019,HB+.030))
for n in ('marque',):
    if n in PT: pivot(PT[n],CH)
for o in (*PT.values(),LU): o.parent=root
for n in ('ferrures_couvercle','marque','loquet'):
    if n in PT:
        w=PT[n].matrix_world.copy() if False else None
        loc=PT[n].location.copy(); PT[n].parent=PT['couvercle']; PT[n].location=loc-PT['couvercle'].location
LID=PT['couvercle']; LO=PT['loquet']
def K(o,f,rx=None,sc=None):
    if rx is not None: o.rotation_euler=(math.radians(rx),0,0); o.keyframe_insert('rotation_euler',frame=f)
    if sc is not None: o.scale=(sc[0],sc[1],1); o.keyframe_insert('scale',frame=f)
def push(n):
    for o in (LID,LO,LU):
        ad=o.animation_data
        if not ad or not ad.action: continue
        a=ad.action; a.name=f'{n}_{o.name}'; sl=ad.action_slot; t=ad.nla_tracks.new(); t.name=n; st=t.strips.new(n,0,a); st.action_slot=sl; ad.action=None; t.mute=True
SX,SY=2*(LX-.03),2*(LY-.03); OUV=-108
K(LO,0,0); K(LO,5,-125); K(LO,7,-112); K(LO,9,-118); K(LO,34,-118)
K(LID,0,0); K(LID,5,0); K(LID,7,2.0); K(LID,10,-6); K(LID,22,OUV-9); K(LID,27,OUV+4); K(LID,31,OUV-1.5); K(LID,34,OUV)
K(LU,0,sc=(.001,.001)); K(LU,8,sc=(.001,.001)); K(LU,20,sc=(SX,SY)); K(LU,34,sc=(SX,SY)); push('ouvrir')
K(LID,0,OUV); K(LID,10,-12); K(LID,12,0); K(LID,14,-3); K(LID,16,0); K(LO,0,-118); K(LO,13,-118); K(LO,18,0)
K(LU,0,sc=(SX,SY)); K(LU,9,sc=(.001,.001)); K(LU,18,sc=(.001,.001)); push('fermer')
K(LID,0,OUV); K(LID,2,OUV); K(LO,0,-118); K(LO,2,-118); K(LU,0,sc=(SX,SY)); K(LU,2,sc=(SX,SY)); push('ouvert')
LID.rotation_euler=(0,0,0); LO.rotation_euler=(0,0,0); LU.scale=(.001,.001,1)
for im in bpy.data.images:
    if im.has_data and im.filepath_raw: im.pack()
bpy.ops.wm.save_as_mainfile(filepath=OUT+'/arme.blend')
for o in (LID,LO,LU):
    for t in o.animation_data.nla_tracks: t.mute=False
bpy.ops.object.select_all(action='SELECT'); bpy.ops.export_scene.gltf(filepath=f'{OUT}/{SORTE}.glb',export_format='GLB',export_animations=True,export_animation_mode='NLA_TRACKS',export_image_format='JPEG',export_jpeg_quality=90); print('COFFRE OK')
