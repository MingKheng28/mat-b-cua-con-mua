from pathlib import Path
import sys, json, struct, math, wave, subprocess
import numpy as np
from PIL import Image, ImageDraw, ImageFont
from math import sin,cos,pi
base=Path(__file__).parent

import imageio_ffmpeg
pack=base
art=pack/'Concept'
F=lambda n:ImageFont.truetype('C:/Windows/Fonts/arial.ttf',n)
B=lambda n:ImageFont.truetype('C:/Windows/Fonts/arialbd.ttf',n)
palette={'skin':(.58,.31,.19),'hair':(.036,.028,.024),'shirt':(.095,.16,.25),'seam':(.19,.29,.38),'trouser':(.115,.12,.13),'shoe':(.08,.09,.1),'sole':(.61,.55,.44),'ivory':(.78,.72,.58),'metal':(.37,.40,.40),'black':(.055,.065,.065),'teal':(.12,.32,.31),'red':(.58,.18,.11),'ochre':(.63,.43,.19)}
class Model:
 def __init__(self): self.parts=[]
 def poly(self,n,m,v,t):self.parts.append((n,m,np.array(v,float),np.array(t,int)))
 def rings(self,n,m,rings,k=18):
  v=[(x+a*cos(2*pi*i/k),y,z+b*sin(2*pi*i/k)) for x,y,z,a,b in rings for i in range(k)]
  t=[]
  for j in range(len(rings)-1):
   for i in range(k):
    a=j*k+i;b=j*k+(i+1)%k;t.extend([(a,a+k,b),(b,a+k,b+k)])
  for i in range(1,k-1):t.extend([(0,i,i+1),((len(rings)-1)*k,(len(rings)-1)*k+i+1,(len(rings)-1)*k+i)])
  self.poly(n,m,v,t)
 def ell(self,n,m,c,r):
  x,y,z=c;a,b,d=r;self.rings(n,m,[(x,y+b*sin(th),z,max(.0001,a*cos(th)),max(.0001,d*cos(th))) for th in np.linspace(-pi/2,pi/2,11)])
 def box(self,n,m,c,sz):
  x,y,z=c;a,b,d=[s/2 for s in sz]
  vs=[];ts=[]
  for normal,u,v in [((1,0,0),(0,1,0),(0,0,1)),((-1,0,0),(0,0,1),(0,1,0)),((0,1,0),(0,0,1),(1,0,0)),((0,-1,0),(1,0,0),(0,0,1)),((0,0,1),(1,0,0),(0,1,0)),((0,0,-1),(0,1,0),(1,0,0))]:
   j=len(vs)
   for su,sv in [(-1,-1),(1,-1),(1,1),(-1,1)]:
    vs.append(np.array(c)+(np.array(normal)+su*np.array(u)+sv*np.array(v))*np.array([a,b,d]))
   ts.extend([(j,j+1,j+2),(j,j+2,j+3)])
  self.poly(n,m,vs,ts)
 def write(self,key,view=(.35,.10)):
  buf=bytearray();acc=[];views=[];meshes=[];nodes=[];mats=list(palette)
  def add(arr,ty,ct,target):
   while len(buf)%4:buf.append(0)
   pos=len(buf);s=arr.tobytes();buf.extend(s);views.append(dict(buffer=0,byteOffset=pos,byteLength=len(s),target=target)); a=dict(bufferView=len(views)-1,componentType=ct,count=len(arr),type=ty)
   if ty=='VEC3':a.update(min=arr.min(axis=0).tolist(),max=arr.max(axis=0).tolist())
   acc.append(a);return len(acc)-1
  for n,m,v,t in self.parts:
   org=(v.max(axis=0)+v.min(axis=0))/2;vv=v-org
   norms=np.zeros(v.shape);cr=np.cross(v[t[:,1]]-v[t[:,0]],v[t[:,2]]-v[t[:,0]])
   for ii in range(3):np.add.at(norms,t[:,ii],cr)
   norms/=np.maximum(1e-12,np.linalg.norm(norms,axis=1,keepdims=True))
   p=add(vv.astype('<f4'),'VEC3',5126,34962);normal=add(norms.astype('<f4'),'VEC3',5126,34962);ind=add(t.flatten().astype('<u2'),'SCALAR',5123,34963)
   meshes.append(dict(name=n,primitives=[dict(attributes={'POSITION':p,'NORMAL':normal},indices=ind,material=mats.index(m))]));nodes.append(dict(name=n,mesh=len(meshes)-1,translation=org.tolist()))
  j=dict(asset=dict(version='2.0',generator='Mat B procedural mesh studio'),scene=0,scenes=[dict(nodes=list(range(len(nodes))))],nodes=nodes,meshes=meshes,materials=[dict(name=m,pbrMetallicRoughness=dict(baseColorFactor=[*palette[m],1],metallicFactor=.46 if m=='metal' else 0,roughnessFactor=.68),doubleSided=True) for m in mats],buffers=[dict(byteLength=len(buf))],bufferViews=views,accessors=acc)
  h=json.dumps(j,separators=(',',':')).encode();h+=b' '*(-len(h)%4);buf+=b'\0'*(-len(buf)%4)
  data=struct.pack('<4sII',b'glTF',2,28+len(h)+len(buf))+struct.pack('<I4s',len(h),b'JSON')+h+struct.pack('<I4s',len(buf),b'BIN\0')+buf
  (pack/'3D'/f'{key}.glb').write_bytes(data)
  self.preview(key,*view)
  return dict(file=key+'.glb',nodes=len(nodes),triangles=sum(len(t) for _,_,_,t in self.parts))
 def preview(self,key,yaw,elev):
  faces=[];allpts=[]
  for n,m,v,t in self.parts:
   X=v[:,0]*cos(yaw)-v[:,2]*sin(yaw);Z=v[:,0]*sin(yaw)+v[:,2]*cos(yaw);Y=v[:,1]*cos(elev)-Z*sin(elev);depth=v[:,1]*sin(elev)+Z*cos(elev)
   pts=np.column_stack([X,-Y]);allpts.append(pts)
   vv=v[t];cr=np.cross(vv[:,1]-vv[:,0],vv[:,2]-vv[:,0]);cr=cr/np.maximum(np.linalg.norm(cr,axis=1,keepdims=True),1e-12)
   lighting=.70+.30*np.maximum(0,cr@np.array([-.45,.71,.54]))
   for tri,light in zip(t,lighting):faces.append((depth[tri].mean(),pts[tri],tuple((np.array(palette[m])**.69*255*light).astype(int))))
  allv=np.vstack(allpts);lo=allv.min(axis=0);hi=allv.max(axis=0);scale=min(940/(hi[0]-lo[0]),610/(hi[1]-lo[1]));img=Image.new('RGB',(1040,690),'#e5dfd1');dr=ImageDraw.Draw(img)
  for _,pts,col in sorted(faces,key=lambda x:x[0]):dr.polygon([tuple(q) for q in ((pts-(lo+hi)/2)*scale+[520,340])],fill=col)
  img.save(base/(key+'_preview.png'))
