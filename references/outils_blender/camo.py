import bpy,sys,math,random,numpy as np,cv2
VAR=sys.argv[1]; D=f'/home/claude/arme/{VAR}/'
N=1536
def branche(m,x,y,a,L):
    def seg(p,q,w): 
        for ox in(-N,0,N):
            for oy in(-N,0,N): cv2.line(m,(int(p[0]+ox),int(p[1]+oy)),(int(q[0]+ox),int(q[1]+oy)),255,w,cv2.LINE_AA)
    def rameau(x,y,a,L,w):
        n=int(L/9); px,py=x,y
        for i in range(n):
            t=i/n; a+=random.uniform(-.035,.035); qx,qy=px+math.cos(a)*9,py+math.sin(a)*9; seg((px,py),(qx,qy),w)
            for s in(-1,1):
                b=a+s*random.uniform(.55,.85); l=(46*(1-t*.55))*random.uniform(.8,1.1); seg((qx,qy),(qx+math.cos(b)*l,qy+math.sin(b)*l),4)
            px,py=qx,qy
        return
    rameau(x,y,a,L,9)
    for t in (.22,.42,.6):
        for s in(-1,1): rameau(x+math.cos(a)*L*t,y+math.sin(a)*L*t,a+s*.75,L*(.55-.45*t),7)
def masque(seed,n):
    random.seed(seed); m=np.zeros((N,N),np.uint8)
    for i in range(n): branche(m,random.uniform(0,N),random.uniform(0,N),random.uniform(-.7,.7)+(math.pi if i%2 else 0),random.uniform(430,620))
    m=cv2.GaussianBlur(m,(0,0),2.2); cv2.imwrite(f'/home/claude/arme/sapin{seed}.png',m)
masque(1,6); masque(2,6)
bpy.ops.wm.open_mainfile(filepath=D+'arme.blend'); S=bpy.context.scene; S.render.engine='CYCLES'; S.cycles.samples=1; S.render.bake.margin=6; S.render.bake.use_clear=False
m=bpy.data.materials.new('b'); m.use_nodes=True; nt=m.node_tree; nt.nodes.clear(); out=nt.nodes.new('ShaderNodeOutputMaterial'); em=nt.nodes.new('ShaderNodeEmission'); nt.links.new(em.outputs[0],out.inputs[0])
g=nt.nodes.new('ShaderNodeNewGeometry'); mp=nt.nodes.new('ShaderNodeMapping'); mp.inputs['Scale'].default_value=(5.2,)*3; nt.links.new(g.outputs['Position'],mp.inputs[0]); T=[]
for s in(1,2):
    t=nt.nodes.new('ShaderNodeTexImage'); t.image=bpy.data.images.load(f'/home/claude/arme/sapin{s}.png'); t.image.colorspace_settings.name='Non-Color'; t.projection='BOX'; t.projection_blend=.15; T.append(t)
o2=nt.nodes.new('ShaderNodeVectorMath'); o2.inputs[1].default_value=(.37,.21,.55); nt.links.new(mp.outputs[0],o2.inputs[0]); nt.links.new(mp.outputs[0],T[0].inputs[0]); nt.links.new(o2.outputs[0],T[1].inputs[0])
c=nt.nodes.new('ShaderNodeCombineColor'); nt.links.new(T[0].outputs[0],c.inputs[0]); nt.links.new(T[1].outputs[0],c.inputs[1]); nt.links.new(c.outputs[0],em.inputs[0])
im=bpy.data.images.new('mk',2048,2048); im.colorspace_settings.name='Non-Color'; b=nt.nodes.new('ShaderNodeTexImage'); b.image=im; nt.nodes.active=b
for o in list(S.objects):
    if o.type=='MESH' and o.name not in('flash_tir','douille','runes_magiques'):
        o.data.materials.clear(); o.data.materials.append(m); bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active=o; bpy.ops.object.bake(type='EMIT')
im.filepath_raw=D+'mk.png'; im.file_format='PNG'; im.save()
k=cv2.imread(D+'mk.png').astype(np.float32)/255; A,B=k[...,2:3],k[...,1:2]
col=cv2.imread(D+'tex_color.png').astype(np.float32); met=cv2.imread(D+'tex_metal.png',0).astype(np.float32)/255
peint=np.clip((.88-met)/.10,0,1)[...,None]          # l'acier nu et l'usure restent visibles
gr=cv2.GaussianBlur(np.random.default_rng(1).normal(0,1,(2048,2048)).astype(np.float32),(0,0),1.1)[...,None]
lum=cv2.cvtColor(col.astype(np.uint8),cv2.COLOR_BGR2GRAY).astype(np.float32)[...,None]; lum=np.clip(.80+(lum-cv2.GaussianBlur(lum,(0,0),25)[...,None])/90,.55,1.25)
# (base, 1re couche, 2e couche) en RGB ; la branche garde la couleur du dessous
P={'foret':((58,68,38),(104,98,62),(30,38,24)),'neige':((92,98,100),(214,218,218),(150,158,162)),'orange_lexos':((22,22,24),(214,84,10),(58,56,56))}
for n,(c0,c1,c2) in P.items():
    c0,c1,c2=[np.array(c[::-1],np.float32) for c in(c0,c1,c2)]
    x=c1*(1-A)+c0*A; e2=np.clip(B*1.1,0,1); x=x*(1-e2)+c2*e2; x=(x+gr*7)*lum
    cv2.imwrite(D+f'camo_{n}.png',np.clip(col*(1-peint)+x*peint,0,255).astype(np.uint8))
print('CAMO OK')
