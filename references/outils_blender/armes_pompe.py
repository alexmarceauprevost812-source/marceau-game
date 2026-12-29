# fusil a pompe (coque visuelle originale) : canon le long de +Y a z=0, tube magasin dessous
R=.0195; PT={}
N_FILE='arme_1970_fusil_pompe'; N_ROOT='fusil_pompe_1970'; N_MAT='fusil_pompe_1970'
CUL=.068; RACK=False; R_DO=.0098; L_DO=.030; POMPE=.085; ZT=-.031
M_bl=mat('bleui',(.022,.024,.030),(.38,.38,.40),.32,.9,wear=.45,rust=.12)
M_noy=mat('noyer',(.20,.075,.028),(.34,.17,.085),.42,0,edge_rough=.6,edge_metal=0,wear=.25,wood=True)
M_car=mat('cartouche',(.50,.03,.02),(.62,.10,.08),.45,0,edge_rough=.5,edge_metal=0,wear=.2)
M_cao=mat('caoutchouc',(.014,.014,.014),(.05,.05,.05),.80,0,edge_rough=.7,edge_metal=0,wear=.12)
def bx(n,x0,x1,y0,y1,z0,z1,bev=0): return box(n,(min(x0,x1),y0,z0),(max(x0,x1),y1,z1),bev)
o=bx('corps',-.021,.021,0,.205,-.046,.023); cut(o,bx('ej',.004,.04,.095,.168,-.012,.016),bx('port',-.0125,.0125,.098,.190,-.06,-.034)); bevel(o,.004,3); PT['corps']=setm(o,M_bl)
o=cyl('culasse',.0125,.098,.165,x=.006,z=.002); bevel(o,.0008,2); PT['culasse']=setm(o,M_steel)
o=cyl('canon',.0108,.205,.740); cut(o,cyl('t',.0088,.70,.76,seg=32)); join(o,cyl('col',.0138,.205,.236)); bevel(o,.0007,2); PT['canon']=setm(o,M_bl)
o=cyl('mire_avant',.0030,.722,.731,z=.0128,seg=16); PT['mire_avant']=setm(o,M_brass)
o=cyl('tube_magasin',.0118,.205,.610,z=ZT); join(o,cyl('cap',.0130,.600,.620,z=ZT),bx('bague',-.0150,.0150,.580,.596,ZT-.0140,.0125,.003)); bevel(o,.0007,2); PT['tube_magasin']=setm(o,M_bl)
pts=[(math.cos(t*2*math.pi/14)*.0080,.400+.190*t/(14*12),ZT+math.sin(t*2*math.pi/14)*.0080) for t in range(14*12+1)]
PT['ressort']=setm(tube('ressort',pts,.0011,res=2,smooth=.01),M_steel)
o=cyl('pompe',.0225,.300,.465,z=ZT,seg=40); cut(o,cyl('t',.0122,.28,.48,z=ZT))
for i in range(10):
    y=.312+i*.0150; r=cyl('r',.03,y,y+.0065,z=ZT); cut(r,cyl('i',.0206,y-.01,y+.02,z=ZT)); cut(o,r)
