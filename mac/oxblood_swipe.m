// Two fingers sideways on the trackpad, or one on a Magic Mouse, go back and forward, like in Safari. Only if "Swipe between
// pages" is set to scrolling in System Settings. Set to three fingers, macOS sends a swipe of its own.
#include "oxblood_mac.h"
#import <AppKit/AppKit.h>
#import <WebKit/WebKit.h>
#include <objc/runtime.h>

/// How far the fingers go for a page, in points.
static const double FAR = 120;
/// Before this much, it isn't clear yet which way they go.
static const double CLEAR = 6;
/// A flick needs only this much, if it's this fast when it ends, in points per second.
static const double FLICK = 30, FAST = 500;

static bool g_back, g_ahead;
static enum { Idle, Unclear, Ours, Theirs } g_state;
static double g_x, g_y, g_speed;
static NSTimeInterval g_at;
/// The glide after one of ours is still coming.
static bool g_glides;
static int32_t g_went;

static void went(bool back) {
    if (back ? !g_back : !g_ahead) return;
    g_went = back ? 1 : -1;
    ox_poke();
}

// A page of someone else's may have something to scroll sideways.
static bool over_web(NSEvent *e) {
    NSView *root = e.window.contentView;
    NSView *at = [root hitTest:[root.superview convertPoint:e.locationInWindow fromView:nil]];
    for (; at; at = at.superview) if ([at isKindOfClass:WKWebView.class]) return true;
    return false;
}

/// Whether the window shouldn't get it.
static bool scrolled(NSEvent *e) {
    if (e.momentumPhase != NSEventPhaseNone) return g_glides;
    if (e.phase & (NSEventPhaseMayBegin | NSEventPhaseBegan)) {
        bool on = NSEvent.isSwipeTrackingFromScrollEventsEnabled && (g_back || g_ahead) && e.window.attachedSheet == nil;
        bool held = e.modifierFlags & (NSEventModifierFlagCommand | NSEventModifierFlagControl | NSEventModifierFlagOption | NSEventModifierFlagShift);
        g_state = on && !held && !over_web(e) ? Unclear : Theirs;
        g_x = g_y = g_speed = 0;
        g_at = e.timestamp;
        g_glides = false;
    }
    if (g_state == Idle || g_state == Theirs) return false;
    double dx = e.scrollingDeltaX, passed = e.timestamp - g_at;
    g_x += dx;
    g_y += e.scrollingDeltaY;
    if (e.phase & NSEventPhaseChanged && passed > 0) { g_speed = g_speed * 0.5 + dx / passed * 0.5; g_at = e.timestamp; }
    if (g_state == Unclear) {
        if (fabs(g_x) + fabs(g_y) >= CLEAR) {
            g_state = fabs(g_x) > 2 * fabs(g_y) && (g_x > 0 ? g_back : g_ahead) ? Ours : Theirs;
            g_glides = g_state == Ours;
        }
        if (g_state != Ours) {
            if (e.phase & (NSEventPhaseEnded | NSEventPhaseCancelled)) g_state = Idle;
            return false;
        }
    }
    // No further than what there is, so that turning around shows right away.
    g_x = fmax(g_ahead ? -FAR * 1.2 : 0, fmin(g_back ? FAR * 1.2 : 0, g_x));
    if (e.phase & (NSEventPhaseEnded | NSEventPhaseCancelled)) {
        // Fingers that stopped before they let go didn't flick.
        bool flick = e.timestamp - g_at < 0.1 && fabs(g_x) >= FLICK && fabs(g_speed) >= FAST && g_speed * g_x > 0;
        if (e.phase & NSEventPhaseEnded && (fabs(g_x) >= FAR || flick)) went(g_x > 0);
        g_state = Idle;
        g_x = 0;
    }
    ox_poke();
    return true;
}

static NSEvent *(*g_next)(id, SEL, NSEventMask, NSDate *, NSRunLoopMode, BOOL);

// Blood scrolls with what it takes from the queue and hands it to nobody else, so a monitor of AppKit's never sees it. This
// stands in for how it takes them.
static NSEvent *next(id app, SEL cmd, NSEventMask mask, NSDate *until, NSRunLoopMode mode, BOOL take) {
    for (;;) {
        NSEvent *e = g_next(app, cmd, mask, until, mode, take);
        if (!e || !take || (e.type != NSEventTypeScrollWheel && e.type != NSEventTypeSwipe)) return e;
        if (!e.window || [e.window isKindOfClass:NSPanel.class]) return e;
        if (e.type == NSEventTypeSwipe) { if (e.deltaX != 0) went(e.deltaX > 0); return e; }
        if (!scrolled(e)) return e;
        // One is enough to stop waiting.
        until = NSDate.distantPast;
    }
}

void ox_swipe_start(void) {
    if (g_next) return;
    Method m = class_getInstanceMethod(NSApplication.class, @selector(nextEventMatchingMask:untilDate:inMode:dequeue:));
    g_next = (void *)method_getImplementation(m);
    method_setImplementation(m, (IMP)next);
}

void ox_swipe_set(uint32_t back, uint32_t ahead) { g_back = back != 0; g_ahead = ahead != 0; }

float ox_swiping(void) { return g_state == Ours ? (float)(g_x / FAR) : 0; }

int32_t ox_swiped(void) {
    int32_t to = g_went;
    g_went = 0;
    return to;
}
