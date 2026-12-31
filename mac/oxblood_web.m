// The preview of an HTML artifact: a web view in the window, between what Blood draws and its overlays, so menus and
// panels stay above it. The page is someone else's code. It has no cookies and no address of its own, can't go to
// another page, open windows, download or use the camera, and a link leads somewhere only when you follow it: to its
// page in Oxblood, or else to your browser.
#import <AppKit/AppKit.h>
#import <WebKit/WebKit.h>
#include "oxblood_mac.h"

/// The link you followed last, until it's taken.
static NSData *g_followed;

@interface OxWeb : WKWebView <WKNavigationDelegate, WKUIDelegate>
@property (nonatomic) uint64_t run;
/// Its own text was let in, which is the one time it may load.
@property (nonatomic) BOOL loaded;
/// When you last clicked or typed in it.
@property (nonatomic) NSTimeInterval touched;
@end

@implementation OxWeb
- (void)mouseDown:(NSEvent *)e { self.touched = NSProcessInfo.processInfo.systemUptime; [super mouseDown:e]; }
- (void)mouseUp:(NSEvent *)e { self.touched = NSProcessInfo.processInfo.systemUptime; [super mouseUp:e]; }
- (void)keyDown:(NSEvent *)e { self.touched = NSProcessInfo.processInfo.systemUptime; [super keyDown:e]; }

- (void)webView:(WKWebView *)view decidePolicyForNavigationAction:(WKNavigationAction *)a decisionHandler:(void (^)(WKNavigationActionPolicy))decide {
    NSURL *to = a.request.URL;
    if (a.shouldPerformDownload) { decide(WKNavigationActionPolicyCancel); return; }
    // A frame in the page. GitHub lets those load too.
    if (a.targetFrame && !a.targetFrame.mainFrame) { decide(WKNavigationActionPolicyAllow); return; }
    bool own = [to.scheme isEqualToString:@"about"] && a.targetFrame;
    // A link to another part of it. NSURL finds no fragment in one of these.
    bool within = [to.absoluteString hasPrefix:@"about:blank#"];
    if (own && (!self.loaded || within)) { self.loaded = YES; decide(WKNavigationActionPolicyAllow); return; }
    decide(WKNavigationActionPolicyCancel);
    // A script can click links too, so only the first one right after you did something counts.
    bool yours = a.navigationType == WKNavigationTypeLinkActivated && NSProcessInfo.processInfo.systemUptime - self.touched < 1.0;
    if (!yours || !([to.scheme isEqualToString:@"https"] || [to.scheme isEqualToString:@"http"])) return;
    self.touched = 0;
    g_followed = [to.absoluteString dataUsingEncoding:NSUTF8StringEncoding];
    ox_poke();
}

- (void)webView:(WKWebView *)view decidePolicyForNavigationResponse:(WKNavigationResponse *)r decisionHandler:(void (^)(WKNavigationResponsePolicy))decide {
    decide(r.canShowMIMEType ? WKNavigationResponsePolicyAllow : WKNavigationResponsePolicyCancel);
}

- (WKWebView *)webView:(WKWebView *)view createWebViewWithConfiguration:(WKWebViewConfiguration *)c forNavigationAction:(WKNavigationAction *)a windowFeatures:(WKWindowFeatures *)f { return nil; }

- (void)webView:(WKWebView *)view requestMediaCapturePermissionForOrigin:(WKSecurityOrigin *)o initiatedByFrame:(WKFrameInfo *)f type:(WKMediaCaptureType)t decisionHandler:(void (^)(WKPermissionDecision))decide { decide(WKPermissionDecisionDeny); }
@end

static OxWeb *g_web;

// What Blood draws the window in. Its overlays are another view, which it keeps on top by itself.
static NSView *drawing(void) {
    Class ours = NSClassFromString(@"UiMetalView");
    for (NSWindow *w in NSApplication.sharedApplication.windows) {
        if ([w isKindOfClass:NSPanel.class]) continue;
        for (NSView *v in w.contentView.subviews) if (ours && [v isKindOfClass:ours]) return v;
    }
    return nil;
}

static uint32_t close_web(void) {
    if (!g_web) return 0;
    ox_leave_web();
    [g_web stopLoading];
    g_web.navigationDelegate = nil;
    g_web.UIDelegate = nil;
    [g_web removeFromSuperview];
    g_web = nil;
    return 1;
}

uint32_t ox_web(uint64_t run, const uint8_t *html, size_t n, float x, float y, float w, float h) {
    NSView *under = run && w >= 1 && h >= 1 ? drawing() : nil;
    if (!under) return close_web();
    uint32_t changed = 0;
    if (g_web && g_web.run != run) changed = close_web();
    NSRect at = [under.superview convertRect:NSMakeRect(x, y, w, h) fromView:under];
    if (g_web) {
        if (!NSEqualRects(g_web.frame, at)) g_web.frame = at;
        return changed;
    }
    WKWebViewConfiguration *c = [WKWebViewConfiguration new];
    c.websiteDataStore = WKWebsiteDataStore.nonPersistentDataStore;
    c.preferences.javaScriptCanOpenWindowsAutomatically = NO;
    c.mediaTypesRequiringUserActionForPlayback = WKAudiovisualMediaTypeAll;
    g_web = [[OxWeb alloc] initWithFrame:at configuration:c];
    g_web.run = run;
    g_web.navigationDelegate = g_web;
    g_web.UIDelegate = g_web;
    g_web.allowsMagnification = YES;
    g_web.allowsLinkPreview = NO;
    g_web.wantsLayer = YES;
    g_web.layer.cornerRadius = 8;
    g_web.layer.masksToBounds = YES;
    [under.superview addSubview:g_web positioned:NSWindowAbove relativeTo:under];
    [g_web loadHTMLString:[[NSString alloc] initWithBytes:html length:n encoding:NSUTF8StringEncoding] ?: @"" baseURL:nil];
    return 1;
}

size_t ox_followed(uint8_t *out, size_t cap) {
    NSData *d = g_followed;
    g_followed = nil;
    // Part of a link would lead elsewhere.
    if (!d || d.length > cap) return 0;
    memcpy(out, d.bytes, d.length);
    return d.length;
}

void ox_leave_web(void) {
    NSWindow *w = g_web.window;
    NSView *has = [w.firstResponder isKindOfClass:NSView.class] ? (NSView *)w.firstResponder : nil;
    if (has && [has isDescendantOf:g_web]) [w makeFirstResponder:drawing()];
}
