#import <Cocoa/Cocoa.h>
#import <SpriteKit/SpriteKit.h>

static const int NX = 35;
static const int NY = 25;
static const CGFloat SPACING = 25.0;

static inline CGFloat hypot2(CGFloat dx, CGFloat dy) {
    return (CGFloat)sqrt(dx*dx + dy*dy);
}

@interface SMPoint : NSObject
@property (nonatomic) CGFloat x;
@property (nonatomic) CGFloat y;
@property (nonatomic) CGFloat px;
@property (nonatomic) CGFloat py;
@property (nonatomic) BOOL pinned;
@end

@implementation SMPoint
@end

@interface SMSpring : NSObject
@property (nonatomic) NSInteger a;
@property (nonatomic) NSInteger b;
@property (nonatomic) CGFloat rest;
@property (nonatomic) BOOL active;
@end

@implementation SMSpring
@end

@interface SpringScene : SKScene
@end

@implementation SpringScene {
    NSMutableArray<SMPoint *> *_points;
    NSMutableArray<SMSpring *> *_springs;

    CGFloat _mouseX;
    CGFloat _mouseY;
    BOOL _leftDown;
    BOOL _rightDown;

    BOOL _pausedSim;

    SKShapeNode *_shadowNode;
    SKShapeNode *_mainNode;
}

- (instancetype)initWithSize:(CGSize)size {
    self = [super initWithSize:size];
    if (self) {
        _points = [NSMutableArray array];
        _springs = [NSMutableArray array];
        _mouseX = 0; _mouseY = 0;
        _leftDown = NO; _rightDown = NO;
        _pausedSim = NO;

        self.scaleMode = SKSceneScaleModeResizeFill;
        self.backgroundColor = [SKColor colorWithCalibratedRed:10.0/255.0 green:0 blue:10.0/255.0 alpha:1.0];

        _shadowNode = [SKShapeNode node];
        _shadowNode.strokeColor = [SKColor colorWithCalibratedRed:50.0/255.0 green:0 blue:150.0/255.0 alpha:1.0];
        _shadowNode.lineWidth = 2.0;
        _shadowNode.lineCap = kCGLineCapRound;

        _mainNode = [SKShapeNode node];
        _mainNode.strokeColor = [SKColor colorWithCalibratedRed:200.0/255.0 green:100.0/255.0 blue:255.0/255.0 alpha:1.0];
        _mainNode.lineWidth = 1.0;
        _mainNode.lineCap = kCGLineCapRound;

        [self addChild:_shadowNode];
        [self addChild:_mainNode];

        [self resetMesh];
    }
    return self;
}

- (BOOL)acceptsFirstResponder { return YES; }

- (void)didMoveToView:(SKView *)view {
    [super didMoveToView:view];
    // Para que reciba mouse move sin click
    view.window.acceptsMouseMovedEvents = YES;
}

- (void)resetMesh {
    [_points removeAllObjects];
    [_springs removeAllObjects];

    CGFloat offsetX = self.size.width / 4.0;
    CGFloat offsetY = 50.0;

    // OJO: invertimos Y al crear la malla para que "0,0" visual sea arriba-izq como en tus otras versiones
    for (int y = 0; y < NY; y++) {
        for (int x = 0; x < NX; x++) {
            CGFloat px = (CGFloat)x * SPACING + offsetX;
            CGFloat py = self.size.height - ((CGFloat)y * SPACING + offsetY);

            SMPoint *p = [SMPoint new];
            p.x = px; p.y = py; p.px = px; p.py = py;
            p.pinned = (y == 0);

            [_points addObject:p];
        }
    }

    // Springs horizontales
    for (int y = 0; y < NY; y++) {
        for (int x = 0; x < NX - 1; x++) {
            NSInteger i = y * NX + x;
            SMSpring *s = [SMSpring new];
            s.a = i;
            s.b = i + 1;
            s.rest = SPACING;
            s.active = YES;
            [_springs addObject:s];
        }
    }

    // Springs verticales
    for (int y = 0; y < NY - 1; y++) {
        for (int x = 0; x < NX; x++) {
            NSInteger i = y * NX + x;
            SMSpring *s = [SMSpring new];
            s.a = i;
            s.b = i + NX;
            s.rest = SPACING;
            s.active = YES;
            [_springs addObject:s];
        }
    }
}

