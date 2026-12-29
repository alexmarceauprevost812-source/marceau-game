import math
# le soldat tient son arme : main droite pres de la hanche, main gauche en avant (le droit du personnage est a -X, l'avant a -Y)
PRET={'bras_d':(-.30,.10,-.95),'avant_bras_d':(.38,-.90,-.22),'main_d':(.38,-.90,-.22),'bras_g':(.30,-.45,-.84),'avant_bras_g':(-.50,-.85,-.05),'main_g':(-.50,-.85,-.05),'tete':RX(4)}
VISE={'bras_d':(-.62,-.10,-.78),'avant_bras_d':(.50,-.72,.48),'main_d':(.50,-.72,.48),'bras_g':(.25,-.80,-.55),'avant_bras_g':(-.45,-.82,.34),'main_g':(-.45,-.82,.34),'poitrine':RZ(-10),'tete':RX(6)@RZ(6)}
def P(base,**k): d=dict(base); d.update(k); return d
for i,p in enumerate((0,.25,.5,.75,1)): pose(i*12,P(PRET,colonne=RX(2+1.5*math.sin(2*math.pi*p)),poitrine=RX(3+1.5*math.sin(2*math.pi*p))),dz=-.008-.004*math.sin(2*math.pi*p))
push('repos')
def pas(f,p,amp,base,pench,dz):
    s=math.sin(2*math.pi*p); c=math.cos(2*math.pi*p)
    pose(f,P(base,hanches=RY(3*s),colonne=RX(pench)@RY(-3*s),poitrine=RX(pench+2),cuisse_d=RX(-amp*s),tibia_d=RX(-amp*s+amp*1.3*max(0,c)+5),cuisse_g=RX(amp*s),tibia_g=RX(amp*s+amp*1.3*max(0,-c)+5)),dz=dz+.014*math.cos(4*math.pi*p))
for i in range(0,25,3): pas(i,i/24,24,PRET,5,-.03)
push('marche',True)
for i in range(0,17,2): pas(i,i/16,40,PRET,14,-.05)
push('course',True)
pose(0,PRET); pose(8,VISE,dz=-.02)
for i in range(6): pose(10+i*3,P(VISE,poitrine=RZ(-14)@RX(-3 if i%2 else 0)),dz=-.02,dy=.006 if i%2 else 0)
pose(30,VISE,dz=-.02); pose(40,PRET)
push('vise_et_tire')
pose(0,P(VISE),dz=-.02); pose(8,P(VISE),dz=-.02); push('vise')
pose(0,PRET); pose(5,{'hanches':RX(-16),'tete':RX(-34),'bras_d':RX(-40)@RZ(-30),'bras_g':RX(-40)@RZ(30),'cuisse_d':RX(-6),'tibia_d':RX(26),'cuisse_g':RX(-10),'tibia_g':RX(22)},dz=-.04,dy=.04)
pose(13,{'hanches':RX(-64),'tete':RX(-70),'bras_d':RX(-80)@RZ(-55),'bras_g':RX(-84)@RZ(60),'cuisse_d':RX(-44),'tibia_d':RX(-8),'cuisse_g':RX(-52),'tibia_g':RX(-18)},dz=-HANCHE*.62,dy=.20)
fin={'hanches':RX(-90),'tete':RX(-90)@RY(-18),'bras_d':RX(-90)@RZ(-70),'bras_g':RX(-90)@RZ(58),'avant_bras_d':RX(-90)@RZ(-100),'avant_bras_g':RX(-90)@RZ(40),'cuisse_d':RX(-90)@RZ(-10),'tibia_d':RX(-90)@RZ(-4),'cuisse_g':RX(-90)@RZ(14),'tibia_g':RX(-90)@RZ(14)}
pose(19,fin,dz=-HANCHE+.12,dy=.32); pose(22,fin,dz=-HANCHE+.15,dy=.32); pose(25,fin,dz=-HANCHE+.12,dy=.32); pose(40,fin,dz=-HANCHE+.12,dy=.32)
push('mort')
