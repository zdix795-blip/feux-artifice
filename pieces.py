"""pieces.py SCRATCH : fabrique les pieces 3D des feux d'artifice (etincelles), tout est calcule ici"""
import sys,os,glob,json; S=sys.argv[1]; sys.path[:0]=[S+'/vflib']; import numpy as np
os.chdir(S+'/fart'); rng=np.random.default_rng(3)
RO,OR,JA,VE,BL,VI,RS,BC,TU,FE=range(10)
def sphere(n,j=.5):
    i=np.arange(n)+.5; z=1-2*i/n; a=np.pi*(1+5**.5)*i; d=np.stack([np.sqrt(1-z*z)*np.cos(a),np.sqrt(1-z*z)*np.sin(a),z],1)+rng.normal(0,j/np.sqrt(n),(n,3)); return d/np.linalg.norm(d,axis=1)[:,None]
def ecrire(nom,tr): # (queue, tete, largeur, couleur) ; 3 lames visibles des deux cotes, normales tournees vers la lampe (l'origine)
    V=[]
    for q,t,w,col,*nb in tr:
        nb=nb[0] if nb else 3
        ax=t-q; L=np.linalg.norm(ax); ax=ax/L; m=(q+t)/2; c=-m/max(np.linalg.norm(m),1e-6); u=np.cross(ax,[.31,.77,.55]); u/=np.linalg.norm(u); v=np.cross(ax,u); uv=((col*128+64)/2048,.5)
        for k in range(nb):
            a=np.pi*k/nb; s=u*np.cos(a)+v*np.sin(a); g=np.cross(ax,s); h=t-ax*min(L*.35,w*1.6)
            for sg in(1,-1):
                n=c+g*sg*.12; n/=np.linalg.norm(n)
                for T in((q,h-s*w/2,h+s*w/2),(h-s*w/2,h+s*w/2,t)): V+=[[*p,*n,*uv] for p in T]
    v=np.array(V).round(5); np.savetxt('f/out/%s.v'%nom,v,'%.5f'); np.savetxt('f/out/%s.t'%nom,np.arange(len(v)).reshape(-1,3),'%d'); print(nom,len(tr),'traits',end=' ; ')
K=1.75 # freinage de l'air
ray=lambda t:1-np.exp(-K*t)
chute=lambda t:3.4*(t-(1-np.exp(-1.1*t))/1.1) # metres, les etincelles tombent doucement
T=[.05,.12,.2,.3,.42,.56,.72,.9,1.1,1.32,1.56,1.82,2.1,2.4,2.72,3.06,3.42,3.8]
def boule(pre,couches): # couches : (n, rayon, largeur, couleurs selon le temps, duree de la trainee, vie)
    P=[]
    for n,R,w,cols,tr,vie in couches: P.append((sphere(n,.8),R*rng.uniform(.86,1.07,n),vie*rng.uniform(.72,1.05,n),rng.uniform(-.38,.38,n)))
    for k,t in enumerate(T):
        L=[]
        for (d,r,v,dec),(n,R,w,cols,tr,vie) in zip(P,couches):
            pos=lambda i,t:d[i]*r[i]*ray(t)-np.array([0,0,chute(t)])
            for i in range(n):
                if t>v[i]: continue
                f=min(1,(v[i]-t)/.5); q=pos(i,max(.0,t-tr*(1+t*.5))); p=pos(i,t)+d[i]*.35*w; col=[c for a,c in cols if t>=a+(dec[i] if a else 0)][-1]
                L.append((q,p,w*(.5+.5*f)*(1+.16*t if t>.2 else .7),col))
                if col==JA: # saule : un long fil d'or qui retombe, et quelques etincelles
                    ch=lambda a:pos(i,max(.02,t-a))-np.array([0,0,1.9*a*a])
                    ages=np.array([.18,.55,1.0,1.55])*min(1,.35+t*.3)
                    for a0,a1,w1 in zip(ages[1:],ages,(.42,.30,.18)): L.append((ch(a0),ch(a1),w*w1,JA,2))
                    for a in rng.uniform(.3,1.5,2): b=ch(a)+rng.normal(0,.5,3); L.append((b+[0,0,.8],b,w*rng.uniform(.4,.7),JA if rng.random()<.6 else BC,2))
        ecrire('%s%02d'%(pre,k),L)
