"""Render deterministic PCM from oscillators and filtered noise. Python 3."""
from array import array
from math import sin, tau, exp, tanh
from pathlib import Path
from random import Random
import wave

RATE = 44100
rng = Random(1979)


def render(name, seconds, peak):
    n = round(seconds * RATE)
    overlap = RATE if name == 'ambient' else 0
    mix = [0.] * (n + overlap)

    def layer(start, length, gain, f, end=None, decay=4, attack=.002,
              fm=0, ratio=2.01, noise=False, pulse=0):
        offset = round(start * RATE)
        count = round(length * RATE)
        phase = low = dc = 0.
        for i in range(min(count, len(mix) - offset)):
            t = i / RATE
            u = i / count
            hz = f if end is None else end + (f-end)*(1-u)**3
            if noise:
                low += (rng.uniform(-1, 1)-low)*(1-exp(-tau*hz/RATE))
                dc += (low-dc)*.005
                x = (low-dc)*(RATE/hz)**.5
            else:
                phase += tau*hz/RATE
                x = sin(phase + fm*sin(phase*ratio)*(1-u))
            env = min(1, t/attack, (length-t)/.032)*exp(-decay*u)
            mix[offset+i] += gain*x*env*(.73+.27*sin(tau*pulse*t) if pulse else 1)

    def air(start, length, gain, high, low, **kw):
        layer(start, length, gain, high, low, noise=True, **kw)

    if name == 'ambient':
        for hz, gain in [(49,.45),(50,.17),(98,.12),(151,.07),(297,.026)]:
            layer(0, seconds+1, gain, hz, decay=0, pulse=.13)
        air(0, seconds+1, .14, 460, 750, decay=0)
        for t, hz in [(2,880),(2.17,1175),(7.7,659),(13,1320),(13.26,988),(18,784)]:
            layer(t,.31,.14,hz,attack=.016)
            air(t-.05,.14,.044,3600,600)
    elif name in ('click','select','move'):
        air(0,.046,.46,7200,900)
        layer(.003,.084,.63,1200,380,fm=1.1)
        if name == 'select':
            layer(.024,.18,.52,988,fm=.33)
            layer(.075,.19,.41,1480)
        if name == 'move':
            layer(0,.24,1.3,210,72,fm=.6)
            air(.024,.18,.65,1700,220)
            layer(.027,.14,.32,530,390,fm=2)
    elif name == 'servo':
        air(0,.32,.28,3100,800,attack=.04)
        layer(0,.23,.55,145,340,1,.035,1.7,3.01,pulse=43)
        layer(.18,.13,.26,340,95,fm=1.5)
        air(.245,.06,.36,2600,900)
    elif name in ('boom','cannon','thud'):
        bass = {'boom':38,'cannon':54,'thud':64}[name]
        layer(0,seconds*.54,1.35,172,bass, fm=.42)
        layer(.036,seconds*.85,.83,bass*1.35,bass,attack=.021)
        air(0,.082,.86,13000,720)
        air(.008,seconds,.96,1000,85,decay=5)
        if name == 'boom':
            for t in (.09,.16,.28,.49,.82):
                air(t,.63,.54*exp(-2*t),2300,106,attack=.009)
        else:
            layer(.016,.23,.42,490,138,fm=2.6,ratio=1.43)
            air(.058,.14,.46,3900,370)
    elif name == 'laser':
        air(0,.063,.76,11200,1200)
        layer(0,.153,.87,2240,154,fm=1.1,ratio=.51)
        layer(0,.135,.82,412,68)
    elif name == 'beam':
        for hz in (95,98,191):
            layer(0,.81,.45,hz*2,hz,.35,.035,2.1,3.02,pulse=24)
        air(0,.79,.34,6800,1100,decay=1,pulse=24)
        layer(.66,.22,.52,980,110,fm=.8)
    elif name == 'slash':
        air(0,.29,1,640,8800,attack=.109,decay=1)
        layer(.044,.19,.38,1200,180,attack=.055,fm=.7)
        for hz in (1976,3011,4210):
            layer(.155,.36,.19,hz,fm=.12)
    elif name == 'orb':
        layer(0,.39,.86,185,1180,2,.017,1.3,.5)
        layer(.021,.28,1,240,54)
        air(0,.32,.55,650,5100,attack=.03)
    else:
        step, notes = {
            'check':(.155,[587,831,587]),
            'helios':(.075,[392,1175,784,0,1568,988,587]),
            'spawn':(.074,[294,440,587,880,1175,1760]),
            'win':(.165,[147,294,370,440,587,880]),
            'lose':(.29,[294,220,175,147,110])
        }[name]
        short = name in ('helios','check')
        for j,hz in enumerate(notes):
            if hz:
                t = step*j
                length = step*1.45 if short else seconds-t
                layer(t,length,.59,hz*(1.14 if name=='helios' else 1),hz,
                      1.8 if short else 5,.006,1.18 if short else .43)
                layer(t+.009,length,.22,hz*1.003,fm=.22)
                if not short:
                    layer(t,length,.43,hz/2,attack=.038)
    if overlap:
        for i in range(overlap):
            a = i/overlap
            mix[i] = mix[i]*a + mix[n+i]*(1-a)
        del mix[n:]
    else:
        for delay, gain in ((.043,.13),(.079,.08),(.127,.045)):
            d = round(delay*RATE)
            for i in range(n-1,d-1,-1):
                mix[i] += mix[i-d]*gain
        for i in range(882):
            mix[-1-i] *= i/882
    scale = peak*32767/tanh(max(map(abs,mix))*.72)
    pcm = array('h',(round(scale*tanh(.72*x)) for x in mix))
    with wave.open(str(Path(__file__).with_name(name+'.wav')), 'wb') as out:
        out.setparams((1,2,RATE,n,'NONE',''))
        out.writeframes(pcm.tobytes())


if __name__ == '__main__':
    for sound in [
        ('click',.16,.135),('select',.33,.16),('move',.38,.35),('servo',.41,.17),
        ('laser',.29,.43),('beam',.96,.41),('boom',1.94,.84),('cannon',1.02,.71),
        ('slash',.63,.43),('thud',.65,.62),('orb',.51,.35),('check',.68,.22),
        ('win',2.24,.32),('lose',2.71,.32),('helios',.74,.19),('spawn',1.34,.27),
        ('ambient',20,.094)
    ]:
        render(*sound)
