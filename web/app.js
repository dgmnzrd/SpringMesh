// SpringMesh (Web) - Canvas + Verlet + Springs
// Controles: click izq arrastra, click der corta, ESC pausa.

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

const NX = 35;
const NY = 25;
const SPACING = 25;

const points = [];
const springs = [];

// Point: {x,y,px,py,pinned}
function init() {
    points.length = 0;
    springs.length = 0;

    const offsetX = W / 4;
    const offsetY = 50;

    for (let y = 0; y < NY; y++) {
        for (let x = 0; x < NX; x++) {
            const px = x * SPACING + offsetX;
            const py = y * SPACING + offsetY;
            points.push({
                x: px, y: py,
                px: px, py: py,
                pinned: y === 0,
            });
        }
    }

    // horizontal springs
    for (let y = 0; y < NY; y++) {
        for (let x = 0; x < NX - 1; x++) {
            const i = y * NX + x;
            springs.push({ a: i, b: i + 1, rest: SPACING, active: true });
        }
    }

    // vertical springs
    for (let y = 0; y < NY - 1; y++) {
        for (let x = 0; x < NX; x++) {
            const i = y * NX + x;
            springs.push({ a: i, b: i + NX, rest: SPACING, active: true });
        }
    }
}

init();

function hypot(dx, dy) {
    return Math.sqrt(dx * dx + dy * dy);
}

const mouse = {
    x: 0, y: 0,
    left: false,
    right: false,
};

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

let paused = false;
window.addEventListener("keydown", (e) => {
    if (e.key === "Escape") paused = !paused;
});

function step() {
    // background
    ctx.fillStyle = "rgb(10,0,10)";
    ctx.fillRect(0, 0, W, H);

    if (!paused) {
        // Verlet integration + gravity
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

        // constraints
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

                if (!p1.pinned) {
                    p1.x -= dx * f;
                    p1.y -= dy * f;
                }
                if (!p2.pinned) {
                    p2.x += dx * f;
                    p2.y += dy * f;
                }
            }
        }
    }

    // draw springs (shadow + main)
    for (const s of springs) {
        if (!s.active) continue;
        const p1 = points[s.a];
        const p2 = points[s.b];

        // shadow
        ctx.lineWidth = 2;
        ctx.strokeStyle = "rgb(50,0,150)";
        ctx.beginPath();
        ctx.moveTo(p1.x + 4, p1.y + 4);
        ctx.lineTo(p2.x + 4, p2.y + 4);
        ctx.stroke();

        // main
        ctx.lineWidth = 1;
        ctx.strokeStyle = "rgb(200,100,255)";
        ctx.beginPath();
        ctx.moveTo(p1.x, p1.y);
        ctx.lineTo(p2.x, p2.y);
        ctx.stroke();
    }

    requestAnimationFrame(step);
}

step();