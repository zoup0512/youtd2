"""Render the original low-poly orc infantry model into the game's animation grids.

Run with Python 3 and Pillow. The model is built in local coordinates with
+Y forward, +Z up and the center between planted feet at the origin.
"""

import argparse
import csv
import math
from array import array
from pathlib import Path

from PIL import Image, ImageFilter


ROOT = Path(__file__).resolve().parents[1]
OUTPUT = ROOT / "resources/creeps/orc_normal"
PACKING = OUTPUT / "metadata.csv"
CELL_SIZE = {
    "slow_run_E": (92, 112), "slow_run_S": (108, 115),
    "slow_run_W": (92, 138), "slow_run_N": (108, 130),
    "death_E": (136, 167), "death_S": (147, 147),
    "death_W": (136, 121), "death_N": (147, 123),
}
HEADING = {"S": 0, "E": 90, "N": 180, "W": 270}
SPRITE_SCALE = 1.4
SPRITE_Y = -85
GROUND_Y = -10
PIXELS_PER_UNIT = 41
SUPERSAMPLE = 3
TAU = 2 * math.pi

# A muted cool metal, warm leather and a light yellow-green face stay
# distinguishable when the sprite is reduced to its game size.
SKIN = (118, 156, 83)
FACE = (149, 174, 93)
DARK_SKIN = (81, 114, 65)
EAR = (136, 122, 77)
HAIR = (60, 42, 40)
HIDE = (113, 64, 45)
LEATHER = (151, 85, 47)
OXBLOOD = (150, 58, 40)
IRON = (71, 90, 101)
STEEL = (130, 153, 159)
EDGE = (196, 207, 192)
BRASS = (198, 146, 70)
IVORY = (222, 208, 150)


def add(a, b):
    return tuple(x + y for x, y in zip(a, b))


def subtract(a, b):
    return tuple(x - y for x, y in zip(a, b))


def times(v, k):
    return tuple(x * k for x in v)


def dot(a, b):
    return sum(x * y for x, y in zip(a, b))


def cross(a, b):
    x, y, z = a
    u, v, w = b
    return (y * w - z * v, z * u - x * w, x * v - y * u)


def unit(v):
    return times(v, 1 / math.sqrt(dot(v, v)))


def mix(a, b, t):
    return add(a, times(subtract(b, a), t))


def smooth(t):
    t = max(0, min(1, t))
    return t * t * (3 - 2 * t)


class Model:
    def __init__(self):
        self.faces = []

    def rings(self, rings, colors):
        """Join ordered rings. Supply one material for each beveled band."""
        self.faces.append((rings[0][::-1], colors[0]))
        for lower, upper, color in zip(rings, rings[1:], colors):
            for i in range(len(lower)):
                j = (i + 1) % len(lower)
                self.faces.append(((lower[i], lower[j], upper[j], upper[i]), color))
        self.faces.append((rings[-1], colors[-1]))

    def loft(self, levels, colors, sides=8):
        rings = []
        for x, y, z, rx, ry in levels:
            rings.append([(x + rx * math.cos(TAU * (i + .5) / sides),
                           y + ry * math.sin(TAU * (i + .5) / sides), z)
                          for i in range(sides)])
        self.rings(rings, colors)

    def limb(self, start, end, profile, colors, sides=8):
        direction = unit(subtract(end, start))
        reference = (1, 0, 0) if abs(direction[0]) < .85 else (0, 1, 0)
        v = unit(cross(direction, reference))
        u = cross(v, direction)
        rings = []
        for t, radius in profile:
            center = mix(start, end, t)
            rings.append([add(center, add(times(u, radius * math.cos(TAU * i / sides)),
                                          times(v, radius * math.sin(TAU * i / sides))))
                          for i in range(sides)])
        self.rings(rings, colors)

    def patch(self, vertices, color):
        # These panels have visible front and back surfaces (cloth, tusks,
        # raised face markings). Each side receives its own lighting.
        self.faces.extend([(vertices, color), (vertices[::-1], color)])

    def spike(self, base, tip, radius, color):
        self.limb(base, tip, [(0, radius), (.62, radius * .53), (1, .009)],
                  [color, color], 5)


