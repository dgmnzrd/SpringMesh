import javax.swing.*;
import java.awt.*;
import java.awt.event.*;
import java.awt.image.BufferStrategy;
import java.util.ArrayList;
import java.util.List;

public class main extends Canvas implements Runnable {

    static final int NX = 35;
    static final int NY = 25;
    static final float SPACING = 25.0f;

    static class Point {
        float x, y;
        float px, py;
        boolean pinned;

        Point(float x, float y, boolean pinned) {
            this.x = x; this.y = y;
            this.px = x; this.py = y;
            this.pinned = pinned;
        }
    }

    static class Spring {
        int a, b;
        float rest;
        boolean active = true;

        Spring(int a, int b, float rest) {
            this.a = a; this.b = b; this.rest = rest;
        }
    }

    JFrame frame;
    volatile boolean running = true;
    volatile boolean paused = false;

    int W, H;
    List<Point> points = new ArrayList<>();
    List<Spring> springs = new ArrayList<>();

    volatile int mx = 0, my = 0;
    volatile boolean leftDown = false;
    volatile boolean rightDown = false;

    public main() {
        setIgnoreRepaint(true);
        setBackground(new Color(10, 0, 10));

        addMouseMotionListener(new MouseMotionAdapter() {
            @Override public void mouseMoved(MouseEvent e) { mx = e.getX(); my = e.getY(); }
            @Override public void mouseDragged(MouseEvent e) { mx = e.getX(); my = e.getY(); }
        });

        addMouseListener(new MouseAdapter() {
            @Override public void mousePressed(MouseEvent e) {
                if (SwingUtilities.isLeftMouseButton(e)) leftDown = true;
                if (SwingUtilities.isRightMouseButton(e)) rightDown = true;
            }
            @Override public void mouseReleased(MouseEvent e) {
                if (SwingUtilities.isLeftMouseButton(e)) leftDown = false;
                if (SwingUtilities.isRightMouseButton(e)) rightDown = false;
            }
        });

        addKeyListener(new KeyAdapter() {
            @Override public void keyPressed(KeyEvent e) {
                if (e.getKeyCode() == KeyEvent.VK_ESCAPE) running = false;
                if (e.getKeyCode() == KeyEvent.VK_SPACE) paused = !paused;
                if (e.getKeyCode() == KeyEvent.VK_R) resetMesh();
            }
        });

        setFocusable(true);
        requestFocus();
    }

    static float hypot(float dx, float dy) {
        return (float)Math.sqrt(dx * dx + dy * dy);
    }

    void resetMesh() {
        points.clear();
        springs.clear();

        float offsetX = W / 4.0f;
        float offsetY = 50.0f;

        for (int y = 0; y < NY; y++) {
            for (int x = 0; x < NX; x++) {
                float px = x * SPACING + offsetX;
                float py = y * SPACING + offsetY;
                points.add(new Point(px, py, y == 0));
            }
        }

        for (int y = 0; y < NY; y++) {
            for (int x = 0; x < NX - 1; x++) {
                int i = y * NX + x;
                springs.add(new Spring(i, i + 1, SPACING));
            }
        }

        for (int y = 0; y < NY - 1; y++) {
            for (int x = 0; x < NX; x++) {
                int i = y * NX + x;
                springs.add(new Spring(i, i + NX, SPACING));
            }
        }
    }

    void updatePhysics() {
        // Verlet + gravity
        for (Point p : points) {
            if (p.pinned) continue;

            if (leftDown && hypot(p.x - mx, p.y - my) < 40.0f) {
                p.x = mx;
                p.y = my;
            }

            float vx = (p.x - p.px) * 0.98f;
            float vy = (p.y - p.py) * 0.98f;

            p.px = p.x;
            p.py = p.y;

            p.x += vx;
            p.y += vy + 0.3f;
        }

        // Constraints
        for (int iter = 0; iter < 5; iter++) {
            for (Spring s : springs) {
                if (!s.active) continue;

                Point p1 = points.get(s.a);
                Point p2 = points.get(s.b);

                float dx = p2.x - p1.x;
                float dy = p2.y - p1.y;
                float d = hypot(dx, dy);
                if (d < 0.1f) d = 0.1f;

                float midx = (p1.x + p2.x) * 0.5f;
                float midy = (p1.y + p2.y) * 0.5f;

                if (d > 120.0f || (rightDown && hypot(midx - mx, midy - my) < 20.0f)) {
                    s.active = false;
                    continue;
                }

                float f = (s.rest - d) / d * 0.5f;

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

    void render() {
        BufferStrategy bs = getBufferStrategy();
        if (bs == null) {
            createBufferStrategy(2);
            return;
        }

        Graphics2D g = (Graphics2D) bs.getDrawGraphics();
        try {
            // Background
            g.setColor(new Color(10, 0, 10));
            g.fillRect(0, 0, W, H);

            // Draw springs (shadow + main)
            for (Spring s : springs) {
                if (!s.active) continue;

                Point p1 = points.get(s.a);
                Point p2 = points.get(s.b);

                int x1 = Math.round(p1.x);
                int y1 = Math.round(p1.y);
                int x2 = Math.round(p2.x);
                int y2 = Math.round(p2.y);

                // Shadow
                g.setStroke(new BasicStroke(2f, BasicStroke.CAP_ROUND, BasicStroke.JOIN_ROUND));
                g.setColor(new Color(50, 0, 150));
                g.drawLine(x1 + 4, y1 + 4, x2 + 4, y2 + 4);

                // Main
                g.setStroke(new BasicStroke(1f, BasicStroke.CAP_ROUND, BasicStroke.JOIN_ROUND));
                g.setColor(new Color(200, 100, 255));
                g.drawLine(x1, y1, x2, y2);
            }

            // HUD mini
            g.setColor(new Color(255, 255, 255, 200));
            g.setFont(new Font("SansSerif", Font.BOLD, 12));
            g.drawString("SpringMesh (Java)  |  Click izq: arrastrar  |  Click der: cortar  |  R: reset  |  SPACE: pause  |  ESC: salir", 14, 20);
        } finally {
            g.dispose();
        }

        bs.show();
        Toolkit.getDefaultToolkit().sync();
    }

    @Override
    public void run() {
        long last = System.nanoTime();
        final long frameTime = (long)(1_000_000_000L / 60.0);

        while (running) {
            long now = System.nanoTime();
            long dt = now - last;

            if (dt >= frameTime) {
                last = now;

                if (!paused) updatePhysics();
                render();
            } else {
                try {
                    Thread.sleep(1);
                } catch (InterruptedException ignored) {}
            }
        }

        SwingUtilities.invokeLater(() -> {
            if (frame != null) frame.dispose();
        });
    }

    static JFrame createFullscreenFrame(main app) {
        JFrame f = new JFrame("SpringMesh (Java)");
        f.setDefaultCloseOperation(WindowConstants.EXIT_ON_CLOSE);
        f.setUndecorated(true);
        f.setLayout(new BorderLayout());
        f.add(app, BorderLayout.CENTER);

        GraphicsDevice gd = GraphicsEnvironment.getLocalGraphicsEnvironment().getDefaultScreenDevice();
        gd.setFullScreenWindow(f);

        f.setVisible(true);
        app.requestFocusInWindow();

        return f;
    }

    public static void main(String[] args) {
        main app = new main();

        SwingUtilities.invokeLater(() -> {
            app.frame = createFullscreenFrame(app);

            app.W = app.getWidth();
            app.H = app.getHeight();

            app.resetMesh();

            Thread t = new Thread(app, "springmesh-loop");
            t.setDaemon(true);
            t.start();
        });
    }
}