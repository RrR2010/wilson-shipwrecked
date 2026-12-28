"""Camp comfort: hammock.

Example: export one model
    python -c "import kit, comfort; kit.c.export('hammock', comfort.hammock())"
"""
from __future__ import annotations

from random import Random

from kit import Matrix, Mesh, Node, Vector, X, Y, Z, arc, blob, build, empty, lathe, merge, panel, rope


def hammock() -> list[Node]:
    """Sailcloth sling with a patch between two driftwood posts, spreader sticks and fanned ropes."""
    rng = Random("hammock")
    half, width, high, low = 0.74, 0.64, 0.70, 0.43
    body = Mesh()
    for s in (-1, 1):
        # Post leaning away from the load, with a forked top, a root knot at the foot and the rope turns.
        post = [Vector((s * x, y, z)) for x, y, z in ((0.99, 0.0, 0.0), (1.04, 0.015, 0.45), (1.09, -0.01, 0.98))]
        body.add(rope(post, 0.065, "mat_wood", 7, 0.7))
        body.add(rope([post[2] - Z * 0.12, Vector((s * 1.02, 0.02, 1.02))], 0.032, "mat_wood", 5, 0.5))
        for k, (dx, dy) in enumerate(((0.1, 0.06), (-0.04, -0.09))):
            body.add(blob(rng, Vector((s * (0.99 + dx), dy, 0.035)), 0.075 - 0.02 * k, 0.065, 0.05, 14, "mat_wood", 0.2, -0.7))
        for z in (0.80, 0.825):
            body.add(rope(arc(Vector((s * 1.073, -0.003, z)), 0.058, 0, 360, 10), 0.012, "mat_fiber", 4))
        # Spreader stick and five cords fanning from the post knot to it.
        body.add(rope([Vector((s * half, y, high + 0.005)) for y in (-width / 2 - 0.05, 0.0, width / 2 + 0.05)], 0.022, "mat_wood", 6))
        for k in range(5):
            body.add(rope([Vector((s * 1.05, 0, 0.81)), Vector((s * half, (k - 2) * width / 4.3, high + 0.012))], 0.0085, "mat_fiber", 4))

    def bed(i: int, j: int) -> Vector:
        """Grid point of the sagging cloth: 10 cells along X, 4 across, long edges curled up."""
        x, y = -half + i * half / 5, (j - 2) * width / 4
        sag = (x / half) ** 2
        return Vector((x, y * (0.86 + 0.14 * sag), low + (high - low) * sag + 0.045 * (abs(j - 2) / 2) ** 3 * (1 - sag)))

    for i in range(10):
        for j in range(4):
            mat = "mat_cloth_patch" if (i, j) in ((6, 1), (6, 2), (7, 1)) else "mat_cloth"
            a, b, d, e = bed(i, j), bed(i + 1, j), bed(i + 1, j + 1), bed(i, j + 1)
            body.add(merge(panel([a, b, d], 0.012, mat), panel([a, d, e], 0.012, mat)))
    # Hem cords along both long edges.
    for j in (0, 4):
        body.add(rope([bed(i, j) for i in range(11)], 0.014, "mat_fiber", 5))
    return build([("body", body)], empty("ANCHOR_SIT", 0, 0, low), empty("ANCHOR_APPROACH", 0, 0.75, 0),
                 empty("SOCKET_ATTACHMENT_01", -1.07, 0, 0.81), empty("SOCKET_ATTACHMENT_02", 1.07, 0, 0.81))


KIT = {"hammock": (hammock, "L", "ANCHOR_SIT ANCHOR_APPROACH SOCKET_ATTACHMENT_01")}
