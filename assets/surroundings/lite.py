# Real map data -> assets/surroundings/lite.json: simple shapes in metres, Roblox axes (X, Y up, Z), origin = EF1 front door.
# Run inside the unpacked work-backup.tgz (see README) with: python3 lite.py <path of this repo>. Needs shapely, pyproj, scipy, pyarrow.
import sys;sys.path.insert(0,"scripts")
import common as c,frame as f,numpy as np,json,shapely,math
from shapely.geometry import Polygon,LineString,box,Point
g=lambda x,z:np.asarray(f.ground(np.atleast_1d(np.asarray(x,float)),-np.atleast_1d(np.asarray(z,float))))
FREE=box(-17,-16,54,14.5); EF1=box(-17,-19,83,14.5)
R1=lambda v,n=2:round(float(v),n)
def hexc(rgb): return ''.join('%02X'%max(0,min(255,round(255*v))) for v in rgb)
out={}
turn=math.degrees(math.atan2(f.U[1],f.U[0]))
# houses
H=[]
for n in json.load(open('out/neighbours.json')):
    P=np.array([f.xy(*p) for p in n['polygon']]); P[:,1]*=-1
    pol=Polygon(P).buffer(0)
    if pol.is_empty or pol.area<18: continue
    q=pol.centroid; r=math.hypot(q.x,q.y)
    if r>565/max(abs(q.x)/r,abs(q.y)/r) or (r>330 and pol.area<55) or pol.intersects(EF1): continue
    m=np.array(pol.minimum_rotated_rectangle.exterior.coords)
    e=m[1]-m[0]; w=np.hypot(*e); e2=m[2]-m[1]; d=np.hypot(*e2); fill=pol.area/(w*d)
    a=math.atan2(e[1],e[0])
    if n['ridge_dir_deg'] is not None and n['roof'] in('gable','hipped'):
        ra=-math.radians(n['ridge_dir_deg']-turn)
        if abs(math.cos(ra-a))<.7: w,d=d,w; a+=math.pi/2
    elif d>w: w,d=d,w; a+=math.pi/2
    if fill<.8: d*=max(fill/.9,.6)
    z0=n['base_z']-f.DOOR[2]; ev=n['eaves']-f.DOOR[2]; rd=n['ridge']-f.DOOR[2]
    ev=max(ev,z0+2.4)
    gable=n['roof'] in('gable','hipped') and rd-ev>.6
    low=min(z0,float(g(m[:4,0],m[:4,1]).min()))-.8
    H.append([R1(q.x),R1(low),R1(q.y),R1(math.degrees(-a),1),R1(w),R1(d),R1(ev-low),R1(min(rd-ev,d*.6)) if gable else 0,hexc(n['wall_rgb']),hexc(n['roof_rgb']),R1(z0-low),1 if n['roof']=='canopy' else 0])
out['houses']=H
# campus
C=[]
for b in f.campus()['buildings']:
    if b['id'] in(2836,2837): continue
    P=[(x,-y) for x,y in b['footprint']]; pol=shapely.simplify(Polygon(P).buffer(0),.8); pol=shapely.geometry.polygon.orient(pol)
    tr=[[[R1(x),R1(y)] for x,y in t.exterior.coords[:3]] for t in shapely.constrained_delaunay_triangles(pol).geoms]
    C.append(dict(id=b['id'],low=R1(b['ground_min']-1),floor=R1(b['floor_z']-f.DOOR[2]),roof=R1(b['roof_z']-f.DOOR[2]),storeys=b['storeys'],tris=tr,ring=[[R1(x),R1(y)] for x,y in pol.exterior.coords]))
out['campus']=C
solid=shapely.union_all([Polygon(b['ring']) for b in C]+[EF1])
# trees
T=[];rng=np.random.default_rng(3)
for t in json.load(open('out/trees.json')):
    x,y=f.xy(t[0],t[1]); z=-y; r=math.hypot(x,z)
    if max(abs(x),abs(z))>560 or solid.buffer(1.5).contains(Point(x,z)): continue
    if r>140 and rng.random()>(.62 if r<260 else .26): continue
    big=1 if r<260 else 1.45
    T.append([R1(x,1),R1(t[2]-f.DOOR[2],1),R1(z,1),R1(min(t[3],30)*(1+(big-1)*.3),1),R1(max(t[4],1.6)*big,1),1 if t[5]=='conifer' else 0])
