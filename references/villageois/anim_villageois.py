import math
# Les villageois : repos, marche, course, porter un billot, marteler, saluer.
# Le droit du personnage est à -X, l'avant à -Y. 24 images par seconde.
def P(base,**k): d=dict(base); d.update(k); return d
LIBRE={'bras_d':(-.16,.02,-.98),'avant_bras_d':(-.08,-.16,-.98),'main_d':(-.05,-.20,-.98),'bras_g':(.16,.02,-.98),'avant_bras_g':(.08,-.16,-.98),'main_g':(.05,-.20,-.98)}
def pose_mains(f,base,md=None,mg=None,dz=0,dy=0,coude_d=(-.7,.55,-.45),coude_g=(.7,.55,-.45)):
    # place les mains à un point voulu (le coude se plie tout seul), pour tenir un manche à deux mains
    pose(f,base,dz,dy); bpy.context.view_layer.update(); d=dict(base)
    for s,T,pole in (('d',md,coude_d),('g',mg,coude_g)):
        if T is None: continue
        S=A.pose.bones['bras_'+s].head.copy(); L1=BO['bras_'+s].length; L2=BO['avant_bras_'+s].length+BO['main_'+s].length*.55
        v=Vector(T)-S; dist=min(v.length,(L1+L2)*.995); v.normalize()
        a=math.acos(max(-1,min(1,(L1*L1+dist*dist-L2*L2)/(2*L1*dist)))); p=Vector(pole); p=(p-p.dot(v)*v).normalized()
        d1=(v*math.cos(a)+p*math.sin(a)).normalized(); d2=(S+v*dist-(S+d1*L1)).normalized()
        d['bras_'+s]=tuple(d1); d['avant_bras_'+s]=tuple(d2); d['main_'+s]=tuple(d2)
    pose(f,d,dz,dy)
G={'bras_g':(.16,.02,-.98),'avant_bras_g':(.08,-.16,-.98),'main_g':(.05,-.20,-.98)}
# --- repos
for i,p in enumerate((0,.25,.5,.75,1)):
    s=math.sin(2*math.pi*p); pose(i*18,P(LIBRE,colonne=RX(1+1.2*s),poitrine=RX(1.5+1.2*s),tete=RX(-1*s)@RZ(5*s)),dz=-.006-.003*s)
push('repos')
def jambes(p,amp,pench):
    s=math.sin(2*math.pi*p); c=math.cos(2*math.pi*p)
    return {'hanches':RY(3*s),'colonne':RX(pench)@RZ(4*s),'poitrine':RX(pench+2)@RZ(6*s),'tete':RZ(-5*s),'cuisse_d':RX(-amp*s),'tibia_d':RX(-amp*s+amp*1.3*max(0,c)+5),'cuisse_g':RX(amp*s),'tibia_g':RX(amp*s+amp*1.3*max(0,-c)+5)}
def bras(sg,th,coude):
    r=math.radians; n='d' if sg<0 else 'g'
    return {'bras_'+n:(sg*.14,-math.sin(r(th)),-math.cos(r(th))),'avant_bras_'+n:(sg*.05,-math.sin(r(th+coude)),-math.cos(r(th+coude))),'main_'+n:(sg*.02,-math.sin(r(th+coude+8)),-math.cos(r(th+coude+8)))}
def pas(f,p,amp,br,coude,pench,dz):
    s=math.sin(2*math.pi*p); d=jambes(p,amp,pench); d.update(bras(-1,-br*s,coude)); d.update(bras(1,br*s,coude)); pose(f,d,dz=dz+.014*math.cos(4*math.pi*p))
for i in range(0,25,3): pas(i,i/24,22,20,16,3,-.03)
push('marche',True)
for i in range(0,17,2): pas(i,i/16,40,46,80,12,-.05)
push('course',True)
# --- porter : il marche avec un billot sur l'épaule droite, la main droite le tient
for i in range(0,25,3):
    p=i/24; s=math.sin(2*math.pi*p); d=jambes(p,18,5); d.update(bras(1,16*s,14)); d['colonne']=RX(5)@RZ(2*s)@RY(-3); d['poitrine']=RX(7)@RZ(3*s)@RY(-4); d['tete']=RY(8)
    pose_mains(i,d,md=[-.25,-.16,1.50+.012*math.cos(4*math.pi*p)],dz=-.04+.012*math.cos(4*math.pi*p),coude_d=(-.5,-.75,-.4))
push('porter',True)
# --- marteler : la main gauche tient la pièce, la droite frappe
DEB={'cuisse_d':RX(-8)@RZ(5),'tibia_d':RX(8),'cuisse_g':RX(-12)@RZ(-6),'tibia_g':RX(6)}
for f,z,y,pen in ((0,1.42,-.30,4),(5,1.02,-.52,14),(7,1.06,-.50,12),(13,1.42,-.30,4),(18,1.02,-.52,14),(20,1.06,-.50,12),(26,1.42,-.30,4)):
    pose_mains(f,P(DEB,colonne=RX(6+pen*.4),poitrine=RX(8+pen),tete=RX(-pen*.4)),md=[-.20,y,z],mg=[.10,-.50,.98],dz=-.04,dy=.01)
push('marteler')
# --- saluer : la main droite levée, deux allers-retours
for f,x in ((0,None),(8,-.40),(13,-.30),(18,-.44),(23,-.30),(28,-.42),(38,None)):
    if x is None: pose(f,P(LIBRE,colonne=RX(1),poitrine=RX(1.5)),dz=-.006)
    else: pose_mains(f,P(G,colonne=RX(1),poitrine=RX(2)@RZ(-4),tete=RZ(4)),md=[x,-.16,1.74],dz=-.006,coude_d=(-.8,.1,-.6))
push('saluer')