def hand(m,side,x,y,z):
 sign=side
 m.rings('Palm_'+str(side),'skin',[(x,y+d,z+dz,a,b) for d,dz,a,b in [(-.070,.006,.035,.014),(-.035,.006,.045,.019),(.002,0,.036,.018),(.035,0,.025,.016)]])
 for k,(dx,l) in enumerate([(-.028,.064),(-.010,.078),(.009,.083),(.028,.074)]):
  xc=x+dx*sign;m.rings(f'Finger_{side}_{k}','skin',[(xc+sign*dx*.15*f,y-.055-l*f,z+.007+.018*f*f,r,r*.8) for f,r in [(1,.004),(.91,.0068),(.63,.008),(.36,.009),(0,.010)]],12)
 m.rings('Thumb_'+str(side),'skin',[(x+sign*d,y+h,z+.016,r,r*.8) for d,h,r in [(.059,-.072,.006),(.057,-.060,.009),(.049,-.039,.013),(.031,-.012,.016)]],12)
def arms(m):
 for s in [-1,1]:
  x=s*.306;m.rings('Sleeve_'+str(s),'shirt',[(x,.799,.025,.037,.038),(s*.299,.92,0,.047,.047),(s*.257,1.135,-.008,.055,.06),(s*.196,1.333,0,.073,.083),(s*.155,1.365,0,.063,.064)])
  m.rings('Cuff_'+str(s),'seam',[(x,.795,.025,.039,.039),(x,.824,.024,.041,.041)])
  hand(m,s,x,.770,.030)
