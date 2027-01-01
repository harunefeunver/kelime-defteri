"""tool/words_*.txt -> assets/words.json. Kullanım: python3 tool/build_words.py en_US.txt
en_US.txt: https://github.com/open-dict-data/ipa-dict (MIT)"""
import json,random,sys,glob,os
here=os.path.dirname(os.path.abspath(__file__))
ipa={}
for l in open(sys.argv[1],encoding='utf8'):
    w,p=l.rstrip('\n').split('\t'); ipa[w]=p.split(',')[0].strip().strip('/').replace('ɫ','l')
alt={'neighbour':'neighbor','favourite':'favorite','behaviour':'behavior','analyse':'analyze','endeavour':'endeavor','fulfil':'fulfill'}
out=[];seen={};miss=[]
for f in sorted(glob.glob(here+'/words_*.txt')):
    for n,l in enumerate(open(f,encoding='utf8'),1):
        l=l.strip()
        if not l: continue
        if l[0]=='#': lv=l[1:]; continue
        a=l.split('|'); assert len(a)==4,(f,n,l)
        w,pos,tr,s=a
        assert w not in seen,(w,lv,seen[w]); seen[w]=lv
        assert pos in 'ifszbek' and s.count('*') in (2,4),(f,n,l)
        ps=[ipa.get(alt.get(x,x)) for x in w.lower().split()]
        if None in ps: miss.append(w)
        out.append(dict(w=w,p=pos,t=tr,s=s,l=lv,i='' if None in ps else ' '.join(ps)))
# alfabetik sıra benzer kelimeleri yan yana getirip karıştırır; sabit tohumla karıştır
random.Random(7).shuffle(out); out.sort(key=lambda o:o['l'])
json.dump(out,open(here+'/../assets/words.json','w',encoding='utf8'),ensure_ascii=False,separators=(',',':'))
from collections import Counter; print(len(out),Counter(o['l'] for o in out),'IPA yok:',miss)
