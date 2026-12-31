import sys;sys.path.insert(0,'/tmp/w')
from marks import *
def g(inner,c,size=28,fill=True):  # button glyph, 24 grid
    return f'<svg width="{size}" height="{size}" viewBox="0 0 24 24" fill="{c if fill else "none"}" stroke="{c}" stroke-width="{0 if fill else 2}" stroke-linecap="round" stroke-linejoin="round">{inner}</svg>'
G={
'stomp':'<path d="M12 22C8.300 22 6.300 19.300 5.700 16C4.400 14.900 2 12.500 1.700 9.400C1.600 7.300 3.900 7 5.200 8.700C6 9.700 6.900 10.700 7.900 11.500C8.500 8.500 9.500 4.800 10.600 2.700C11.300 1.500 12.700 1.500 13.400 2.700C14.500 4.800 15.500 8.500 16.100 11.500C17.100 10.700 18 9.700 18.800 8.700C20.100 7 22.400 7.300 22.300 9.400C22 12.500 19.600 14.900 18.300 16C17.700 19.300 15.700 22 12 22Z"/>',
'roar':'<path d="M12 2.500C18 2.500 22 6 22 10.500V14L19.500 17.500L17 14.500L14.500 17.500L12 14.500L9.500 17.500L7 14.500L3 21.500L2.600 13C2.200 12.200 2 11.400 2 10.500C2 6 6 2.500 12 2.500Z"/>',
'fly':'<path d="M1 9C5 5.500 9 6 10.800 9.500L10 7L4.500 3L12.500 4L21 5.500L13.600 7.400L13.300 9C15.500 6 19.500 5.500 23 9C20 9.300 18.300 11 17.500 14C15.500 13 13.500 14.500 12 20C10.500 14.500 8.500 13 6.500 14C5.700 11 4 9.300 1 9Z"/>',
'fossil':'<path d="M12 2A10 10 0 1 0 22 12C22 7.500 18.800 5 15.500 5C11.500 5 8.500 8 8.500 12C8.500 14.800 10.600 16.500 12.700 16.500C15 16.500 16.500 15 16.500 13" />',
'home':'<path d="M3 21V12C3 6.500 7 3 12 3S21 6.500 21 12V21H15.500V15.500A3.500 3.500 0 0 0 8.500 15.500V21Z"/>',
'graze':'<path d="M4 20L9 15M9 15C5 10 9 3 21 3C21 15 14 19 9 15ZM9 15L15 9"/>',
'plus':'<path d="M12 4V20M4 12H20"/>',
'horn':'<path d="M7.500 12.500C13.500 11 18 7.500 19.800 1.500C23.800 9.500 19 18.500 11 20.700ZM5.300 13L8.800 21.200C6 21.800 3.300 21.700 2.500 20C1.500 17.500 2.500 13.800 5.300 13Z"/>',
'bellow':'<path d="M2.500 9C7 9 11 7 14 3V21C11 17 7 15 2.500 15ZM17 9.500C18 11 18 13 17 14.500M19.800 7C22 10 22 14 19.800 17"/>',
'butt':'<path d="M2 7L9.500 13.500L2 20ZM22 7L14.500 13.500L22 20ZM12 3V6.500M7.500 4L9 7M16.500 4L15 7"/>',
'dig':'<path d="M20.500 3.500L13 11M15.500 8.500L9 8.500L3 21L15.500 15Z"/>',
'more':'<circle cx="5" cy="12" r="1.500"/><circle cx="12" cy="12" r="1.500"/><circle cx="19" cy="12" r="1.500"/>',
'bone':'<path d="M7.500 13.500L13.500 7.500C12.500 5 14 2.500 16.500 2.500C18 2.500 19 3.500 19 5C20.500 5 21.500 6 21.500 7.500C21.500 10 19 11.500 16.500 10.500L10.500 16.500C11.500 19 10 21.500 7.500 21.500C6 21.500 5 20.500 5 19C3.500 19 2.500 18 2.500 16.500C2.500 14 5 12.500 7.500 13.500Z"/>',
}
L=lambda n,c,s=28:g(G[n],c,s,False)
F=lambda n,c,s=28:g(G[n],c,s,True)
ORG,BLU,LIME,BLK='#ff4b2e','#2a47b8','#c9f23b','#101511'
word={
'ex':f'<span class="w wex" style="color:#161311">Ext<span class="i">ı<svg viewBox="0 0 20 24"><path fill="{ORG}" d="M10 0C15 0 20 8 20 14.500C20 20 15.500 24 10 24S0 20 0 14.500C0 8 5 0 10 0Z"/></svg></span>nctagram</span>',
'fb':f'<span class="w wfb" style="color:#171b2e">Facebones</span>',
'tt':f'<span class="w wtt" style="color:{BLK}">Tr<span class="i">ı<svg viewBox="0 0 20 24"><path fill="currentColor" d="M1 24C3 14 9 8 20 0C22 12 20 20 17 24Z"/></svg></span>ceraTok</span>'}
def icon(k,s):
    c,b={'ex':('#fff8f0',ORG),'fb':('#fbf3e2',BLU),'tt':(LIME,BLK)}[k]
    return f'<div class="icon" style="width:{s}px;height:{s}px;border-radius:{s*.225}px;background:{b}">{svg(k,c,s>=90)}</div>'