def legs(m):
 for s in [-1,1]:
  x=s*.095;m.rings('Trouser_'+str(s),'trouser',[(x,.108,.005,.058,.059),(x,.22,-.008,.061,.06),(s*.10,.48,.012,.068,.074),(s*.104,.67,0,.089,.094),(s*.095,.866,0,.103,.111)])
  m.ell('Sole_'+str(s),'sole',(x,.035,.042),(.067,.027,.133))
  m.ell('Canvas_'+str(s),'shoe',(x,.077,.035),(.066,.047,.127))
  for i in range(3):m.box(f'Lace_{s}_{i}','sole',(x,.109,.042+i*.018),(.067,.006,.005))
stats=[];m=Model();legs(m);arms(m)
m.rings('Shirt','shirt',[(0,.78,0,.168,.117),(0,.84,0,.185,.119),(0,1.00,0,.145,.102),(0,1.19,.002,.177,.121),(0,1.31,0,.20,.105),(0,1.36,0,.14,.087),(0,1.387,0,.072,.064)])
m.rings('Neck','skin',[(0,1.346,0,.053,.053),(0,1.462,0,.057,.055)])
m.rings('Face','skin',[(0,y,z,a,b) for y,z,a,b in [(1.418,.023,.034,.046),(1.45,.019,.065,.064),(1.49,.006,.085,.080),(1.54,0,.091,.085),(1.60,-.004,.087,.083),(1.626,-.006,.070,.066)]])
m.ell('Hair_cap','hair',(0,1.594,-.019),(.098,.072,.09))
m.ell('Bob_back','hair',(0,1.513,-.05),(.096,.114,.061))
for s in [-1,1]:
 m.ell('Bob_side'+str(s),'hair',(s*.080,1.532,-.018),(.025,.10,.055))
 m.ell('Eye'+str(s),'hair',(s*.039,1.538,.076),(.012,.0033,.004))
 m.ell('Brow'+str(s),'hair',(s*.040,1.55,.075),(.016,.003,.003))
m.ell('Nose','skin',(0,1.512,.083),(.012,.019,.014));m.ell('Lips','red',(0,1.476,.078),(.016,.003,.003));m.box('Placket','seam',(0,1.08,.114),(.012,.45,.008));m.box('Chest_pocket','seam',(-.087,1.21,.106),(.07,.067,.009))
for i in range(5):m.ell('Shirt_button'+str(i),'ivory',(0,.91+i*.079,.122),(.004,.004,.003))
stats.append(m.write('An_full'));m=Model();arms(m);stats.append(m.write('An_hands',(.4,.10)));m=Model();legs(m);stats.append(m.write('An_legs'))
m=Model();m.box('Cassette_body','metal',(0,.088,0),(.45,.176,.19));m.box('Faceplate','black',(0,.094,.097),(.43,.14,.009))
for s in [-1,1]:
 x=s*.102;m.box('Well_'+str(s),'metal',(x,.109,.105),(.177,.076,.011));m.box('Window_'+str(s),'black',(x,.111,.114),(.14,.047,.008))
 for k in [-1,1]:m.ell(f'Reel_{s}_{k}','ivory',(x+k*.042,.110,.120),(.013,.013,.003));m.ell(f'Hub_{s}_{k}','black',(x+k*.042,.110,.123),(.005,.005,.002))
 for i,label in enumerate(['Stop','Play','Rew','Fwd','Copy']):m.box(f'{label}_{s}','red' if i==4 else 'ivory',(x+(i-2)*.029,.043,.114),(.026,.017,.021))
stats.append(m.write('Deck_keys',(-.28,.28)))
m=Model();glyphs={'W':['10101','10101','10101','11011','10001'],'A':['01110','10001','11111','10001','10001'],'S':['01111','10000','01110','00001','11110'],'D':['11110','10001','10001','10001','11110'],'E':['11111','10000','11110','10000','11111'],'J':['01111','00010','00010','10010','01100']}
for i,key in enumerate(['W','A','S','D','E','J']):
 x=(i-2.5)*.025;m.box('Key_'+key,'teal',(x,.005,0),(.022,.010,.022))
 for row,line in enumerate(glyphs[key]):
  for col,v in enumerate(line):
   if v=='1':m.box(f'{key}_{row}_{col}','ivory',(x+(col-2)*.002,.0103,(row-2)*.002),(.002,.0006,.002))