ROUGEP,KRAFT,NOIR,BLEUP,METAL,PAPIER=range(10,16)
def gerbe(pre,TT,E,G=3.4): # E : (vecteur portee, largeur, couleurs, trainee, vie, longueur du fil en secondes, lames)
    ch=lambda t:G*(t-(1-np.exp(-1.1*t))/1.1)
    for k,t in enumerate(TT):
        L=[]
        for v,w,cols,tr,vie,fil,nb in E:
            if t>vie: continue
            z=np.array([0,0,1.]); pos=lambda a:v*ray(max(.0,t-a))-z*ch(max(0,t-a)); u=v/np.linalg.norm(v); f=min(1,(vie-t)/.5); col=[c for a,c in cols if t>=a][-1]; g=w*(.45+.55*f)*(1+.12*t if t>.2 else .75)
            L.append((pos(min(tr*(1+t*.4),t)),pos(0)+u*.3*w,g,col,nb))
            if fil: # long fil : la trainee reste derriere et tombe
                n=5; ag=np.linspace(min(.12,t*.3),min(fil,t*.93),n+1); P=[pos(a)-z*G*.28*a*a for a in ag]
                for j in range(n):
                    if np.linalg.norm(P[j]-P[j+1])>.05 and rng.random()>.10*j: L.append((P[j+1],P[j],g*(.62-.09*j),JA,2))
        ecrire('%s%02d'%(pre,k),L)
def vecs(d,R,lo=.9,hi=1.06): return d*(R*rng.uniform(lo,hi,len(d)))[:,None]
def tourne(p,a,b): # inclinaison
    ca,sa,cb,sb=np.cos(a),np.sin(a),np.cos(b),np.sin(b); return p@np.array([[1,0,0],[0,ca,-sa],[0,sa,ca]]).T@np.array([[cb,-sb,0],[sb,cb,0],[0,0,1]]).T
def solide(nom,F): # F : (3 points, couleur) ; normales vers l'exterieur donnees par l'ordre
    V=[]
    for a,b,c,col in F:
        a,b,c=map(np.array,(a,b,c)); n=np.cross(b-a,c-a).astype(float); n/=max(np.linalg.norm(n),1e-9); V+=[[*p,*n,(col*128+64)/2048,.5] for p in (a,b,c)]
    v=np.array(V).round(5); np.savetxt('f/out/%s.v'%nom,v,'%.5f'); np.savetxt('f/out/%s.t'%nom,np.arange(len(v)).reshape(-1,3),'%d'); print(nom,len(F),'faces',end=' ; ')
def tube(x,y,z0,z1,r0,r1,col,haut=None,n=16):
    F=[]; q=lambda i,r,z:(x+r*np.cos(2*np.pi*i/n),y+r*np.sin(2*np.pi*i/n),z)
    for i in range(n):
        a,b,c,d=q(i,r0,z0),q(i+1,r0,z0),q(i+1,r1,z1),q(i,r1,z1); F+=[(a,b,c,col),(a,c,d,col),((x,y,z1),d,c,col if haut is None else haut),((x,y,z0),b,a,col)]
    return [f for f in F if np.linalg.norm(np.cross(np.subtract(f[1],f[0]),np.subtract(f[2],f[0])))>1e-9]
def pave(x0,x1,y0,y1,z0,z1,col,haut=None):
    P=[(x,y,z) for z in(z0,z1) for y in(y0,y1) for x in(x0,x1)]; F=[]
    for a,b,c,d,k in((0,2,3,1,col),(4,5,7,6,col if haut is None else haut),(0,1,5,4,col),(2,6,7,3,col),(0,4,6,2,col),(1,3,7,5,col)): F+=[(P[a],P[b],P[c],k),(P[a],P[c],P[d],k)]
    return F