def make_head(model, neck, sway):
    def head(x, y, z):
        return add(neck, (1.15 * x, 1.09 * y, 1.10 * z))

    def shell(levels, colors, sides=8):
        model.loft([(*head(x, y, z), 1.15 * rx, 1.09 * ry) for x, y, z, rx, ry in levels], colors, sides)

    shell([(0, 0, 0, .20, .21), (0, .015, .13, .32, .27),
           (0, .015, .37, .31, .26), (0, -.02, .49, .18, .17)],
          [DARK_SKIN, SKIN, FACE])
    shell([(0, .13, -.045, .18, .14), (0, .20, .02, .255, .19),
           (0, .21, .095, .265, .18), (0, .18, .127, .21, .12)],
          [DARK_SKIN, FACE, DARK_SKIN])
    shell([(0, .22, .175, .13, .08), (0, .29, .22, .12, .09),
           (0, .22, .31, .064, .065)], [DARK_SKIN, FACE], 6)
    for side in (-1, 1):
        a, b, c = head(side * .23, .015, .19), head(side * .29, .06, .36), head(side * .465, -.065, .41)
        d = head(side * .30, -.065, .27)
        model.patch((a, b, c), FACE)
        model.patch((a, c, d), EAR)
        model.patch((d, c, b), SKIN)
        # A broad dark brow over a single readable, warm eye.
        model.patch([head(side * x, y, z) for x, y, z in
                     ((.06,.29,.265),(.23,.24,.30),(.22,.248,.247),(.095,.29,.23))], HAIR)
        model.patch([head(side * x, y, z) for x, y, z in
                     ((.10,.297,.256),(.205,.26,.27),(.176,.277,.243),(.11,.30,.237))], (244, 179, 69))
        model.spike(head(side * .173, .325, .046), head(side * .218, .37, .21), .061, IVORY)
    # A short black-brown crest and tied tail give the back a distinct shape.
    shell([(0, -.040, .406, .14, .205), (0, -.045, .507, .117, .19),
           (0, -.095, .565, .065, .11)], [HAIR, HAIR], 6)
    tail = head(sway, -.35, .20)
    model.limb(head(0, -.16, .42), tail, [(0,.095),(.55,.084),(.66,.062),(1,.03)],
               [HAIR, BRASS, HAIR], 6)


def make_axe(model, grip, swing):
    up = unit((-.24, .15 + swing, 1))
    edge_direction = (-.99, .12, 0)
    width = unit(subtract(edge_direction, times(up, dot(edge_direction, up))))
    normal = cross(width, up)

    def at(w, h, depth=0):
        return add(grip, add(times(width, w), add(times(up, h), times(normal, depth))))

    model.limb(at(0,-.39), at(0,.69),
               [(0,.048),(.035,.058),(.08,.041),(.40,.043),(.44,.05),(.90,.05),(1,.06)],
               [BRASS, HIDE, HIDE, BRASS, LEATHER, IRON])
    # Each side of the blade slopes from the thick socket to a keen rim.
    outline = [(-.11,.48),(-.10,.70),(.08,.69),(.36,.82),
               (.405,.69),(.425,.50),(.38,.35),(.21,.45),(.08,.51)]
    bevel = [(-.07,.52),(-.065,.65),(.08,.645),(.32,.748),
             (.35,.66),(.365,.52),(.345,.44),(.22,.495),(.08,.555)]
    for sign in (-1, 1):
        for i in range(len(outline)):
            j = (i + 1) % len(outline)
            model.patch([at(*outline[i]), at(*outline[j]), at(*bevel[j], sign * .045),
                         at(*bevel[i], sign * .045)], EDGE if 3 <= i <= 6 else STEEL)
        for i in range(len(bevel)):
            j = (i + 1) % len(bevel)
            model.patch([at(.15,.59, sign*.052), at(*bevel[i], sign*.045),
                         at(*bevel[j], sign*.045)], STEEL)
        model.patch([at(w, h, sign * .051) for w, h in
                     ((.01,.56),(.055,.61),(.01,.66),(-.033,.61))], BRASS)
    return normal


