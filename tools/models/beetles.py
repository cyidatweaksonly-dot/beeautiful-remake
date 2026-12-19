"""Split shells, walking legs, jaws and Satanbug's armor."""

from math import cos, pi, sin

from mesh import Model, X, Y, Z


NIGHT = "16162f"
PURPLE = "352653"
EMBER = "ff5915"
HOT = "ffdf63"
GOLD = "f58928"
BLOOD = "8f1238"
RED = "e82a38"
BONE = "fff2c4"
SIDES = [(-1, "R"), (1, "L")]


def beetle(big):
    model = Model("LargeBeetle" if big else "SmallBeetle", 0.78 if big else 0.455, 0.032, 1.6 if big else 1.2)
    b = model.body
    blue, edge = ("405bcc", "5689f2") if big else ("247edd", "47dcec")
    b.oval((0, -0.12, -0.12), (0.804, 0.431, 0.816), NIGHT, 18, 12)
    # Two halves with a dark seam down the back. The spots follow the dome.
    profile = [(-1.01, 0, NIGHT), (-0.96, 0.279, blue), (-0.84, 0.52, blue),
               (-0.64, 0.701, blue), (-0.39, 0.817, blue), (-0.12, 0.853, blue),
               (0.15, 0.81, blue), (0.32, 0.715, blue), (0.40, 0.636, edge),
               (0.445, 0.58, NIGHT), (0.55, 0, NIGHT)]
    b.shell([(z, r*0.33, r*0.69, 0, NIGHT) for z, r, _ in profile], 10)
    for s, side in SIDES:
        rings = []
        for z, r, color in profile:
            row = []
            for i in range(15 if r else 1):
                a = s*pi*(i/14 - 0.5)
                row.append((s*(0.021 + r*cos(a)), r*0.74*sin(a), z))
            rings.append((row, color))
        b.rings(rings)
        marks = [(0.405, 0.522, -0.17, 0.154), (0.503, 0.31, -0.695, 0.105),
                 (0.219, 0.544, 0.157, 0.085)] if big else [(0.436, 0.501, -0.23, 0.186)]
        for x, y, z, r in marks:
            spot = b.frame((s*x, y, z), pitch=-90)
            spot = spot.frame(yaw=s*x*58, pitch=(z+0.12)*48)
            spot.oval((0, 0, 0), (r, r*1.17, 0.065), NIGHT, 16, 8)
        # Alternating tripods move independently of the carapace.
        for j, z in enumerate([-0.5, -0.07, 0.36]):
            dz = (j-1)*0.333
            leg = model.part(f"Leg{j+1}_{side}", (s*0.56, -0.115, z))
            leg.mesh.oscillate(Y, 9, 3, pi*(j + (s+1)//2))
            leg.tube([(0, 0, 0, 0.118), (s*0.247, 0.021, dz, 0.104),
                      (s*0.365, 0.01, dz*1.12, 0.083, PURPLE),
                      (s*0.445, -0.179, dz*1.17, 0.063), (s*0.397, -0.42, dz*1.27, 0)], NIGHT, 7)
            leg.oval((s*0.35, -0.019, dz*1.13), (0.122, 0.127, 0.129), blue, 10, 7)
    b.oval((0, -0.018, 0.55), (0.55, 0.405, 0.43), PURPLE, 18, 12, 0.78)
    head = b.frame((0, -0.018, 0.55), pitch=-42)
    head.oval((0, -0.044, 0.296), (0.485, 0.268, 0.18), NIGHT, 16, 10, 0.71)
    head.oval((0, 0.201, 0.23), (0.485, 0.155, 0.208), blue, 16, 8, 0.8)
    for s, side in SIDES:
        eye = head.frame((s*0.232, -0.007, 0.451), yaw=s*13, roll=s*18)
        eye.oval((0, 0, 0), (0.142, 0.063 if big else 0.108, 0.044), "ff283f", 12, 7, 0.72)
        eye.oval((-s*0.035, 0.009, 0.039), (0.046, 0.036, 0.018), "ffa662", 10, 6)
        jaw = model.part("Jaw_" + side, (s*0.31, -0.074, 0.887))
        jaw.mesh.oscillate(Y, 8, 2, s*pi/2)
        if big:
            jaw.tube([(0, 0, 0, 0.111, PURPLE), (s*0.041, 0.009, 0.144, 0.111),
                      (s*0.019, 0.064, 0.294, 0.081), (-s*0.087, 0.121, 0.412, 0.064),
                      (-s*0.219, 0.143, 0.447, 0, BONE)], "9a87d9", 9)
            jaw.tube([(0, 0.04, 0.24, 0.06), (-s*0.139, 0.07, 0.245, 0)], "aea7ee", 6)
        else:
            jaw.tube([(0, 0, 0, 0.098, PURPLE), (-s*0.079, 0.012, 0.227, 0.065),
                      (-s*0.213, 0.045, 0.307, 0)], "88bfef")
            b.tube([(s*0.327, 0.13, 0.517, 0.036), (s*0.53, 0.39, 0.657, 0.025)], NIGHT, 6)
            b.oval((s*0.53, 0.39, 0.657), (0.067, 0.075, 0.067), edge, 8, 6)
    return model


def horn(b, s):
    # Flared sockets and banded horns that hook back toward the crown.
    b.tube([(s*0.582, 0.613, 0.294, 0.341, BLOOD), (s*0.816, 0.803, 0.128, 0.358, RED),
            (s*0.893, 0.882, 0.068, 0.32, NIGHT), (s*0.933, 0.924, 0.032, 0.318, GOLD),
            (s*0.988, 0.977, -0.018, 0.313, HOT), (s*1.033, 1.021, -0.064, 0.278, "683648"),
            (s*1.148, 1.139, -0.194, 0.26, "a26558"), (s*1.239, 1.282, -0.338, 0.207, "e0a168"),
            (s*1.299, 1.454, -0.481, 0.158, "ffce8b"), (s*1.281, 1.61, -0.634, 0.109),
            (s*1.18, 1.771, -0.756, 0.062), (s*1.029, 1.924, -0.82, 0)], BONE, 16)


def pincer(model, s, side):
    arm = model.part("Claw_" + side, (s*0.81, 0.037, 0.52))
    arm.mesh.oscillate(Y, s*6, 1, 0.6)
    arm.tube([(0, 0, 0, 0.235), (s*0.48, -0.066, 0.125, 0.163),
              (s*0.747, -0.037, 0.442, 0.189), (s*0.711, 0.12, 0.909, 0.176)], NIGHT, 12)
    arm.oval((s*0.731, 0, 0.446), (0.256, 0.255, 0.28), GOLD)
    palm = arm.frame((s*0.683, 0.149, 0.984), pitch=-8, yaw=-s*9)
    palm.oval((0, 0, 0), (0.386, 0.293, 0.427), BLOOD, 16, 12)
    palm.oval((0, 0.114, -0.074), (0.38, 0.235, 0.381), RED, 16, 12, 0.8)
    palm.tube([(s*0.155, 0.14, -0.187, 0.156), (s*0.34, 0.256, -0.469, 0)], "a91636")
    palm.tube([(s*0.17, 0.032, 0.071, 0.24), (s*0.22, 0.075, 0.298, 0.195),
               (s*0.202, 0.146, 0.528, 0.14, "ac1735"), (s*0.118, 0.215, 0.704, 0.103, GOLD),
               (-s*0.07, 0.273, 0.84, 0.067, "ffd586"), (-s*0.298, 0.326, 0.903, 0, BONE)], RED, 12)
    palm.tube([(-s*0.142, 0.039, 0.054, 0.201), (-s*0.254, 0.056, 0.23, 0.161),
               (-s*0.332, 0.119, 0.411, 0.099, GOLD), (-s*0.255, 0.182, 0.611, 0, BONE)], RED, 12)
    palm.frame((0, 0.347, -0.021), pitch=-90).plate(
        [(-0.144, 0), (0, 0.218), (0.144, 0), (0, -0.218)], 0.049, BLOOD, EMBER, HOT)


def demon_face(b):
    b.oval((0, 0.18, 0.684), (1.018, 0.911, 0.811), BLOOD, 24, 16, 0.84)
    face = b.frame((0, 0.18, 0.684), pitch=-39)
    face.oval((0, 0.057, 0.202), (1.006, 0.884, 0.77), RED, 28, 18, 0.86)
    face.oval((0, -0.43, 0.514), (0.785, 0.371, 0.383), BLOOD, 20, 12)
    for s, _ in SIDES:
        socket = face.frame((s*0.439, 0.051, 0.885), yaw=s*23)
        socket.oval((0, 0, -0.043), (0.384, 0.311, 0.128), BLOOD, 20, 10)
        socket.oval((0, -0.008, 0.001), (0.335, 0.268, 0.119), NIGHT, 20, 10, 0.79)
        # The two crosses are visible even at the play camera's steep angle.
        for d in (-1, 1):
            socket.tube([(-0.165, d*0.14, 0.085, 0.03), (-0.115, d*0.099, 0.106, 0.053),
                         (0, 0, 0.126, 0.061, HOT), (0.115, -d*0.099, 0.106, 0.053),
                         (0.165, -d*0.14, 0.085, 0.03)], EMBER)
        brow = socket.frame((0, 0, 0.077))
        brow.plate([(s*x, y) for x, y in [(-0.405, 0.091), (-0.276, 0.352), (0.167, 0.472),
                    (0.576, 0.605), (0.406, 0.312), (-0.268, 0.017)]], 0.178, "951532", RED, "ff6638")
        socket.tube([(s*0.093, -0.298, -0.079, 0.117), (s*0.334, -0.221, 0.015, 0.08),
                     (s*0.535, -0.099, 0.081, 0)], "a8112c")
    crown = face.frame((0, 0.464, 0.884), pitch=-28)
    crown.plate([(-0.215, 0.027), (0, 0.43), (0.215, 0.027), (0, -0.33)], 0.111, NIGHT, "6b2039")
    crown.frame((0, 0.009, 0.097)).plate([(-0.153, 0), (0, 0.302), (0.153, 0), (0, -0.25)],
                                               0.077, GOLD, EMBER, HOT)
    mouth = face.frame((0, -0.435, 0.931), pitch=19)
    mouth.plate([(-0.66, 0.175), (-0.328, 0.084), (0, 0.057), (0.328, 0.084),
                 (0.66, 0.175), (0.473, -0.11), (0.226, -0.226), (0, -0.249),
                 (-0.226, -0.226), (-0.473, -0.11)], 0.069, "610e27", "250f2c")
    for i in range(-3, 4):
        x = i*0.156
        y = 0.051 + 0.089*(i/3)**2
        height = 0.208 if abs(i) == 3 else 0.104
        mouth.frame((x, y, 0.075)).plate([(-0.077, 0.012), (0.077, 0.012), (-x*0.086, -height)],
                                         0.036, "e1a375", BONE)
    for i in range(-2, 3):
        x = i*0.138
        mouth.frame((x, -0.211 + 0.068*(i/2)**2, 0.063)).plate(
            [(-0.063, 0), (0.063, 0), (0, 0.073)], 0.028, "be7160", "ffc893")


def satanbug():
    model = Model("Satanbug", 1.37, 0.07, 2.4)
    b = model.body
    b.mesh.oscillate(X, 2.7, 1, pi/2)
    # The three armor segments meet along recessed, glowing seams.
    b.shell([(-1.925, 0, 0, -0.11, NIGHT), (-1.87, 0.306, 0.229, -0.08, BLOOD),
             (-1.75, 0.511, 0.396, -0.056, GOLD), (-1.714, 0.565, 0.421, -0.045, HOT),
             (-1.66, 0.61, 0.474, -0.04, BLOOD), (-1.53, 0.723, 0.56, -0.025, RED),
             (-1.32, 0.804, 0.64, -0.015, BLOOD), (-1.26, 0.796, 0.62, -0.02, NIGHT),
             (-1.23, 0.777, 0.601, -0.02, NIGHT), (-1.202, 0.811, 0.624, -0.01, EMBER),
             (-1.165, 0.858, 0.657, 0, HOT), (-1.125, 0.901, 0.696, 0, BLOOD),
             (-0.952, 0.996, 0.751, 0.023, RED), (-0.764, 1.021, 0.795, 0.033, BLOOD),
             (-0.712, 0.987, 0.768, 0.03, NIGHT), (-0.67, 0.964, 0.729, 0.03, NIGHT),
             (-0.64, 0.994, 0.76, 0.037, EMBER), (-0.59, 1.031, 0.802, 0.045, HOT),
             (-0.538, 1.071, 0.839, 0.051, BLOOD), (-0.33, 1.132, 0.902, 0.058, RED),
             (-0.092, 1.095, 0.862, 0.055, BLOOD), (0.038, 1.002, 0.794, 0, NIGHT),
             (0.215, 0.929, 0.702, 0, NIGHT), (0.497, 0, 0, 0, NIGHT)], 28, 0.89)
    for i in range(3):
        r = 0.69 + i*0.203
        z = -1.303 + i*0.532
        h = -0.027 + i*0.089
        plate = b.frame((0, h, z), pitch=-9)
        plate.tube([(0, r*0.693, -0.111, r*0.169, BLOOD), (0, r*0.865, -0.25, r*0.109),
                    (0, r*1.06, -0.493, 0, "ffb957")], NIGHT, 9)
    for s, side in SIDES:
        for j in range(2):
            z = -0.882 + j*0.753
            dz = -0.6 + j*0.55
            leg = model.part(f"Leg{j+1}_{side}", (s*0.67, -0.077, z))
            leg.mesh.oscillate(Y, s*7, 2, j*pi)
            leg.tube([(0, 0, 0, 0.161), (s*0.477, 0.003, dz, 0.13),
                      (s*0.831, 0.021, dz-0.117, 0.117, BLOOD),
                      (s*1.096, -0.173, dz+0.153, 0.097, RED),
                      (s*1.152, -0.397, dz+0.495, 0, GOLD)], NIGHT, 10)
            leg.tube([(s*0.656, 0.028, dz-0.074, 0.197, BLOOD),
                      (s*0.844, 0.129, dz-0.117, 0.154), (s*1.044, 0.25, dz-0.308, 0, GOLD)], RED)
        horn(b, s)
        pincer(model, s, side)
    demon_face(b)
    return model
