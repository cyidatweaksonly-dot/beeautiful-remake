"""Small, offline mesh authoring helpers for the Beeautiful cast. Y up, +Z forward."""

import json
from math import cos, sin, pi, radians, sqrt, copysign
from struct import pack


X, Y, Z = (1, 0, 0), (0, 1, 0), (0, 0, 1)
ZERO = (0, 0, 0)


def add(a, b):
    return tuple(x + y for x, y in zip(a, b))


def sub(a, b):
    return tuple(x - y for x, y in zip(a, b))


def mul(v, s):
    return tuple(x * s for x in v)


def dot(a, b):
    return sum(x * y for x, y in zip(a, b))


def cross(a, b):
    return (a[1]*b[2] - a[2]*b[1], a[2]*b[0] - a[0]*b[2], a[0]*b[1] - a[1]*b[0])


def unit(v):
    return mul(v, 1 / sqrt(dot(v, v)))


def rotate(v, axis, degrees):
    a = radians(degrees)
    return add(add(mul(v, cos(a)), mul(cross(axis, v), sin(a))), mul(axis, dot(axis, v)*(1-cos(a))))


def curved(v, exponent):
    return copysign(abs(v) ** exponent, v)


def linear(color):
    rgb = (int(color[i:i+2], 16) / 255 for i in (0, 2, 4))
    # Lift dark enamel colors for readability in the game's Compatibility renderer.
    values = (c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4 for c in rgb)
    return tuple(v**0.63 for v in values)


class Surface:
    """An oriented workplane. Shapes drawn in a frame share its parent mesh."""

    def __init__(self, mesh, origin=ZERO, basis=(X, Y, Z)):
        self.mesh, self.origin, self.basis = mesh, origin, basis

    def vector(self, v):
        return tuple(dot(row, v) for row in zip(*self.basis))

    def point(self, p):
        return add(self.origin, self.vector(p))

    def frame(self, center=ZERO, pitch=0, yaw=0, roll=0):
        def transform(v):
            return self.vector(rotate(rotate(rotate(v, Z, roll), X, pitch), Y, yaw))
        return Surface(self.mesh, self.point(center), tuple(transform(v) for v in (X, Y, Z)))

    def rings(self, rings):
        """Join successive colored contours. Single-vertex rows close the poles."""
        first = len(self.mesh.xyz)
        prev = []
        for points, color in rings:
            row = []
            rgb = linear(color)
            for point in points:
                row.append(len(self.mesh.xyz))
                self.mesh.xyz.append(self.point(point))
                self.mesh.colors.append(rgb)
                self.mesh.normals.append(ZERO)
            if prev:
                for i in range(max(len(prev), len(row))):
                    a, b = prev[i % len(prev)], prev[(i+1) % len(prev)]
                    c, d = row[i % len(row)], row[(i+1) % len(row)]
                    if a != b:
                        self.mesh.triangle(a, b, c)
                    if c != d:
                        self.mesh.triangle(b, d, c)
            prev = row
        # A darker underside keeps each part readable under flat ambient lighting.
        for i in range(first, len(self.mesh.xyz)):
            n = unit(self.mesh.normals[i])
            self.mesh.normals[i] = n
            self.mesh.colors[i] = mul(self.mesh.colors[i], 0.84 + 0.16 * n[1])

    def shell(self, rows, sides=16, power=1):
        """Lathe along Z: (z, x radius, y radius, y offset, color)."""
        angles = [2*pi*i/sides for i in range(sides)]
        circle = [(curved(cos(a), power), curved(sin(a), power)) for a in angles]
        self.rings(([(rx*x, h + ry*y, z) for x, y in circle] if rx else [(0, h, z)], color)
                   for z, rx, ry, h, color in rows)

    def oval(self, center, radius, color, sides=12, steps=8, power=1):
        rx, ry, rz = radius
        rows = []
        for k in range(steps+1):
            a = pi*(k/steps - 0.5)
            s = curved(cos(a), power) if 0 < k < steps else 0
            rows.append((rz * curved(sin(a), power), rx*s, ry*s, 0, color))
        self.frame(center).shell(rows, sides, power)

    def tube(self, path, color, sides=8):
        """Sweep rings through (x, y, z, radius[, color]) controls."""
        points = [p[:3] for p in path]
        u = None
        rings = []
        for i, p in enumerate(path):
            r = p[3]
            tangent = unit(sub(points[min(i+1, len(path)-1)], points[max(0, i-1)]))
            if u is None:
                u = X if abs(tangent[0]) < 0.85 else Y
            v = unit(cross(tangent, u))
            u = cross(v, tangent)
            row = []
            for j in range(sides if r else 1):
                a = 2*pi*j/sides
                row.append(add(points[i], add(mul(u, r*cos(a)), mul(v, r*sin(a)))))
            tint = p[4] if len(p) == 5 else color
            if r and i == 0:
                rings.append(([points[i]], tint))
            rings.append((row, tint))
            if r and i == len(path)-1:
                rings.append(([points[i]], tint))
        self.rings(rings)

    def plate(self, outline, depth, edge, face, highlight=None, rim=0.86):
        """A beveled, domed polygon on the local XY plane, facing +Z."""
        x, y = (sum(v)/len(outline) for v in zip(*outline))
        area = sum(a*d - c*b for (a, b), (c, d) in zip(outline, outline[1:] + outline[:1]))
        if area < 0:
            outline = outline[::-1]
        rings = []
        for factor, z, color in [(0, -0.5, edge), (0.95, -0.35, edge), (1, 0, edge),
                                 (rim, 0.48, face), (0.55, 0.88, face), (0, 1, highlight or face)]:
            points = [(x + factor*(u-x), y + factor*(v-y), z*depth) for u, v in outline]
            rings.append((points if factor else points[:1], color))
        self.rings(rings)