out['trees']=T
# streets
W=dict(primary=8,secondary=7,tertiary=6.5,residential=5,unclassified=5,living_street=5,service=3.8,trunk=9,standard_gauge=3.6)
S=[];lim=box(-560,-560,560,560)
for s in f.features('transportation_segment'):
    w=W.get(s.get('class'))
    if not w: continue
    L=shapely.transform(s['geom'],lambda p:p*[1,-1]); L=L.intersection(lim if w>4 or w==3.6 else box(-300,-300,300,300)).difference(solid.buffer(.5))
    for l in getattr(L,'geoms',[L]):
        if l.is_empty or l.geom_type!='LineString' or l.length<4: continue
        l=shapely.segmentize(l.simplify(.7),20); p=np.array(l.coords); h=g(p[:,0],p[:,1])+.1
        for i in range(len(p)-1):
            t=np.linspace(.05,.95,7)[:,None]; m=p[i]+(p[i+1]-p[i])*t; up=float(np.clip((g(m[:,0],m[:,1])+.05-(h[i]+(h[i+1]-h[i])*t[:,0])).max(),0,1.6))
            S.append([R1(v) for v in(p[i,0],h[i]+up,p[i,1],p[i+1,0],h[i+1]+up,p[i+1,1])]+[w,1 if s['class']=='standard_gauge' else 0])
out['streets']=S
# the Eurofunk street and the yard between the buildings
Y=[]
PR=np.array(f.site()['street_profile']); PL=LineString([(q[0],-q[1]) for q in PR]); PD=np.array([PL.project(Point(q[0],-q[1])) for q in PR])
def flat(x,z): # height of the street itself: at its edges the ground falls away
    h=g(x,z); o=[]
    for a,b,k in zip(x,z,h):
        q=Point(a,b); o.append(max(k,float(np.interp(PL.project(q),PD,PR[:,2]))) if PL.distance(q)<9 else k)
    return np.array(o)
st=Polygon([(x,-y) for x,y in f.site()['walkable']['street']['polygon']]).buffer(0)
yard=shapely.union_all([st,box(30,14.5,70,33),box(70,12,120,20),Polygon([(-14,24),(27,24),(27,64),(6,64),(-6,48)])]).buffer(1.5).buffer(-1.5).difference(shapely.union_all([solid,box(-17,-19,54,13.5)]))
for q in getattr(yard,'geoms',[yard]):
    if q.geom_type!='Polygon' or q.area<5: continue
    cells=[]
    x0,z0,x1,z1=q.bounds
    for gx in np.arange(x0,x1,10.):
        for gz in np.arange(z0,z1,10.):
            k=q.intersection(box(gx,gz,gx+10,gz+10))
            cells+=[m for m in getattr(k,'geoms',[k]) if m.geom_type=='Polygon' and m.area>.05]
    for k in cells:
        for t in shapely.constrained_delaunay_triangles(k).geoms:
            p=np.array(t.exterior.coords[:3]); h=flat(p[:,0],p[:,1]); Y.append([R1(v) for i in range(3) for v in(p[i,0],h[i]+.06,p[i,1])])
out['yard']=Y
# river
V=[]
for s in f.features('base_water'):
    if s['geom'].geom_type in('Polygon','MultiPolygon') and s.get('class') in('river','water','pond','basin'):
        pol=shapely.transform(s['geom'],lambda p:p*[1,-1]).buffer(0).intersection(box(-565,-565,565,565)).simplify(1.6)
        for q in getattr(pol,'geoms',[pol]):
            if q.is_empty or q.area<40: continue
            for t in shapely.constrained_delaunay_triangles(q).geoms:
                p=np.array(t.exterior.coords[:3]); h=g(p[:,0],p[:,1]); V.append([R1(v) for i in range(3) for v in(p[i,0],h[i]+.25,p[i,1])])
out['water']=V
# mountains: polar rings from the edge of the voxel ground to 16 km; far ones are pulled closer without changing the view
NA,NR=72,9; EYE=2.
def pull(r): return np.where(r<1300,r,1300+1250*np.log(np.maximum(r,1300)/1300)/math.log(16000/1300))
G=[]
for i in range(NA):
    a=2*math.pi*i/NA; ca,sa=math.cos(a),math.sin(a); rb=556/max(abs(ca),abs(sa)); row=[]
    for k in range(NR+1):
        t=(16000/rb)**(1/NR); r=rb*t**k
        if k==0: h=float(g(r*ca,r*sa)[0])-1.5; m=h
        else:
            rr=r*t**np.linspace(-.45,.45,7)[:,None]; aa=a+np.linspace(-.5,.5,7)[None]*2*math.pi/NA
            q=g((rr*np.cos(aa)).ravel(),(rr*np.sin(aa)).ravel())-0
            w=min(1,max(0,(r-800)/2500)); m=float(q.mean()); h=(1-w)*float(g(r*ca,r*sa)[0])+w*(.35*m+.65*q.max())
        p=float(pull(np.array(r))); k2=p/r
        row.append([R1(p*ca,1),R1(EYE+(h-EYE)*k2,1),R1(p*sa,1),R1(h,0)])
    G.append(row)
out['mountains']=G
json.dump(out,open(''+sys.argv[1]+'/assets/surroundings/lite.json','w'),separators=(',',':'))
print({k:len(v) for k,v in out.items()},H[:2],S[0])
