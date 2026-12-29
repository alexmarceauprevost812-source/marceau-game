import math
# Le héros : repos, marche, course, bûcher (haut et bas), piocher, marquer un arbre.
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
# --- repos : respiration, bras le long du corps
for i,p in enumerate((0,.25,.5,.75,1)):
    s=math.sin(2*math.pi*p); pose(i*18,P(LIBRE,colonne=RX(1+1.2*s),poitrine=RX(1.5+1.2*s),tete=RX(-1*s)),dz=-.006-.003*s)
push('repos')
# --- marche et course : les bras balancent à l'opposé des jambes
def pas(f,p,amp,bras,coude,pench,dz):
    s=math.sin(2*math.pi*p); c=math.cos(2*math.pi*p); r=math.radians
    def b(sg,th): return {'bras_'+('d' if sg<0 else 'g'):(sg*.14,-math.sin(r(th)),-math.cos(r(th))),'avant_bras_'+('d' if sg<0 else 'g'):(sg*.05,-math.sin(r(th+coude)),-math.cos(r(th+coude))),'main_'+('d' if sg<0 else 'g'):(sg*.02,-math.sin(r(th+coude+8)),-math.cos(r(th+coude+8)))}
    d={}; d.update(b(-1,-bras*s)); d.update(b(1,bras*s))
    pose(f,P(d,hanches=RY(3*s),colonne=RX(pench)@RZ(4*s),poitrine=RX(pench+2)@RZ(7*s),tete=RZ(-6*s),cuisse_d=RX(-amp*s),tibia_d=RX(-amp*s+amp*1.3*max(0,c)+5),cuisse_g=RX(amp*s),tibia_g=RX(amp*s+amp*1.3*max(0,-c)+5)),dz=dz+.014*math.cos(4*math.pi*p))
for i in range(0,25,3): pas(i,i/24,24,22,18,4,-.03)
push('marche',True)
for i in range(0,17,2): pas(i,i/16,42,48,80,13,-.05)
push('course',True)
# --- bûcher. Le manche va de la main droite (au bout) vers la main gauche ; la tête de la hache est 40 cm plus loin que la main gauche.
def coup(nom,corps,pret,arme,frappe,dz,dy,tords=1.0):
    cles=[(0,pret,0),(9,arme,-28),(13,[frappe[0]-.22,frappe[1]+.10,(arme[2]+frappe[2])/2, frappe[0]-.40,frappe[1]+.02,(arme[5]+frappe[5])/2+.04],-5),(15,frappe,18),(17,frappe,16),(24,pret,4),(30,pret,0)]
    for f,m,tw in cles:
        pose_mains(f,P(corps,colonne=corps.get('colonne',RX(0))@RZ(tw*.4*tords),poitrine=corps.get('poitrine',RX(0))@RZ(tw*tords),tete=RZ(-tw*.5*tords)),md=m[:3],mg=m[3:],dz=dz-(.03 if f in (15,17) else 0),dy=dy)
    push(nom)
DEBOUT={'cuisse_d':RX(-10)@RZ(6),'tibia_d':RX(10),'cuisse_g':RX(-14)@RZ(-8),'tibia_g':RX(8),'colonne':RX(6),'poitrine':RX(8)}
coup('bucher_haut',DEBOUT,[-.20,-.30,1.02, -.04,-.50,1.22],[-.32,-.10,1.26, -.44,.10,1.54],[-.13,-.38,1.08, -.06,-.62,1.12],-.05,.01)
PENCHE={'cuisse_d':RX(-38)@RZ(8),'tibia_d':RX(26),'cuisse_g':RX(-46)@RZ(-10),'tibia_g':RX(18),'hanches':RX(12),'colonne':RX(30),'poitrine':RX(42)}
coup('bucher_bas',PENCHE,[-.20,-.36,.72, -.04,-.56,.86],[-.34,-.12,1.00, -.46,.08,1.30],[-.13,-.46,.46, -.06,-.70,.40],-.13,.07,.8)
# --- piocher : la pioche monte au-dessus de la tête et retombe devant, au sol
for f,m,pen in ((0,[-.14,-.34,.95, .06,-.52,1.10],0),(10,[-.10,-.02,1.62, .04,.14,1.90],-10),(14,[-.10,-.30,1.45, .04,-.42,1.62],6),(17,[-.08,-.50,.66, .05,-.76,.50],26),(19,[-.08,-.50,.68, .05,-.75,.53],24),(26,[-.14,-.36,.92, .06,-.54,1.06],4),(32,[-.14,-.34,.95, .06,-.52,1.10],0)):
    pose_mains(f,P(DEBOUT,colonne=RX(8+pen*.6),poitrine=RX(10+pen),tete=RX(-pen*.5),cuisse_d=RX(-12-pen*.5)@RZ(6),tibia_d=RX(10+pen*.3),cuisse_g=RX(-16-pen*.5)@RZ(-8),tibia_g=RX(8+pen*.3)),md=m[:3],mg=m[3:],dz=-.05-max(0,pen)*.003,dy=.01+max(0,pen)*.002,coude_d=(-.7,.2,-.6),coude_g=(.7,.2,-.6))
push('piocher')
# --- marquer un arbre à la canne de peinture (main droite), puis baisser le bras
G={'bras_g':(.16,.02,-.98),'avant_bras_g':(.08,-.16,-.98),'main_g':(.05,-.20,-.98)}
for f,x,z in ((0,-.20,.95),(7,-.16,1.30),(11,-.02,1.34),(15,-.20,1.26),(19,-.02,1.22),(22,-.16,1.25),(30,-.20,.95)):
    pose_mains(f,P(G,colonne=RX(2),poitrine=RX(3)@RZ(6)),md=[x,-.52,z],dz=-.01)
push('marquer')