def make_orc(phase, collapse):
    model = Model()
    weapon = Model()
    stride = math.sin(phase) * (1 - collapse)
    bounce = .058 * (math.sin(phase) ** 2) * (1 - collapse)
    pelvis = .79 + bounce - .36 * collapse
    chest = pelvis + .58
    for side in (-1, 1):
        step = side * stride
        lift = max(0, -side * math.cos(phase)) * (1 - collapse)
        hip = (side * .205, -.035, pelvis)
        knee = (side * (.235 + .09 * collapse), .12 + .24 * step + .27 * collapse,
                .42 + .11 * lift - .13 * collapse)
        ankle = (side * (.25 + .16 * collapse), -.10 + .42 * step - .20 * collapse,
                 .13 + .19 * lift)
        model.limb(hip, knee, [(0,.192),(.57,.208),(1,.148)], [HIDE, HIDE])
        model.limb(knee, ankle, [(0,.159),(.12,.169),(.19,.166),(.72,.10),(1,.11)],
                   [IRON, BRASS, IRON, HIDE])
        x, y, z = ankle
        model.loft([(x,y+.06,z-.115,.145,.216), (x,y+.065,z-.062,.155,.225),
                    (x,y+.035,z+.014,.143,.17), (x,y,z+.092,.105,.115)],
                   [HAIR, LEATHER, HIDE])

    model.loft([(0,-.025,pelvis-.14,.32,.24), (0,-.035,pelvis+.07,.36,.24),
                (0,.01,pelvis+.23,.35,.24), (0,.07,chest-.03,.50,.29),
                (0,.105,chest+.12,.51,.26), (0,.13,chest+.18,.31,.21)],
               [HIDE, DARK_SKIN, SKIN, SKIN, FACE])
    model.loft([(0,-.025,pelvis-.015,.369,.254),(0,-.025,pelvis+.02,.376,.26),
                (0,-.013,pelvis+.115,.367,.251)], [BRASS,HIDE])
    for direction in (-1, 1):
        # Two tapered oxblood panels also identify the unit from behind.
        model.patch([(-.21,direction*.229,pelvis+.018),(.21,direction*.229,pelvis+.018),
                     (.14,direction*.30,pelvis-.28),(-.045,direction*.32,pelvis-.39),
                     (-.17,direction*.30,pelvis-.30)], OXBLOOD)
        strap = [(-.20, .221, pelvis+.09), (-.10,.246,pelvis+.25),
                 (.085,.282,chest-.10), (.245,.272,chest+.075), (.33,.215,chest+.14)]
        for a, b in zip(strap, strap[1:]):
            def band(point, edge):
                x, y, z = point
                lean = .075 * smooth((z-pelvis)/.55)
                return x+edge, direction*(y+.018)+lean, z
            model.patch([band(a,-.057),band(a,.057),band(b,.057),band(b,-.057)], LEATHER)
    model.patch([(-.078,.227,pelvis+.02),(.078,.227,pelvis+.02),
                 (.078,.23,pelvis+.113),(-.078,.23,pelvis+.113)], BRASS)

    for side in (-1, 1):
        swing = -side * stride
        shoulder = (side * .42, .07 + .045 * swing, chest+.065)
        elbow = (side * (.64 + .11 * collapse), -.035+.225*swing, chest-.22)
        hand_x = .73 if side == -1 else .68
        hand_y = .10 if side == -1 else .175
        hand = (side * (hand_x + .16 * collapse), hand_y+.27*swing, chest-.43+.065*abs(swing))
        model.limb(shoulder, elbow, [(0,.18),(.44,.215),(.70,.199),(1,.127)],
                   [SKIN, SKIN, DARK_SKIN])
        model.limb(elbow, hand, [(0,.14),(.24,.155),(.30,.159),(.77,.114),(.81,.105),(1,.092)],
                   [SKIN, BRASS, IRON, LEATHER, DARK_SKIN])
        x,y,z = hand
        model.loft([(x,y,z-.117,.108,.108),(x,y+.015,z-.064,.132,.12),
                    (x,y+.014,z+.045,.13,.116),(x,y,z+.083,.099,.09)], [DARK_SKIN,SKIN,FACE])
        x,y,z = shoulder
        if side == 1:
            model.loft([(x,y,z-.08,.255,.27),(x,y,z-.032,.287,.29),
                        (x,y,z+.015,.289,.294),(x-.033,y,z+.16,.215,.225),
                        (x-.055,y,z+.205,.127,.123)], [IRON,BRASS,IRON,STEEL])
            model.spike((x+.10,y-.035,z+.14),(x+.215,y-.065,z+.35),.075,IVORY)
        else:
            model.loft([(x,y,z-.065,.205,.23),(x,y,z-.01,.242,.246),
                        (x+.025,y,z+.105,.195,.20),(x+.06,y,z+.15,.11,.12)],
                       [LEATHER,OXBLOOD,LEATHER])
            weapon_grip = hand
            blade_normal = make_axe(weapon, hand, .12 * swing)

    make_head(model, (.035 * stride, .185, chest+.14), -.045 * stride)
    return model, weapon, weapon_grip, blade_normal


