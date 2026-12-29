# revolver a six coups (coque visuelle originale) : canon le long de +Y a z=0, barillet centre a z=-.014
R=.0195; PT={}
N_FILE='arme_1960_revolver'; N_ROOT='revolver_1960'; N_MAT='revolver_1960'
CUL=.009; RACK=False; RECH='barillet'; DOUILLE=False; SORTI=(-.040,0,-.014); ZC=-.014
M_bl=mat('bleui',(.018,.020,.026),(.36,.36,.38),.30,.9,wear=.4,rust=.1)
M_cao=mat('caoutchouc',(.014,.014,.014),(.05,.05,.05),.80,0,edge_rough=.7,edge_metal=0,wear=.12)
XR=lambda x,y,z:Matrix.Translation((x,y,z))@Matrix.Rotation(-math.pi/2,4,'Z')
def bx(n,x0,x1,y0,y1,z0,z1,bev=0): return box(n,(min(x0,x1),y0,z0),(max(x0,x1),y1,z1),bev)
W=.0082
o=prism('corps',[(-.036,.012),(.064,.012),(.064,-.040),(.040,-.040),(.030,-.036),(-.010,-.038),(-.030,-.046),(-.044,-.040),(-.040,-.010)],-W,W)
cut(o,bx('fen',-.03,.03,.0015,.0585,-.0345,.0065)); bevel(o,.0018,3)
join(o,prism('bouclier',[(-.020,.008),(.001,.008),(.001,-.036),(-.014,-.036)],-.0175,.0175,.004),bx('mr',-.006,.006,-.034,-.022,.012,.016,.0008)); cut(o,bx('enc',-.0018,.0018,-.04,-.02,.0125,.02))
PT['corps']=setm(o,M_bl)
o=cyl('canon',.0086,.060,.170); cut(o,cyl('t',.0050,.14,.18,seg=28))
rib=bx('rib',-.0036,.0036,.064,.168,.0070,.0138,.0006)
for i in range(4): cut(rib,bx('v',-.02,.02,.076+i*.021,.090+i*.021,.0090,.0122))
join(o,rib,bx('lug',-.0062,.0062,.064,.164,-.020,-.005,.002),prism('ma',[(.150,.0138),(.168,.0138),(.168,.0178),(.162,.0218)],-.0016,.0016,.0005)); bevel(o,.0006,2); PT['canon']=setm(o,M_bl)
o=cyl('chargeur',.0192,.003,.057,z=ZC,seg=48)
for i in range(6):
    a=i*math.pi/3; cut(o,cyl('fl',.0068,.022,.07,x=math.cos(a)*.0226,z=ZC+math.sin(a)*.0226,seg=20))
    a+=math.pi/6; cut(o,cyl('ch',.0047,-.01,.07,x=math.cos(a)*.0122,z=ZC+math.sin(a)*.0122,seg=18))
bevel(o,.0006,2); join(o,cyl('axe',.0030,.057,.070,z=ZC,seg=16)); PT['chargeur']=setm(o,M_bl)
bl=[cyl('b',.0053,.0010,.0034,x=math.cos(i*math.pi/3+math.pi/6)*.0122,z=ZC+math.sin(i*math.pi/3+math.pi/6)*.0122,seg=18) for i in range(6)]
o=join(bl[0],*bl[1:]); o.name='balle'; PT['balle']=setm(o,M_brass)
o=prism('culasse',[(-.030,.010),(-.022,.010),(-.022,.022),(-.034,.036),(-.046,.034),(-.040,.026),(-.032,.022)],-.0034,.0034,.0010); PT['culasse']=setm(o,M_steel)
pts=[(math.cos(t*2*math.pi/10)*.0030,-.040+.0*t,-.060-.040*t/(10*8)+0*math.sin(t)) for t in range(10*8+1)]
pts=[(math.cos(t*2*math.pi/10)*.0030,-.034+math.sin(t*2*math.pi/10)*.0030,-.050-.040*t/80) for t in range(81)]
PT['ressort']=setm(tube('ressort',pts,.0007,res=2,smooth=.01),M_steel)
o=prism('crosse',[(-.006,-.036),(.014,-.044),(.006,-.070),(.012,-.092),(.002,-.112),(.008,-.134),(-.004,-.146),(-.056,-.140),(-.062,-.120),(-.048,-.070),(-.046,-.042),(-.030,-.036)],-.0150,.0150); bevel(o,.0058,4)
for s in (1,-1):
    for i in range(12): cut(o,bx('t',s*.0140,s*.03,-.08,.03,-.0612-i*.0062,-.0590-i*.0062))
PT['crosse']=setm(o,M_cao)
o=tube('pontet',[(0,.004,-.038),(0,.002,-.066),(0,.014,-.076),(0,.040,-.076),(0,.052,-.066),(0,.054,-.040)],.0024,res=3); turn(o,Matrix.Diagonal((2.6,1,1,1))); PT['pontet']=setm(o,M_bl)
o=prism('detente',[(.022,-.038),(.032,-.038),(.0320,-.050),(.0355,-.064),(.0325,-.0655),(.0265,-.054)],-.0033,.0033,.0010); PT['detente']=setm(o,M_steel)
P_DET=(0,.026,-.038); P_RES=(0,-.034,-.050); P_FL=(0,.172,0); P_DO=(.02,.03,0)
A_SIL=(0,.170,0); A_VIS=(0,.020,.0165); A_POI=(0,.120,-.020)
S_HR="((0,-.024,-.092),ID)"; S_HL="((0,-.026,-.160),Q_SH)"; P_MR=(-.050,.030,-.040); S_QM="Q_SH"; D_MAG=(-1,0,0); P_CU=(.03,-.03,.02)
ORDER=[('ressort',(0,-.10,-.06),0),('crosse',(0,-.06,-.18),0),('culasse',(0,-.14,.08),0),('detente',(0,0,-.16),0),('pontet',(0,0,-.20),0),('canon',(0,.22,0),0),('balle',(0,-.16,0),0),('chargeur',(-.20,0,0),0)]
