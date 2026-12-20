"""Queen Luna: a moon moth with moving eyespot wings and swallowtails."""

from math import pi

from bees import rounded
from mesh import Model, X, Z


INK = "21173f"
VIOLET = "733baf"
JADE = "139083"
MINT = "58efbd"
GOLD = "ffad30"
MOON = "fff4b9"
FUR = "ebe1ff"


def wings(model, s, name):
    fore = model.part("Forewing_" + name, (s*0.39, 0.14, 0.18))
    fore.mesh.oscillate(Z, s*17, 3, offset=7*s)
    hind = model.part("Hindwing_" + name, (s*0.38, -0.04, -0.29))
    hind.mesh.oscillate(Z, s*14, 3, -pi/3, 7*s)
    # On the back of each wing, local +Y points towards the tail.
    f = fore.frame(pitch=-90)
    h = hind.frame(pitch=-90)
    for frame, shape, edge, tint in [
        (f, [(0, 0), (0.71, -0.58), (2.07, -1.09), (3.83, -1.46), (4.14, -1.32),
             (3.84, -0.26), (3.49, 0.19), (3.28, 0.18), (3.21, 0.54), (2.67, 0.92),
             (2.41, 0.84), (2.16, 1.16), (1.34, 1.33), (0.46, 1.09)], JADE, MINT),
        (h, [(0, 0), (1.22, -0.25), (2.72, 0.05), (2.92, 1.02), (2.62, 1.86),
             (1.85, 2.11), (1.11, 1.88), (0.46, 1.18)], VIOLET, "5ad6d8"),
    ]:
        outline = rounded(shape)
        frame.plate([(s*x, y) for x, y in outline], 0.15, INK, edge, tint, 0.92)
        frame.frame((0, 0, 0.092)).plate(
            [(s*x*0.9, y*0.79) for x, y in outline], 0.117, GOLD, tint, "b6ffcc")
    # Crescent markings and a long ribbon on the hindwing.
    h.tube([(s*2.31, 1.21, 0, 0.33, VIOLET), (s*2.34, 1.84, 0, 0.24, JADE),
            (s*2.35, 2.41, -0.13, 0.128), (s*2.69, 2.98, 0, 0.18),
            (s*2.76, 3.3, 0.14, 0, MOON)], MINT, 12)
    h.oval((s*2.66, 2.96, 0.14), (0.09, 0.14, 0.04), GOLD)
    for plane, x, y, size in [(f, 2.03, -0.06, 0.69), (h, 1.69, 1.27, 0.48)]:
        eye = plane.frame((s*x, y, 0.204))
        for i, (r, color) in enumerate([(1, INK), (0.87, GOLD), (0.73, VIOLET), (0.51, INK)]):
            eye.oval((0, 0, i*0.045), (r*size, r*size*0.91, 0.073), color, 24, 10)
        eye.oval((0, 0, 0.197), (0.18*size, 0.41*size, 0.05), MINT)
        eye.oval((-0.21*size, 0.18*size, 0.216), (0.13, 0.13, 0.046), MOON)
    f.tube([(s*0.23, -0.05, 0.142, 0.06), (s*1.26, -0.52, 0.178, 0.052),
            (s*2.49, -0.88, 0.153, 0.055), (s*3.83, -1.26, 0.073, 0)], INK)
    for j in range(4):
        x = 2.79 + j*0.24
        f.oval((s*x, 0.29 - j*0.32, 0.17), (0.1, 0.13, 0.04), MOON)


def queen_luna():
    model = Model("QueenLuna", 1, 0.082, 2.0)
    b = model.body
    b.mesh.oscillate(X, 3, 1)
    b.oval((0, 0, -0.27), (0.72, 0.56, 1.67), INK, 24, 16)
    for i in range(4):
        r = 0.39 + i*0.085
        b.oval((0, 0.072, -1.58 + i*0.38), (r, r, 0.48), JADE if i % 2 else VIOLET, 16, 12)
        b.oval((0, r+0.06, -1.6 + i*0.38), (0.11, 0.06, 0.145), GOLD)
    b.oval((0, 0.08, 0.21), (1.02, 0.75, 0.64), FUR, 24, 12)
    b.oval((0, 0.14, 0.9), (0.935, 0.733, 0.786), INK, 24, 16)
    face = b.frame((0, 0.14, 0.9), pitch=-45)
    face.oval((0, -0.04, 0.5), (0.844, 0.56, 0.41), VIOLET, 20, 14)
    for s, name in [(-1, "R"), (1, "L")]:
        wings(model, s, name)
        for i in range(3):
            b.oval((s*(0.57 + i*0.152), 0.34, 0.14+i*0.13),
                   (0.31, 0.31, 0.34), FUR, 12, 8)
            b.tube([(s*0.57, -0.26, i*0.39-0.67, 0.118), (s*(1.35-i*0.1), -0.34, i*0.48, 0.098),
                    (s*(1.52-i*0.19), -0.21, 0.69+i*0.43, 0, GOLD)], INK)
        # Combed antennae, angled away from the wing eyespots.
        b.tube([(s*0.53, 0.58, 0.9, 0.075), (s*0.97, 1.28, 0.84, 0.093),
                (s*1.47, 1.64, 0.28, 0.056), (s*1.86, 1.65, -0.39, 0)], INK)
        for i in range(6):
            b.tube([(s*(0.91+i*0.13), 1.24+i*0.075, 0.86-i*0.152, 0.092),
                    (s*(1.55+i*0.083), 1.37+i*0.09, 1.0-i*0.18, 0)], GOLD)
        socket = face.frame((s*0.421, 0.04, 0.81), yaw=s*15, roll=s*17)
        socket.oval((0, 0, 0), (0.372, 0.322, 0.106), INK, 20, 12)
        socket.oval((0, 0, 0.072), (0.299, 0.253, 0.096), MINT, 20, 10)
        socket.oval((-s*0.056, 0, 0.16), (0.092, 0.227, 0.048), INK)
        socket.oval((-0.086, 0.056, 0.215), (0.063, 0.068, 0.02), "ffffff")
        socket.plate([(s*x, y) for x, y in [(-0.38, 0.036), (-0.35, 0.26), (0.59, 0.41),
                      (0.38, 0.134)]], 0.26, INK, JADE, MINT)
        face.tube([(s*0.26, -0.31, 0.78, 0.105), (s*0.21, -0.49, 0.87, 0.078),
                   (s*0.077, -0.58, 0.94, 0)], MOON)
    crown = face.frame((0, 0.46, 0.74), pitch=-14)
    crown.plate([(-0.53, 0.49), (-0.22, 0.335), (0, 0.8), (0.22, 0.335),
                 (0.53, 0.49), (0.38, 0.036), (0, -0.267), (-0.38, 0.036)], 0.105, GOLD, MOON)
    crown.frame((0, 0.118, 0.107)).plate(
        [(-0.158, 0.011), (0, 0.293), (0.158, 0.011), (0, -0.239)], 0.094, INK, JADE, MINT)
    return model
