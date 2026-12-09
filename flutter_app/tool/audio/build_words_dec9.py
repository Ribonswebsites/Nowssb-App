# Builds the teacher word stages from Ribon's recordings (Dec 9 set, named by him).
# Run in a scratch folder holding std.rnnn:  python3 build_words.py <out assets/words dir>
# Each recording = steady room hiss + ONE spoken word mid-file. Same recipe as the
# earlier words (build_stages.py): high-pass + arnndn denoise, trim to the word
# (-0.35 s / +0.5 s), peak -1 dBFS; the raw trimmed take is the scoring ref.
import json, os, subprocess, sys
SRC = '/workspace/ribon-dec9/unique'
OUT = sys.argv[1]
# key, recording, first voiced second, last voiced second (Silero VAD + speech-band energy)
JOBS = [  # key, stage, recording (file number in Ribon's set), first / last voiced second
    ('konnichiwa',1,'31',3.81,6.85), ('konnichiwa',2,'03',4.26,7.13), ('konnichiwa',3,'29',5.15,8.57),
    ('namaskar',1,'15',4.10,5.41), ('namaskar',2,'16',3.81,5.53), ('namaskar',3,'17',4.35,6.30),
    ('ohayo',1,'10',3.49,4.99), ('ohayo',2,'09',3.91,6.46), ('ohayo',3,'07',3.30,5.47),
    ('kudasai',1,'25',2.53,5.63), ('kudasai',2,'11',3.54,6.94), ('kudasai',3,'12',3.59,6.85),
    ('arigatou',1,'28',3.82,6.48), ('arigatou',2,'27',3.54,6.56), ('arigatou',3,'26',3.84,6.91),
    ('ragazzo',1,'13',3.55,5.63), ('ragazzo',2,'06',4.61,6.94), ('ragazzo',3,'14',4.07,6.14),
    ('abu_dhabi',1,'01',3.55,6.69), ('abu_dhabi',2,'02',4.03,6.94),
]
if len(sys.argv) > 2: JOBS = [j for j in JOBS if j[0] in sys.argv[2:]]
def sh(*a): subprocess.run(a, check=True)
for key, n, rec, v0, v1 in JOBS:
    os.makedirs(f'{OUT}/{key}', exist_ok=True)
    a = max(0, v0 - 0.35); b = v1 + 0.5; d = b - a
    src = f'{SRC}/{rec}.m4a'; base = f'{OUT}/{key}/{key}_stage{n}'
    sh('ffmpeg','-loglevel','error','-y','-i',src,'-ac','1','-ar','48000','-af','highpass=f=70,arnndn=m=std.rnnn','full_clean.wav')
    sh('ffmpeg','-loglevel','error','-y','-i','full_clean.wav','-af',f'atrim={a}:{b},asetpts=N/SR/TB,afade=t=in:d=0.015,areverse,afade=t=in:d=0.04,areverse','t.wav')
    vd = subprocess.run(['ffmpeg','-i','t.wav','-af','volumedetect','-f','null','-'],capture_output=True,text=True).stderr
    peak = float(vd.split('max_volume:')[1].split('dB')[0])
    sh('ffmpeg','-loglevel','error','-y','-i','t.wav','-af',f'volume={-1.0-peak}dB','-ar','48000','c.wav')
    sh('ffmpeg','-loglevel','error','-y','-i',src,'-ac','1','-ar','16000','-af',f'atrim={a}:{b},asetpts=N/SR/TB','-c:a','pcm_s16le',f'{base}_ref.wav')
    sh('ffmpeg','-loglevel','error','-y','-i','c.wav','-ac','1','-ar','44100','-c:a','aac','-b:a','128k','-movflags','+faststart',f'{base}_clean.m4a')
    print(key, n, rec, round(a,2), round(b,2), round(d,2))
