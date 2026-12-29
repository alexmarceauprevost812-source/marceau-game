# poses partagees : directions voulues des os -> rotations locales
import math
from mathutils import Vector,Matrix,Quaternion
def pose(A,curls,thumb=None,avb=None,sx=1):
    B=A.data.bones; tot={}
    def setd(n,d):
        b=B[n]; r=b.matrix_local.to_3x3(); rest=(b.tail_local-b.head_local).normalized()
        par=tot.get(b.parent.name,Quaternion()) if b.parent else Quaternion()
        q=rest.rotation_difference(d.normalized()) if d is not None else par; tot[n]=q
        l=par.inverted()@q; rq=r.to_quaternion(); A.pose.bones[n].rotation_quaternion=rq.inverted()@l@rq
    z=Vector((0,0,1))
    if avb: 
        # l'avant-bras tourne autour du poignet : on tourne l'os puis on recale le poignet
        b=B['avant_bras']; d=Vector((avb[0]*sx,avb[1],avb[2])); setd('avant_bras',d)
        rq=b.matrix_local.to_quaternion(); q=tot['avant_bras']; h=b.head_local; t=b.tail_local; off=t-(h+q@(t-h)); A.pose.bones['avant_bras'].location=rq.inverted()@off
        tot['main']=Quaternion(); b=B['main']; rq=b.matrix_local.to_quaternion(); A.pose.bones['main'].rotation_quaternion=rq.inverted()@(q.inverted())@rq
    else:
        A.pose.bones['avant_bras'].location=(0,0,0); setd('avant_bras',None); setd('main',None)
    for f in ('index','majeur','annulaire','auriculaire'):
        c=curls[f] if isinstance(curls,dict) else curls; s=0
        for i in range(3):
            n=f'{f}_{i+1}'; b=B[n]; rest=(b.tail_local-b.head_local).normalized(); s+=math.radians(c[i]); u=Vector((rest.x*(1-min(1,s)*.75),rest.y,0)).normalized()
            setd(n,u*math.cos(s)-z*math.sin(s))
    for i in range(3):
        d=thumb[i] if thumb else None; setd(f'pouce_{i+1}',Vector((d[0]*sx,d[1],d[2])) if d else None)
def key(A,f):
    for pb in A.pose.bones: pb.keyframe_insert('rotation_quaternion',frame=f)
    A.pose.bones['avant_bras'].keyframe_insert('location',frame=f)
POING=(58,72,58); PP=[(.86,.22,-.46),(.62,.42,-.66),(.25,.50,-.83)]
GRIP_AVB=(.62,.52,.10)
