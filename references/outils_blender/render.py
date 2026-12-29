import bpy, sys, math
from mathutils import Vector
VAR,MODE=sys.argv[-2:]
bpy.ops.wm.open_mainfile(filepath=f'/home/claude/arme/{VAR}/arme.blend'); S=bpy.context.scene
def look(o,t): o.rotation_euler=(Vector(t)-o.location).to_track_quat('-Z','Y').to_euler()
def light(l,t,e,s,c=(1,1,1)):
    d=bpy.data.lights.new('l','AREA'); d.energy=e; d.size=s; d.color=c; o=bpy.data.objects.new('l',d); S.collection.objects.link(o); o.location=l; look(o,t)
T=(0,.1,-.03)
light((1.0,.5,1.1),T,16,.8); light((-1.1,.1,.8),T,13,1.0,(.85,.92,1)); light((.2,-1.1,.5),T,12,.5,(1,.75,.5)); light((0,.1,1.4),T,8,1.2)
w=S.world; w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=(.16,.17,.19,1); w.node_tree.nodes['Background'].inputs[1].default_value=1
cam=bpy.data.objects.new('cam',bpy.data.cameras.new('c')); S.collection.objects.link(cam); S.camera=cam
S.render.engine='CYCLES'; S.cycles.samples=24; S.cycles.use_denoising=True; S.cycles.max_bounces=4; S.view_settings.view_transform='AgX'; S.view_settings.look='AgX - Medium High Contrast'
S.render.use_persistent_data=True
def show(name):
    for o in S.objects:
        if o.animation_data:
            for t in o.animation_data.nla_tracks: t.mute=t.name!=name
def view(v):
    c=cam.data
    if v in('profil','dessus'):
        c.type='ORTHO'; c.ortho_scale=.84; cam.location=(1.5,.095,-.035) if v=='profil' else (0,.095,1.5)
        cam.rotation_euler=(math.pi/2,0,math.pi/2) if v=='profil' else (0,0,-0.0)
        if v=='dessus': cam.rotation_euler=(0,0,math.pi/2)
    else:
        c.type='PERSP'; c.lens=50
        cam.location={'avant':(-.75,.72,.34),'arriere':(.70,-.55,.38),'large':(.95,-.42,.42)}[v]; look(cam,(-.03,.09,-.03) if v!='large' else (-.05,.1,-.02))
d=f'/home/claude/arme/{VAR}/'
if MODE=='stills':
    S.render.resolution_x,S.render.resolution_y=1344,768; S.cycles.samples=48
    for v in('profil','dessus','avant','arriere'):
        view(v); show('none'); S.frame_set(0); S.render.filepath=d+f'arme_1940_mitraillette_{VAR}_{v}.png'; bpy.ops.render.render(write_still=True)
else:
    S.render.resolution_x,S.render.resolution_y=854,480; S.cycles.samples=10
    a,rng,v=MODE.split(','); lo,hi=map(int,rng.split('-')); show(a); view(v)
    for f in range(lo,hi+1):
        S.frame_set(f); S.render.filepath=d+f'f/{a}_{f:04d}.png'; bpy.ops.render.render(write_still=True)