TB=[.06,.14,.24,.36,.5,.68,.9,1.15,1.45,1.8,2.15,2.5]; TW=[.06,.14,.26,.42,.62,.86,1.15,1.5,1.9,2.3,2.75,3.2,3.7,4.2,4.75,5.3]; TP=[.06,.14,.26,.42,.62,.86,1.15,1.5,1.9,2.35,2.85,3.35]; TH=[.06,.14,.25,.4,.58,.8,1.05,1.4,1.8,2.25,2.7]
def autres():
    U=lambda a,b:rng.uniform(a,b)
    for i,(c1,c2) in enumerate([(RO,JA),(VE,BC),(BL,BC),(VI,TU),(JA,RO),(RS,VI)]): # pivoines : six couleurs, avec un coeur d'une autre couleur
        gerbe('fa_b%d'%(i+1),TB,[(v,.6,[(0,c1)],.3,U(1.9,2.65),0,3) for v in vecs(sphere(150,.8),45)]+[(v,.55,[(0,c2)],.18,U(1.5,2.2),0,2) for v in vecs(sphere(34),19)])
    gerbe('fa_w',TW,[(v,.46,[(0,JA)],.3,U(4.4,5.6),2.5,2) for v in vecs(sphere(125,1.),47,.75,1.06)],8.) # saule
    P=[]
    for i in range(18): # palmier : grosses branches, pointes vertes
        a=2*np.pi*(i*.618); e=np.sin(U(-.15,1.35)); d=np.array([np.cos(a)*np.sqrt(1-e*e),np.sin(a)*np.sqrt(1-e*e),e])
        for j in range(7): v=(d+rng.normal(0,.035,3))*50*U(.72,1.05); P.append((v,.7,[(0,OR),(.75+U(-.2,.2),VE)],.3,U(2.7,3.5),1.5,2))
    gerbe('fa_p',TP,P,8.)
    t=np.linspace(0,2*np.pi,96,endpoint=False); h=np.stack([16*np.sin(t)**3,0*t,13*np.cos(t)-5*np.cos(2*t)-2*np.cos(3*t)-np.cos(4*t)+2],1)/16
    H=[(v*36+rng.normal(0,.5,3),.85,[(0,RS)],.16,U(2.3,2.9),0,3) for v in h]+[(v*29+rng.normal(0,.6,3),.6,[(0,RO)],.14,U(2.1,2.8),0,2) for v in h[::2]]
    gerbe('fa_h',TH,H,1.6)
    t=np.linspace(0,2*np.pi,84,endpoint=False); c=np.stack([np.cos(t),np.sin(t),0*t],1)
    gerbe('fa_r',TH,[(v,.6,[(0,TU)],.22,U(2.,2.8),0,3) for v in vecs(sphere(80),21)]+[(v,.75,[(0,VI)],.16,U(2.2,2.85),0,3) for v in vecs(tourne(c,-.12,.35),44,.985,1.015)]+[(v,.75,[(0,JA)],.16,U(2.2,2.85),0,3) for v in vecs(tourne(c,-.95,-.5),36,.985,1.015)],2.)
    L=[] # etoile blanche filante (chandelle, batterie)
    for _ in range(150): z=-rng.exponential(5)-.5; e=.08+abs(z)*.045; p=np.array([rng.normal(0,e),rng.normal(0,e),z]); L.append((p-np.array([p[0]*.3,p[1]*.3,U(.5,1.4)]),p,U(.14,.36),BC,2))
    ecrire('fa_e0',L+[(np.array([0,0,-5.5]),np.array([0,0,.5]),1.5,BC,3)])
    for k in range(2): # boule d'etincelles (cierge, petards)
        L=[]
        for d in sphere(120,2): r=U(.05,.34); q=r*U(.25,.7); L.append((d*q,d*r,U(.0035,.0075),BC,2))
        for d in sphere(26,2): r=U(.2,.36); L+=[(d*r,d*r+rng.normal(0,.035,3),.004,BC,2) for _ in range(3)]
        ecrire('fa_s%d'%k,L+[(d*.004,d*.05,.03,BC,2) for d in sphere(14)])
    N=300; ph,vz,a,s=rng.random(N),rng.uniform(5.,8.6,N),rng.uniform(0,2*np.pi,N),np.abs(rng.normal(0,.95,N)); li=vz/9.8*rng.uniform(1.,1.75,N); co=np.where(rng.random(N)<.72,JA,BC)
    for k in range(8): # fontaine : boucle de 8 images, origine a 1,7 m du sol
        L=[]
        for i in range(N):
            u=((ph[i]+k/8)%1)*li[i]; pos=lambda u:np.array([np.cos(a[i])*s[i]*u,np.sin(a[i])*s[i]*u,vz[i]*u-4.9*u*u-1.7+.3]); q,p=pos(max(0,u-.055)),pos(u)
            if p[2]>-1.7 and np.linalg.norm(p-q)>.01: L.append((q,p,.026*(1-.5*u/li[i]),co[i],2))
        ecrire('fa_f%02d'%k,L)
    solide('fa_o_fontaine',tube(0,0,0,.02,.085,.085,NOIR)+tube(0,0,.02,.24,.058,.058,BLEUP,ROUGEP,20)+sum([tube(0,0,z,z+.012,.0595,.0595,JA,n=20) for z in(.03,.075,.185,.222)],[])+sum([tube(.0585*np.cos(k*np.pi/4),.0585*np.sin(k*np.pi/4),.105,.165,.008,.008,JA,n=4) for k in range(8)],[])+tube(0,0,.24,.30,.030,.018,PAPIER,NOIR))
    F=pave(-.24,.24,-.18,.18,0,.30,BLEUP,KRAFT)+pave(-.243,.243,-.183,.183,.10,.17,ROUGEP)+pave(-.246,.246,-.186,.186,.125,.145,JA)
    for i in range(4):
        for j in range(3): F+=tube(-.165+.11*i,-.11+.11*j,.30,.315,.042,.042,PAPIER,NOIR,12)
    solide('fa_o_batterie',F)
    solide('fa_o_chandelle',tube(0,0,0,.62,.026,.026,ROUGEP,NOIR)+sum([tube(0,0,z,z+.03,.0275,.0275,JA) for z in(.08,.24,.40,.56)],[]))
    solide('fa_o_fusee',tube(0,0,.55,.88,.034,.034,BLEUP)+tube(0,0,.62,.66,.0355,.0355,JA)+tube(0,0,.76,.80,.0355,.0355,ROUGEP)+tube(0,0,.88,1.0,.04,.001,ROUGEP)+tube(.036,0,0,.8,.006,.006,KRAFT,n=6))
    solide('fa_o_mortier',tube(0,0,0,.03,.24,.24,NOIR)+tube(0,0,.03,.72,.115,.115,METAL,NOIR,24)+tube(0,0,.60,.64,.12,.12,ROUGEP,n=24)+tube(0,0,.08,.12,.12,.12,ROUGEP,n=24))
    solide('fa_o_cierge',tube(0,0,-.17,.0,.0018,.0018,METAL,n=6)+tube(0,0,0,.19,.0042,.0038,NOIR,n=8))
    F=[]
    for i in range(16): # chapelet couche au sol, le long de x
        for sg in(-1,1):
            for a_,b_,c_,k_ in tube(0,0,.006,.075,.012,.012,ROUGEP,PAPIER,8): m=lambda p:(sg*p[2],p[1]*sg+i*.034-.27,p[0]+.013); F.append((m(a_),m(c_),m(b_),k_))
    solide('fa_o_petards',F+pave(-.004,.004,-.36,.29,.004,.012,KRAFT))
    # la boite qu'on porte : carton decore, six tubes qui depassent ; face avant = -y
    F=pave(-.29,.29,-.20,.20,0,.30,KRAFT,NOIR)+pave(-.293,.293,-.203,.203,.0,.05,BLEUP)+pave(-.293,.293,-.203,.203,.225,.285,ROUGEP)+pave(-.295,.295,-.205,.205,.213,.225,JA)+pave(-.295,.295,-.205,.205,.285,.297,JA)
    for i in range(3):
        for j in(-1,1): F+=tube((i-1)*.18,j*.092,.30,.40,.074,.074,(ROUGEP,BLEUP)[(i+j)%2],NOIR,20)+tube((i-1)*.18,j*.092,.385,.403,.077,.077,JA,NOIR,20)
    for sg in(-1,1): # une etoile sur chaque grande face
        for k in range(10):
            r=lambda q:(.075,.031)[q%2]; w=lambda q:np.pi/2+q*np.pi/5; P=lambda q:(sg*r(q)*np.cos(w(q)),sg*.2035,.135+r(q)*np.sin(w(q))); t3=(P(k),P(k+1),(0,sg*.2035,.135))
            n=np.cross(np.subtract(t3[1],t3[0]),np.subtract(t3[2],t3[0])); F.append((*(t3 if n[1]*sg>0 else t3[::-1]),ROUGEP))
    solide('fa_o_boite',F+tube(.27,-.205,.30,.34,.004,.004,PAPIER,n=6))
    # la telecommande : bouton rouge cote -y, antenne en haut ; l'origine est au milieu de la main
    F=pave(-.030,.030,-.013,.013,-.075,.075,NOIR)+pave(-.0305,.0305,-.0135,.0135,.050,.058,JA)
    F=[(tuple(a_),tuple(b_),tuple(c_),k_) for a_,b_,c_,k_ in F]; rond=lambda x0,z0,r,y0,col,n=14:[(lambda a,b,c:(a,b,c,col))(*[(p[0]+x0,-p[2],p[1]+z0) for p in(t_[0],t_[1],t_[2])]) for t_ in tube(0,0,.0,y0,r,r*.92,col,n=n)]
    F+=rond(0,.018,.021,.017,METAL)+rond(0,.018,.017,.024,ROUGEP)+rond(-.013,-.035,.006,.016,PAPIER,8)+rond(.013,-.035,.006,.016,VE,8)
    solide('fa_o_telecommande',F+tube(.021,0,.075,.23,.0028,.0018,METAL,n=6)+tube(.021,0,.228,.238,.005,.005,ROUGEP,n=8))
