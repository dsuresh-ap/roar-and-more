"""Draws the App Store header and search pictures from the app's own hills and icon.

Usage: python3 Tools/make_store_art.py OUTPUT_FOLDER [--guides]
--guides outlines the area Apple keeps clear of buttons and text, for checking only.
No photos on purpose: most need a credit beside them, and there is no room for one here.
"""
import json, math, subprocess, sys
from pathlib import Path
from make_icon import icon

world = json.loads((Path(__file__).parent.parent / "RoarAndMore/Resources/landscape.json").read_text())
bands = {band["id"]: band for band in world["bands"]}
period = world["period"]

def ridge(waves, x):
    return sum(a * math.sin(2 * math.pi * n * x / period + p) for a, n, p in waves)

def hill(waves, width, bottom, color):
    points = " ".join(f"L{x} {ridge(waves, x):.2f}" for x in range(-6, int(width) + 12, 6))
    return f'<path d="M-6 {bottom} {points} L{width + 12} {bottom} Z" fill="{color}"/>'

def shape(s, palette):
    color = palette[s["tone"]]
    if s.get("path"): return f'<path d="{s["path"]}" fill="{color}"/>'
    if s.get("circle"):
        x, y, r = s["circle"]
        return f'<circle cx="{x}" cy="{y}" r="{r}" fill="{color}"/>'
    x, y, w, h, r = s["rect"]
    return f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{min(r, w / 2, h / 2)}" fill="{color}"/>'

def scenery(name, y, k, width, shift=0, near=95, clear=0):
    """A band's trees and far hill at height y, with its near hill below. No trees within `clear` of the middle."""
    band, wide, out = bands[name], width / k + period, []
    for turn in range(-1, int(wide // period) + 2):
        for m in band["motifs"]:
            if abs((m["x"] + turn * period - shift) * k - width / 2) < clear: continue
            at = f'translate({m["x"] + turn * period} {ridge(band["far"], m["x"]) + m["dy"] / 2}) scale({m["scale"]})'
            out.append(f'<g transform="{at}">' + "".join(shape(s, band["palette"]) for s in world["motifs"][m["motif"]]) + "</g>")
    out.append(hill(band["far"], wide, 2000, band["palette"]["far"]))
    out.append(f'<g transform="translate(0 {near})">{hill(band["near"], wide, 2000, band["palette"]["front"])}</g>')
    return f'<g transform="translate({-shift * k} {y}) scale({k})">{"".join(out)}</g>'

def lion(x, bottom, size):
    """The icon's lion without its sky and hills."""
    k = size / 1024
    return f'<g transform="translate({x - size / 2} {bottom - 790 * k}) scale({k})">{"".join(icon("light").splitlines()[2:-1])}</g>'

def picture(name, width, height, safe, parts):
    sky = bands["ice"]["palette"]["back"]
    guide = '<rect x="{}" y="{}" width="{}" height="{}" fill="none" stroke="red" stroke-width="8"/>'.format(*safe) if "--guides" in sys.argv else ""
    svg = Path(sys.argv[1]) / f"{name}.svg"
    svg.write_text(f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {width} {height}" width="{width}" height="{height}">'
                   f'<rect width="{width}" height="{height}" fill="{sky}"/>{"".join(parts)}{guide}</svg>')
    draw = ("import AppKit; let a = CommandLine.arguments, w = Int(a[3])!, h = Int(a[4])!; "
            "let c = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!, "
            "bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!; NSGraphicsContext.current = NSGraphicsContext(cgContext: c, flipped: false); "
            "NSImage(contentsOfFile: a[1])!.draw(in: NSRect(x: 0, y: 0, width: w, height: h)); "
            "try! NSBitmapImageRep(cgImage: c.makeImage()!).representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: a[2]))")
    subprocess.run(["swift", "-e", draw, str(svg), str(svg.with_suffix(".png")), str(width), str(height)], check=True)
    svg.unlink()

picture("header", 3840, 1646, (1097, 493, 1646, 661), [
    scenery("mountain", 500, 3.2, 3840, 60, 60),
    scenery("grassland", 790, 3.2, 3840, 170, 60, clear=420),
    lion(1920, 1140, 1000),
    scenery("jungle", 1120, 3.4, 3840, 30, 60, clear=640),
])
picture("search", 3840, 2560, (836, 765, 2168, 1030), [
    scenery("mountain", 560, 4, 3840, 20, 60),
    scenery("desert", 980, 4, 3840, 110, 60, clear=640),
    lion(1920, 1770, 1500),
    scenery("farm", 1740, 4.2, 3840, 40, 60, clear=800),
    scenery("ocean", 2300, 4, 3840, 10, 40),
])
