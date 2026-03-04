# SpringMesh

SpringMesh es un mini-proyecto de simulación de “tela” / malla elástica hecha con puntos + resortes (Verlet + constraints).
La idea del repo es tener la misma demo en varios lenguajes para comparar implementación, performance y APIs gráficas.

Controles (comunes)
- Click izquierdo: arrastrar puntos
- Click derecho: cortar conexiones (cerca del centro del resorte)
- R: reset de la malla (si aplica)
- SPACE: pausar/reanudar (si aplica)
- ESC: salir

Estructura
- python/  → Pygame
- c/       → C + SDL2
- cpp/     → C++ + SDL2
- java/    → Java (AWT/Swing + Canvas + BufferStrategy)
- web/     → HTML Canvas + JS
- swift/   → Swift + SpriteKit
- objc/    → Objective-C + SpriteKit

---

## Python (Pygame)

Ubicación: `python/`

Setup + run (macOS):
```bash
cd python
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
python main.py
```

---

## C (SDL2)

Ubicación: `c/`

Dependencia:
```bash
brew install sdl2
```

Build + run:
```bash
cd c
make clean
make
./springmesh
```

---

## C++ (SDL2)

Ubicación: `cpp/`

Dependencia:
```bash
brew install sdl2
```

Build + run:
```bash
cd cpp
make clean
make
./springmesh_cpp
```

---

## Java (un solo archivo)

Ubicación: `java/`

Build + run:
```bash
cd java
javac main.java
java main
```

Notas:
- Compila varios `.class` automáticamente (están en .gitignore).

---

## Web (Canvas)

Ubicación: `web/`

Run (servidor local):
```bash
cd web
python3 -m http.server 5173
```

Abrir:
- http://localhost:5173

---

## Swift (SpriteKit)

Ubicación: `swift/`

Build + run:
```bash
cd swift
swiftc main.swift -o springmesh_swift
./springmesh_swift
```

Salida segura:
- ESC / ⌘Q / ⌘W o cerrar ventana.

---

## Objective-C (SpriteKit)

Ubicación: `objc/`

Build + run:
```bash
cd objc
clang -fobjc-arc -framework Cocoa -framework SpriteKit -O2 main.m -o springmesh_objc
./springmesh_objc
```

Salida segura:
- ESC / ⌘Q / ⌘W o cerrar ventana.

---

## SpringMesh (PHP)

Ubicación: `php/`

Run (servidor local):
```bash
cd php
php -S localhost:5174
```

---

## SpringMesh (Rust / macroquad)

Ubicación: `rust/`

Build + run:
Build + run:
```bash
cd rust
cargo run --release
```

---

## Git

Recomendado: `.gitignore` en la raíz para ignorar binarios, `.venv`, `.class`, etc.

Si ya agregaste archivos generados antes del ignore:
```bash
git rm -r --cached .
git add .
git status
```

---

## Próximos pasos (ideas)
- Toggle de “dibujar puntos” y debug de constraints
- Parámetros configurables (NX, NY, gravedad, iteraciones)
- Persistir presets por versión (config.json)
- Versión con GPU (Metal/WebGL)
