"""Penrose bands, defined around their centroid. Screen +y points down."""

from math import *


def transform(points, theta, scale=1, cx=0, cy=0):
    a = cos(radians(theta)) * scale
    b = sin(radians(theta)) * scale
    return [(cx + x * a - y * b, cy + x * b + y * a) for x, y in points]


def faces(angle, scale, cx, cy, notches=3):
    r = sqrt(3)
    A = (-60 / r, -200)
    B = (60 / r, -200)
    C = (-180 / r, 40)
    D = (120 / r, 40)
    E = (150 / r, 70)
    F = (-330 / r, 70)
    for j in range(3):

        def rot(p):
            return transform(p, angle + j * 120, scale, cx, cy)

        yield j + 1, rot([F, A, B, C])
        yield j + 1, rot([F, C, D, E])
    for j in range(3):
        for i in range(notches):
            y = -184 + i * 19
            x = -(y + 260) / r
            yield 0, transform(
                [(x, y), (x + 47, y), (x + 47 - 7 / r, y + 7), (x - 7 / r, y + 7)],
                angle + j * 120,
                scale,
                cx,
                cy,
            )
