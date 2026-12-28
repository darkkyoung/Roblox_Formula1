"""Deterministic mechanical sound layers. Python, NumPy, ffmpeg. Run from repo root."""
import numpy as np, subprocess, base64
from pathlib import Path
rng=np.random.default_rng(2304)
sr=48000
t=np.arange(sr*2)/sr
tau=np.pi*2
def band(lo,hi):
    f=np.fft.rfftfreq(len(t),1/sr)
    spectrum=np.fft.rfft(rng.standard_normal(len(t)))
    x=np.fft.irfft(spectrum*np.exp(-((f-(lo+hi)/2)/(.41*(hi-lo)))**2)*(f>18))
    return x/x.std()
def sin(f):return np.sin(tau*f*t)
sounds={}
# Intake pulse harmonics, frequency flutter and asymmetric induction rasp.
phase=tau*152*t+.026*sin(3)+.019*sin(17)+.008*sin(39)
engine=sum(np.sin(i*phase+i*.45)*weight for i,weight in enumerate([0,.18,.25,1,.36,.27,.51,.24,.12,.21,.08,.14,.10]))
sounds['intake']=np.tanh(.82*engine+.16*band(450,2100)+.05*band(2300,5300))*(.90+.04*sin(5)+.06*sin(29))
# Air over the cockpit, surface rumble and a dog-ring engagement clack.
sounds['wind']=(band(32,360)+.38*band(420,1750)+.13*band(2400,5700))*(.79+.14*sin(2)+.07*sin(3.5))
pulse=np.power((1+sin(22))*.5,7)
sounds['road']=.4*band(35,250)+(.12+.83*pulse)*band(180,3000)+.1*band(3500,6000)+.55*sin(66)*pulse
def knock(start,f):
    a=np.maximum(0,t-start)
    return (t>start)*(1-np.exp(-a*1400))*(np.exp(-a*28)*np.sin(tau*f*a+2.2*(1-np.exp(-a*90)))+.76*band(550,5400)*np.exp(-a*110))
sounds['shift']=(knock(.003,112)+.54*knock(.046,225)+.28*knock(.081,95))[:int(sr*.31)]
def ff(data,*args):
    return subprocess.run(['ffmpeg','-loglevel','error','-y','-f','f32le','-ar',str(sr),'-ac','1','-i','pipe:0',*args],input=data,check=True,stdout=subprocess.PIPE).stdout
rows=[]
for name,x in sounds.items():
    x=x*(.79/max(abs(x)))
    data=x.astype('<f4').tobytes()
    ff(data,'-c:a','libvorbis','-q:a','6',f'audio/{name}.ogg')
    packed=ff(data,'-ar','16000','-f','mulaw','pipe:1')
    rows.append('    '+name+'="'+base64.b64encode(packed).decode()+'"')
    print(name,len(x)/sr,np.max(abs(x)),np.sqrt(np.mean(x*x)))
Path('src/SamplesC.lua').write_text('-- Formula 23 mechanical layers, G.711 mu-law mono 16 kHz.\nreturn {\n'+',\n'.join(rows)+'\n}\n')