bar=lambda c:f'<div class="bar" style="color:{c}"><b>9:41</b><span></span><b>66M</b></div>'
ex=f'''<div class="ph" style="background:#fff;color:#161311">{bar('#161311')}
<div class="row" style="padding:6px 18px 12px;justify-content:space-between">{word['ex']}<span class="row" style="gap:18px">{L('plus','#161311')}{F('fly','#161311')}</span></div>
<div class="row" style="padding:6px 18px;gap:20px"><div class="ring"><img src="d/estela-face.jpg"></div>
<div class="row" style="flex:1;justify-content:space-between;text-align:center"><div><b class="n">4,087</b><small>apologies</small></div><div><b class="n">312</b><small>herd</small></div><div><b class="n">0</b><small>lamps left</small></div></div></div>
<div style="padding:8px 18px;font-size:15px;line-height:1.4"><b>Estela</b> <span style="color:#7b7470">estela.sorry</span><br>almost 15!! sorry in advance<br>if my tail is in this photo no it isn’t</div>
<div class="row" style="padding:6px 18px 16px;gap:8px"><div class="btn felt" style="flex:1.5;color:#161311"><i style="background:{ORG}"></i>Join the herd</div><div class="btn" style="background:#f3efec;flex:1">Roar</div></div>
<div class="grid"><img src="d/estela.jpg"><img src="d/estela-post-dress.jpg"><img src="d/estela-post-music.jpg"><img src="d/estela-post-flowers.jpg"></div>
<div class="nav" style="background:#fff;border-top:1px solid #eee7e2">{F('home','#161311')}{L('graze','#161311')}{F('stomp',ORG)}{L('fossil','#161311')}<img src="d/estela-face.jpg"></div></div>'''
def btn(ic,t): return f'<span class="row" style="gap:7px;font-weight:600;font-size:14px;color:#4b5270">{ic}{t}</span>'
fb=f'''<div class="ph" style="background:#eceef5;color:#171b2e">{bar('#171b2e')}
<div class="row" style="padding:6px 18px 12px;justify-content:space-between;">{word['fb']}<span class="row" style="gap:10px"><span class="ci">{L('dig','#171b2e',22)}</span><span class="ci">{F('fly','#171b2e',22)}</span></span></div>
<div class="card row" style="gap:12px;padding:14px"><img class="av" src="d/renata-face.jpg"><div style="flex:1;background:#eceef5;border-radius:22px;padding:11px 16px;color:#5c6382">What’s in your skull?</div></div>
<div class="card"><div class="row" style="gap:12px;padding:14px 14px 10px"><div class="av" style="background:{BLU};color:#fff;display:grid;place-items:center;font-weight:700">O</div><div style="flex:1"><b>Señora Ortiz</b><br><small style="color:#5c6382">2 eras ago</small></div>{F('more','#5c6382',24)}</div>
<div style="padding:0 14px 12px;line-height:1.4">There’s a guest in the punch. I’ve had a cup. It’s better now.</div>
<img src="d/c18.jpg" style="width:100%;height:236px;object-fit:cover;object-position:50% 50%;display:block">
<div class="row" style="padding:10px 14px;justify-content:space-between;font-size:13px;color:#5c6382"><span class="row" style="gap:6px"><span style="background:{BLU};border-radius:50%;width:22px;height:22px;display:grid;place-items:center">{F('bone','#fbf3e2',14)}</span>66 bones</span><span>4 grumbles</span></div>
<div class="row" style="border-top:1px solid #e4e7f1;padding:12px 14px;justify-content:space-between">{btn(F('bone',BLU,20),'Throw a bone')}{btn(L('roar','#4b5270',20),'Grumble')}{btn(F('fly','#4b5270',20),'Share')}</div>
<div class="row" style="gap:10px;padding:2px 14px 16px;align-items:flex-start"><div class="av" style="width:32px;height:32px;background:#d9b36b;display:grid;place-items:center;font-weight:700;font-size:13px">R</div><div style="background:#eceef5;border-radius:16px;padding:8px 14px;font-size:14px"><b>Don Régulo</b><br>Good splash. Regular entry.</div></div></div>
<div class="nav" style="background:#fff">{F('home',BLU)}{L('dig','#5c6382')}{L('fossil','#5c6382')}{L('more','#5c6382')}</div></div>'''
def rail(ic,t): return f'<div style="text-align:center;font-weight:600;font-size:13px">{ic}<div>{t}</div></div>'
tt=f'''<div class="ph" style="background:{BLK};color:#fff"><img src="d/c16.jpg" style="position:absolute;top:0;left:0;height:766px;width:100%;object-fit:cover;object-position:36% 50%;"><div style="position:absolute;inset:0 0 78px;background:linear-gradient(#0009,#0000 20%,#0000 60%,#000c)"></div>
<div style="position:relative">{bar('#fff')}<div class="row" style="justify-content:center;align-items:flex-start;gap:24px;padding-top:10px;font-weight:600;font-size:16px"><span style="opacity:.75">Stampede</span><span style="border-bottom:3px solid {LIME};padding-bottom:5px">Fern You</span></div></div>
<div style="position:absolute;right:14px;bottom:104px;display:grid;gap:18px;justify-items:center"><div style="position:relative"><img class="av" style="width:50px;height:50px;border:2px solid #fff" src="d/estela-face.jpg"><span style="position:absolute;left:15px;bottom:-9px;width:22px;height:22px;border-radius:50%;background:{LIME};display:grid;place-items:center">{L('plus',BLK,14)}</span></div>
{rail(F('horn',LIME,36),'66M')}{rail(L('bellow','#fff',34),'4,087')}{rail(L('butt','#fff',34),'Headbutt')}{rail(F('fly','#fff',32),'Share')}</div>
<div style="position:absolute;left:18px;right:96px;bottom:104px;line-height:1.4"><b style="font-size:17px">estela.sorry</b><br>that wasn’t my tail. ok it was. sorry punch<br><span style="opacity:.85;font-size:14px">♪ Original roar</span></div>
<div class="nav" style="background:{BLK}">{F('home','#fff')}{L('graze','#fff')}<span style="background:{LIME};border-radius:14px;width:58px;height:38px;display:grid;place-items:center">{L('plus',BLK,24)}</span>{F('fly','#fff')}<img src="d/estela-face.jpg"></div></div>'''
info={'ex':('Photos','An egg that’s a camera. Hot magma orange.',ex,['stomp','roar','fly','fossil','graze'],'#161311','#fff'),
'fb':('Relatives','A fossil with a dog bone for a jaw. Deep blue.',fb,['bone','roar','dig','fly','fossil'],BLU,'#fff'),
'tt':('Short videos','Three horns, and the eye is a play button. Fern on black.',tt,['horn','bellow','butt','fly','graze'],LIME,BLK)}
cols=''
for k,(a,b,p,ic,c,bg) in info.items():
    cols+=f'''<section class="{k}"><div class="lock">{icon(k,132)}<div>{word[k]}</div></div><p>{b}</p>{p}
<div class="btns" style="background:{bg}">{''.join((F if n in('stomp','bone','horn','fly') else L)(n,c,38) for n in ic)}</div>
<div class="row sm">{icon(k,96)}{icon(k,60)}{icon(k,40)}{icon(k,24)}</div></section>'''
fonts=''.join(f"@font-face{{font-family:{n};src:url(d/{f}-latin-wght-normal.woff2);font-weight:100 900}}" for n,f in(('Ex','outfit'),('Fb','bricolage-grotesque'),('Tt','unbounded'),('Ui','figtree'),('On','onest')))
open('/tmp/w/board.html','w').write(f'''<meta charset=utf-8><style>{fonts}
*{{box-sizing:border-box}}body{{margin:0;background:#f4f4f2;width:1500px;padding:56px 60px;display:grid;grid-template-columns:repeat(3,390px);justify-content:space-between;color:#161616;font:16px Ui}}
.row{{display:flex;align-items:center}}.lock{{display:grid;gap:24px}}.icon{{display:grid;place-items:center;overflow:hidden}}.icon svg{{width:70%}}
.w{{white-space:nowrap;line-height:1;display:inline-block}}.wex{{font:600 28px/1 Ex;letter-spacing:-.035em}}.wfb{{font:800 28px/1 Fb;letter-spacing:-.045em}}.wtt{{font:800 28px/1 Tt;letter-spacing:-.055em}}
.lock .wex{{font-size:64px}}.lock .wfb{{font-size:68px}}.lock .wtt{{font-size:53px}}.lock .w{{line-height:68px}}
.i{{position:relative}}.i svg{{position:absolute;left:50%;transform:translateX(-50%);width:.17em;top:.24em;overflow:visible}}.wex .i svg{{top:.17em}}.wtt .i svg{{width:.24em;top:.08em}}
p{{margin:10px 0 28px;font-size:18px;color:#555;height:48px}}
.ph{{position:relative;width:390px;height:844px;border-radius:44px;overflow:hidden;box-shadow:0 20px 50px #0002,0 0 0 1px #0001}}.ex .ph{{font-family:Ex}}.fb .ph{{font-family:On;font-size:15px}}.tt .ph{{font-family:Ui}}
.bar{{display:flex;justify-content:space-between;padding:16px 28px 8px;font-size:15px}}.ring,.ring img{{border-radius:50%/58% 58% 42% 42%!important}}.felt{{position:relative;z-index:0}}.felt i{{position:absolute;inset:0;border-radius:12px;z-index:-1;filter:url(#felts)}}.btns svg{{filter:url(#felts)}}.ring{{width:90px;height:102px;padding:4px;border:3px solid {ORG}}}.ring img{{width:100%;height:100%;object-fit:cover;display:block}}.n{{display:block;font-size:20px}}
.btn{{text-align:center;border-radius:12px;padding:11px;font-weight:600}}.grid{{display:grid;grid-template-columns:1fr 1fr;gap:3px}}.grid img{{width:100%;display:block}}
.nav{{position:absolute;bottom:0;left:0;right:0;height:78px;display:flex;justify-content:space-around;align-items:center;padding-bottom:12px}}.nav img,.av{{width:44px;height:44px;border-radius:50%}}.nav img{{width:32px;height:32px}}
.card{{background:#fff;border-radius:18px;margin:0 10px 10px}}.ci{{width:40px;height:40px;border-radius:50%;background:#fff;display:grid;place-items:center}}
.btns{{display:flex;justify-content:space-between;border-radius:24px;padding:26px 30px;margin-top:36px}}.sm{{gap:22px;margin-top:28px}}
</style><svg width=0 height=0 style="position:absolute"><filter id="felt" x="-10%" y="-10%" width="120%" height="120%" color-interpolation-filters="sRGB">
<feTurbulence type="fractalNoise" baseFrequency=".09" numOctaves="2" seed="3" result="e"/><feDisplacementMap in="SourceGraphic" in2="e" scale="5" result="s"/>
<feTurbulence type="fractalNoise" baseFrequency=".11" numOctaves="4" seed="8" result="n"/><feDiffuseLighting in="n" surfaceScale="1.9" lighting-color="#fff" result="l"><feDistantLight azimuth="250" elevation="58"/></feDiffuseLighting>
<feComposite in="l" in2="s" operator="in" result="lt"/><feBlend in="s" in2="lt" mode="multiply" result="t"/>
<feComponentTransfer in="t" result="t2"><feFuncR type="linear" slope="1.16"/><feFuncG type="linear" slope="1.16"/><feFuncB type="linear" slope="1.16"/></feComponentTransfer>
<feDropShadow in="t2" dx="0" dy="9" stdDeviation="6" flood-color="#000" flood-opacity=".38"/></filter><filter id="felts" color-interpolation-filters="sRGB"><feTurbulence type="fractalNoise" baseFrequency=".5" numOctaves="3" seed="4" result="n"/><feDisplacementMap in="SourceGraphic" in2="n" scale="1" result="s"/><feDiffuseLighting in="n" surfaceScale=".5" lighting-color="#fff" result="l"><feDistantLight azimuth="250" elevation="60"/></feDiffuseLighting><feComposite in="l" in2="s" operator="in" result="lt"/><feBlend in="s" in2="lt" mode="multiply" result="t"/><feComponentTransfer in="t" result="t2"><feFuncR type="linear" slope="1.13"/><feFuncG type="linear" slope="1.13"/><feFuncB type="linear" slope="1.13"/></feComponentTransfer><feDropShadow in="t2" dx="0" dy="1.500" stdDeviation="1" flood-opacity=".28"/></filter></svg>{cols}''')
