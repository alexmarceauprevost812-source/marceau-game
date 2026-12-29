# fusil de precision a verrou (coque visuelle originale, sans marque) : canon le long de +Y a z=0
R=.0195; PT={}
N_FILE='arme_2027_fusil_precision'; N_ROOT='fusil_precision_2027'; N_MAT='fusil_precision_2027'
CUL=.095; R_DO=.0060; L_DO=.034
M_tan=mat('sable',(.33,.26,.165),(.46,.45,.43),.55,.35,wear=.4,rust=0)
M_noir=mat('noir',(.020,.020,.022),(.26,.26,.27),.48,.7,wear=.3,rust=0)
M_pol=mat('polymere',(.016,.016,.017),(.06,.06,.06),.70,0,edge_rough=.6,edge_metal=0,wear=.15)
M_ver=mat('verre',(.015,.03,.05),(.015,.03,.05),.08,.2,wear=0)
XR=lambda x,y,z:Matrix.Translation((x,y,z))@Matrix.Rotation(-math.pi/2,4,'Z')
ZR=lambda x,y,z:Matrix.Translation((x,y,z))@Matrix.Rotation(math.pi/2,4,'X')
def bx(n,x0,x1,y0,y1,z0,z1,bev=0): return box(n,(min(x0,x1),y0,z0),(max(x0,x1),y1,z1),bev)
def rail(y0,y1,z):
    r=bx('rail',-.0105,.0105,y0,y1,z,z+.008)
    for i in range(int((y1-y0)/.02)): cut(r,bx('c',-.03,.03,y0+.008+i*.02,y0+.014+i*.02,z+.004,z+.02))
    return r
# boitier
o=bx('corps',-.022,.022,-.020,.262,-.040,.026); cut(o,bx('ej',.004,.04,.105,.195,-.004,.018),bx('al1',-.03,-.0205,.030,.090,-.028,-.006),bx('al2',.0205,.03,.205,.250,-.028,.010)); bevel(o,.004,3)
join(o,bx('puits',-.0175,.0175,.124,.224,-.064,-.040,.003),rail(-.015,.262,.026)); PT['corps']=setm(o,M_tan)
# culasse a traction droite : cylindre + levier a boule
o=cyl('culasse',.0105,.020,.200,x=.004,z=.004); join(o,turn(cyl('h',.0045,.010,.052,seg=20),XR(0,.085,-.004)),turn(cyl('k',.0105,.048,.066,seg=20),XR(0,.085,-.004))); bevel(o,.0008,2); PT['culasse']=setm(o,M_noir)
pts=[(.004+math.cos(t*2*math.pi/12)*.0055,.025+.095*t/(12*11),.004+math.sin(t*2*math.pi/12)*.0055) for t in range(12*11+1)]
PT['ressort']=setm(tube('ressort',pts,.0009,res=2,smooth=.01),M_steel)
# canon et frein de bouche
o=cyl('canon',.0105,.200,.925); fr=cyl('frein',.0150,.920,.985); cut(fr,cyl('a',.0055,.90,1.0,seg=24))
for y0 in (.934,.952,.968): cut(fr,bx('p',-.03,.03,y0,y0+.009,-.0065,.0065))
join(o,fr,cyl('col',.0135,.200,.270)); bevel(o,.0007,2); PT['canon']=setm(o,M_noir)
# garde-main ajoure
o=bx('garde_main',-.0205,.0205,.262,.640,-.030,.026); cut(o,cyl('t',.0160,.25,.66,z=-.002,seg=24))
for i in range(8): cut(o,bx('f',-.04,.04,.290+i*.042,.318+i*.042,-.004,.006))
for i in range(6): cut(o,bx('f',-.006,.006,.300+i*.055,.335+i*.055,-.05,-.02))
bevel(o,.0045,3); join(o,rail(.262,.640,.026),bx('r2',.0205,.0245,.520,.620,-.012,.006,.001)); PT['garde_main']=setm(o,M_tan)
# detente, pontet, poignee
o=prism('detente',[(.092,-.040),(.102,-.040),(.1025,-.052),(.1065,-.066),(.1035,-.0675),(.0975,-.056)],-.0035,.0035,.0011); PT['detente']=setm(o,M_steel)
o=tube('pontet',[(0,.072,-.040),(0,.071,-.070),(0,.082,-.079),(0,.112,-.079),(0,.122,-.070),(0,.124,-.040)],.0024,res=3); turn(o,Matrix.Diagonal((2.6,1,1,1))); PT['pontet']=setm(o,M_tan)
o=prism('poignee_arriere',[(.078,-.040),(.046,-.128),(.038,-.134),(.010,-.134),(.006,-.126),(.038,-.040)],-.0140,.0140); bevel(o,.005,4)
for s in (1,-1):
    for i in range(11): cut(o,bx('g',s*.0128,s*.03,-.01,.09,-.0566-i*.0064,-.0546-i*.0064))
