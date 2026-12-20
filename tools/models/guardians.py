"""Skimmers and spiders, and the two guardians of the path to Cinder Rift."""

from math import pi

from mesh import Model, Y, Z


INK = "191833"
ICE = "b9fcff"
GOLD = "ffb52d"
WHITE = "fff7d9"
ROSE = "ff4c95"
SIDES = [(-1, "R"), (1, "L")]


def gem(frame, r, color):
    diamond = [(0, r), (r*.68, 0), (0, -r), (-r*.68, 0)]
    frame.plate(diamond, r*.42, INK, GOLD, WHITE)
    frame.frame((0, 0, r*.28)).plate([(x*.72, y*.72) for x, y in diamond], r*.36,
                                      GOLD, color, WHITE)


def dragonfly(boss):
    model = Model("Prismwing" if boss else "Skimmer", 1 if boss else .32, .07, 1.6)
    body = model.body
    shell, edge = ("5659ef", "24317d") if boss else ("26dabe", "156386")
    # Long, tapering tail with separate bands of polished enamel.
    for i in range(6):
        z, r = -.49 - i*.38, .41 - .038*i
        body.oval((0, 0, z), (r, .92*r, .38), edge, 16, 8)
        body.oval((0, .07, z-.02), (.95*r, .85*r, .31), shell, 16, 8)
        body.oval((0, .87*r, z-.12), (.61*r, .09, .074), GOLD if boss else ICE)
    body.tube([(0, 0, -2.44, .14), (0, .16, -2.91, 0)], GOLD)
    body.oval((0, 0, -.01), (.71, .66, .94), INK, 20, 12)
    body.oval((0, .18, 0), (.64, .6, .87), shell, 20, 12)
    body.oval((0, .08, .91), (1.04, .71, .64), edge, 20, 12)
    face = body.frame((0, .08, .91), pitch=-42)
    face.oval((0, -.27, .48), (.49, .31, .24), INK)
    for s, side in SIDES:
        for j in range(2):
            wing = model.part(("Forewing_" if j == 0 else "Hindwing_") + side,
                              (s*.47, .17, .31-j*.62))
            wing.mesh.oscillate(Z, s*(15 if boss else 24), 4 if boss else 9, j*pi*.61, s*8)
            w = wing.frame(pitch=-90)
            length = (4.12 if boss else 2.78) - j*.54
            # Crystalline blades swept forward above and back below the shoulder.
            outline = [(0, 0), (.37, -.45), (.87, -.59), (1, -.22),
                       (.93, .14), (.65, .4), (.21, .31)]
            def point(x, y):
                return (s*x*length, y + x*(-.54 if j == 0 else 1.04))
            w.plate([point(x, y) for x, y in outline], .13, edge, "35caff", ICE)
            w.frame((0, 0, .11)).plate([point(.1+.82*x, y*.75) for x, y in outline],
                                         .07, "57ebfc", ICE if not boss else shell, WHITE)
            if boss:
                for x in (.44, .64, .83):
                    gem(w.frame((*point(x, -.04), .22)), .23 if x == .64 else .149, "24f7fc")
                w.plate([point(.6, -.5), point(1.04, -.75), point(.94, -.3)], .08,
                        edge, "80edff", ICE)
        socket = face.frame((s*.59, .02, .33), roll=s*21)
        for size, z, color in [(1, 0, INK), (.87, .1, GOLD), (.68, .16, "ff7420" if boss else ICE)]:
            socket.oval((0, 0, z), (size*.52, size*.57, .29), color, 16, 10)
        socket.oval((0, .02, .43), (.09, .28, .06), INK)
        socket.oval((-.12, .18, .49), (.095, .095, .039), WHITE)
        face.tube([(s*.32, -.26, .56, .13), (s*.23, -.52, .76, .08),
                   (s*.09, -.58, .81, 0)], WHITE)
        if boss:
            face.plate([(s*.15, .21), (s*.17, .49), (s*1.33, .96), (s*.96, .38)],
                       .18, edge, shell, ICE)
    gem(face.frame((0, .29, .63)), .48 if boss else .26, "23eaff")
    if boss:
        gem(body.frame((0, .8, -.21), pitch=-90), .45, "59f7fa")
    return model


def spider(boss):
    model = Model("ThornWeaver" if boss else "Spinner", 1 if boss else .31, .058, 1.36)
    b = model.body
    armor, edge = ("a71754", "520f42") if boss else ("be59ed", "622680")
    b.oval((0, 0, -.73), (1.43, 1.08, 1.46), INK, 24, 16)
    b.oval((0, .26, -.8), (1.37, .99, 1.29), armor, 24, 16)
    back = b.frame((0, 1.16, -.86), pitch=-90)
    back.oval((0, 0, 0), (1.08, 1.06, .28), edge, 20, 10)
    for s, side in SIDES:
        back.frame((0, 0, .27)).plate([(0, -.1*s), (-.63, .75*s), (.63, .75*s)],
                                       .13, INK, ROSE if boss else GOLD, WHITE)
        for i in range(4):
            leg = model.part("Leg%d_" % (i+1) + side, (s*.91, 0, -.97 + i*.52))
            leg.mesh.oscillate(Y, s*8, 2 if boss else 4, (i + (s+1)//2)*pi)
            dz = (i-1.5)*.81
            x = 2.93 - .5*abs(i-1.5)
            leg.tube([(0, 0, 0, .23), (s*.88, .24, dz*.5, .18),
                      (s*x*.8, .53, dz, .165), (s*x, -.03, dz*.97, .16, armor),
                      (s*(x+.09), -.53, dz*.91+.25, .11, ROSE),
                      (s*(x-.15), -.79, dz*.87+.59, 0, WHITE)], INK, 10)
            leg.oval((s*x*.8, .53, dz), (.27, .29, .28), GOLD if boss else ROSE)
            if boss:
                leg.tube([(s*x*.8, .52, dz, .255, armor), (s*x*.9, .89, dz-.24, .16, ROSE),
                          (s*x, 1.15, dz-.46, 0, WHITE)], armor)
                b.tube([(s*1.09, .36, -.45-i*.38, .265), (s*1.65, .78, -.89-i*.38, 0, GOLD)], ROSE)
    b.oval((0, 0, .83), (1.21, .91, .86), edge, 24, 14)
    face = b.frame((0, 0, .83), pitch=-39)
    face.oval((0, 0, .54), (1.09, .68, .43), INK, 24, 14, .8)
    for s, side in SIDES:
        for i in range(3):
            r = .305 if i == 0 else .135
            eye = face.frame((s*(.37+.37*i), .03+.25*(i % 2), .915-.12*i))
            eye.oval((0, 0, 0), (r, r, r*.74), GOLD if boss else "8effe6")
            eye.oval((0, 0, r*.67), (r*.36, r*.72, r*.16), INK)
            eye.oval((-r*.31, r*.32, r*.82), (r*.22, r*.22, .021), WHITE)
        face.tube([(s*.46, -.39, .75, .218), (s*.49, -.64, .98, .168),
                   (s*.33, -.88, 1.14, .12), (s*.12, -.94, 1.21, 0)], WHITE)
        if boss:
            face.frame((0, 0, 1.03)).plate([(0, .15), (s*.84, .41), (s*1.33, .97),
                                             (s*.34, .69)], .15, edge, ROSE, "ffc990")
    gem(face.frame((0, .53, .96)), .32, ROSE)
    return model