def fall_transform(point, pitch):
    # Fall diagonally across the local ground plane, around the feet.
    forward = (-.63, .777, 0)
    across = (.777, .63, 0)
    length, width, height = dot(point, forward), dot(point, across), point[2]
    along = length * math.cos(pitch) + height * math.sin(pitch)
    z = height * math.cos(pitch) - length * math.sin(pitch)
    x, y, _ = add(times(forward, along), times(across, width))
    return x, y, z


def draw_triangle(pixels, depths, stride, triangle, color):
    """Fill a projected triangle, interpolating its orthographic depth."""
    (x0,y0,z0), (x1,y1,z1), (x2,y2,z2) = triangle
    determinant = (x1-x0)*(y2-y0) - (y1-y0)*(x2-x0)
    if abs(determinant) < .0001:
        return
    slope_x = ((z1-z0)*(y2-y0) - (z2-z0)*(y1-y0)) / determinant
    slope_y = ((x1-x0)*(z2-z0) - (x2-x0)*(z1-z0)) / determinant
    height = len(depths) // stride
    edges = []
    for start, end in zip(triangle, (*triangle[1:], triangle[0])):
        low, high = (start, end) if start[1] <= end[1] else (end, start)
        rise = high[1] - low[1]
        if rise > .00001:
            edges.append((low[1], high[1], low[0], (high[0]-low[0])/rise))
    for y in range(max(0, math.ceil(min(y0,y1,y2)-.5)), min(height, math.ceil(max(y0,y1,y2)-.5))):
        scan = y + .5
        xs = [x+(scan-low)*slope for low,high,x,slope in edges if low <= scan < high]
        if len(xs) != 2:
            continue
        left = max(0, math.ceil(min(xs)-.5))
        right = min(stride, math.ceil(max(xs)-.5))
        depth = z0 + (left+.5-x0)*slope_x + (scan-y0)*slope_y
        offset = y * stride
        for x in range(left, right):
            if depth > depths[offset+x]:
                pixels[x,y] = color
                depths[offset+x] = depth
            depth += slope_x