cut(o,bx('top',-.03,.03,.29,.48,-.0125,.02)); bevel(o,.0012,2); setm(o,M_noy)
b=bx('barre',-.0170,-.0135,.175,.305,ZT-.0045,ZT+.0045); join(b,bx('barre2',.0135,.0170,.175,.305,ZT-.0045,ZT+.0045)); setm(b,M_bl); join(o,b); o.name='pompe'; PT['pompe']=o
o=prism('crosse',[(.002,.020),(-.055,.016),(-.330,-.012),(-.338,-.020),(-.338,-.128),(-.325,-.136),(-.150,-.078),(-.105,-.070),(-.080,-.105),(-.050,-.108),(-.030,-.060),(.002,-.046)],-.0165,.0165); bevel(o,.008,4); setm(o,M_noy)
p=bx('plaque',-.0170,.0170,-.352,-.338,-.134,-.016,.004); setm(p,M_cao); join(o,p); o.name='crosse'; PT['crosse']=o
o=tube('pontet',[(0,.018,-.046),(0,.016,-.076),(0,.028,-.086),(0,.068,-.086),(0,.082,-.074),(0,.086,-.046)],.0025,res=3); turn(o,Matrix.Diagonal((2.6,1,1,1))); PT['pontet']=setm(o,M_bl)
o=prism('detente',[(.048,-.046),(.058,-.046),(.0585,-.058),(.0625,-.072),(.0595,-.0735),(.0535,-.062)],-.0035,.0035,.0011); PT['detente']=setm(o,M_steel)
o=cyl('chargeur',.0095,.120,.172,z=-.030,seg=24); bevel(o,.0008,2); PT['chargeur']=setm(o,M_car)       # la cartouche qu'on insere
o=cyl('balle',.0099,.111,.121,z=-.030,seg=24); join(o,cyl('b',.0108,.1085,.1115,z=-.030,seg=24)); PT['balle']=setm(o,M_brass)   # son culot en laiton
P_DET=(0,.053,-.046); P_RES=(0,.400,ZT); P_FL=(0,.742,0); P_DO=(.024,.132,.004)
A_SIL=(0,.740,0); A_VIS=(0,.105,.023); A_POI=(0,.530,ZT-.0118)
S_HR="((0,-.062,-.084),ID)"; S_HL="((0,.385,-.044),Q_SH)"; P_MR=(0,.146,-.052); S_QM="Q_SH"; D_MAG=(0,0,-1); P_CU=(.05,.13,0)
ORDER=[('ressort',(0,.26,0),0),('culasse',(0,-.30,.05),0),('canon',(0,.30,.03),0),('tube_magasin',(0,.30,-.03),0),('pompe',(0,.10,-.15),0),('detente',(0,0,-.16),0),('pontet',(0,0,-.21),0),('mire_avant',(0,.36,.10),0),('crosse',(0,-.26,0),0),('chargeur',(0,0,-.22),0)]
# ---------- animations propres au fusil a pompe ----------
INCL=(6,50,0); DINCL=(0,-.01,.02); CIEL=(58,6,8); POCHE=(-.05,-.22,-.36)
def _coup(f0):                      # coup de pompe : arriere puis avant, la main gauche suit, la culasse s'ouvre
    for f,d in ((f0,0),(f0+3,-POMPE),(f0+5,-POMPE),(f0+8,0)):
        key('pompe',f,(0,d,0)); key('culasse',f,(0,d*.8,0)); hand(MG,f,Vector(HL[0])+Vector((0,d,0)),HL[1])
def _ejecte(f0):
    key('douille',f0-1,sc=H,rot=(0,0,0)); key('douille',f0,(.012,0,0),sc=1,rot=(0,0,20)); key('douille',f0+4,(.16,-.05,.07),sc=1,rot=(80,0,220)); key('douille',f0+6,(.22,-.08,.02),sc=H,rot=(140,0,300))
def _cartouche(t0):                 # une cartouche : de la poche a la trappe sous le boitier, puis poussee dedans
    MRv=Vector(P_MR)
    for f,d,r,sc in ((t0,POCHE,-40,H),(t0+1,POCHE,-40,1),(t0+8,(0,-.012,-.050),-18,1),(t0+11,(0,0,0),0,1),(t0+12,(0,0,0),0,H)):
        key('chargeur',f,d,rot=(r,0,0),sc=sc); hand(MG,f,MRv+Vector(d),QM)
    key('root',t0+10,DINCL,rot=INCL); key('root',t0+11,(0,-.01,.027),rot=INCL); key('root',t0+13,DINCL,rot=INCL)
def _fixe(fin):
    hand(MD,0,*HR); hand(MD,fin,*HR); key('flash_tir',0,sc=H); key('flash_tir',fin,sc=H)
