import os,re,math,json,sys
REPO=sys.argv[1]
OUT=os.path.join(REPO,'flutter_app/assets/ui_svgs')
os.makedirs(OUT,exist_ok=True)
def star(cx=12,cy=12.3,R=9.2,r=4.3,rad=1.1):
    pts=[]
    for i in range(10):
        a=-math.pi/2+i*math.pi/5
        rr=R if i%2==0 else r
        pts.append((cx+rr*math.cos(a),cy+rr*math.sin(a)))
    d=''
    n=len(pts)
    for i in range(n):
        p0=pts[i-1];p1=pts[i];p2=pts[(i+1)%n]
        def towards(a,b,t):
            L=math.dist(a,b);k=min(t/L,0.5);return (a[0]+(b[0]-a[0])*k,a[1]+(b[1]-a[1])*k)
        rr=rad if i%2==0 else rad*0.6
        s=towards(p1,p0,rr);e=towards(p1,p2,rr)
        d+=('M' if i==0 else 'L')+f'{s[0]:.2f} {s[1]:.2f}Q{p1[0]:.2f} {p1[1]:.2f} {e[0]:.2f} {e[1]:.2f}'
    return d+'Z'
F='fill="currentColor"'
DOT=lambda x,y: f'<circle cx="{x}" cy="{y}" r="1.5" fill="currentColor" stroke="none"/>'
P=lambda d,extra='': f'<path d="{d}"{(" "+extra) if extra else ""}/>'
C=lambda x,y,r: f'<circle cx="{x}" cy="{y}" r="{r}"/>'
R=lambda x,y,w,h,rx,extra='': f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{rx}"{(" "+extra) if extra else ""}/>'
ring=C(12,12,9.25)
speaker='M3.5 13.9v-3.8c0-1.2.9-2.1 2.1-2.1h2l3.6-3.2c.9-.8 2.3-.2 2.3 1v12.4c0 1.2-1.4 1.8-2.3 1L7.6 16h-2c-1.2 0-2.1-.9-2.1-2.1Z'
bellp='M12 17.85c5.64 0 8.25-.72 8.5-3.63 0-2.9-1.82-2.72-1.82-6.29C18.68 5.15 16.04 2 12 2S5.32 5.15 5.32 7.93c0 3.57-1.82 3.38-1.82 6.29.25 2.92 2.86 3.63 8.5 3.63Z'
heart='M2.87 11.6c-1.07-3.35.18-7.18 3.7-8.31a6 6 0 0 1 5.43.91c1.46-1.13 3.58-1.51 5.43-.91 3.52 1.13 4.78 4.96 3.71 8.31-1.67 5.3-9.14 9.4-9.14 9.4s-7.41-4.03-9.13-9.4Z'
bm='M18.7 21.2 12.6 17.4c-.4-.2-.8-.2-1.2 0l-6.1 3.8c-.5.3-1.1 0-1.1-.6V6.7c0-2.5 1.7-3.9 4.4-3.9h6.8c2.7 0 4.4 1.3 4.4 3.9v13.9c0 .6-.6.9-1.1.6Z'
eye='M2.75 12c1.9-4.2 5.3-7 9.25-7s7.35 2.8 9.25 7c-1.9 4.2-5.3 7-9.25 7s-7.35-2.8-9.25-7Z'
shield='M12 21.2c-2.5-.9-7.5-3.4-7.5-9V6.1c0-.5.3-.9.8-1l6.2-2.1c.3-.1.7-.1 1 0l6.2 2.1c.5.1.8.5.8 1v6.1c0 5.6-5 8.1-7.5 9Z'
prof=C(12,7.5,4.25)+P('M4.5 19.2c0-2.6 3.4-4.2 7.5-4.2s7.5 1.6 7.5 4.2c0 1.3-1.6 1.8-7.5 1.8S4.5 20.5 4.5 19.2Z')
cloud='M7 18.5a4.5 4.5 0 0 1-.6-9 6 6 0 0 1 11.5 1.5 3.75 3.75 0 0 1-.65 7.5H7Z'
mic=R(8.75,3,6.5,11,3.25)+P('M5.5 11a6.5 6.5 0 0 0 13 0M12 17.5V21M9 21h6')
base_tray='M4.5 16.5v.8c0 1.8 1.4 3.2 3.2 3.2h8.6c1.8 0 3.2-1.4 3.2-3.2v-.8'
ICONS={
'home':P('M9.16 20.5v-3.07c0-.78.64-1.42 1.42-1.43h2.84c.79 0 1.43.64 1.43 1.43v3.06c0 .67.54 1.21 1.21 1.21h1.94a3.4 3.4 0 0 0 2.4-.98 3.35 3.35 0 0 0 1-2.38V9.6c0-.74-.33-1.45-.9-1.92l-6.62-5.25a3.07 3.07 0 0 0-3.92.07L3.43 7.68c-.6.45-.96 1.16-.98 1.92v8.73c0 1.9 1.55 3.44 3.46 3.44h1.9c.67 0 1.22-.54 1.23-1.21'),
'search':C(11.2,11.2,7.7)+P('m16.7 16.9 3.8 3.6'),
'bag':P('M16.3 21H7.9c-3 0-5.3-1.1-4.7-5.4l.8-5.6C4.4 7.8 5.8 7 7 7h10c1.2 0 2.5.9 3 3l.8 5.6c.6 4-1.7 5.4-4.5 5.4Z')+P('M16.4 6.8a4.4 4.4 0 0 0-8.8 0')+P('M15 11.3h.05M9 11.3h.05'),
'cart':P('M2.75 3.25 4.83 3.61l.96 11.48a1.8 1.8 0 0 0 1.8 1.65h10.91a1.8 1.8 0 0 0 1.78-1.54l.95-6.56a1.34 1.34 0 0 0-1.33-1.53H5.17')+P('M14.13 10.8h2.77')+C(7.9,20.2,.8)+C(18.2,20.2,.8),
'heart':P(heart),'heart_bold':P(heart,F),
'star':P(star()),'star_bold':P(star(),F),
'sparkle':P('M10 3.5c.5 3.6 2.4 5.5 6 6-3.6.5-5.5 2.4-6 6-.5-3.6-2.4-5.5-6-6 3.6-.5 5.5-2.4 6-6Z')+P('M18 14.5c.25 1.7 1.1 2.55 2.8 2.8-1.7.25-2.55 1.1-2.8 2.8-.25-1.7-1.1-2.55-2.8-2.8 1.7-.25 2.55-1.1 2.8-2.8Z'),
'bell':P(bellp)+P('M14.39 20.86c-1.37 1.51-3.5 1.53-4.89 0'),
'bell_off':P(bellp)+P('M14.39 20.86c-1.37 1.51-3.5 1.53-4.89 0M3.5 3.5l17 17'),
'clock':ring+P('M15.4 14.9 11.6 12.6V7.7'),
'timer':C(12,13.5,7.5)+P('M12 10v3.8l2.3 1.4M9.5 2.75h5M19 6.5l1.2-1.2'),
'hourglass':P('M7 3h10M7 21h10M8 3v2.8c0 1.3.6 2.5 1.6 3.3L12 11l2.4-1.9c1-.8 1.6-2 1.6-3.3V3M8 21v-2.8c0-1.3.6-2.5 1.6-3.3L12 13l2.4 1.9c1 .8 1.6 2 1.6 3.3V21'),
'calendar':P('M3.09 9.4h17.83M16.04 2v3.29M7.97 2v3.29')+P('M16.44 13.31h.01M12 13.31h.01M7.56 13.31h.01M16.44 17.2h.01M12 17.2h.01M7.56 17.2h.01','stroke-width="2.2"')+P('M16.24 3.58H7.77C4.83 3.58 3 5.21 3 8.22v9.05C3 20.33 4.83 22 7.77 22h8.46c2.95 0 4.77-1.64 4.77-4.65V8.22c.01-3.01-1.81-4.64-4.76-4.64Z'),
'settings':P('M20.8 7.62 20.18 6.54a1.9 1.9 0 0 0-2.6-.7 1.9 1.9 0 0 1-2.6-.68 1.83 1.83 0 0 1-.25-.91A1.9 1.9 0 0 0 12.83 2.3h-1.26a1.9 1.9 0 0 0-1.9 1.9 1.9 1.9 0 0 1-1.88 1.88 1.83 1.83 0 0 1-.91-.25 1.9 1.9 0 0 0-2.6.7l-.67 1.1a1.9 1.9 0 0 0 .69 2.6 1.9 1.9 0 0 1 0 3.3 1.9 1.9 0 0 0-.69 2.6l.63 1.09a1.9 1.9 0 0 0 2.6.74 1.88 1.88 0 0 1 2.58.69c.16.27.25.58.25.9 0 1.05.86 1.9 1.9 1.9h1.26a1.9 1.9 0 0 0 1.9-1.89 1.89 1.89 0 0 1 1.9-1.9c.32.01.63.1.9.25a1.9 1.9 0 0 0 2.6-.69l.66-1.1a1.9 1.9 0 0 0-.69-2.6 1.9 1.9 0 0 1-.69-2.6c.17-.29.4-.53.69-.69a1.9 1.9 0 0 0 .69-2.59Z')+C(12.2,11.95,2.6),
'profile':prof,
'users':C(9.5,7.8,3.6)+P('M3 18.6c0-2.2 2.9-3.6 6.5-3.6s6.5 1.4 6.5 3.6c0 1.1-1.4 1.5-6.5 1.5S3 19.7 3 18.6Z')+P('M16 4.6a3.3 3.3 0 0 1 0 6.4M18.4 15.2c1.6.4 2.6 1.3 2.6 2.6 0 .8-.6 1.3-1.8 1.5'),
'add_user':C(10,7.5,4)+P('M3.5 19c0-2.5 3-4 6.5-4s6.5 1.5 6.5 4c0 1.2-1.5 1.7-6.5 1.7S3.5 20.2 3.5 19Z')+P('M19.2 8.2v4.6M21.5 10.5h-4.6'),
'remove_user':C(10,7.5,4)+P('M3.5 19c0-2.5 3-4 6.5-4s6.5 1.5 6.5 4c0 1.2-1.5 1.7-6.5 1.7S3.5 20.2 3.5 19Z')+P('M21.5 10.5h-4.6'),
'close':P('M6.5 6.5l11 11M17.5 6.5l-11 11'),
'check':P('M4.5 12.5l4.8 4.8L19.5 7'),
'done_all':P('M2.5 12.8l4.3 4.2L16 7.5M12.2 15.8l1.2 1.2L22 7.5'),
'plus':P('M12 5v14M5 12h14'),'minus':P('M5 12h14'),
'check_circle':ring+P('m8.4 12.1 2.4 2.4 4.8-4.9'),
'add_circle':ring+P('M12 8.3v7.4M8.3 12h7.4'),
'minus_circle':ring+P('M8.3 12h7.4'),
'close_circle':ring+P('m9.4 9.4 5.2 5.2M14.6 9.4l-5.2 5.2'),
'info':ring+P('M12 16v-4.6')+P('M12 8.1h.01','stroke-width="2.4"'),
'danger':ring+P('M12 7.9v4.6')+P('M12 16h.01','stroke-width="2.4"'),
'question':ring+P('M9.6 9.3a2.5 2.5 0 0 1 4.8.9c0 1.7-2.4 2.1-2.4 3.4')+P('M12 16.6h.01','stroke-width="2.4"'),
'play_bold':P('M7.5 5.6c0-1.2 1.3-1.9 2.3-1.3l9.6 6.4c.9.6.9 2 0 2.6l-9.6 6.4c-1 .6-2.3-.1-2.3-1.3V5.6Z',F),
'pause_bold':R(6.3,4.5,3.8,15,1.6,F)+R(13.9,4.5,3.8,15,1.6,F),
'stop_bold':R(6,6,12,12,2.8,F),
'play_circle':ring+P('M10.2 8.6c0-.5.6-.8 1-.5l4 2.9c.4.3.4.9 0 1.2l-4 2.9c-.4.3-1 0-1-.5V8.6Z'),
'pause_circle':ring+P('M10 9v6M14 9v6'),
'next_bold':P('M5.5 6.4c0-.9 1-1.4 1.7-.9l7.3 5.6c.6.5.6 1.3 0 1.8l-7.3 5.6c-.7.5-1.7 0-1.7-.9V6.4Z',F)+P('M18.5 5.5v13'),
'prev_bold':P('M18.5 6.4c0-.9-1-1.4-1.7-.9l-7.3 5.6c-.6.5-.6 1.3 0 1.8l7.3 5.6c.7.5 1.7 0 1.7-.9V6.4Z',F)+P('M5.5 5.5v13'),
'rewind_bold':P('M11 7.3c0-.8-.9-1.3-1.6-.8l-6 4.7c-.5.4-.5 1.2 0 1.6l6 4.7c.7.5 1.6 0 1.6-.8V7.3ZM20.5 7.3c0-.8-.9-1.3-1.6-.8l-6 4.7c-.5.4-.5 1.2 0 1.6l6 4.7c.7.5 1.6 0 1.6-.8V7.3Z',F),
'shuffle':P('M16.5 4.5l3 3-3 3M3.5 7.5h3.2c1.4 0 2.7.7 3.5 1.9l3.6 5.2c.8 1.2 2.1 1.9 3.5 1.9h2.2M16.5 13.5l3 3-3 3M3.5 16.5h3.2c1.2 0 2.3-.5 3-1.4M19.5 7.5h-2.2c-1.2 0-2.3.5-3 1.4'),
'repeat':P('M17 2.5l3 3-3 3M4 11V9.5a4 4 0 0 1 4-4h12M7 21.5l-3-3 3-3M20 13v1.5a4 4 0 0 1-4 4H4'),
'repeat_one':P('M17 2.5l3 3-3 3M4 11V9.5a4 4 0 0 1 4-4h12M7 21.5l-3-3 3-3M20 13v1.5a4 4 0 0 1-4 4H4M11.2 10.6l1.3-.6v4.5'),
'refresh':P('M19.5 12.5a7.5 7.5 0 1 1-2.2-5.8l2.2 2.1')+P('M19.5 4.5v4.3h-4.3'),
'undo':P('M9 14.5 4 9.5l5-5')+P('M4 9.5h10.5a5.5 5.5 0 0 1 0 11H11'),
'redo':P('M15 14.5l5-5-5-5')+P('M20 9.5H9.5a5.5 5.5 0 0 0 0 11H13'),
'history':P('M3.5 12a8.5 8.5 0 1 0 2.5-6L3.5 8.5')+P('M3.5 4v4.5H8')+P('M12 8v4.3l3 1.8'),
'voice':P('M4 10v4M8 7v10M12 4v16M16 8v8M20 10.5v3'),
'equalizer':P('M5.5 20v-6M10 20V8M14.5 20v-9M19 20V5'),
'volume':P(speaker)+P('M16.5 9a4.2 4.2 0 0 1 0 6M19 6.5a7.7 7.7 0 0 1 0 11'),
'volume_off':P(speaker)+P('M16.5 9.5l5 5M21.5 9.5l-5 5'),
'headphones':P('M4 15.5V12a8 8 0 0 1 16 0v3.5')+P('M4 15.5a2 2 0 0 1 2-2h.5A1.5 1.5 0 0 1 8 15v4a1.5 1.5 0 0 1-1.5 1.5H6a2 2 0 0 1-2-2v-3ZM20 15.5a2 2 0 0 0-2-2h-.5A1.5 1.5 0 0 0 16 15v4a1.5 1.5 0 0 0 1.5 1.5h.5a2 2 0 0 0 2-2v-3Z'),
'headset':P('M4 14.5V12a8 8 0 0 1 16 0v2.5')+P('M4 14.5a2 2 0 0 1 2-2h.5A1.5 1.5 0 0 1 8 14v3a1.5 1.5 0 0 1-1.5 1.5H6a2 2 0 0 1-2-2v-2ZM20 14.5a2 2 0 0 0-2-2h-.5A1.5 1.5 0 0 0 16 14v3a1.5 1.5 0 0 0 1.5 1.5h.5')+P('M20 16.5c0 2.8-1.8 4.5-5 4.5h-2'),
'music':P('M9 17.5V6.2c0-.6.4-1.1 1-1.2l8.5-1.8c.8-.2 1.5.4 1.5 1.2v11.4')+C(6.5,17.5,2.5)+C(17.5,15.8,2.5),
'music_list':P('M3.5 6h11M3.5 11h11M3.5 16h6')+P('M17.5 17.5V8.5l3 1')+C(15.5,17.5,2),
'mic':mic,'mic_off':mic+P('M4 4l16 16'),
'voice_user':C(9,8,3.75)+P('M2.5 19c0-2.4 2.9-3.8 6.5-3.8s6.5 1.4 6.5 3.8c0 1.1-1.4 1.6-6.5 1.6S2.5 20.1 2.5 19Z')+P('M17.5 5.5a4 4 0 0 1 0 5M20 3.5a7 7 0 0 1 0 9'),
'store':P('M4.5 10.5v7.3c0 1.8 1.4 3.2 3.2 3.2h8.6c1.8 0 3.2-1.4 3.2-3.2v-7.3')+P('M3.3 7.2 4.6 4.3c.3-.8 1.1-1.3 2-1.3h10.8c.9 0 1.7.5 2 1.3l1.3 2.9c.6 1.5-.4 3.3-2.1 3.3h-.2A2.5 2.5 0 0 1 15.9 8.2a2.5 2.5 0 0 1-2.5 2.3h-2.8a2.5 2.5 0 0 1-2.5-2.3 2.5 2.5 0 0 1-2.5 2.3h-.2c-1.7 0-2.7-1.8-2.1-3.3Z')+P('M9.8 21v-3.2c0-1.2 1-2.2 2.2-2.2s2.2 1 2.2 2.2V21'),
'tag':P('M3.5 12.2V5.5c0-1.1.9-2 2-2h6.7c.5 0 1 .2 1.4.6l7.3 7.3c.8.8.8 2 0 2.8l-6.7 6.7c-.8.8-2 .8-2.8 0L4.1 13.6c-.4-.4-.6-.9-.6-1.4Z')+C(8.3,8.3,1.3),
'gift':R(3.5,8,17,4.5,1.5)+P('M5 12.5v6c0 1.4 1.1 2.5 2.5 2.5h9c1.4 0 2.5-1.1 2.5-2.5v-6M12 8v13')+P('M12 8H8.6a2.3 2.3 0 1 1 0-4.6C11 3.4 12 8 12 8Zm0 0h3.4a2.3 2.3 0 1 0 0-4.6C13 3.4 12 8 12 8Z'),
'wallet':P('M21.5 14.4h-4a2.65 2.65 0 0 1 0-5.3h4')+P('M17.9 11.7h-.3')+P('M7.7 3h8.5c3 0 5.3 2.3 5.3 5.3v7.1c0 3-2.3 5.3-5.3 5.3H7.7c-3 0-5.2-2.3-5.2-5.3V8.3C2.5 5.3 4.7 3 7.7 3Z')+P('M7 7.5h5.3'),
'bank':P('M3.5 9.2 11.2 4.3c.5-.3 1.1-.3 1.6 0l7.7 4.9c.4.3.2 1-.3 1H3.8c-.5 0-.7-.7-.3-1Z')+P('M5.5 10.5v6.5M10 10.5v6.5M14 10.5v6.5M18.5 10.5v6.5M3.5 20.5h17'),
'coin':ring+P('M14.4 9.6c-.4-.8-1.3-1.3-2.4-1.3-1.4 0-2.4.8-2.4 1.8 0 2.4 4.9 1.3 4.9 3.8 0 1-1.1 1.8-2.5 1.8-1.1 0-2.1-.5-2.5-1.4M12 6.8v1.5M12 15.7v1.5'),
'card':R(2.75,5,18.5,14,3.5)+P('M2.75 9.5h18.5M6.5 15h3'),
'document':P('M15.7 16.2H8.5M15.7 12H8.5M11.3 7.8H8.5')+P('M15.9 2.75H8.2c-2.7 0-4.4 1.9-4.4 4.7v9.2c0 2.8 1.7 4.6 4.4 4.6h7.7c2.8 0 4.4-1.9 4.4-4.6V7.4c0-2.8-1.7-4.7-4.4-4.7Z'),
'ticket':P('M13.8 4.6V7M13.8 17.8v2M13.8 14.3V9.7')+P('M18.8 20.2c1.8 0 3.2-1.4 3.2-3.2v-2.7a2.3 2.3 0 0 1 0-4.6V7c0-1.8-1.4-3.2-3.2-3.2H5.2C3.4 3.8 2 5.2 2 7v2.8a2.3 2.3 0 0 1 0 4.6V17c0 1.8 1.4 3.2 3.2 3.2h13.6Z'),
'filter':P('M4 7h2.5M12.5 7H20M4 17h7.5M17.5 17H20')+C(9.5,7,3)+C(14.5,17,3),
'more_h':DOT(5.5,12)+DOT(12,12)+DOT(18.5,12),
'more_v':DOT(12,5.5)+DOT(12,12)+DOT(12,18.5),
'menu':P('M4 6.5h16M4 12h16M4 17.5h10'),
'category':R(3,3,7.5,7.5,2.2)+R(13.5,3,7.5,7.5,2.2)+R(3,13.5,7.5,7.5,2.2)+R(13.5,13.5,7.5,7.5,2.2),
'agenda':R(3,3.5,18,7,2.2)+R(3,13.5,18,7,2.2),
'book':P('M12 6.5c-1.8-1.6-4.4-2.4-8.5-2.5v13.5c4.1.1 6.7.9 8.5 2.5 1.8-1.6 4.4-2.4 8.5-2.5V4c-4.1.1-6.7.9-8.5 2.5Z')+P('M12 6.5V20'),
'bookmark':P(bm),'bookmark_bold':P(bm,F),
'trophy':P('M8 4h8v5.5a4 4 0 0 1-8 0V4Z')+P('M8 6H5.5c0 2.8 1.2 4.3 3 4.5M16 6h2.5c0 2.8-1.2 4.3-3 4.5M12 13.5V17M8.5 20.5h7M9.5 20.5c0-2 1-3.5 2.5-3.5s2.5 1.5 2.5 3.5'),
'medal':C(12,9,5.75)+P('M8.6 13.6 7.5 21l4.5-2.4 4.5 2.4-1.1-7.4')+P('m12 6.6.8 1.6 1.7.2-1.2 1.2.3 1.7-1.6-.8-1.6.8.3-1.7-1.2-1.2 1.7-.2.8-1.6Z'),
'shield':P(shield),'shield_check':P(shield)+P('M9.2 12l2 2 3.8-4'),
'lock':P('M16.4 9.4V7.3a4.4 4.4 0 0 0-8.8 0v2.1')+R(4.75,9.4,14.5,11.6,3.3)+P('M12 13.9v2.4'),
'unlock':P('M7.6 9.4V7.3a4.4 4.4 0 0 1 8.6-1.3')+R(4.75,9.4,14.5,11.6,3.3)+P('M12 13.9v2.4'),
'key':C(8,15.5,4.25)+P('M11 12.5 19.5 4M17 6.5l2.5 2.5M14.5 9l2 2'),
'show':P(eye)+C(12,12,3.2),'hide':P(eye)+C(12,12,3.2)+P('M4 4l16 16'),
'edit':P('M13.5 20.5h7')+P('M12.6 4.4c.8-1 2.1-1.1 3-.4l1.5 1.2c.9.6 1.2 1.9.5 2.8L8.9 19c-.3.4-.7.6-1.2.6l-3.4.1-.8-3.3c-.1-.5 0-1 .3-1.4l8.8-10.6Z')+P('m11 6.4 5.1 4'),
'delete':P('M19.3 9.5s-.5 6.7-.8 9.5c-.2 1.3-1 2.1-2.3 2.1-2.5.1-5 .1-7.5 0-1.2 0-2-.8-2.2-2.1-.3-2.8-.8-9.5-.8-9.5M20.5 6.3h-17M17.2 6.3c-.7 0-1.4-.5-1.5-1.3l-.2-1.2c-.1-.5-.6-.9-1.1-.9h-4.8c-.5 0-1 .4-1.1.9L8.3 5c-.1.8-.8 1.3-1.5 1.3'),
'copy':R(8.5,8.5,12,12,3)+P('M15.5 8.5v-2a3 3 0 0 0-3-3h-6a3 3 0 0 0-3 3v6a3 3 0 0 0 3 3h2'),
'share':P('M12 3.5v11M8 7.2l4-3.7 4 3.7')+P('M8.5 10.5H7.4c-1.6 0-2.9 1.3-2.9 2.9v4.7c0 1.6 1.3 2.9 2.9 2.9h9.2c1.6 0 2.9-1.3 2.9-2.9v-4.7c0-1.6-1.3-2.9-2.9-2.9h-1.1'),
'link':P('M10 14a4.2 4.2 0 0 0 6 0l3-3a4.2 4.2 0 0 0-6-6l-1 1')+P('M14 10a4.2 4.2 0 0 0-6 0l-3 3a4.2 4.2 0 0 0 6 6l1-1'),
'send':P('M15.86 8.1 10.1 13.9l-6.55-4.1c-.94-.59-.75-2 .32-2.31L19.4 2.95c.97-.28 1.87.62 1.58 1.6l-4.6 15.52c-.32 1.07-1.73 1.26-2.31.31l-3.98-6.48'),
'download':P('M12 15.5v-12M16 11.5l-4 4-4-4')+P(base_tray),
'upload':P('M12 15.5v-12M8 7.5l4-4 4 4')+P(base_tray),
'image':R(2.75,2.75,18.5,18.5,5)+C(8.8,9,1.9)+P('M21 15.3 17.6 12.4c-.8-.7-2-.6-2.7.2L11 17c-.6.6-1.5.7-2.2.2l-.9-.6c-.7-.5-1.6-.4-2.2.2L3 19.5'),
'camera':P('M15.5 4.5c.6.2 1 .7 1.3 1.3l.4.9c.2.4.6.7 1.1.7h.4a2.8 2.8 0 0 1 2.8 2.8v6.5c0 2.2-1.8 4-4 4H6.5c-2.2 0-4-1.8-4-4V9.7a2.8 2.8 0 0 1 2.8-2.8h.4c.5 0 .9-.3 1.1-.7l.4-.9c.3-.6.7-1.1 1.3-1.3.6-.2 4.4-.2 5 0Z')+C(12,13,3.5),
'video':R(2.75,5.5,13,13,3.5)+P('m15.75 10.3 3.6-2.6c.8-.6 1.9 0 1.9 1v6.6c0 1-1.1 1.6-1.9 1l-3.6-2.6'),
'chat':P('M19.1 19.1a10 10 0 0 1-11.3 2c-.6-.2-1.1-.4-1.6-.4-1.4 0-3.1 1.3-4 .4-.9-.9.4-2.6.4-4 0-.5-.2-1-.4-1.6A10 10 0 1 1 19.1 19.1Z')+P('M15.9 12.4h.01M11.9 12.4h.01M7.9 12.4h.01','stroke-width="2.4"'),
'mail':P('M17 9l-4.3 3.4c-.8.6-1.9.6-2.7 0L5.8 9')+R(2.5,4,19,16,4.5),
'megaphone':P('M3.5 10v4c0 .8.7 1.5 1.5 1.5h2.5l7 4c.7.4 1.5-.1 1.5-.9V5.4c0-.8-.8-1.3-1.5-.9l-7 4H5c-.8 0-1.5.7-1.5 1.5Z')+P('M7.5 15.5V20M19 9.5a3.5 3.5 0 0 1 0 5'),
'trending_up':P('M3 17l6-6 4 4 8-8')+P('M15 7h6v6'),
'chart':P('M7.3 10.2v6.9M12 6.9v10.2M16.7 13.9v3.2')+R(2.75,2.75,18.5,18.5,5),
'globe':ring+P('M2.75 12h18.5M12 2.75c2.4 2.5 3.6 5.6 3.6 9.25S14.4 18.75 12 21.25C9.6 18.75 8.4 15.65 8.4 12S9.6 5.25 12 2.75Z'),
'translate':P('M3.5 5.5h9M8 3.5v2M10.5 5.5c-.6 3.4-2.9 6.4-6.5 8M6 8.5c1 2 2.8 3.7 5 4.6M12.5 20.5l3.8-9 3.8 9M13.8 17.5h5'),
'text':P('M4.5 6.5V5h11v1.5M10 5v14M8 19h4M14.5 12v-1h6v1M17.5 11v8M16.3 19h2.4'),
'quote':P('M9.5 6.5c-3 .7-5 3.2-5 6.6v3.4c0 1 .9 1.9 1.9 1.9h2.2c1 0 1.9-.9 1.9-1.9v-2.2c0-1-.9-1.9-1.9-1.9H4.6M19.5 6.5c-3 .7-5 3.2-5 6.6v3.4c0 1 .9 1.9 1.9 1.9h2.2c1 0 1.9-.9 1.9-1.9v-2.2c0-1-.9-1.9-1.9-1.9h-4'),
'hashtag':P('M9.5 3.5 7.5 20.5M16.5 3.5l-2 17M4 8.5h16.5M3.5 15.5H20'),
'list':P('M9 6.5h11M9 12h11M9 17.5h11')+P('M4.5 6.5h.01M4.5 12h.01M4.5 17.5h.01','stroke-width="2.6"'),
'folder':P('M21.4 15.5c0 3.6-2.1 5.7-5.7 5.7H8.3c-3.6 0-5.7-2.1-5.7-5.7V8.3c0-3.6 1.3-5.7 4.9-5.7h2c.7 0 1.4.3 1.8.9l.9 1.2c.4.6 1.1.9 1.8.9h2.9c3.6 0 4.5 1.8 4.5 5.5v4.4Z')+P('M7.5 15h9'),
'cloud':P(cloud),'cloud_off':P(cloud)+P('M4 4l16 16'),'cloud_done':P(cloud)+P('M9.5 13.8l1.8 1.7 3.4-3.4'),
'swap':P('M16.5 3.5l4 4-4 4M20.5 7.5H8M7.5 12.5l-4 4 4 4M3.5 16.5H16'),
'expand':P('M14.5 3.5h6v6M20.5 3.5 14 10M9.5 20.5h-6v-6M3.5 20.5 10 14'),
'collapse':P('M20 10h-6V4M14 10l6.5-6.5M4 14h6v6M10 14l-6.5 6.5'),
'open_in_new':P('M13.5 3.5h7v7M20.5 3.5 11 13')+P('M18.5 14v2.8c0 2-1.7 3.7-3.7 3.7H7.2c-2 0-3.7-1.7-3.7-3.7V9.2c0-2 1.7-3.7 3.7-3.7H10'),
'arrow_up_right':P('M7 17 17 7M8.5 7H17v8.5'),
'arrow_right':P('M4 12h16M14 6l6 6-6 6'),'arrow_left':P('M20 12H4M10 6l-6 6 6 6'),
'arrow_up':P('M12 20V4M6 10l6-6 6 6'),'arrow_down':P('M12 4v16M6 14l6 6 6-6'),
'chevron_right':P('M9 5l7 7-7 7'),'chevron_left':P('M15 5l-7 7 7 7'),
'chevron_down':P('M5 9l7 7 7-7'),'chevron_up':P('M5 15l7-7 7 7'),
'double_chevron_right':P('M6 6l6 6-6 6M12.5 6l6 6-6 6'),
'target':C(12,12,7)+C(12,12,2.5)+P('M12 2.5V5M12 19v2.5M2.5 12H5M19 12h2.5'),
'drop':P('M12 3.2s6.5 6.4 6.5 11.1a6.5 6.5 0 0 1-13 0C5.5 9.6 12 3.2 12 3.2Z'),
'waves':P('M3 8.5c1.5-1.3 3-1.3 4.5 0s3 1.3 4.5 0 3-1.3 4.5 0 3 1.3 4.5 0M3 13.5c1.5-1.3 3-1.3 4.5 0s3 1.3 4.5 0 3-1.3 4.5 0 3 1.3 4.5 0M3 18.5c1.5-1.3 3-1.3 4.5 0s3 1.3 4.5 0 3-1.3 4.5 0 3 1.3 4.5 0'),
'infinity':P('M12 12c-1.8-2.3-3.4-3.5-5-3.5a3.5 3.5 0 0 0 0 7c1.6 0 3.2-1.2 5-3.5Zm0 0c1.8 2.3 3.4 3.5 5 3.5a3.5 3.5 0 0 0 0-7c-1.6 0-3.2 1.2-5 3.5Z'),
'layers':P('M12 3.5 3.5 8 12 12.5 20.5 8 12 3.5Z')+P('m3.5 12 8.5 4.5 8.5-4.5M3.5 16l8.5 4.5 8.5-4.5'),
'bulb':P('M9 18h6M10 21h4M12 3a6 6 0 0 0-3.6 10.8c.6.5 1.1 1.3 1.1 2.1v.1h5v-.1c0-.8.5-1.6 1.1-2.1A6 6 0 0 0 12 3Z'),
'fire':P('M12 21.25c3.9 0 6.75-2.7 6.75-6.6 0-3.4-2.3-5.8-3.9-7.6-.4-.4-1-.1-1 .4-.1 1.3-.6 2.7-1.6 3.1C12.3 7.6 10.8 4.8 8.6 2.9c-.4-.3-1 0-.9.5.2 2.7-1 4.4-2 6-.9 1.5-1.5 3-1.5 5.2 0 3.9 3.9 6.65 7.8 6.65Z')+P('M12 21.25c-1.7 0-2.9-1.2-2.9-2.8 0-1.8 1.3-2.7 2.3-4 .3-.4.9-.4 1.1 0 .8 1.3 2.4 2.2 2.4 4 0 1.6-1.2 2.8-2.9 2.8Z'),
'lightning':P('M13.2 2.75 5 13.5h6.5l-.7 7.75L19 10.5h-6.5l.7-7.75Z'),
'sun':C(12,12,4)+P('M12 2.5v1.8M12 19.7v1.8M4.6 4.6l1.3 1.3M18.1 18.1l1.3 1.3M2.5 12h1.8M19.7 12h1.8M4.6 19.4l1.3-1.3M18.1 5.9l1.3-1.3'),
'moon':P('M20.5 14.3A8.5 8.5 0 1 1 9.7 3.5a6.8 6.8 0 0 0 10.8 10.8Z'),
'sleep':P('M19.5 15.3A8 8 0 1 1 8.7 4.5a6.4 6.4 0 0 0 10.8 10.8Z')+P('M15 3.5h3.5L15 7h3.5'),
'sunrise':P('M7.5 17a4.5 4.5 0 0 1 9 0M12 4v4M4.2 10.2l1.4 1.4M19.8 10.2l-1.4 1.4M2.5 17h2M19.5 17h2M3 20.5h18M9.5 6.5 12 4l2.5 2.5'),
'meditate':C(12,5,2.25)+P('M12 9.5v4')+P('M5 12.5c2.2-.6 4.5-2 5.5-3h3c1 1 3.3 2.4 5.5 3')+P('M4.5 19.5c2.5 0 5-1.2 7.5-3.5 2.5 2.3 5 3.5 7.5 3.5')+P('M8 15.5l4 .5 4-.5'),
'inbox':P('M2.75 13.5h4.6c.6 0 1.1.4 1.3.9l.4 1.1c.2.6.7.9 1.3.9h3.3c.6 0 1.1-.4 1.3-.9l.4-1.1c.2-.6.7-.9 1.3-.9h4.6')+P('M2.75 13.5 5.1 6.1C5.5 4.8 6.7 4 8 4h8c1.3 0 2.5.8 2.9 2.1l2.35 7.4v3.7c0 2-1.6 3.8-3.6 3.8H6.35c-2 0-3.6-1.8-3.6-3.8v-3.7Z'),
'box':P('M3.5 7.5 12 3l8.5 4.5v9L12 21l-8.5-4.5v-9Z')+P('M3.5 7.5 12 12l8.5-4.5M12 12v9M7.8 5.3l8.5 4.5'),
'logout':P('M15 7.5v-.9C15 4.6 13.4 3 11.4 3H6.6C4.6 3 3 4.6 3 6.6v10.8c0 2 1.6 3.6 3.6 3.6h4.8c2 0 3.6-1.6 3.6-3.6v-.9')+P('M21 12H9M18.1 9.1 21 12l-2.9 2.9'),
'login':P('M9 7.5v-.9C9 4.6 10.6 3 12.6 3h4.8C19.4 3 21 4.6 21 6.6v10.8c0 2-1.6 3.6-3.6 3.6h-4.8c-2 0-3.6-1.6-3.6-3.6v-.9')+P('M15 12H3M12.1 9.1 15 12l-2.9 2.9'),
'palette':P('M12 21a9 9 0 1 1 9-9c0 2.5-2 3.5-4 3.5h-1.7c-1 0-1.8.8-1.8 1.8 0 .5.2.9.5 1.2.3.3.5.7.5 1.2 0 .7-.6 1.3-1.5 1.3Z')+P('M7.5 12h.01M9.5 7.5h.01M14.5 7.5h.01M17 11h.01','stroke-width="2.4"'),
'flag':P('M5 21V4.5M5 4.5c4.5-2.5 7 2.5 14 0v9c-7 2.5-9.5-2.5-14 0'),
}
# Material name (without _rounded/_outlined/_sharp) -> svg
MAP={}
def m(svg,*names):
    for n in names: MAP[n]=svg