stats.append(m.write('Input_keys',(-.12,1.02)))
(base/'meshes.json').write_text(json.dumps(stats),encoding='utf8')
# Original sound study, 24 seconds, synchronized with editorial camera movements.
rate=48000;dur=24;N=rate*dur;rng=np.random.default_rng(42);t=np.arange(N)/rate
noise=rng.normal(0,1,N);rain=np.convolve(noise,np.ones(9)/9,mode='same');signal=.057*rain*(.85+.15*np.sin(t*.9))
for sec,hz in [(6.65,620),(6.80,910),(12.55,145),(18.55,185),(18.88,220)]:
 u=t-sec;en=np.exp(-np.maximum(u,0)*(10 if hz>500 else 19))*(u>=0)
 signal+=en*(.14*np.sin(2*pi*hz*u)+.045*np.sin(2*pi*hz*2.67*u))
for sec,hz in [(4,147),(10,175),(17,165)]:
 u=t-sec;signal+=.018*np.sin(2*pi*hz*u)*np.clip(u,0,1)*np.exp(-np.maximum(u,0)*.63)*(u>=0)
signal*=np.minimum(np.clip(t/.9,0,1),np.clip((dur-t)/1.3,0,1))
wav=base/'study.wav'
with wave.open(str(wav),'wb') as w:w.setparams((1,2,rate,0,'NONE','not compressed'));w.writeframes((np.clip(signal,-1,1)*32767).astype('<i2').tobytes())
ff=imageio_ffmpeg.get_ffmpeg_exe();out=pack/'Video'/'V01_Mat_B.mp4';size=(1280,720);fps=24
cmd=[ff,'-loglevel','error','-y','-f','rawvideo','-pix_fmt','rgb24','-s','1280x720','-r',str(fps),'-i','-','-i',str(wav),'-c:v','libx264','-preset','veryfast','-crf','19','-pix_fmt','yuv420p','-c:a','aac','-b:a','128k','-movflags','+faststart','-shortest',str(out)]
proc=subprocess.Popen(cmd,stdin=subprocess.PIPE)
shots=[('hero',.50,.48,'Sân chung','Mưa ngoài sân'),('foley',.34,.55,'Gian bếp','Hai tiếng gáo chạm men'),('room',.56,.47,'Phòng trực','Tiếng phím bật'),('room',.29,.68,'Mặt B của cơn mưa','Cuộn băng chạy')]
for h,(name,cx,cy,title,caption) in enumerate(shots):
 im=Image.open(art/(name+'.png')).convert('RGB');iw,ih=im.size
 for f in range(144):
  u=f/143;e=u*u*(3-2*u);scale=(1.03+.07*e) if h!=3 else (1.38+.06*e)
  sw=min(iw,ih*16/9)/scale;sh=sw*9/16;left=np.clip((cx+.015*e)*iw-sw/2,0,iw-sw);top=np.clip(cy*ih-sh/2,0,ih-sh);frame=im.resize(size,Image.Resampling.BILINEAR,box=(left,top,left+sw,top+sh))
  d=ImageDraw.Draw(frame,'RGBA')
  if h==3 and f>32:
   d.rectangle([66,490,670,606], fill=(16,27,29,193));d.text((88,503),'MẶT B CỦA CƠN MƯA',font=B(44),fill='#f0eadb');d.text((89,566),'Phác dựng không khí và nhịp âm thanh',font=F(21),fill='#dcd2ba')
  if 14<f<110:
   box=d.textbbox((0,0),caption,font=F(21));d.rounded_rectangle((66,643,96+box[2],685),radius=5,fill=(16,26,28,189));d.text((80,651),caption,font=F(21),fill='white')
  if h==0 and f<12:frame=Image.blend(Image.new('RGB',size,'#101818'),frame,f/12)
  if h==3 and f>124:frame=Image.blend(frame,Image.new('RGB',size,'#101818'),(f-124)/19)
  proc.stdin.write(frame.tobytes())
  if f==74:frame.save(base/f'shot{h}.jpg')
proc.stdin.close();assert proc.wait()==0
print(stats, out.stat().st_size)
