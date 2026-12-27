"""Draws the app icon, a sleepy paper-cut lion peeking over a hill, as SVG files.

Usage: python3 make_icon.py OUTPUT_FOLDER
Makes light, dark, tinted (mono) and Mac versions. Export each at 1024 by 1024
pixels into AppIcon.appiconset.
"""
import math,sys
def scallop(cx,cy,r,n,b,rot=0):
    d="";pts=[(cx+r*math.cos(2*math.pi*i/n+rot),cy+r*math.sin(2*math.pi*i/n+rot)) for i in range(n+1)]
    d=f"M{pts[0][0]:.1f} {pts[0][1]:.1f}"
    chord=2*r*math.sin(math.pi/n)
    for x,y in pts[1:]: d+=f" A{chord*b:.1f} {chord*b:.1f} 0 0 1 {x:.1f} {y:.1f}"
    return d+" Z"
V={
"light":dict(sky="#BFDCE6",hill2="#8FB98A",hill="#3C684F",m1="#A9623A",m2="#C67C47",face="#F0C272",muz="#FBE7BF",ink="#4A2A17",ear="#D99A55"),
"dark":dict(sky="#1C2F3D",hill2="#35604F",hill="#1D4236",m1="#8A4C2C",m2="#AB673A",face="#DDAE62",muz="#EFD8AC",ink="#3A2012",ear="#BF8447"),
"mono":dict(sky="#1A1A1A",hill2="#4A4A4A",hill="#2C2C2C",m1="#7A7A7A",m2="#9A9A9A",face="#DADADA",muz="#F4F4F4",ink="#2A2A2A",ear="#B4B4B4")}
def icon(v):
    c=V[v]
    return f'''<rect width="1024" height="1024" fill="{c['sky']}"/>
<path d="M0 690 C180 610 330 640 520 690 C700 735 860 690 1024 610 L1024 1024 L0 1024 Z" fill="{c['hill2']}"/>
<path d="{scallop(512,520,336,14,.56)}" fill="{c['m1']}"/>
<path d="{scallop(512,526,272,14,.56,math.pi/14)}" fill="{c['m2']}"/>
<circle cx="336" cy="352" r="66" fill="{c['face']}"/><circle cx="336" cy="352" r="36" fill="{c['ear']}"/>
<circle cx="688" cy="352" r="66" fill="{c['face']}"/><circle cx="688" cy="352" r="36" fill="{c['ear']}"/>
<path d="M512 306 C640 306 734 392 734 520 C734 660 640 760 512 760 C384 760 290 660 290 520 C290 392 384 306 512 306 Z" fill="{c['face']}"/>
<path d="M512 560 C600 560 640 610 634 668 C626 730 574 752 512 752 C450 752 398 730 390 668 C384 610 424 560 512 560 Z" fill="{c['muz']}"/>
<path d="M352 520 Q398 562 444 520" fill="none" stroke="{c['ink']}" stroke-width="22" stroke-linecap="round"/>
<path d="M580 520 Q626 562 672 520" fill="none" stroke="{c['ink']}" stroke-width="22" stroke-linecap="round"/>
<path d="M462 580 C462 562 562 562 562 580 C562 606 532 628 512 628 C492 628 462 606 462 580 Z" fill="{c['ink']}"/>
<path d="M512 622 L512 654 M446 652 Q480 690 512 654 Q544 690 578 652" fill="none" stroke="{c['ink']}" stroke-width="18" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M0 790 C200 700 380 706 560 760 C740 812 880 800 1024 742 L1024 1024 L0 1024 Z" fill="{c['hill']}"/>'''
if __name__=="__main__":
    out=sys.argv[1]
    for v in V: open(f"{out}/icon-{v}.svg","w").write(f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1024" width="1024" height="1024">{icon(v)}</svg>')
    # macOS: rounded plate on a transparent 1024 canvas
    open(f"{out}/icon-mac.svg","w").write(f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1024" width="1024" height="1024"><defs><clipPath id="p"><rect x="100" y="100" width="824" height="824" rx="186"/></clipPath></defs><g clip-path="url(#p)"><g transform="translate(100 100) scale(.8047)">{icon("light")}</g></g></svg>')