- (void)update:(NSTimeInterval)currentTime {
    (void)currentTime;

    if (!_pausedSim) {
        // Verlet + gravedad (hacia abajo visual) => NEGATIVA porque nuestro "Y" crece hacia arriba en coords SK
        for (SMPoint *p in _points) {
            if (p.pinned) continue;

            if (_leftDown) {
                CGFloat dx = p.x - _mouseX;
                CGFloat dy = p.y - _mouseY;
                if (hypot2(dx, dy) < 40.0) {
                    p.x = _mouseX;
                    p.y = _mouseY;
                }
            }

            CGFloat vx = (p.x - p.px) * 0.98;
            CGFloat vy = (p.y - p.py) * 0.98;

            p.px = p.x;
            p.py = p.y;

            p.x += vx;
            p.y += vy - 0.3; // <- gravedad hacia abajo visual
        }

        // Constraints
        for (int iter = 0; iter < 5; iter++) {
            for (SMSpring *s in _springs) {
                if (!s.active) continue;

                SMPoint *p1 = _points[(NSUInteger)s.a];
                SMPoint *p2 = _points[(NSUInteger)s.b];

                CGFloat dx = p2.x - p1.x;
                CGFloat dy = p2.y - p1.y;
                CGFloat d = hypot2(dx, dy);
                if (d < 0.1) d = 0.1;

                CGFloat midx = (p1.x + p2.x) * 0.5;
                CGFloat midy = (p1.y + p2.y) * 0.5;

                if (d > 120.0 || (_rightDown && hypot2(midx - _mouseX, midy - _mouseY) < 20.0)) {
                    s.active = NO;
                    continue;
                }

                CGFloat f = (s.rest - d) / d * 0.5;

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

    [self redraw];
}

- (void)redraw {
    CGMutablePathRef shadow = CGPathCreateMutable();
    CGMutablePathRef main = CGPathCreateMutable();

    for (SMSpring *s in _springs) {
        if (!s.active) continue;
        SMPoint *p1 = _points[(NSUInteger)s.a];
        SMPoint *p2 = _points[(NSUInteger)s.b];

        CGPathMoveToPoint(shadow, NULL, p1.x + 4.0, p1.y + 4.0);
        CGPathAddLineToPoint(shadow, NULL, p2.x + 4.0, p2.y + 4.0);

        CGPathMoveToPoint(main, NULL, p1.x, p1.y);
        CGPathAddLineToPoint(main, NULL, p2.x, p2.y);
    }

    _shadowNode.path = shadow;
    _mainNode.path = main;

    CGPathRelease(shadow);
    CGPathRelease(main);
}

#pragma mark - Mouse

- (void)mouseMoved:(NSEvent *)event {
    CGPoint p = [self convertPointFromView:event.locationInWindow];
    _mouseX = p.x;
    _mouseY = p.y;
}

- (void)mouseDragged:(NSEvent *)event {
    CGPoint p = [self convertPointFromView:event.locationInWindow];
    _mouseX = p.x;
    _mouseY = p.y;
}

- (void)mouseDown:(NSEvent *)event {
    (void)event;
    _leftDown = YES;
}

- (void)mouseUp:(NSEvent *)event {
    (void)event;
    _leftDown = NO;
}

- (void)rightMouseDown:(NSEvent *)event {
    (void)event;
    _rightDown = YES;
}

- (void)rightMouseUp:(NSEvent *)event {
    (void)event;
    _rightDown = NO;
}

#pragma mark - Keyboard

- (void)keyDown:(NSEvent *)event {
    // ESC
    if (event.keyCode == 53) {
        [NSApp terminate:nil];
        return;
    }

    NSString *c = event.charactersIgnoringModifiers.lowercaseString ?: @"";
    if ([c isEqualToString:@" "]) {
        _pausedSim = !_pausedSim;
        return;
    }
    if ([c isEqualToString:@"r"]) {
        [self resetMesh];
        return;
    }

    [super keyDown:event];
}

@end

@interface AppDelegate : NSObject <NSApplicationDelegate, NSWindowDelegate>
@end

@implementation AppDelegate {
    NSWindow *_window;
    SKView *_skView;
    id _localKeyMonitor;
}

- (void)applicationDidFinishLaunching:(NSNotification *)notification {
    (void)notification;

    _window = [[NSWindow alloc] initWithContentRect:NSMakeRect(0, 0, 1280, 720) styleMask:(NSWindowStyleMaskTitled | NSWindowStyleMaskClosable |NSWindowStyleMaskMiniaturizable | NSWindowStyleMaskResizable) backing:NSBackingStoreBuffered defer:NO];
    _window.title = @"SpringMesh (Objective-C)";
    [_window center];
    [_window makeKeyAndOrderFront:nil];
    _window.delegate = self;
    _window.acceptsMouseMovedEvents = YES;

    _skView = [[SKView alloc] initWithFrame:_window.contentView.bounds];
    _skView.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
    [_window.contentView addSubview:_skView];

    SpringScene *scene = [[SpringScene alloc] initWithSize:_skView.bounds.size];
    [_skView presentScene:scene];

    // Asegurar foco al scene para teclado
    [_window makeFirstResponder:scene];
    [NSApp activateIgnoringOtherApps:YES];

    // Monitor local para ESC / Cmd+Q / Cmd+W aunque el foco cambie
    __weak typeof(self) weakSelf = self;
    _localKeyMonitor = [NSEvent addLocalMonitorForEventsMatchingMask:NSEventMaskKeyDown handler:^NSEvent * _Nullable(NSEvent * _Nonnull e) {
        (void)weakSelf;
        if (e.keyCode == 53) { [NSApp terminate:nil]; return nil; }

        if ((e.modifierFlags & NSEventModifierFlagCommand) == NSEventModifierFlagCommand) {
            NSString *c = e.charactersIgnoringModifiers.lowercaseString ?: @"";
            if ([c isEqualToString:@"q"] || [c isEqualToString:@"w"]) {
                [NSApp terminate:nil];
                return nil;
            }
        }
        return e;
    }];
}

- (void)windowWillClose:(NSNotification *)notification {
    (void)notification;
    [NSApp terminate:nil];
}

- (void)applicationWillTerminate:(NSNotification *)notification {
    (void)notification;
    if (_localKeyMonitor) {
        [NSEvent removeMonitor:_localKeyMonitor];
        _localKeyMonitor = nil;
    }
}

@end

int main(int argc, const char * argv[]) {
    @autoreleasepool {
        NSApplication *app = [NSApplication sharedApplication];
        AppDelegate *delegate = [AppDelegate new];
        app.delegate = delegate;

        [app setActivationPolicy:NSApplicationActivationPolicyRegular];
        [app activateIgnoringOtherApps:YES];
        [app run];
    }
    return 0;
}