"""Color, silhouettes and flight poses for the three bees."""

from math import cos, pi, sin

from mesh import Model, Z


INK = "23192e"
COAL = "392444"
HONEY = "ffb01d"
SUN = "ffe052"
CREAM = "fff5cd"
RED = "ed3042"
SIDES = [(-1, "R"), (1, "L")]


def rounded(points):
    result = []
    for (x, y), (u, v) in zip(points, points[1:] + points[:1]):
        for t in (0.23, 0.77):
            result.append((x + t*(u-x), y + t*(v-y)))
    return result


def wing(model, s, name, kind):
    hero = kind == "player"
    red = kind == "red"
    part = model.part("Wings_" + name, (s*0.27, 0.15, 0.04))
    part.mesh.oscillate(Z, s*(20 if hero else 25), 8 if hero else 10, offset=12*s)
    # Work in the plane of the wings: positive y runs toward the tail.
    w = part.frame(pitch=-90)
    edge, fill, light, vein = ("4089aa", "97e9ff", "f2ffff", "59bdde")
    if hero:
        fore = [(0, 0), (0.18, -0.16), (0.47, -0.29), (0.77, -0.32), (0.93, -0.26),
                (1.01, -0.14), (1.02, -0.02), (0.96, 0.10), (0.81, 0.20), (0.51, 0.22), (0.19, 0.14)]
        aft = [(0.04, 0.06), (0.44, 0.10), (0.64, 0.22), (0.71, 0.36), (0.68, 0.49),
               (0.57, 0.57), (0.45, 0.58), (0.31, 0.48), (0.17, 0.31)]
        fore, aft = rounded(fore), rounded(aft)
        w.tube([(0.42*s, -0.19, 0.033, 0), (0.65*s, -0.245, 0.034, 0.023),
                (0.82*s, -0.22, 0.031, 0.021), (0.92*s, -0.15, 0.023, 0)], "ffffff", 6)
        w.tube([(0.10*s, 0.07, 0.02, 0.016), (0.46*s, 0.055, 0.053, 0.012),
                (0.76*s, -0.065, 0.049, 0)], vein, 5)
        w.tube([(0.46*s, 0.055, 0.053, 0.012), (0.69*s, 0.14, 0.03, 0)], vein, 5)
        w.tube([(0.19*s, 0.16, 0.007, 0.014), (0.51*s, 0.42, 0.021, 0)], vein, 5)
    elif red:
        edge, fill, light, vein = "811d49", "ff7387", "ffdbaf", "fff3ca"
        fore = [(0, 0), (0.14, -0.12), (0.52, 0.03), (0.98, 0.36),
                (0.73, 0.45), (0.48, 0.44), (0.23, 0.32)]
        aft = [(0.04, 0.08), (0.39, 0.28), (0.60, 0.59), (0.65, 0.88),
               (0.40, 0.76), (0.21, 0.54)]
        w.tube([(0.13*s, 0.00, 0.029, 0.009), (0.45*s, 0.12, 0.056, 0.022),
                (0.85*s, 0.34, 0.022, 0)], vein, 5)
    else:
        edge, fill, light, vein = "5573af", "abc7f7", "f6faff", "698add"
        fore = [(0, 0), (0.28, -0.17), (0.65, -0.15), (0.91, -0.07),
                (0.81, 0.14), (0.67, 0.23), (0.43, 0.25), (0.16, 0.18)]
        aft = [(0, 0.04), (0.45, 0.12), (0.59, 0.31), (0.53, 0.49), (0.28, 0.42)]
        w.tube([(0.11*s, 0.05, 0.027, 0.015), (0.45*s, 0.05, 0.053, 0.014),
                (0.77*s, -0.06, 0.024, 0)], vein, 5)
    w.plate([(s*x, y) for x, y in fore], 0.052, edge, fill, light)
    w.frame((0, 0, -0.033)).plate([(s*x, y) for x, y in aft], 0.049, edge, fill, light)
    part.oval((s*0.085, 0.008, 0), (0.13, 0.075, 0.10), edge, 10, 6)