m('home','home','house','home_filled')
m('search','search','person_search','travel_explore','manage_search')
m('bag','shopping_bag','local_mall')
m('cart','shopping_cart','add_shopping_cart')
m('heart','favorite_border','favorite_outline'); m('heart_bold','favorite')
m('star','star_border','star_outline'); m('star_bold','star','star_rate','grade')
m('sparkle','auto_awesome','stars','celebration','auto_awesome_motion')
m('bell','notifications_none','notifications','notifications_active'); m('bell_off','notifications_off')
m('clock','schedule','access_time','access_time_filled','more_time')
m('timer','timer','alarm')
m('hourglass','hourglass_top','hourglass_empty','hourglass_bottom')
m('calendar','event','date_range','event_repeat','calendar_view_week','calendar_today','calendar_month','event_available')
m('settings','settings')
m('profile','person','person_outline','account_circle','badge','face')
m('users','people','people_alt','group','groups')
m('add_user','person_add_alt_1','person_add','group_add','person_add_alt')
m('remove_user','person_remove')
m('close','close','clear')
m('check','check','done')
m('done_all','done_all')
m('plus','add'); m('minus','remove')
m('check_circle','check_circle','check_circle_outline','task_alt')
m('add_circle','add_circle','add_circle_outline')
m('minus_circle','remove_circle','remove_circle_outline')
m('close_circle','cancel','highlight_off','block')
m('info','info','info_outline')
m('danger','error','error_outline','warning','warning_amber','report')
m('question','help','help_outline','question_mark')
m('play_bold','play_arrow'); m('pause_bold','pause'); m('stop_bold','stop')
m('play_circle','play_circle','play_circle_fill','play_circle_filled','play_circle_outline')
m('pause_circle','pause_circle','pause_circle_filled','pause_circle_outline')
m('next_bold','skip_next'); m('prev_bold','skip_previous'); m('rewind_bold','fast_rewind')
m('shuffle','shuffle'); m('repeat','repeat'); m('repeat_one','repeat_one')
m('refresh','refresh','restart_alt','autorenew','replay','settings_backup_restore','sync','cached')
m('undo','undo'); m('redo','redo'); m('history','history')
m('voice','graphic_eq'); m('equalizer','equalizer','bar_chart')
m('volume','volume_up','volume_down'); m('volume_off','volume_off','volume_mute')
m('headphones','headphones','headset'); m('headset','support_agent','headset_mic')
m('music','music_note'); m('music_list','library_music','queue_music','playlist_play')
m('mic','mic','mic_none'); m('mic_off','mic_off')
m('voice_user','record_voice_over')
m('store','storefront','store','shop')
m('tag','sell','local_offer','discount')
m('gift','card_giftcard','redeem')
m('wallet','account_balance_wallet','savings','payments')
m('bank','account_balance')
m('coin','monetization_on','toll','paid')
m('card','credit_card')
m('document','receipt_long','description','article','sticky_note_2','receipt')
m('ticket','confirmation_number','local_activity')
m('filter','tune','filter_list')
m('more_h','more_horiz'); m('more_v','more_vert'); m('menu','menu')
m('category','apps','grid_view','dashboard_customize','space_dashboard','auto_awesome_mosaic','dashboard','category','widgets')
m('agenda','view_agenda')
m('book','menu_book','auto_stories','library_books','local_library','collections_bookmark','book')
m('bookmark','bookmark_border','bookmark_outline'); m('bookmark_bold','bookmark','bookmark_added')
m('trophy','emoji_events'); m('medal','workspace_premium','military_tech')
m('shield','shield'); m('shield_check','verified','privacy_tip','admin_panel_settings','verified_user','gpp_good')
m('lock','lock','lock_outline'); m('unlock','lock_open'); m('key','key','vpn_key')
m('show','visibility'); m('hide','visibility_off')
m('edit','edit','edit_note','brush','mode_edit','create')
m('delete','delete','delete_outline','delete_forever')
m('copy','copy','content_copy','copy_all')
m('share','ios_share','share')
m('link','link')
m('send','send','near_me')
m('download','download','download_done','system_update','vertical_align_bottom','file_download')
m('upload','upload','file_upload','publish','cloud_upload')
m('image','image','photo_library','wallpaper','add_photo_alternate','hide_image','broken_image','photo','collections')
m('camera','photo_camera','camera_alt')
m('video','videocam','video_call','movie','ondemand_video','smart_display')
m('chat','chat_bubble','chat_bubble_outline','sms','rate_review','chat','forum')
m('mail','mail','mail_outline','mark_email_read','mark_email_unread','email','drafts')
m('megaphone','campaign')
m('trending_up','trending_up')
m('chart','insights','timeline','analytics','query_stats','show_chart')
m('globe','public','language')
m('translate','translate')
m('text','text_fields','font_download','title')
m('quote','format_quote')
m('hashtag','numbers','tag')
m('list','checklist','list_alt','notes','view_list','list','format_list_bulleted')
m('folder','folder_open','folder')
m('cloud','cloud','cloud_sync','cloud_queue'); m('cloud_off','cloud_off'); m('cloud_done','cloud_done')
m('swap','swap_horiz')
m('expand','open_in_full','fullscreen'); m('collapse','close_fullscreen','fullscreen_exit')
m('open_in_new','open_in_new','launch')
m('arrow_up_right','arrow_outward','north_east','call_made')
m('arrow_right','arrow_forward','east','arrow_right_alt'); m('arrow_left','arrow_back','west')
m('arrow_up','arrow_upward','north'); m('arrow_down','arrow_downward','south')
m('chevron_right','chevron_right','arrow_forward_ios','keyboard_arrow_right','navigate_next')
m('chevron_left','chevron_left','arrow_back_ios','arrow_back_ios_new','keyboard_arrow_left','navigate_before')
m('chevron_down','keyboard_arrow_down','expand_more'); m('chevron_up','keyboard_arrow_up','expand_less')
m('double_chevron_right','keyboard_double_arrow_right')
m('target','gps_fixed','my_location','track_changes','adjust')
m('drop','water_drop'); m('waves','waves')
m('infinity','all_inclusive'); m('layers','layers')
m('bulb','lightbulb','lightbulb_outline','tips_and_updates')
m('fire','local_fire_department','whatshot')
m('lightning','bolt','flash_on','electric_bolt')
m('sun','light_mode','wb_sunny')
m('moon','dark_mode','nightlight_round','nightlight','mode_night')
m('sleep','bedtime','shield_moon')
m('sunrise','wb_twilight')
m('meditate','self_improvement','spa')
m('inbox','inbox','outbox','archive','unarchive','move_to_inbox')
m('box','inventory_2','inventory')
m('logout','logout'); m('login','login')
m('palette','palette')
m('flag','flag','outlined_flag')
assert all(v in ICONS for v in MAP.values()), [v for v in MAP.values() if v not in ICONS]
HEAD='<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.75" stroke-linecap="round" stroke-linejoin="round">'
for f in os.listdir(OUT):
    if f.endswith('.svg'): os.remove(os.path.join(OUT,f))