def ciel(): # l'evenement : deux pivoines de plus, et "le champ" : 24 petits feux a la fois sur une sphere de 60 m, en boucle de 36 images
    U=lambda a,b:rng.uniform(a,b); V8=[RO,JA,VE,BL,VI,RS,TU,FE]
    gerbe('fa_b7',TB,[(v,.62,[(0,V8[int(U(0,8))])],.3,U(1.9,2.65),0,3) for v in vecs(sphere(160,.8),45)]) # arc-en-ciel
    gerbe('fa_b8',TB,[(v,.6,[(0,TU)],.3,U(1.9,2.65),0,3) for v in vecs(sphere(140,.8),45)]+[(v,.6,[(0,RS)],.2,U(1.5,2.2),0,2) for v in vecs(sphere(46),22)])
    N,D=24,2.88; C=sphere(N,.35)*60; ph=rng.permutation(N)/N*D; E=[]
    for i in range(N):
        c1=V8[i%8]; c2=[c1,BC,JA][int(U(0,3))]; R=U(9,17); d=sphere(34,.8); E.append([(d[j]*R*U(.88,1.06),c1 if j%4 else c2,U(1.2,1.75)) for j in range(34)])
    z=np.array([0,0,1.])
    for k in range(36):
        L=[]
        for i in range(N):
            t=(k*D/36-ph[i])%D+.04
            for v,c,vie in E[i]:
                if t>vie: continue
                pos=lambda a:C[i]+v*ray(max(0,t-a)*1.5)-z*2.2*max(0,t-a)**2; f=min(1,(vie-t)/.45); q,p=pos(min(.26,t*.9)),pos(0)
                if np.linalg.norm(p-q)>.05: L.append((q,p,.55*(.4+.6*f),c,2))
        ecrire('fa_n%02d'%k,L)
