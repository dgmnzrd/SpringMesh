<?php
// SpringMesh (PHP) - Canvas + JS (sin frameworks)
$nx = 35;
$ny = 25;
$spacing = 25;
$port = 5174;
?>
<!doctype html>
<html lang="es">

<head>
    <meta charset="utf-8" />
    <meta name="viewport" content="width=device-width,initial-scale=1" />
    <title>SpringMesh (PHP)</title>
    <style>
        html,
        body {
            width: 100%;
            height: 100%;
            margin: 0;
            background: rgb(10, 0, 10);
            overflow: hidden;
            font-family: system-ui, -apple-system, Segoe UI, Roboto, Arial, sans-serif;
        }

        canvas {
            display: block;
            width: 100vw;
            height: 100vh;
        }

        .hud {
            position: fixed;
            left: 16px;
            top: 14px;
            color: rgba(255, 255, 255, .85);
            user-select: none;
            pointer-events: none;
        }

        .title {
            font-weight: 700;
            font-size: 14px;
            margin-bottom: 6px;
            opacity: .9;
        }

        .help {
            display: flex;
            gap: 12px;
            flex-wrap: wrap;
            font-size: 12px;
            opacity: .8;
        }
    </style>
</head>

<body>
    <canvas id="c"></canvas>
    <div class="hud">
        <div class="title">SpringMesh (PHP)</div>
        <div class="help">
            <span><b>Click izq</b>: arrastrar</span>
            <span><b>Click der</b>: cortar</span>
            <span><b>ESC</b>: pausar/reanudar</span>
            <span><b>R</b>: reset</span>
        </div>
    </div>

    <script>
        (() => {
            const NX = <?= (int) $nx ?>;
            const NY = <?= (int) $ny ?>;
            const SPACING = <?= (int) $spacing ?>;

            const canvas = document.getElementById("c");
            const ctx = canvas.getContext("2d", { alpha: false });

            let W = 0, H = 0, DPR = 1;

            function resize() {
                DPR = Math.max(1, Math.floor(window.devicePixelRatio || 1));
                W = Math.floor(window.innerWidth);
                H = Math.floor(window.innerHeight);

                canvas.width = W * DPR;
                canvas.height = H * DPR;
                canvas.style.width = W + "px";
                canvas.style.height = H + "px";
                ctx.setTransform(DPR, 0, 0, DPR, 0, 0);
            }

            window.addEventListener("resize", resize);
            resize();

            const points = [];
            const springs = [];

            function init() {
                points.length = 0;
                springs.length = 0;

                const offsetX = W / 4;
                const offsetY = 50;

                for (let y = 0; y < NY; y++) {
                    for (let x = 0; x < NX; x++) {
                        const px = x * SPACING + offsetX;
                        const py = y * SPACING + offsetY;
                        points.push({ x: px, y: py, px: px, py: py, pinned: y === 0 });
                    }
                }

                for (let y = 0; y < NY; y++) {
                    for (let x = 0; x < NX - 1; x++) {
                        const i = y * NX + x;
                        springs.push({ a: i, b: i + 1, rest: SPACING, active: true });
                    }
                }

                for (let y = 0; y < NY - 1; y++) {
                    for (let x = 0; x < NX; x++) {
                        const i = y * NX + x;
                        springs.push({ a: i, b: i + NX, rest: SPACING, active: true });
                    }
                }
            }

            function hypot(dx, dy) { return Math.sqrt(dx * dx + dy * dy); }

            const mouse = { x: 0, y: 0, left: false, right: false };
            let paused = false;

            canvas.addEventListener("mousemove", (e) => {
                const r = canvas.getBoundingClientRect();
                mouse.x = e.clientX - r.left;
                mouse.y = e.clientY - r.top;
            });

            canvas.addEventListener("mousedown", (e) => {
                if (e.button === 0) mouse.left = true;
                if (e.button === 2) mouse.right = true;
            });

            canvas.addEventListener("mouseup", (e) => {
                if (e.button === 0) mouse.left = false;
                if (e.button === 2) mouse.right = false;
            });

            canvas.addEventListener("contextmenu", (e) => e.preventDefault());

            window.addEventListener("keydown", (e) => {
                if (e.key === "Escape") paused = !paused;
                if (e.key.toLowerCase() === "r") init();
            });

            init();

            function frame() {
                ctx.fillStyle = "rgb(10,0,10)";
                ctx.fillRect(0, 0, W, H);

                if (!paused) {
                    for (const p of points) {
                        if (p.pinned) continue;

                        if (mouse.left && hypot(p.x - mouse.x, p.y - mouse.y) < 40) {
                            p.x = mouse.x;
                            p.y = mouse.y;
                        }

                        const vx = (p.x - p.px) * 0.98;
                        const vy = (p.y - p.py) * 0.98;

                        p.px = p.x;
                        p.py = p.y;

                        p.x += vx;
                        p.y += vy + 0.3;
                    }

                    for (let iter = 0; iter < 5; iter++) {
                        for (const s of springs) {
                            if (!s.active) continue;

                            const p1 = points[s.a];
                            const p2 = points[s.b];

                            const dx = p2.x - p1.x;
                            const dy = p2.y - p1.y;
                            const d = hypot(dx, dy) || 0.1;

                            const midx = (p1.x + p2.x) * 0.5;
                            const midy = (p1.y + p2.y) * 0.5;

                            if (d > 120 || (mouse.right && hypot(midx - mouse.x, midy - mouse.y) < 20)) {
                                s.active = false;
                                continue;
                            }

                            const f = (s.rest - d) / d * 0.5;

                            if (!p1.pinned) { p1.x -= dx * f; p1.y -= dy * f; }
                            if (!p2.pinned) { p2.x += dx * f; p2.y += dy * f; }
                        }
                    }
                }

                for (const s of springs) {
                    if (!s.active) continue;
                    const p1 = points[s.a];
                    const p2 = points[s.b];

                    ctx.lineWidth = 2;
                    ctx.strokeStyle = "rgb(50,0,150)";
                    ctx.beginPath();
                    ctx.moveTo(p1.x + 4, p1.y + 4);
                    ctx.lineTo(p2.x + 4, p2.y + 4);
                    ctx.stroke();

                    ctx.lineWidth = 1;
                    ctx.strokeStyle = "rgb(200,100,255)";
                    ctx.beginPath();
                    ctx.moveTo(p1.x, p1.y);
                    ctx.lineTo(p2.x, p2.y);
                    ctx.stroke();
                }

                requestAnimationFrame(frame);
            }

            requestAnimationFrame(frame);
        })();
    </script>
</body>

</html>