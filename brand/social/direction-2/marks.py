# single-shape marks, 512 grid. White = felt, black = cut out.
import math
def bone(x1,y1,x2,y2,w,k):
    a=math.atan2(y2-y1,x2-x1);px,py=-math.sin(a),math.cos(a);o=k*.8
    c=''.join(f'<circle cx="{x+s*px*o:.1f}" cy="{y+s*py*o:.1f}" r="{k}"/>' for x,y in((x1,y1),(x2,y2)) for s in(1,-1))
    return f'<path d="M{x1} {y1}L{x2} {y2}" stroke="#fff" stroke-width="{w}"/>'+c
EX='''<path fill="#fff" d="M256 30C354 30 440 174 440 298C440 410 358 482 256 482C154 482 72 410 72 298C72 174 158 30 256 30Z"/>
<circle cx="256" cy="304" r="116" fill="#000"/><circle cx="282" cy="276" r="58" fill="#fff"/><path d="M214 0L236 64L276 88L262 136" fill="none" stroke="#000" stroke-width="20" stroke-linejoin="round" stroke-linecap="round"/>'''
FB='''<path fill="#fff" stroke="#fff" stroke-width="20" stroke-linejoin="round" d="M66 178C66 104 118 62 190 62C250 62 282 92 332 104C410 120 456 152 456 212L456 262L434 306L408 266L382 312L356 268L330 312L304 268L278 310L250 270L206 270C190 330 168 346 126 346C84 346 66 318 66 280Z"/>
<circle cx="192" cy="172" r="46" fill="#000"/><ellipse cx="396" cy="182" rx="24" ry="15" fill="#000" transform="rotate(24 396 182)"/><g fill="#fff">'''+bone(120,430,406,396,54,38)+'</g>'
TT='''<g fill="#fff"><path d="M206 96C120 80 58 146 58 262C58 380 124 456 206 448Z"/><circle cx="134" cy="112" r="40"/><circle cx="66" cy="186" r="40"/><circle cx="50" cy="274" r="40"/><circle cx="78" cy="360" r="40"/><circle cx="142" cy="424" r="40"/></g>
<g stroke-linejoin="round"><path d="M208 226L208 440L444 338Z" fill="#000" stroke="#000" stroke-width="112"/>
<path d="M190 176C240 144 270 90 276 22C326 80 326 160 270 204Z" fill="#000" stroke="#000" stroke-width="52"/>
<path d="M190 176C240 144 270 90 276 22C326 80 326 160 270 204Z" fill="#fff" stroke="#fff" stroke-width="10"/>
<path d="M206 218C312 206 386 146 416 50C458 150 418 244 318 282Z" fill="#000" stroke="#000" stroke-width="54"/>
<path d="M376 300C420 284 450 252 464 206C498 256 488 312 450 344Z" fill="#fff" stroke="#fff" stroke-width="10"/>
<path d="M208 230L208 440L444 338Z" fill="#fff" stroke="#fff" stroke-width="64"/>
<path d="M200 214C312 206 386 146 416 50C458 150 418 244 318 282Z" fill="#fff" stroke="#fff" stroke-width="10"/></g>
<path d="M240 290L240 380L320 335Z" fill="#000" stroke="#000" stroke-width="18" stroke-linejoin="round"/>'''
M={'ex':EX,'fb':FB,'tt':TT}
def svg(k,color,felt=True,cls=''):
    f=' filter="url(#felt)"' if felt else ''
    return f'<svg class="{cls}" viewBox="0 0 512 512"><mask id="m-{k}">{M[k]}</mask><g{f}><rect width="512" height="512" fill="{color}" mask="url(#m-{k})"/></g></svg>'
