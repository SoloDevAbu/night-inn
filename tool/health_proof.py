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
    return False
sh('am','start','-n','com.solodevabu.nightinn/.MainActivity'); time.sleep(12)
tap('^Settings'); tap('^Health Connect'); note('1 screen')
tap('^Save my nights'); tap('^Get started$'); note('2 permission screen')
for x in (.15,.3,.45,.6,.8):
    tap('privacy policy',end=x)
    if 'ViewPermission' in top(): break
time.sleep(6); note('3 privacy page')
log=sh('logcat','-d','-v','brief')
keep=[l for l in log.splitlines() if re.search(r'flutter|dart|AndroidRuntime|FATAL|ANR|ni_health|PrivacyActivity|Permission.Activity',l,re.I)]
print('::notice title=log::'+' %0A'.join(l[:220] for l in keep[-25:]),flush=True)
if 'ViewPermission' in top(): sh('input','keyevent','4'); time.sleep(4)
note('4 back')
subprocess.run(['adb','root'],capture_output=True); time.sleep(4)
trace=sh('sh','-c','"cat /data/anr/* 2>/dev/null"')
at=trace.find('"main" prio'); print('::notice title=trace::'+trace[at:at+3500].replace('\n','%0A') if at>=0 else '::notice title=trace::none',flush=True)
tap('^Allow all|^Sleep$'); tap('^Allow$'); note('5 allowed')
print('::notice title=6 grants::'+' '.join(re.findall(r'health\.\w+: granted=\w+',sh('dumpsys','package','com.solodevabu.nightinn'))),flush=True)

note('7 app after allowing')
sh('pm','revoke','com.solodevabu.nightinn','android.permission.health.WRITE_SLEEP'); time.sleep(3)
def reopen():
    sh('am','start','-n','com.solodevabu.nightinn/.MainActivity'); time.sleep(12)
    if not any('Save my nights' in t for t,_,_ in nodes()): tap('^Settings'); tap('^Health Connect')
reopen(); note('8 taken back')
sh('pm','grant','com.solodevabu.nightinn','android.permission.health.WRITE_SLEEP')
sh('am','force-stop','com.solodevabu.nightinn'); reopen(); print('step 9',flush=True); note('9 given again')
