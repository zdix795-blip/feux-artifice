import sys,os,json; S=sys.argv[1]; os.chdir(S+'/fart'); sys.path[:0]=[S+'/vflib',S+'/gar',S+'/golf']
from PIL import Image,ImageDraw
from ltex import *; A=2048
C=[(255,30,14),(255,150,20),(255,205,80),(60,255,70),(40,110,255),(170,50,255),(255,70,170),(255,255,255),(40,240,230),(255,90,10),(176,18,24),(150,108,66),(20,20,22),(26,50,140),(112,114,118),(228,222,206)]
d=Image.new('RGB',(A,A),(255,255,255)); q=ImageDraw.Draw(d)
for i,c in enumerate(C): q.rectangle([i*128,0,i*128+127,A],fill=c)
d.save('fa_d.png'); Image.new('RGB',(A,A),(0,235,0)).save('fa_s.png'); Image.new('RGB',(A,A),(128,128,255)).save('fa_n.png')
V_='vehicles/ttdb_vehicles.ttpf'; os.makedirs('tx',exist_ok=True)
json.dump({'d':add('fa_d.png','fa_td',V_,0x162C3AE44608AE28,'tx/fa_td.dgtex',True),'s':add('fa_s.png','fa_ts',V_,0x1D753FE1FF19BC1D,'tx/fa_ts.dgtex',False),'n':add('fa_n.png','fa_tn',V_,0xAA51F3D9BF4F914A,'tx/fa_tn.dgtex',False)},open('nom_fa.json','w')); print(open('nom_fa.json').read())
