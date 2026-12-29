VAR='armure'
exec(open('/home/claude/arme/outils.py').read())
def M(n,c,ro,me=0.0,em=None):
    m=bpy.data.materials.new(n); m.use_nodes=True; p=m.node_tree.nodes['Principled BSDF']; p.inputs['Base Color'].default_value=(*c,1); p.inputs['Roughness'].default_value=ro; p.inputs['Metallic'].default_value=me
    if em: p.inputs['Emission Color'].default_value=(*em,1); p.inputs['Emission Strength'].default_value=2.5
    return m
TISSU=M('armure_tissu',(.085,.105,.060),.92); BORD=M('armure_bord',(.030,.034,.026),.85); ACIER=M('armure_acier',(.20,.21,.22),.38,.9); ORANGE=M('armure_marque',(1,.42,0),.5,0,(1,.42,0))
# la plaque est debout : largeur en X (0,25 m), hauteur en Z (0,30 m), epaisseur en Y, l'avant vers -Y
W,H,CC=.125,.150,.045
prof=lambda w,h,c:[(-w,-h),(w,-h),(w,h-c),(w-c,h),(-w+c,h),(-w,h-c)]
def plaque(n,w,h,c,y0,y1,bev):
    o=prism(n,prof(w,h,c),y0,y1); o.data.transform(Matrix(((0,1,0,0),(1,0,0,0),(0,0,1,0),(0,0,0,1)))); bpy.context.view_layer.update(); bevel(o,bev,3); return o
b=setm(plaque("bord",W,H,CC,-.011,.011,.004),BORD)
t=setm(plaque('tissu',W-.012,H-.012,CC-.004,-.0145,.0145,.003),TISSU)
a=setm(plaque('acier',W-.045,H-.050,CC-.020,-.0185,-.012,.002),ACIER)
m=setm(box('marque',(-.030,-.0195,-H+.040),(.030,-.017,-H+.052),.001),ORANGE)
s=setm(tube('sangle',[(-.045,0,H-.004),(-.040,0,H+.030),(.040,0,H+.030),(.045,0,H-.004)],.0045,res=3),BORD); s.data.transform(Matrix.Diagonal((1,2.4,1,1)))
riv=[]
for x,z in ((-.060,.075),(.060,.075),(-.060,-.075),(.060,-.075)): riv.append(setm(cyl('rivet',.0055,-.0205,-.017,x=x,z=z,seg=12),ACIER))
o=join(t,b,a,m,s,*riv); o.name='plaque_armure'; o.data.shade_smooth(); o.data.set_sharp_from_angle(angle=math.radians(40))
bpy.ops.wm.save_as_mainfile(filepath=OUT+'/plaque.blend')
bpy.ops.object.select_all(action='SELECT'); bpy.ops.export_scene.gltf(filepath=OUT+'/plaque_armure.glb',export_format='GLB')
# icone pour l'affichage (fond transparent)
S=bpy.context.scene; S.render.engine='CYCLES'; S.cycles.samples=48; S.cycles.use_denoising=True; S.render.film_transparent=True; S.render.resolution_x=S.render.resolution_y=256; S.view_settings.view_transform='AgX'
S.world=bpy.data.worlds.new('w'); S.world.use_nodes=True; S.world.node_tree.nodes['Background'].inputs[1].default_value=.6
def look(q,t): q.rotation_euler=(Vector(t)-q.location).to_track_quat('-Z','Y').to_euler()
for l,e in (((.5,-.9,.7),60),((-.7,-.6,.2),25)):
    d=bpy.data.lights.new('l','AREA'); d.energy=e; d.size=.6; q=bpy.data.objects.new('l',d); S.collection.objects.link(q); q.location=l; look(q,(0,0,0))
c=bpy.data.objects.new('c',bpy.data.cameras.new('c')); S.collection.objects.link(c); S.camera=c; c.data.type='ORTHO'; c.data.ortho_scale=.40; c.location=(.35,-1,.25); look(c,(0,0,.012))
S.render.filepath=OUT+'/icone_plaque_armure.png'; bpy.ops.render.render(write_still=True); print('PLAQUE OK',len(o.data.polygons))
