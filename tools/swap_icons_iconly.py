"""Point every Material `Icon(...)` in the user app at [IconlyIcon] so it
paints the Iconly-style outline set (assets/ui_svgs/). Earn and admin are
left alone. Safe to re-run."""
import os,re,sys
ROOT=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','flutter_app','lib')
ROOT=os.path.normpath(ROOT)
IMP="import 'package:nowssb/widgets/nowssb_icon.dart';"
pat=re.compile(r'(?<![\w.$])Icon\(')
def skip(rel):
    r=rel.replace(os.sep,'/')
    return r.startswith('admin/') or re.search(r'(^|/|_)earn', r.lower()) or r.startswith('widgets/nowssb_icon')
total=0; files=0; need=set()
for dp,dn,fn in os.walk(ROOT):
    for f in fn:
        if not f.endswith('.dart'): continue
        p=os.path.join(dp,f); rel=os.path.relpath(p,ROOT)
        if skip(rel): continue
        s=open(p,encoding='utf-8').read()
        n=len(pat.findall(s))
        if not n: continue
        s=pat.sub('IconlyIcon(',s)
        open(p,'w',encoding='utf-8').write(s)
        total+=n; files+=1
        m=re.search(r"^part of ['\"]([^'\"]+)['\"];",s,re.M)
        need.add(os.path.normpath(os.path.join(dp,m.group(1))) if m else p)
added=0
for p in need:
    s=open(p,encoding='utf-8').read()
    if 'widgets/nowssb_icon.dart' in s: continue
    m=re.search(r'^import ',s,re.M)
    if not m:
        print('NO IMPORT', p); continue
    s=s[:m.start()]+IMP+'\n'+s[m.start():]
    open(p,'w',encoding='utf-8').write(s); added+=1
print('replaced',total,'Icon( calls in',files,'files; imports added',added)