def bee_body(model, kind):
    b = model.body
    hero = kind == "player"
    red = kind == "red"
    bright, dark = ("ff495c", "a7153d") if red else (SUN, HONEY) if hero else ("ffed36", "e79316")
    # Shape the entire abdomen as one surface so the stripes meet cleanly.
    tail = b.frame((0, -0.04, 0), pitch=5)
    if red:
        b.tube([(0, 0, -0.92, 0.135), (0, 0.08, -1.54, 0)], "ffbf80")
    else:
        b.tube([(0, 0, -0.91, 0.115), (0, 0.05, -1.32, 0)], INK)
    k = 1 if hero else 0.81 if red else 0.90
    tail.shell([(z, r*k, r*k*0.94, 0, c) for z, r, c in [
        (-1.09, 0, INK), (-1.03, 0.14, INK), (-0.94, 0.26, COAL), (-0.93, 0.27, dark),
        (-0.84, 0.35, bright), (-0.75, 0.403, bright), (-0.738, 0.409, INK),
        (-0.64, 0.45, COAL), (-0.565, 0.46, INK), (-0.554, 0.462, bright),
        (-0.44, 0.456, bright), (-0.355, 0.431, dark), (-0.345, 0.426, INK),
        (-0.23, 0.36, COAL), (-0.08, 0.25, INK), (0, 0, INK)]], 20)
    b.oval((0, 0, 0.025), (0.435*k, 0.39, 0.42), COAL, 16, 10)
    for s, name in SIDES:
        wing(model, s, name, kind)
        for j, z in enumerate([-0.42, -0.12, 0.18]):
            x = (0.51 if j == 1 else 0.45) if hero else 0.57 - 0.05 * abs(j-1)
            b.tube([(s*0.23, -0.11, z, 0.062), (s*x, -0.235, z-0.035, 0.069),
                    (s*(x+0.05), -0.36, z-0.14, 0.052),
                    (s*(x+0.015), -0.45, z-0.24, 0.015 if hero else 0)], INK, 7)
            if hero:
                b.oval((s*(x+0.03), -0.42, z-0.21), (0.075, 0.08, 0.098), COAL, 8, 5)


def scarf_ends(model):
    scarf = model.part("Scarf", (-0.29, 0.44, 0.07))
    scarf.mesh.oscillate(Z, 8, 3, pi/2)
    # Two flattened strips with a contrasting woven stripe near the hem.
    for length, lift, tint in [(0.86, 0.11, "ff4140"), (0.71, -0.07, "c7233b")]:
        rings = []
        for t in [1, 0.99, 0.88, 0.87, 0.81, 0.8, 0.7, 0.55, 0.4, 0.25, 0.1, 0]:
            x = -0.51*t + 0.065*sin(2*pi*t)
            y = lift*t + 0.055*sin(2.5*pi*t) + 0.08*sin(pi*t)
            w = 0.122 if lift > 0 else 0.088
            row = [(x + w*cos(a*pi/4), y + 0.032*sin(a*pi/4) - 0.049*cos(a*pi/4), -t*length)
                   for a in range(8)]
            if t in (1, 0):
                row = [(x, y, -t*length)]
            rings.append((row, SUN if 0.81 <= t <= 0.87 else tint))
        scarf.rings(rings)


def player():
    model = Model("PlayerBee", 0.60, 0.041, 1.2)
    bee_body(model, "player")
    b = model.body
    # Scarf collar, knot and two windblown ends.
    b.oval((0, 0.085, 0.158), (0.535, 0.465, 0.18), RED, 20, 10)
    b.oval((-0.31, 0.428, 0.07), (0.138, 0.114, 0.13), "ff5231")
    scarf_ends(model)
    b.oval((0, 0.115, 0.51), (0.553, 0.488, 0.466), HONEY, 24, 16, 0.91)
    face = b.frame((0, 0.115, 0.51), pitch=-33)
    face.oval((0, 0.059, 0), (0.58, 0.087, 0.501), INK, 32, 16, 0.73)
    face.oval((0, 0.059, 0), (0.585, 0.029, 0.503), "996443", 32, 14, 0.73)
    face.oval((0, -0.132, 0.287), (0.407, 0.267, 0.193), SUN, 20, 12)
    face.oval((0, 0.053, 0.45), (0.136, 0.06, 0.046), INK)
    for s, _ in SIDES:
        b.tube([(s*0.17, 0.506, 0.48, 0.046), (s*0.205, 0.736, 0.48, 0.036),
                (s*0.286, 0.87, 0.5, 0.034), (s*0.408, 0.917, 0.535, 0.042)], INK)
        b.oval((s*0.408, 0.917, 0.535), (0.081, 0.081, 0.082), INK)
        b.oval((s*0.426, 0.944, 0.555), (0.058, 0.058, 0.056), "ff9a25", 10, 6)
        face.oval((s*0.538, 0.055, 0.18), (0.057, 0.075, 0.073), HONEY)
        # Concentric flight goggles, with a cyan reflected horizon and two catchlights.
        g = face.frame((s*0.242, 0.061, 0.388), yaw=s*17)
        g.shell([(-0.14, 0, 0, 0, INK), (-0.077, 0.234, 0.23, 0, INK),
                 (0.025, 0.249, 0.248, 0, "39233a"), (0.076, 0.23, 0.231, 0, INK),
                 (0.085, 0.218, 0.22, 0, "ffd269"), (0.098, 0.197, 0.199, 0, "f39a27"),
                 (0.10, 0.19, 0.19, 0, "247cac"), (0.14, 0.16, 0.16, 0, "31e8ef"),
                 (0.154, 0.136, 0.135, 0.012, "17305a"), (0.169, 0.095, 0.093, 0.014, "101632"),
                 (0.18, 0, 0, 0, "12132c")], 24)
        g.oval((-0.048, 0.081, 0.167), (0.053, 0.046, 0.017), "ffffff", 12, 6)
        g.oval((0.043, 0.031, 0.177), (0.021, 0.022, 0.01), "cbffff", 8, 5)
        face.frame((s*0.218, -0.221, 0.433), yaw=23*s).oval(
            (0, 0, 0), (0.061, 0.033, 0.021), "ff7649", 12, 6)
    smile = []
    for i in range(-6, 7):
        x = i / 6
        smile.append((0.103*x, -0.213 + 0.059*x*x, 0.469, 0.018 - 0.008*x*x))
    face.tube(smile, INK)
    return model


