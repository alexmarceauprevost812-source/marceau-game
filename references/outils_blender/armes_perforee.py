# mitraillette 1950 a manchon perfore, chargeur courbe sur le cote, crosse triangle (coque visuelle originale)
R=.0195; PT={}
N_FILE='arme_1950_mitraillette_perforee'; N_ROOT='mitraillette_perforee_1950'; N_MAT='mitraillette_perforee_1950'
M_park=mat('parkerise',(.040,.046,.046),(.32,.32,.33),.55,.7,wear=.4,rust=.12)
M_bkn=mat('plastique_noir',(.018,.018,.018),(.08,.08,.08),.55,0,edge_rough=.6,edge_metal=0,wear=.2)
XR=lambda x,y,z:Matrix.Translation((x,y,z))@Matrix.Rotation(-math.pi/2,4,'Z')
def bx(n,x0,x1,y0,y1,z0,z1,bev=0): return box(n,(min(x0,x1),y0,z0),(max(x0,x1),y1,z1),bev)
o=cyl('corps',R,0,.470); cut(o,cyl('t',R-.0026,.006,.50))
cut(o,bx('f',.004,.04,.050,.172,-.0042,.0042),bx('ej',.004,.04,.178,.216,-.008,.012))
for j in range(8):
    for i in range(6):
        a=i*math.pi/3+(j%2)*math.pi/6
        cut(o,turn(cyl('h',.0050,-.005,.03,seg=20),Matrix.Translation((0,.262+j*.026,0))@Matrix.Rotation(a,4,'Y')@Matrix.Rotation(-math.pi/2,4,'Z')))
join(o,cyl('cap',R+.0018,-.016,.006),cyl('r1',R+.0016,.226,.236),cyl('nez',R+.0014,.462,.474)); bevel(o,.0006,2); PT['corps']=setm(o,M_park)
o=cyl('canon',.0080,.215,.478); cut(o,cyl('t',.0046,.45,.49,seg=32)); bevel(o,.0007,2); PT['canon']=setm(o,M_steel)
o=cyl('culasse',R-.0036,.085,.215); join(o,turn(cyl('h',.0045,.010,.042,seg=24),XR(0,.160,0)),turn(cyl('k',.0078,.040,.048,seg=24),XR(0,.160,0))); bevel(o,.0007,2); PT['culasse']=setm(o,M_steel)
pts=[(math.cos(t*2*math.pi/14)*.0125,.012+.070*t/(14*10),math.sin(t*2*math.pi/14)*.0125) for t in range(14*10+1)]
PT['ressort']=setm(tube('ressort',pts,.0012,res=2,smooth=.01),M_steel)
o=bx('logement',-.050,-.012,.186,.226,-.0115,.0115); cut(o,bx('t',-.06,-.02,.190,.222,-.0090,.0090)); cut(o,cyl('t',R-.001,.1,.3)); bevel(o,.0011,3); PT['logement_chargeur']=setm(o,M_park)
Rc,W=.32,.0158; th=[.62*i/14 for i in range(15)]
CP=lambda t,w:(.206+Rc*(1-math.cos(t))+w*math.cos(t), -.022-Rc*math.sin(t)+w*math.sin(t))
o=prism('chargeur',[CP(t,W) for t in th]+[CP(t,-W) for t in reversed(th)],-.0086,.0086); turn(o,Matrix.Rotation(math.pi/2,4,'Y')); bevel(o,.0011,3); PT['chargeur']=setm(o,M_mag)
o=cyl('balle',.0044,.199,.214,x=-.026,seg=24); join(o,cyl('b',.0042,.214,.223,x=-.026,seg=24,r2=.0014)); PT['balle']=setm(o,M_brass)
o=prism('boitier_detente',[(.045,-.012),(.045,-.040),(.060,-.046),(.150,-.046),(.172,-.030),(.172,-.012)],-.0125,.0125); cut(o,cyl('t',R-.0004,-.01,.25)); bevel(o,.0018,3); PT['boitier_detente']=setm(o,M_park)
o=prism('poignee_arriere',[(.118,-.044),(.086,-.132),(.078,-.138),(.050,-.138),(.046,-.130),(.078,-.044)],-.014,.014); bevel(o,.005,4); PT['poignee_arriere']=setm(o,M_bkn)
o=prism('detente',[(.136,-.046),(.146,-.046),(.1465,-.060),(.1505,-.073),(.1475,-.0745),(.1415,-.063)],-.0035,.0035,.0011); PT['detente']=setm(o,M_steel)
o=tube('pontet',[(0,.120,-.046),(0,.120,-.078),(0,.130,-.086),(0,.158,-.086),(0,.168,-.076),(0,.170,-.030)],.0024,res=3); turn(o,Matrix.Diagonal((2.6,1,1,1))); PT['pontet']=setm(o,M_park)
E=lambda n,p:[prism(n,p,s*.0075-.001,s*.0075+.001,.0005) for s in (1,-1)]
e=E('e',[(.004,.016),(.030,.016),(.026,.034),(.010,.034)]); o=bx('mire_arriere',-.0045,.0045,.015,.019,.017,.032); cut(o,cyl('t',.0019,.0,.03,z=.0265,seg=16)); join(o,*e); PT['mire_arriere']=setm(o,M_park)
e=E('e',[(.440,.016),(.464,.016),(.460,.034),(.448,.034)]); o=bx('mire_avant',-.001,.001,.450,.453,.017,.030); join(o,*e); PT['mire_avant']=setm(o,M_park)
o=bx('crosse',-.009,.009,-.262,-.010,-.012,.004)
for i in range(8): cut(o,turn(cyl('h',.0048,-.03,.03,seg=20),Matrix.Translation((0,-.040-i*.027,0))@Matrix.Rotation(math.pi/2,4,'X')))
bevel(o,.0012,2); join(o,tube('b',[(0,.030,-.024),(0,-.020,-.030),(0,-.255,-.104)],.0055,res=4),bx('pl',-.013,.013,-.272,-.258,-.112,.008,.003)); PT['crosse']=setm(o,M_park)
P_DET=(0,.142,-.046); P_RES=(0,.012,0); P_FL=(0,.480,0); P_DO=(.014,.197,.004)
A_SIL=(0,.508,0); A_VIS=(0,.125,R); A_POI=(0,.360,-.0195)
S_HR="((0,.080,-.092),ID)"; S_HL="((0,.340,-.009),Q_SH)"; P_MR=(-.175,.245,0); S_QM="Q_MAG"; D_MAG=(-1,0,0); P_CU=(.060,.160,0)
ORDER=[('ressort',(0,-.26,0),0),('culasse',(0,-.30,0),0),('canon',(0,.30,0),0),('logement_chargeur',(-.16,0,.03),0),('boitier_detente',(0,0,-.16),0),('detente',(0,0,-.22),0),('pontet',(0,0,-.27),0),('poignee_arriere',(0,-.03,-.24),0),('mire_arriere',(0,0,.13),0),('mire_avant',(0,0,.13),0),('crosse',(0,-.28,0),0),('chargeur',(-.26,0,0),0)]
