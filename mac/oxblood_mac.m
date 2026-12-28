#import <AppKit/AppKit.h>
#import <UserNotifications/UserNotifications.h>
#include <fcntl.h>
#include <stdatomic.h>
#include <unistd.h>
#include "oxblood_mac.h"

static int g_pipe[2] = {-1, -1};
static _Atomic uint32_t g_notes = 0;

static void tell(void) {
    if (g_pipe[1] >= 0) { ssize_t n = write(g_pipe[1], "!", 1); (void)n; }
}

@interface OxListener : NSObject <UNUserNotificationCenterDelegate>
@property (atomic, copy) NSString *clicked;
@end

static OxListener *g_listener = nil;

// Outside of an app bundle, asking for the center ends the program.
static UNUserNotificationCenter *center(void) {
    if (!NSBundle.mainBundle.bundleIdentifier || ![NSBundle.mainBundle.bundlePath hasSuffix:@".app"]) return nil;
    return UNUserNotificationCenter.currentNotificationCenter;
}

static void read_settings(void) {
    [center() getNotificationSettingsWithCompletionHandler:^(UNNotificationSettings *s) {
        uint32_t now = s.authorizationStatus == UNAuthorizationStatusNotDetermined ? 1 : s.authorizationStatus == UNAuthorizationStatusDenied ? 2 : 3;
        if (atomic_exchange(&g_notes, now) != now) tell();
    }];
}

@implementation OxListener
- (void)observeValueForKeyPath:(NSString *)path ofObject:(id)object change:(NSDictionary *)change context:(void *)context { tell(); }

// Back from System Settings, the answer may be another one.
- (void)cameForward:(NSNotification *)note { read_settings(); }

- (void)userNotificationCenter:(UNUserNotificationCenter *)c willPresentNotification:(UNNotification *)n withCompletionHandler:(void (^)(UNNotificationPresentationOptions))done {
    done(UNNotificationPresentationOptionBanner | UNNotificationPresentationOptionList | UNNotificationPresentationOptionSound);
}

- (void)userNotificationCenter:(UNUserNotificationCenter *)c didReceiveNotificationResponse:(UNNotificationResponse *)r withCompletionHandler:(void (^)(void))done {
    if ([r.actionIdentifier isEqualToString:UNNotificationDefaultActionIdentifier]) {
        self.clicked = r.notification.request.identifier;
        tell();
    }
    done();
}
@end

int32_t ox_start(void) {
    if (g_listener) return g_pipe[0];
    if (pipe(g_pipe) != 0) { g_pipe[0] = g_pipe[1] = -1; return -1; }
    for (int i = 0; i < 2; i++) {
        fcntl(g_pipe[i], F_SETFL, O_NONBLOCK);
        fcntl(g_pipe[i], F_SETFD, FD_CLOEXEC);
    }
    g_listener = [OxListener new];
    [NSApplication.sharedApplication addObserver:g_listener forKeyPath:@"effectiveAppearance" options:0 context:NULL];
    [NSNotificationCenter.defaultCenter addObserver:g_listener selector:@selector(cameForward:) name:NSApplicationDidBecomeActiveNotification object:nil];
    center().delegate = g_listener;
    read_settings();
    return g_pipe[0];
}

void ox_drain(void) {
    char junk[64];
    while (g_pipe[0] >= 0 && read(g_pipe[0], junk, sizeof junk) > 0) {}
}

uint32_t ox_mac_light(void) {
    NSAppearanceName n = [NSApplication.sharedApplication.effectiveAppearance bestMatchFromAppearancesWithNames:@[NSAppearanceNameAqua, NSAppearanceNameDarkAqua]];
    return [n isEqualToString:NSAppearanceNameAqua];
}

uint32_t ox_in_front(void) { return NSApplication.sharedApplication.isActive; }

uint32_t ox_notes(void) { return atomic_load(&g_notes); }

static NSString *text_of(const uint8_t *p, size_t n) {
    return [[NSString alloc] initWithBytes:p length:n encoding:NSUTF8StringEncoding] ?: @"";
}

void ox_note(const uint8_t *title, size_t title_n, const uint8_t *body, size_t body_n, const uint8_t *link, size_t link_n) {
    UNUserNotificationCenter *c = center();
    if (!c) return;
    UNMutableNotificationContent *note = [UNMutableNotificationContent new];
    note.title = text_of(title, title_n);
    note.body = text_of(body, body_n);
    note.sound = UNNotificationSound.defaultSound;
    UNNotificationRequest *r = [UNNotificationRequest requestWithIdentifier:text_of(link, link_n) content:note trigger:nil];
    [c requestAuthorizationWithOptions:UNAuthorizationOptionAlert | UNAuthorizationOptionSound completionHandler:^(BOOL ok, NSError *e) {
        read_settings();
        if (ok) [c addNotificationRequest:r withCompletionHandler:nil];
    }];
}

size_t ox_clicked(uint8_t *out, size_t cap) {
    NSString *s = g_listener.clicked;
    g_listener.clicked = nil;
    NSData *d = [s dataUsingEncoding:NSUTF8StringEncoding];
    if (!d || d.length > cap) return 0;
    memcpy(out, d.bytes, d.length);
    return d.length;
}