def enemy(red):
    model = Model("RedBee" if red else "YellowBee", 0.485, 0.047, 1.0 if red else 1.25)
    bee_body(model, "red" if red else "yellow")
    c, rim = ("f12d51", "90103d") if red else ("ffda2c", "e48518")
    b = model.body
    b.oval((0, 0.021, 0.353), (0.49, 0.433, 0.428), c, 18, 12, 0.81)
    face = b.frame((0, 0.021, 0.353), pitch=-37)
    face.oval((0, -0.027, 0.286), (0.478, 0.353, 0.202), INK, 18, 12, 0.78)
    face.frame((0, 0.225, 0.378), pitch=-31).plate(
        [(-0.124, 0.071), (0, 0.195), (0.124, 0.071), (0, -0.155)], 0.07, rim, c)
    for s, _ in SIDES:
        # Different antenna and fang silhouettes identify the faster red divers.
        if red:
            b.tube([(s*0.245, 0.19, 0.31, 0.148), (s*0.38, 0.391, 0.14, 0.098),
                    (s*0.55, 0.53, -0.26, 0, "ffae6c")], rim)
            face.tube([(s*0.263, -0.19, 0.355, 0.092, rim), (s*0.24, -0.32, 0.49, 0.081),
                       (s*0.185, -0.407, 0.695, 0.047), (s*0.097, -0.412, 0.826, 0)], CREAM)
        else:
            b.tube([(s*0.18, 0.33, 0.33, 0.048), (s*0.29, 0.58, 0.23, 0.042),
                    (s*0.46, 0.657, 0.17, 0.054)], INK)
            b.oval((s*0.46, 0.657, 0.17), (0.071, 0.071, 0.09), rim, 10, 6)
            face.tube([(s*0.239, -0.18, 0.4, 0.091), (s*0.166, -0.34, 0.5, 0.071),
                       (s*0.04, -0.355, 0.57, 0)], "dfa559")
        side = face.frame((s*0.227, 0.0, 0.448), yaw=s*15)
        side.oval((0, 0.164, -0.062), (0.203, 0.106, 0.097), INK)
        eye = [(-0.16, 0.007), (0.176, 0.145), (0.151, -0.01), (0.058, -0.098), (-0.063, -0.111)]
        side.plate([(s*x, y) for x, y in eye], 0.051, "e2391a", "ffb32a" if red else "ff5827", CREAM)
        side.oval((s*0.008, -0.013, 0.051), (0.024, 0.065, 0.01), INK, 8, 6)
        side.oval((-s*0.05, 0.014, 0.051), (0.023, 0.023, 0.012), CREAM, 8, 5)
        side.plate([(s*x, y) for x, y in [(-0.21, 0.029), (0.10, 0.316), (0.315, 0.309),
                    (0.207, 0.137), (-0.149, 0.008)]], 0.098, rim, c, "fff89c" if not red else "ff7380")
    return model
