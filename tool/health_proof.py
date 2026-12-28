"""One-off: drives the real app and the real Health Connect screens."""
import re, subprocess, time, html
def sh(*a): return subprocess.run(['adb','shell',*a],capture_output=True,text=True).stdout
def nodes():
    for _ in range(4):
        sh('uiautomator','dump','/sdcard/d.xml'); x=sh('cat','/sdcard/d.xml')
        if '<node' in x: break
        time.sleep(1)
    out=[]
    for n in re.findall(r'<node [^>]*>',x):
        g=lambda k: html.unescape((re.search(rf' {k}="([^"]*)"',n) or [0,''])[1])
        out.append((g('text') or g('content-desc'),[int(v) for v in re.findall(r'\d+',g('bounds'))],g('checked')))
    return out
def top(): return (re.search(r'topResumedActivity.*?(\S+/\S+)',sh('dumpsys','activity','activities')) or [0,'?'])[1]
def note(step):
    seen=' | '.join(f"{t}{'[on]' if c=='true' else ''}" for t,_,c in nodes() if t).replace('\n',' / ')
    print(f'::notice title={step}::{top()} :: {seen[:900]}',flush=True)
def tap(pattern,end=False):
    for _ in range(8):
        for t,b,_ in nodes():
            if re.search(pattern,t,re.I):
                x=(b[0]+b[2])//2; y=(b[1]+b[3])//2
                if end: y=b[3]-12; x=b[0]+int((b[2]-b[0])*end)
                sh('input','tap',str(x),str(y)); time.sleep(4); return True
        time.sleep(2)
    print(f'::warning::not found: {pattern}',flush=True); return False
sh('am','start','-n','com.solodevabu.nightinn/.MainActivity'); time.sleep(12)
tap('^Settings'); tap('^Health Connect'); note('1 screen')
tap('^Save my nights'); note('2 permission screen')
for x in (.15,.3,.45,.6,.8):
    tap('privacy policy',end=x)
    if 'PrivacyActivity' in top(): break
note('3 privacy page')
if 'PrivacyActivity' in top(): sh('input','keyevent','4'); time.sleep(4)
note('4 back')
tap('^Allow all|^Sleep$'); tap('^Allow$'); note('5 allowed')
print('::notice title=6 grants::'+' '.join(re.findall(r'health\.\w+: granted=\w+',sh('dumpsys','package','com.solodevabu.nightinn'))),flush=True)