if __name__=='__main__':
    for f in glob.glob('f/out/*')+glob.glob('f/dst/fa_*')+glob.glob('pret/*'): os.remove(f)
    boule('fa_a',[(300,52,.5,[(0,RO),(1.5,JA)],.34,3.9),(80,24,.6,[(0,BL)],.2,2.6)]) # chrysantheme rouge qui finit en or, coeur bleu
    for k in range(4): # crepitement final : petits points blancs et or, tires au hasard
        d=sphere(150,2); ecrire('fa_c%d'%k,[(d[i]*r-u,d[i]*r+u,.95,BC if i%3 else JA) for i,r,u in((i,rng.uniform(26,56),rng.normal(0,.6,3)) for i in range(150))])
    for k in range(3): # comete de la montee : tete en (0,0,0), etincelles dessous
        L=[]
        for _ in range(230):
            z=-rng.exponential(7.5)-.8; e=.10+abs(z)*.05; p=np.array([rng.normal(0,e),rng.normal(0,e),z]); L.append((p-np.array([p[0]*.3,p[1]*.3,rng.uniform(.5,1.6)]),p,rng.uniform(.16,.42),JA if rng.random()<.7 else OR))
        L+=[(np.array([0,0,-7.5]),np.array([0,0,-.4]),.95,JA)]; ecrire('fa_m%d'%k,L)
    autres(); ciel()