def draw_frame(models, pitch, heading, cell, anchor):
    # The creep's four named headings lie on the diagonals of the board.
    angle = math.radians(heading - 45)
    ca, sa = math.cos(angle), math.sin(angle)
    tilt = math.radians(30)
    st, ct = math.sin(tilt), math.cos(tilt)
    light = unit((-.58,.38,.81))
    body, weapon, grip, blade_normal = models
    body_points = {p for vertices, _ in body.faces for p in vertices}
    weapon_points = {p for vertices, _ in weapon.faces for p in vertices}
    posed = {p: fall_transform(p, pitch) for p in body_points | weapon_points}
    # The hand releases the axe as the body lands. They settle on the
    # ground independently; the blade must not prop the torso up.
    body_base = min(posed[p][2] for p in body_points)
    release = smooth((pitch-math.radians(35))/math.radians(40))
    if release:
        # The axe rolls onto its broad face, rather than balancing on its edge.
        normal = unit(fall_transform(blade_normal, pitch))
        target = (0,0,1 if normal[2] > 0 else -1)
        axis = unit(cross(normal, target))
        roll = release * math.acos(abs(normal[2]))
        cosine, sine = math.cos(roll), math.sin(roll)
        pivot = fall_transform(grip, pitch)
        for p in weapon_points:
            v = subtract(posed[p], pivot)
            rotated = add(times(v,cosine), add(times(cross(axis,v),sine),
                                              times(axis,dot(axis,v)*(1-cosine))))
            posed[p] = add(pivot, rotated)
    weapon_base = min(posed[p][2] for p in weapon_points)
    weapon_floor = body_base + release*(weapon_base-body_base)
    world = {p: (x*ca+y*sa, -x*sa+y*ca, z-(weapon_floor if p in weapon_points else body_base))
             for p,(x,y,z) in posed.items()}
    scale = PIXELS_PER_UNIT * SUPERSAMPLE
    screen = {p: (anchor[0]*SUPERSAMPLE + x*scale, anchor[1]*SUPERSAMPLE + (y*st-z*ct)*scale,
                  y*ct+z*st) for p,(x,y,z) in world.items()}
    canvas = Image.new("RGBA", (cell[0]*SUPERSAMPLE, cell[1]*SUPERSAMPLE))
    pixels = canvas.load()
    depths = array("f", [-math.inf]) * (canvas.width*canvas.height)
    for vertices, color in body.faces + weapon.faces:
        first, second, third = (world[p] for p in vertices[:3])
        normal = cross(subtract(second, first), subtract(third, first))
        if dot(normal, (0, ct, st)) <= 1e-8:
            continue
        normal = unit(normal)
        lighting = .61 + .45 * max(0, dot(normal, light)) + .06 * normal[2]
        tint = (*[min(255, round(value * lighting)) for value in color], 255)
        polygon = [screen[p] for p in vertices]
        for i in range(1,len(polygon)-1):
            draw_triangle(pixels,depths,canvas.width,(polygon[0],polygon[i],polygon[i+1]),tint)
    contour = Image.new("RGBA", canvas.size, (40,35,34))
    contour.putalpha(canvas.getchannel("A").filter(ImageFilter.MaxFilter(5)))
    contour.alpha_composite(canvas)
    return contour.resize(cell, Image.Resampling.LANCZOS)


def render_sheet(row):
    name = row["name"]
    action, direction = name.rsplit("_", 1)
    columns, rows, count = (int(row[key]) for key in ("col_count", "row_count", "sprite_count"))
    width, height = CELL_SIZE[name]
    atlas = Image.new("RGBA", (columns * width, rows * height))
    # CreepSprite divides packed offsets by scale before assigning the
    # Godot sprite offset, so this puts every animation's feet at GROUND_Y.
    dx = round(float(row["offset_x"]) * atlas.width)
    dy = round(float(row["offset_y"]) * atlas.height)
    anchor = (width/2 - dx/SPRITE_SCALE, height/2 + (GROUND_Y-SPRITE_Y-dy)/SPRITE_SCALE)
    for i in range(count):
        if action == "slow_run":
            phase, collapse, pitch = TAU * i / count, 0, 0
        else:
            t = i / (count - 1)
            collapse = smooth((t-.08)/.47)
            phase = .72 * (1-collapse)
            impact = smooth((t-.25)/.49)
            settle = math.sin(max(0, t-.74)*math.pi/.26) * (1-smooth((t-.74)/.26))
            pitch = math.radians(-10*math.sin(math.pi*smooth(t/.27)) + 84*impact - 6*settle)
        frame = draw_frame(make_orc(phase, collapse), pitch, HEADING[direction], (width,height), anchor)
        bounds = frame.getchannel("A").getbbox()
        if not bounds or min(bounds[0], bounds[1], width-bounds[2], height-bounds[3]) < 2:
            raise ValueError(f"{name} frame {i} exceeds its two-pixel transparent gutter: {bounds}")
        atlas.paste(frame, (i % columns * width, i // columns * height))
    return atlas


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--output", type=Path, default=OUTPUT)
    args = parser.parse_args()
    with PACKING.open(newline="") as stream:
        atlases = {row["name"]: render_sheet(row) for row in csv.DictReader(stream)}
    args.output.mkdir(exist_ok=True, parents=True)
    for name, atlas in atlases.items():
        atlas.save(args.output / (name + ".png"), optimize=True)


if __name__ == "__main__":
    main()
