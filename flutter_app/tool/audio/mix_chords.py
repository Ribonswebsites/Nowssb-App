# Adds Ribon's own "Soft chords" background (his supplied track with the spoken
# word taken out) as the sixth music version of every teacher stage:
# <key>_stage<n>_music6.m4a, mastered like the other beds in master.py (voice
# -14 LUFS, bed about 12 dB under it once faded, ducked while the voice speaks).
#
# The bed: demucs htdemucs (vocals / no_vocals) on his track; the stretch where
# the word is (2.90-7.61 s, and the ducked music under it) was cut, the two clean
# pieces joined with 0.15 s equal-power crossfades and folded into a seamless
# 3.06 s loop (bed_unit.wav, 44.1 kHz, -23.7 LUFS before the fades).
#   python3 tool/audio/mix_chords.py <assets/words dir> <bed_unit.wav>   (run in a scratch folder)
# tool/audio/mix_chords.py (copy into the repo): <key>_stage<n>_music6.m4a from each *_clean.m4a over bed_unit44.wav
import glob, re, subprocess, sys
W=sys.argv[1] if len(sys.argv)>1 else 'assets/words'; BEDWAV=sys.argv[2] if len(sys.argv)>2 else 'bed_unit.wav'
BED=-14.0-11.0
def sh(*a): subprocess.run(a,check=True)
def lufs(f):
    e=subprocess.run(['ffmpeg','-nostats','-i',f,'-af','ebur128=peak=true','-f','null','-'],capture_output=True,text=True).stderr
    return float(re.findall(r'I:\s+(-?[\d.]+) LUFS',e)[-1])
def dur(f): return float(subprocess.check_output(['ffprobe','-v','error','-show_entries','format=duration','-of','csv=p=0',f]).decode())
for clean in sorted(glob.glob(f'{W}/*/*_clean.m4a')):
    base=clean[:-len('_clean.m4a')]
    sh('ffmpeg','-loglevel','error','-y','-i',clean,'-ac','1','-ar','44100','-af','adelay=2500,apad=pad_dur=3.5','v.wav')
    tot=2.5+dur(clean)+3.5
    sh('ffmpeg','-loglevel','error','-y','-stream_loop','-1','-i',BEDWAV,'-t',f'{tot:.3f}','-ac','1','-ar','44100','b0.wav')
    bg=BED-lufs('b0.wav')
    sh('ffmpeg','-loglevel','error','-y','-i','b0.wav','-af',f'volume={bg:.2f}dB,afade=t=in:d=1.5,afade=t=out:st={tot-2.2:.3f}:d=2.2','m.wav')
    sh('ffmpeg','-loglevel','error','-y','-i','m.wav','-i','v.wav','-filter_complex','[1:a]asplit=2[sc][vo];[0:a][sc]sidechaincompress=threshold=0.03:ratio=4:attack=20:release=500:makeup=1[duck];[duck][vo]amix=inputs=2:normalize=0,alimiter=limit=0.89:level=false[out]','-map','[out]','-ac','1','-c:a','aac','-b:a','160k','-movflags','+faststart',f'{base}_music6.m4a')