PT['poignee_arriere']=setm(o,M_pol)
# chargeur et sa premiere balle
o=prism('chargeur',[(.132,-.040),(.216,-.040),(.212,-.126),(.128,-.126)],-.0135,.0135); bevel(o,.0018,3)
for s in (1,-1): cut(o,bx('n',s*.0125,s*.03,.145,.200,-.112,-.060))
PT['chargeur']=setm(o,M_pol)
o=cyl('balle',.0058,.140,.185,z=-.035,seg=20); join(o,cyl('b',.0054,.185,.207,z=-.035,seg=20,r2=.0012)); PT['balle']=setm(o,M_brass)
# crosse squelette avec appui-joue et plaque de couche
o=bx('crosse',-.0120,.0120,-.300,-.018,-.004,.018,.003); join(o,prism('bas',[(-.018,-.030),(-.018,-.052),(-.300,-.098),(-.300,-.076)],-.010,.010,.003),bx('m1',-.009,.009,-.150,-.132,-.062,-.002,.002),bx('m2',-.009,.009,-.305,-.285,-.100,.018,.002),bx('ch',-.0150,.0150,-.030,-.016,-.056,.022,.003))
for y in (-.215,-.125): join(o,turn(cyl('pt',.0035,0,.020,seg=12),ZR(0,y,.016)))
setm(o,M_tan); n=bx('joue',-.0165,.0165,-.250,-.090,.034,.050,.005); join(n,bx('plaque',-.0170,.0170,-.335,-.305,-.112,.030,.005)); setm(n,M_pol); join(o,n); o.name='crosse'; PT['crosse']=o
# lunette sur deux colliers
ZL=.066
ob=cyl('ob',.0265,.300,.410,z=ZL); cut(ob,cyl('t',.0240,.385,.42,z=ZL)); oc=cyl('oc',.0205,-.050,.020,z=ZL); cut(oc,cyl('t',.0178,-.06,-.040,z=ZL))
o=cyl('lunette',.0150,.018,.272,z=ZL); join(o,cyl('cone',.0150,.270,.302,z=ZL,r2=.0265),ob,oc,cyl('bg',.0222,-.046,-.030,z=ZL),cyl('bloc',.0175,.105,.150,z=ZL),turn(cyl('v',.0110,0,.018,seg=24),ZR(0,.128,ZL+.016)),turn(cyl('v2',.0110,0,.018,seg=24),XR(.016,.128,ZL)),turn(cyl('v3',.0095,0,.014,seg=24),XR(-.030,.128,ZL)))
for y in (.060,.215): join(o,cyl('an',.0180,y-.009,y+.009,z=ZL),bx('pied',-.0105,.0105,y-.010,y+.010,.033,ZL-.012,.002))
bevel(o,.0009,2); setm(o,M_noir); v=cyl('v',.0241,.3835,.3850,z=ZL); join(v,cyl('v',.0179,-.0415,-.0400,z=ZL)); setm(v,M_ver); join(o,v); o.name='lunette'; PT['lunette']=o
# bipied replie vers l'avant
o=bx('bipied',-.0150,.0150,.545,.585,-.046,-.030,.003)
for s in (1,-1): join(o,cyl('j',.0062,.565,.800,x=s*.0215,z=-.046,seg=14),cyl('p',.0085,.790,.820,x=s*.0215,z=-.046,seg=14),bx('ax',s*.012,s*.024,.556,.574,-.052,-.040,.002))
PT['bipied']=setm(o,M_noir)
P_DET=(0,.097,-.040); P_RES=(.004,.025,.004); P_FL=(0,.988,0); P_DO=(.026,.150,.008)
A_SIL=(0,.985,0); A_VIS=(0,.130,.034); A_POI=(0,.450,-.030)
S_HR="((0,.040,-.088),ID)"; S_HL="((0,.400,-.021),Q_SH)"; P_MR=(0,.172,-.112); S_QM="ID"; D_MAG=(0,0,-1); P_CU=(.070,.085,-.004)
ORDER=[('ressort',(0,-.26,0),0),('culasse',(0,-.32,.04),0),('canon',(0,.34,0),0),('garde_main',(0,.20,-.10),0),('detente',(0,0,-.16),0),('pontet',(0,0,-.21),0),('poignee_arriere',(0,-.03,-.24),0),('crosse',(0,-.28,0),0),('bipied',(0,.12,-.20),0),('lunette',(0,0,.17),0),('chargeur',(0,0,-.26),0)]
def anim_tir():        # 1,17 s : le coup part, puis la main droite tire la culasse et la repousse
    z=(0,0,0); cu=Vector(P_CU)
    key('root',0,rot=z); key('root',1,(0,-.030,.008),rot=(5.5,0,0)); key('root',3,(0,-.020,.005),rot=(3.5,0,0)); key('root',8,rot=z); key('root',14,rot=z); key('root',15,(0,-.006,0),rot=(.8,0,0)); key('root',18,rot=z); key('root',19,(0,.005,0),rot=z); key('root',22,rot=z); key('root',28,rot=z)
    key('detente',0,rot=(-14,0,0)); key('detente',3,rot=(-14,0,0)); key('detente',6,rot=z); key('detente',28,rot=z)
    key('flash_tir',0,sc=1.6,rot=z); key('flash_tir',1,sc=1.0,rot=(0,25,0)); key('flash_tir',2,sc=H,rot=(0,25,0)); key('flash_tir',28,sc=H,rot=z)
    hand(MG,0,*HL); hand(MG,28,*HL); hand(MD,0,*HR); hand(MD,6,*HR); hand(MD,11,cu,Q_CUL); hand(MD,15,cu+Vector((0,-CUL,0)),Q_CUL); hand(MD,19,cu,Q_CUL); hand(MD,26,*HR); hand(MD,28,*HR)
    for f,d in ((0,0),(11,0),(15,-CUL),(19,0),(28,0)): key('culasse',f,(0,d,0))
    key('douille',0,sc=H,rot=z); key('douille',13,sc=H,rot=z); key('douille',14,(.012,0,0),sc=1,rot=(0,0,20)); key('douille',18,(.17,-.05,.08),sc=1,rot=(80,0,220)); key('douille',20,(.24,-.08,.03),sc=H,rot=(140,0,300)); key('douille',28,sc=H)