def anim_tir():                     # 0,67 s : le coup part, puis coup de pompe et cartouche vide ejectee
    key('root',0,rot=(0,0,0)); key('root',1,(0,-.022,.006),rot=(4.5,0,0)); key('root',3,(0,-.016,.004),rot=(3,0,0)); key('root',7,rot=(0,0,0)); key('root',16,rot=(0,0,0))
    key('detente',0,rot=(-14,0,0)); key('detente',3,rot=(-14,0,0)); key('detente',5,rot=(0,0,0)); key('detente',16,rot=(0,0,0))
    key('flash_tir',0,sc=1.5,rot=(0,0,0)); key('flash_tir',1,sc=.9,rot=(0,25,0)); key('flash_tir',2,sc=H,rot=(0,25,0)); key('flash_tir',16,sc=H,rot=(0,0,0))
    hand(MG,0,*HL); hand(MD,0,*HR); hand(MD,16,*HR); key('pompe',0); key('culasse',0); _coup(6); _ejecte(9)
    hand(MG,16,*HL); key('pompe',16); key('culasse',16); key('douille',0,sc=H); key('douille',16,sc=H)
def anim_recharge(nom,combat):      # 3 cartouches une par une, arme vers le ciel, coup de pompe
    X=30 if combat else 0; L=100+X; z=(0,0,0); k=lambda f,dl,r: key('root',f,dl,rot=r)
    k(0,z,z); k(8,DINCL,INCL); hand(MG,0,*HL); hand(MG,4,*HL); key('chargeur',0,sc=1); key('pompe',0); key('culasse',0)
    for i in range(3): _cartouche(11+i*17)
    key('chargeur',60,sc=1); k(60,DINCL,INCL); hand(MG,58,Vector(P_MR),QM); hand(MG,67,*HL); k(70,(0,.03,.04),CIEL)
    if combat:
        for q in range(X//3): k(72+q*3,(.003*(-1)**q,.03,.055+.004*(q%2)),(62+1.5*(-1)**q,6,8+1.2*(-1)**q))
    k(76+X,(0,.03,.04),CIEL); _coup(77+X); k(79+X,(0,.016,.034),(55,6,8)); k(84+X,(0,.036,.044),(61,6,8)); k(88+X,(0,.03,.04),CIEL); k(L,z,z)
    hand(MG,L,*HL); key('pompe',L); key('culasse',L); key('chargeur',L,sc=1); hand(MD,0,*HR); hand(MD,L,*HR); hide(L); push(nom)
def anim_extra():
    z=(0,0,0)
    key('root',0,rot=z); key('root',3,(0,-.006,0),rot=(1,0,0)); key('root',8,rot=z); key('pompe',0); key('culasse',0); _coup(0); _ejecte(3); _fixe(8); key('douille',8,sc=H); push('pompe',linear=('douille',))
    key('root',0,z,rot=z); key('root',8,DINCL,rot=INCL); hand(MG,0,*HL); hand(MG,3,*HL); hand(MG,8,Vector(P_MR)+Vector(POCHE),QM); _fixe(8); key('douille',0,sc=H); key('douille',8,sc=H); push('recharge_debut')
    key('root',0,DINCL,rot=INCL); _cartouche(0); hand(MG,17,Vector(P_MR)+Vector(POCHE),QM); key('chargeur',13,POCHE,rot=(-40,0,0),sc=H); key('chargeur',17,POCHE,rot=(-40,0,0),sc=H); key('root',17,DINCL,rot=INCL); _fixe(17); key('douille',0,sc=H); key('douille',17,sc=H); push('recharge_cartouche')
    key('root',0,DINCL,rot=INCL); key('root',9,z,rot=z); hand(MG,0,Vector(P_MR)+Vector(POCHE),QM); hand(MG,9,*HL); key('chargeur',0,sc=1); key('chargeur',22,sc=1); key('pompe',0); key('culasse',0); _coup(11); key('root',13,(0,-.006,0),rot=(1,0,0)); key('root',22,z,rot=z); hand(MG,22,*HL); key('pompe',22); key('culasse',22); _fixe(22); key('douille',0,sc=H); key('douille',22,sc=H); push('recharge_fin')
