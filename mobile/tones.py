"""Original short UI chimes for Al-Baghdadia. Rebuild with Python 3."""
import wave, struct, math
from pathlib import Path
for name, notes in dict(tap=[630],feature=[492,660],open=[395,592],close=[592,395],scan=[880,1174],login=[523,659,784],success=[660,880],sent=[750,930],receive=[784,620],error=[340,275]).items():
    with wave.open(str(Path(__file__).parent/'assets'/(name+'.wav')), 'wb') as out:
        out.setparams((1,2,44100,0,'NONE',''))
        samples=[]
        for i in range(int(44100*(.055*len(notes)+.082))):
            signal=0
            for j,f in enumerate(notes):
                t=i/44100-.055*j
                if 0<=t<.135:
                    envelope=min(1,t/.005)*math.exp(-33*t)*min(1,(.135-t)/.025)
                    phase=2*math.pi*f*t
                    signal+=envelope*(math.sin(phase)+.16*math.sin(phase*2))
            samples.append(round(9500*signal))
        out.writeframes(struct.pack('<%dh'%len(samples),*samples))