svgs={}
for k,v in ICONS.items():
    s=HEAD+v+'</svg>\n'
    svgs[k]=s
    open(os.path.join(OUT,k+'.svg'),'w').write(s)
# flutter icon names
src=open('/home/box/flutter/packages/flutter/lib/src/material/icons.dart').read()
names=set(re.findall(r'static const IconData (\w+) =',src))
entries=[]
for n in sorted(names):
    b=re.sub(r'_(rounded|outlined|sharp)$','',n)
    if n in MAP: entries.append((n,MAP[n]))
    elif b in MAP: entries.append((n,MAP[b]))
lines=['// GENERATED by tools/gen_ui_svgs.py — do not edit by hand.','// Iconly-style outline set (24x24, 1.75 stroke, round caps/joins).','// Mirrors flutter_app/assets/ui_svgs/*.svg byte for byte.','// ignore_for_file: lines_longer_than_80_chars','part of \'nowssb_icon.dart\';','','const Map<String, String> kNowssbIconSvgs = <String, String>{']
for k,s in svgs.items():
    lines.append("  '%s': r'''%s''',"%(k,s.rstrip('\n')))
lines.append('};','') if False else lines.extend(['};',''])
lines.append('final Map<int, String> _kMaterialToIconly = <int, String>{')
for n,v in entries: lines.append("  Icons.%s.codePoint: '%s',"%(n,v))
lines.extend(['};',''])
open(os.path.join(REPO,'flutter_app/lib/widgets/nowssb_icon_svgs.g.dart'),'w').write('\n'.join(lines))
print(len(svgs),'svgs',len(entries),'material names mapped', len(MAP),'bases')
