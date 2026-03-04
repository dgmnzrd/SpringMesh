#include <SDL.h>
#include <cmath>
#include <cstdio>
#include <cstdlib>
#include <vector>

static constexpr int NX = 35;
static constexpr int NY = 25;
static constexpr float SPACING = 25.0f;

struct Point
{
    float x{}, y{};
    float px{}, py{};
    bool pinned{};
};

struct Spring
{
    int a{};
    int b{};
    float rest{};
    bool active{true};
};

static inline float fhypot(float x, float y)
{
    return std::sqrt(x * x + y * y);
}

static void draw_line_thick(SDL_Renderer *r, int x1, int y1, int x2, int y2, int thickness)
{
    int t = thickness < 1 ? 1 : thickness;
    int half = t / 2;
    for (int oy = -half; oy <= half; ++oy)
    {
        for (int ox = -half; ox <= half; ++ox)
        {
            SDL_RenderDrawLine(r, x1 + ox, y1 + oy, x2 + ox, y2 + oy);
        }
    }
}

int main(int, char **)
{
    if (SDL_Init(SDL_INIT_VIDEO) != 0)
    {
        std::fprintf(stderr, "SDL_Init error: %s\n", SDL_GetError());
        return 1;
    }

    SDL_Window *win = SDL_CreateWindow(
        "SpringMesh (C++/SDL2)",
        SDL_WINDOWPOS_CENTERED, SDL_WINDOWPOS_CENTERED,
        1280, 720,
        SDL_WINDOW_FULLSCREEN_DESKTOP);
    if (!win)
    {
        std::fprintf(stderr, "SDL_CreateWindow error: %s\n", SDL_GetError());
        SDL_Quit();
        return 1;
    }

    SDL_Renderer *ren = SDL_CreateRenderer(
        win, -1, SDL_RENDERER_ACCELERATED | SDL_RENDERER_PRESENTVSYNC);
    if (!ren)
    {
        std::fprintf(stderr, "SDL_CreateRenderer error: %s\n", SDL_GetError());
        SDL_DestroyWindow(win);
        SDL_Quit();
        return 1;
    }

    int W = 0, H = 0;
    SDL_GetWindowSize(win, &W, &H);

    const int point_count = NX * NY;
    const int spring_count = NY * (NX - 1) + (NY - 1) * NX;

    std::vector<Point> P(point_count);
    std::vector<Spring> S;
    S.reserve(spring_count);

    float offset_x = static_cast<float>(W) / 4.0f;
    float offset_y = 50.0f;

    // init points
    for (int y = 0; y < NY; ++y)
    {
        for (int x = 0; x < NX; ++x)
        {
            int i = y * NX + x;
            float px = x * SPACING + offset_x;
            float py = y * SPACING + offset_y;
            P[i] = Point{px, py, px, py, (y == 0)};
        }
    }

    // init springs (horizontal)
    for (int y = 0; y < NY; ++y)
    {
        for (int x = 0; x < NX - 1; ++x)
        {
            int a = y * NX + x;
            int b = y * NX + (x + 1);
            S.push_back(Spring{a, b, SPACING, true});
        }
    }
    // init springs (vertical)
    for (int y = 0; y < NY - 1; ++y)
    {
        for (int x = 0; x < NX; ++x)
        {
            int a = y * NX + x;
            int b = (y + 1) * NX + x;
            S.push_back(Spring{a, b, SPACING, true});
        }
    }

    bool running = true;
    while (running)
    {
        SDL_Event e;
        while (SDL_PollEvent(&e))
        {
            if (e.type == SDL_QUIT)
                running = false;
            if (e.type == SDL_KEYDOWN && e.key.keysym.sym == SDLK_ESCAPE)
                running = false;
        }

        int mx = 0, my = 0;
        Uint32 mb = SDL_GetMouseState(&mx, &my);
        bool left = (mb & SDL_BUTTON(SDL_BUTTON_LEFT)) != 0;
        bool right = (mb & SDL_BUTTON(SDL_BUTTON_RIGHT)) != 0;

        SDL_SetRenderDrawColor(ren, 10, 0, 10, 255);
        SDL_RenderClear(ren);

        // Verlet step
        for (auto &p : P)
        {
            if (p.pinned)
                continue;

            if (left)
            {
                float dx = p.x - static_cast<float>(mx);
                float dy = p.y - static_cast<float>(my);
                if (fhypot(dx, dy) < 40.0f)
                {
                    p.x = static_cast<float>(mx);
                    p.y = static_cast<float>(my);
                }
            }

            float vx = (p.x - p.px) * 0.98f;
            float vy = (p.y - p.py) * 0.98f;

            p.px = p.x;
            p.py = p.y;

            p.x += vx;
            p.y += vy + 0.3f;
        }

        // constraints
        for (int iter = 0; iter < 5; ++iter)
        {
            for (auto &sk : S)
            {
                if (!sk.active)
                    continue;

                Point &p1 = P[sk.a];
                Point &p2 = P[sk.b];

                float dx = p2.x - p1.x;
                float dy = p2.y - p1.y;
                float d = fhypot(dx, dy);
                if (d < 0.1f)
                    d = 0.1f;

                float midx = (p1.x + p2.x) * 0.5f;
                float midy = (p1.y + p2.y) * 0.5f;
                float mdx = midx - static_cast<float>(mx);
                float mdy = midy - static_cast<float>(my);

                if (d > 120.0f || (right && fhypot(mdx, mdy) < 20.0f))
                {
                    sk.active = false;
                    continue;
                }

                float f = (sk.rest - d) / d * 0.5f;

                if (!p1.pinned)
                {
                    p1.x -= dx * f;
                    p1.y -= dy * f;
                }
                if (!p2.pinned)
                {
                    p2.x += dx * f;
                    p2.y += dy * f;
                }
            }
        }

        // draw springs
        for (const auto &sk : S)
        {
            if (!sk.active)
                continue;

            const Point &p1 = P[sk.a];
            const Point &p2 = P[sk.b];

            int x1 = static_cast<int>(std::lround(p1.x));
            int y1 = static_cast<int>(std::lround(p1.y));
            int x2 = static_cast<int>(std::lround(p2.x));
            int y2 = static_cast<int>(std::lround(p2.y));

            SDL_SetRenderDrawColor(ren, 50, 0, 150, 255);
            draw_line_thick(ren, x1 + 4, y1 + 4, x2 + 4, y2 + 4, 2);

            SDL_SetRenderDrawColor(ren, 200, 100, 255, 255);
            SDL_RenderDrawLine(ren, x1, y1, x2, y2);
        }

        SDL_RenderPresent(ren);
    }

    SDL_DestroyRenderer(ren);
    SDL_DestroyWindow(win);
    SDL_Quit();
    return 0;
}