import pygame as pg, math

pg.init()
s = pg.display.set_mode((0, 0), pg.FULLSCREEN)
W, H = s.get_size()

P = [[x * 25 + W / 4, y * 25 + 50, x * 25 + W / 4, y * 25 + 50, y == 0]
    for y in range(25) for x in range(35)]

S = [[i, i + 1, 25, 1] for i in range(len(P)) if (i + 1) % 35] + \
    [[i, i + 35, 25, 1] for i in range(len(P) - 35)]

while not any(e.type == pg.KEYDOWN and e.key == pg.K_ESCAPE for e in pg.event.get()):
    s.fill((10, 0, 10))
    mx, my = pg.mouse.get_pos()
    mb = pg.mouse.get_pressed()

    for p in P:
        if not p[4]:
            if mb[0] and math.hypot(p[0] - mx, p[1] - my) < 40:
                p[0], p[1] = mx, my

            v = (p[0] - p[2]) * 0.98, (p[1] - p[3]) * 0.98
            p[2], p[3] = p[0], p[1]
            p[0], p[1] = p[0] + v[0], p[1] + v[1] + 0.3

    for _ in range(5):
        for sk in [k for k in S if k[3]]:
            p1, p2 = P[sk[0]], P[sk[1]]
            dx, dy = p2[0] - p1[0], p2[1] - p1[1]
            d = math.hypot(dx, dy) or 0.1

            if d > 120 or (mb[2] and math.hypot((p1[0] + p2[0]) / 2 - mx, (p1[1] + p2[1]) / 2 - my) < 20):
                sk[3] = 0
                continue

            f = (25 - d) / d * 0.5

            if not p1[4]:
                p1[0] -= dx * f
                p1[1] -= dy * f
            if not p2[4]:
                p2[0] += dx * f
                p2[1] += dy * f

    for p1, p2, l, a in [k for k in S if k[3]]:
        x1, y1, x2, y2 = P[p1][0], P[p1][1], P[p2][0], P[p2][1]
        pg.draw.line(s, (50, 0, 150), (x1 + 4, y1 + 4), (x2 + 4, y2 + 4), 2)   # Shadow Layer
        pg.draw.line(s, (200, 100, 255), (x1, y1), (x2, y2), 1)               # Main layer

    pg.display.flip()

pg.quit()