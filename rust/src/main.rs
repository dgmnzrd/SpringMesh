use macroquad::prelude::*;

const NX: usize = 35;
const NY: usize = 25;
const SPACING: f32 = 25.0;

#[derive(Clone, Copy)]
struct Point {
    x: f32,
    y: f32,
    px: f32,
    py: f32,
    pinned: bool,
}

#[derive(Clone, Copy)]
struct Spring {
    a: usize,
    b: usize,
    rest: f32,
    active: bool,
}

fn init_mesh(w: f32, _h: f32) -> (Vec<Point>, Vec<Spring>) {
    let mut points = Vec::with_capacity(NX * NY);
    let mut springs = Vec::new();

    let offset_x = w / 4.0;
    let offset_y = 50.0;

    for y in 0..NY {
        for x in 0..NX {
            let px = x as f32 * SPACING + offset_x;
            let py = y as f32 * SPACING + offset_y;
            points.push(Point {
                x: px,
                y: py,
                px,
                py,
                pinned: y == 0,
            });
        }
    }

    // horizontal
    for y in 0..NY {
        for x in 0..(NX - 1) {
            let i = y * NX + x;
            springs.push(Spring {
                a: i,
                b: i + 1,
                rest: SPACING,
                active: true,
            });
        }
    }
    // vertical
    for y in 0..(NY - 1) {
        for x in 0..NX {
            let i = y * NX + x;
            springs.push(Spring {
                a: i,
                b: i + NX,
                rest: SPACING,
                active: true,
            });
        }
    }

    (points, springs)
}

#[macroquad::main("SpringMesh (Rust)")]
async fn main() {
    let mut paused = false;

    let (mut points, mut springs) = init_mesh(screen_width(), screen_height());

    loop {
        if is_key_pressed(KeyCode::Escape) {
            break;
        }
        if is_key_pressed(KeyCode::R) {
            let (p, s) = init_mesh(screen_width(), screen_height());
            points = p;
            springs = s;
        }
        if is_key_pressed(KeyCode::Space) {
            paused = !paused;
        }

        let (mx, my) = mouse_position();
        let left = is_mouse_button_down(MouseButton::Left);
        let right = is_mouse_button_down(MouseButton::Right);

        clear_background(Color::from_rgba(10, 0, 10, 255));

        if !paused {
            // Verlet + gravity
            for p in points.iter_mut() {
                if p.pinned {
                    continue;
                }

                if left {
                    let dx = p.x - mx;
                    let dy = p.y - my;
                    if (dx * dx + dy * dy).sqrt() < 40.0 {
                        p.x = mx;
                        p.y = my;
                    }
                }

                let vx = (p.x - p.px) * 0.98;
                let vy = (p.y - p.py) * 0.98;

                p.px = p.x;
                p.py = p.y;

                p.x += vx;
                p.y += vy + 0.3;
            }

            // constraints
            for _ in 0..5 {
                for s in springs.iter_mut() {
                    if !s.active {
                        continue;
                    }

                    let (a, b) = (s.a, s.b);

                    // Copy current state to avoid borrow issues
                    let (p1x, p1y, p1pinned) = {
                        let p = points[a];
                        (p.x, p.y, p.pinned)
                    };
                    let (p2x, p2y, p2pinned) = {
                        let p = points[b];
                        (p.x, p.y, p.pinned)
                    };

                    let dx = p2x - p1x;
                    let dy = p2y - p1y;
                    let mut d = (dx * dx + dy * dy).sqrt();
                    if d < 0.1 {
                        d = 0.1;
                    }

                    let midx = (p1x + p2x) * 0.5;
                    let midy = (p1y + p2y) * 0.5;

                    let break_by_mouse =
                        right && ((midx - mx).powi(2) + (midy - my).powi(2)).sqrt() < 20.0;

                    if d > 120.0 || break_by_mouse {
                        s.active = false;
                        continue;
                    }

                    let f = (s.rest - d) / d * 0.5;

                    if !p1pinned {
                        points[a].x -= dx * f;
                        points[a].y -= dy * f;
                    }
                    if !p2pinned {
                        points[b].x += dx * f;
                        points[b].y += dy * f;
                    }
                }
            }
        }

        // draw springs (shadow + main)
        for s in springs.iter() {
            if !s.active {
                continue;
            }
            let p1 = points[s.a];
            let p2 = points[s.b];

            draw_line(
                p1.x + 4.0,
                p1.y + 4.0,
                p2.x + 4.0,
                p2.y + 4.0,
                2.0,
                Color::from_rgba(50, 0, 150, 255),
            );

            draw_line(
                p1.x,
                p1.y,
                p2.x,
                p2.y,
                1.0,
                Color::from_rgba(200, 100, 255, 255),
            );
        }

        next_frame().await;
    }
}