// SpringMesh - C (SDL2)
// macOS build: brew install sdl2 && make
#include <SDL.h>
#include <math.h>
#include <stdio.h>
#include <stdlib.h>

#define NX 35
#define NY 25
#define SPACING 25.0f

typedef struct
{
    float x, y;
    float px, py; // previous position (Verlet)
    int pinned;   // fixed point
} Point;

typedef struct
{
    int a, b;
    float rest;
    int active;
} Spring;

static float f_hypot(float x, float y)
{
    return sqrtf(x * x + y * y);
}

static void draw_line_thick(SDL_Renderer *r, int x1, int y1, int x2, int y2, int thickness)
{
    // Cheap thickness: draw multiple parallel-ish lines by offsetting in a small square
    int t = thickness < 1 ? 1 : thickness;
    int half = t / 2;
    for (int oy = -half; oy <= half; oy++)
    {
        for (int ox = -half; ox <= half; ox++)
        {
            SDL_RenderDrawLine(r, x1 + ox, y1 + oy, x2 + ox, y2 + oy);
        }
    }
}

int main(int argc, char **argv)
{
    (void)argc;
    (void)argv;

    if (SDL_Init(SDL_INIT_VIDEO) != 0)
    {
        fprintf(stderr, "SDL_Init error: %s\n", SDL_GetError());
        return 1;
    }

    SDL_Window *win = SDL_CreateWindow(
        "SpringMesh (C/SDL2)",
        SDL_WINDOWPOS_CENTERED, SDL_WINDOWPOS_CENTERED,
        1280, 720,
        SDL_WINDOW_FULLSCREEN_DESKTOP);
    if (!win)
    {
        fprintf(stderr, "SDL_CreateWindow error: %s\n", SDL_GetError());
        SDL_Quit();
        return 1;
    }

    SDL_Renderer *ren = SDL_CreateRenderer(
        win, -1,
        SDL_RENDERER_ACCELERATED | SDL_RENDERER_PRESENTVSYNC);
    if (!ren)
    {
        fprintf(stderr, "SDL_CreateRenderer error: %s\n", SDL_GetError());
        SDL_DestroyWindow(win);
        SDL_Quit();
        return 1;
    }

    int W = 0, H = 0;
    SDL_GetWindowSize(win, &W, &H);

    const int point_count = NX * NY;

    // Springs: horizontal (NY*(NX-1)) + vertical ((NY-1)*NX)
    const int spring_count = NY * (NX - 1) + (NY - 1) * NX;

    Point *P = (Point *)calloc((size_t)point_count, sizeof(Point));
    Spring *S = (Spring *)calloc((size_t)spring_count, sizeof(Spring));
    if (!P || !S)
    {
        fprintf(stderr, "Out of memory\n");
        free(P);
        free(S);
        SDL_DestroyRenderer(ren);
        SDL_DestroyWindow(win);
        SDL_Quit();
        return 1;
    }

    // Init points (similar placement as the python snippet)
    float offset_x = (float)W / 4.0f;
    float offset_y = 50.0f;

    for (int y = 0; y < NY; y++)
    {
        for (int x = 0; x < NX; x++)
        {
            int i = y * NX + x;
            float px = x * SPACING + offset_x;
            float py = y * SPACING + offset_y;

            P[i].x = px;
            P[i].y = py;
            P[i].px = px;
            P[i].py = py;
            P[i].pinned = (y == 0);
        }
    }

    // Init springs
    int si = 0;
    // Horizontal
    for (int y = 0; y < NY; y++)
    {
        for (int x = 0; x < NX - 1; x++)
        {
            int a = y * NX + x;
            int b = y * NX + (x + 1);
            S[si++] = (Spring){a, b, SPACING, 1};
        }
    }
    // Vertical
    for (int y = 0; y < NY - 1; y++)
    {
        for (int x = 0; x < NX; x++)
        {
            int a = y * NX + x;
            int b = (y + 1) * NX + x;
            S[si++] = (Spring){a, b, SPACING, 1};
        }
    }

    int running = 1;
    while (running)
    {
        SDL_Event e;
        while (SDL_PollEvent(&e))
        {
            if (e.type == SDL_QUIT)
                running = 0;
            if (e.type == SDL_KEYDOWN && e.key.keysym.sym == SDLK_ESCAPE)
                running = 0;
        }

        int mx = 0, my = 0;
        Uint32 mb = SDL_GetMouseState(&mx, &my);
        int left = (mb & SDL_BUTTON(SDL_BUTTON_LEFT)) != 0;
        int right = (mb & SDL_BUTTON(SDL_BUTTON_RIGHT)) != 0;

        // Background
        SDL_SetRenderDrawColor(ren, 10, 0, 10, 255);
        SDL_RenderClear(ren);

        // Physics step: Verlet + gravity + drag
        for (int i = 0; i < point_count; i++)
        {
            if (P[i].pinned)
                continue;

            if (left)
            {
                float dx = P[i].x - (float)mx;
                float dy = P[i].y - (float)my;
                if (f_hypot(dx, dy) < 40.0f)
                {
                    P[i].x = (float)mx;
                    P[i].y = (float)my;
                }
            }

            float vx = (P[i].x - P[i].px) * 0.98f;
            float vy = (P[i].y - P[i].py) * 0.98f;

            P[i].px = P[i].x;
            P[i].py = P[i].y;

            P[i].x += vx;
            P[i].y += vy + 0.3f; // gravity
        }

        // Constraint iterations (like the python for _ in range(5))
        for (int iter = 0; iter < 5; iter++)
        {
            for (int k = 0; k < spring_count; k++)
            {
                if (!S[k].active)
                    continue;

                Point *p1 = &P[S[k].a];
                Point *p2 = &P[S[k].b];

                float dx = p2->x - p1->x;
                float dy = p2->y - p1->y;
                float d = f_hypot(dx, dy);
                if (d < 0.1f)
                    d = 0.1f;

                // Break rules (match python behavior)
                float midx = (p1->x + p2->x) * 0.5f;
                float midy = (p1->y + p2->y) * 0.5f;
                float mdx = midx - (float)mx;
                float mdy = midy - (float)my;

                if (d > 120.0f || (right && f_hypot(mdx, mdy) < 20.0f))
                {
                    S[k].active = 0;
                    continue;
                }

                float f = (S[k].rest - d) / d * 0.5f;

                if (!p1->pinned)
                {
                    p1->x -= dx * f;
                    p1->y -= dy * f;
                }
                if (!p2->pinned)
                {
                    p2->x += dx * f;
                    p2->y += dy * f;
                }
            }
        }

        // Draw springs (shadow + main)
        for (int k = 0; k < spring_count; k++)
        {
            if (!S[k].active)
                continue;

            Point *p1 = &P[S[k].a];
            Point *p2 = &P[S[k].b];

            int x1 = (int)lroundf(p1->x);
            int y1 = (int)lroundf(p1->y);
            int x2 = (int)lroundf(p2->x);
            int y2 = (int)lroundf(p2->y);

            // Shadow
            SDL_SetRenderDrawColor(ren, 50, 0, 150, 255);
            draw_line_thick(ren, x1 + 4, y1 + 4, x2 + 4, y2 + 4, 2);

            // Main line
            SDL_SetRenderDrawColor(ren, 200, 100, 255, 255);
            SDL_RenderDrawLine(ren, x1, y1, x2, y2);
        }

        SDL_RenderPresent(ren);
    }

    free(P);
    free(S);
    SDL_DestroyRenderer(ren);
    SDL_DestroyWindow(win);
    SDL_Quit();
    return 0;
}