# SpringMesh (Objective-C / SpriteKit)

Controles:
- Click izquierdo: arrastrar puntos
- Click derecho: cortar conexiones
- R: reset
- SPACE: pausar/reanudar
- ESC: salir
- ⌘Q / ⌘W: salir

Compilar y correr (macOS):
cd SpringMesh/objc
clang -fobjc-arc -framework Cocoa -framework SpriteKit -O2 main.m -o springmesh_objc
./springmesh_objc