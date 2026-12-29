import math
def marche(f,p,bras=-72,av=-88,pench=14):
    s=math.sin(2*math.pi*p); c=math.cos(2*math.pi*p)
    d={'hanches':RY(4*s),'colonne':RX(pench)@RY(-3*s),'poitrine':RX(pench+6),'cou':RX(pench),'tete':RX(pench-10)@RY(9+4*c),
       'cuisse_d':RX(-20*s),'tibia_d':RX(-20*s+24*max(0,c)+6),'cuisse_g':RX(20*s),'tibia_g':RX(20*s+24*max(0,-c)+6),
       'bras_d':RX(bras+5*s),'avant_bras_d':RX(av+7*s),'bras_g':RX(bras+12-5*s),'avant_bras_g':RX(av+10-7*s)}
    pose(f,d,dz=-.035+.012*math.cos(4*math.pi*p))
for i in range(0,33,4): marche(i,i/32)
push('marche',True)
for i,p in enumerate((0,.25,.5,.75,1)): pose(i*12,{'colonne':RX(6+2*math.sin(2*math.pi*p)),'poitrine':RX(10),'tete':RX(4)@RY(10),'bras_d':RX(-8+3*math.sin(2*math.pi*p)),'bras_g':RX(-4-3*math.sin(2*math.pi*p)),'hanches':RY(2*math.sin(2*math.pi*p))},dz=-.01)
push('repos')
marche(0,0); pose(6,{'colonne':RX(-6),'poitrine':RX(-8),'tete':RX(-12),'bras_d':RX(-150),'avant_bras_d':RX(-120),'bras_g':RX(-140),'avant_bras_g':RX(-110),'cuisse_d':RX(-12),'tibia_d':RX(8)},dz=-.02)
pose(10,{'colonne':RX(26),'poitrine':RX(34),'cou':RX(30),'tete':RX(18),'bras_d':RX(-55),'avant_bras_d':RX(-40),'bras_g':RX(-62),'avant_bras_g':RX(-48),'cuisse_d':RX(-30),'tibia_d':RX(0),'cuisse_g':RX(14),'tibia_g':RX(24)},dz=-.06,dy=-.10)
pose(14,{'colonne':RX(28),'poitrine':RX(36),'cou':RX(30),'tete':RX(18),'bras_d':RX(-45),'avant_bras_d':RX(-30),'bras_g':RX(-50),'avant_bras_g':RX(-38),'cuisse_d':RX(-30),'tibia_d':RX(0),'cuisse_g':RX(14),'tibia_g':RX(24)},dz=-.06,dy=-.10); marche(24,0)
push('attaque')
marche(0,0); pose(5,{'hanches':RX(-14),'tete':RX(-30),'bras_d':RX(-40)@RZ(-25),'bras_g':RX(-40)@RZ(25),'cuisse_d':RX(-8),'tibia_d':RX(20),'cuisse_g':RX(-8),'tibia_g':RX(20)},dz=-.03,dy=.03)
pose(14,{'hanches':RX(-66),'tete':RX(-70),'bras_d':RX(-80)@RZ(-50),'bras_g':RX(-84)@RZ(55),'cuisse_d':RX(-46),'tibia_d':RX(-10),'cuisse_g':RX(-52),'tibia_g':RX(-18)},dz=-HANCHE*.62,dy=.18)
fin={'hanches':RX(-90),'tete':RX(-90)@RY(20),'bras_d':RX(-90)@RZ(-62),'bras_g':RX(-90)@RZ(70),'avant_bras_d':RX(-90)@RZ(-40),'avant_bras_g':RX(-90)@RZ(95),'cuisse_d':RX(-90)@RZ(-8),'tibia_d':RX(-90)@RZ(-8),'cuisse_g':RX(-90)@RZ(12),'tibia_g':RX(-90)@RZ(4)}
pose(20,fin,dz=-HANCHE+.10,dy=.30); pose(23,fin,dz=-HANCHE+.125,dy=.30); pose(26,fin,dz=-HANCHE+.10,dy=.30); pose(40,fin,dz=-HANCHE+.10,dy=.30)
push('mort')