class Part:
    def __init__(self, name, pivot, parent):
        self.name, self.pivot, self.parent = name, pivot, parent
        self.xyz, self.normals, self.colors, self.indices = [], [], [], []
        self.tracks = {}

    def triangle(self, a, b, c):
        self.indices.extend((a, b, c))
        n = cross(sub(self.xyz[b], self.xyz[a]), sub(self.xyz[c], self.xyz[a]))
        for i in (a, b, c):
            self.normals[i] = add(self.normals[i], n)

    def oscillate(self, axis, degrees, cycles, phase=0, offset=0):
        values = []
        for i in range(8*cycles + 1):
            a = radians(offset + degrees*sin(pi*i/4 + phase)) / 2
            values.append((*mul(axis, sin(a)), cos(a)))
        self.tracks["rotation"] = values


class Model:
    def __init__(self, name, scale, bounce, duration):
        self.name, self.scale, self.duration = name, scale, duration
        self.parts = []
        self.body = self.part("Body")
        self.body.mesh.tracks["translation"] = [(0, bounce*sin(pi*i/8), 0) for i in range(17)]

    def part(self, name, pivot=ZERO):
        part = Part(name, pivot, 0 if self.parts else None)
        self.parts.append(part)
        return Surface(part)

    def write(self, path):
        """Pack indexed triangles, linear vertex colors and a looping glTF clip."""
        data = bytearray()
        views, accessors, meshes, nodes = [], [], [], []
        animation = {"name": "Idle-loop", "samplers": [], "channels": []}

        def stream(rows, kind="f", target=None, bounds=False):
            width = len(rows[0])
            fmt = "<" + kind * width
            start = len(data)
            for row in rows:
                data.extend(pack(fmt, *row))
            view = dict(buffer=0, byteOffset=start, byteLength=len(data)-start)
            if target:
                view["target"] = target
            data.extend(b"\0" * (-len(data) % 4))
            accessor = dict(bufferView=len(views), count=len(rows),
                            componentType=5126 if kind == "f" else 5123,
                            type="SCALAR" if width == 1 else f"VEC{width}")
            if bounds:
                accessor.update(min=list(map(min, zip(*rows))), max=list(map(max, zip(*rows))))
            views.append(view)
            accessors.append(accessor)
            return len(accessors)-1

        for i, part in enumerate(self.parts):
            vertices = [mul(p, self.scale) for p in part.xyz]
            attrs = dict(POSITION=stream(vertices, target=34962, bounds=True),
                         NORMAL=stream(part.normals, target=34962),
                         COLOR_0=stream(part.colors, target=34962))
            indices = stream([(j,) for j in part.indices], "H", 34963)
            meshes.append(dict(name=part.name, primitives=[dict(attributes=attrs, indices=indices, material=0)]))
            node = dict(name=part.name, mesh=i, translation=mul(part.pivot, self.scale))
            if part.parent is not None:
                nodes[part.parent].setdefault("children", []).append(i)
            nodes.append(node)
            for prop, values in part.tracks.items():
                if prop == "translation":
                    values = [mul(v, self.scale) for v in values]
                node[prop] = values[0]
                t = [(self.duration*j/(len(values)-1),) for j in range(len(values))]
                animation["channels"].append(dict(sampler=len(animation["samplers"]), target=dict(node=i, path=prop)))
                animation["samplers"].append(dict(input=stream(t, bounds=True), output=stream(values)))

        material = dict(name="Enamel", pbrMetallicRoughness=dict(metallicFactor=0.03, roughnessFactor=0.48))
        gltf = dict(asset=dict(version="2.0", generator="Beeautiful"), scene=0,
                    scenes=[dict(name=self.name, nodes=[0])], nodes=nodes, meshes=meshes,
                    materials=[material], animations=[animation], buffers=[dict(byteLength=len(data))],
                    bufferViews=views, accessors=accessors)
        text = json.dumps(gltf, separators=(",", ":")).encode()
        text += b" " * (-len(text) % 4)
        with path.open("wb") as f:
            f.write(pack("<4sII", b"glTF", 2, 28 + len(text) + len(data)))
            for tag, chunk in [(b"JSON", text), (b"BIN\0", data)]:
                f.write(pack("<I4s", len(chunk), tag))
                f.write(chunk)
        print(f"{path.name}: {sum(len(p.indices) for p in self.parts)//3:,} triangles, {len(nodes)} parts")
