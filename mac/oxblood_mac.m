#import <AppKit/AppKit.h>
#import <UserNotifications/UserNotifications.h>
#import <UniformTypeIdentifiers/UniformTypeIdentifiers.h>
#include <fcntl.h>
#include <objc/runtime.h>
#include <stdatomic.h>
#include <unistd.h>
#include "oxblood_mac.h"
#include "oxblood_net.h"

static int g_pipe[2] = {-1, -1};
static _Atomic uint32_t g_notes = 0;

static void tell(void) {
    if (g_pipe[1] >= 0) { ssize_t n = write(g_pipe[1], "!", 1); (void)n; }
}

@interface OxListener : NSObject <UNUserNotificationCenterDelegate>
@property (atomic, copy) NSString *clicked;
@end

static OxListener *g_listener = nil;
static bool g_wants_update = false;
static NSMutableArray<NSString *> *g_files = nil;

static NSArray<NSURL *> *files_on(NSPasteboard *board) {
    return [board readObjectsForClasses:@[NSURL.class] options:@{NSPasteboardURLReadingFileURLsOnlyKey: @YES}] ?: @[];
}

static void add_files(NSArray<NSURL *> *urls) {
    if (!g_files) g_files = [NSMutableArray new];
    for (NSURL *u in urls) if (u.path) [g_files addObject:u.path];
}

// AppKit asks a window's delegate about what's dragged over the window. Blood's delegate doesn't
// answer, so it borrows these two, which don't use `self`.
static NSDragOperation drag_over(id self, SEL cmd, id<NSDraggingInfo> drag) {
    return files_on(drag.draggingPasteboard).count > 0 ? NSDragOperationCopy : NSDragOperationNone;
}

static BOOL drag_drop(id self, SEL cmd, id<NSDraggingInfo> drag) {
    NSArray<NSURL *> *urls = files_on(drag.draggingPasteboard);
    if (urls.count == 0) return NO;
    add_files(urls);
    tell();
    return YES;
}

static void take_drops(NSWindow *w) {
    Class c = object_getClass(w.delegate);
    if (!c || [w isKindOfClass:NSPanel.class]) return;
    class_addMethod(c, @selector(draggingEntered:), (IMP)drag_over, "Q@:@");
    class_addMethod(c, @selector(performDragOperation:), (IMP)drag_drop, "B@:@");
    [w registerForDraggedTypes:@[NSPasteboardTypeFileURL]];
}

// Blood makes the menu bar with its window. Its first menu only has Hide and Quit, so these go above them.
static void add_menu_items(void) {
    static bool added = false;
    NSMenu *menu = NSApplication.sharedApplication.mainMenu.itemArray.firstObject.submenu;
    if (added || !menu) return;
    added = true;
    NSMenuItem *about = [[NSMenuItem alloc] initWithTitle:@"About Oxblood" action:@selector(showAbout:) keyEquivalent:@""];
    NSMenuItem *check = [[NSMenuItem alloc] initWithTitle:@"Check for Updates…" action:@selector(checkForUpdates:) keyEquivalent:@""];
    about.target = check.target = g_listener;
    [menu insertItem:about atIndex:0];
    [menu insertItem:check atIndex:1];
    [menu insertItem:NSMenuItem.separatorItem atIndex:2];
}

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

// Before the app has finished launching, so that the link it was opened with gets here too.
- (void)takeLinks:(NSNotification *)note {
    [NSAppleEventManager.sharedAppleEventManager setEventHandler:self andSelector:@selector(gotLink:reply:) forEventClass:kInternetEventClass andEventID:kAEGetURL];
}

- (void)gotLink:(NSAppleEventDescriptor *)event reply:(NSAppleEventDescriptor *)reply {
    self.clicked = [event paramDescriptorForKeyword:keyDirectObject].stringValue;
    tell();
}

- (void)gotKeyboard:(NSNotification *)note { take_drops(note.object); add_menu_items(); }

- (void)showAbout:(id)sender {
    NSString *version = [NSBundle.mainBundle objectForInfoDictionaryKey:@"CFBundleShortVersionString"];
    // `Version` is the build number in parentheses, which is the same one here.
    [NSApplication.sharedApplication orderFrontStandardAboutPanelWithOptions:@{
        NSAboutPanelOptionApplicationName: @"Oxblood",
        NSAboutPanelOptionApplicationVersion: version ?: @"in development",
        NSAboutPanelOptionVersion: @"",
    }];
}

- (void)checkForUpdates:(id)sender { g_wants_update = true; tell(); }

// Back from System Settings or a terminal, the answers may be other ones.
- (void)cameForward:(NSNotification *)note { read_settings(); ox_doubt_token(); }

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
    [NSNotificationCenter.defaultCenter addObserver:g_listener selector:@selector(gotKeyboard:) name:NSWindowDidBecomeMainNotification object:nil];
    [g_listener takeLinks:nil];
    [NSNotificationCenter.defaultCenter addObserver:g_listener selector:@selector(takeLinks:) name:NSApplicationWillFinishLaunchingNotification object:nil];
    center().delegate = g_listener;
    read_settings();
    return g_pipe[0];
}

void ox_drain(void) {
    char junk[64];
    while (g_pipe[0] >= 0 && read(g_pipe[0], junk, sizeof junk) > 0) {}
}

void ox_poke(void) { tell(); }

uint32_t ox_mac_light(void) {
    NSAppearanceName n = [NSApplication.sharedApplication.effectiveAppearance bestMatchFromAppearancesWithNames:@[NSAppearanceNameAqua, NSAppearanceNameDarkAqua]];
    return [n isEqualToString:NSAppearanceNameAqua];
}

uint32_t ox_in_front(void) { return NSApplication.sharedApplication.isActive; }

void ox_badge(uint32_t n) { NSApplication.sharedApplication.dockTile.badgeLabel = n ? [NSString stringWithFormat:@"%u", n] : nil; }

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

static size_t give(NSString *s, uint8_t *out, size_t cap) {
    NSData *d = [s dataUsingEncoding:NSUTF8StringEncoding];
    if (!d || d.length > cap) return 0;
    memcpy(out, d.bytes, d.length);
    return d.length;
}

size_t ox_clicked(uint8_t *out, size_t cap) {
    NSString *s = g_listener.clicked;
    g_listener.clicked = nil;
    return give(s, out, cap);
}

uint32_t ox_wants_update(void) {
    bool wants = g_wants_update;
    g_wants_update = false;
    return wants;
}

void ox_choose(void) {
    NSOpenPanel *panel = [NSOpenPanel openPanel];
    panel.allowsMultipleSelection = YES;
    panel.message = @"Choose images or videos to attach";
    panel.prompt = @"Attach";
    NSMutableArray<UTType *> *types = [NSMutableArray new];
    for (NSString *ext in @[@"png", @"jpg", @"gif", @"webp", @"svg", @"mp4", @"mov", @"webm"]) {
        UTType *t = [UTType typeWithFilenameExtension:ext];
        if (t) [types addObject:t];
    }
    panel.allowedContentTypes = types;
    void (^done)(NSModalResponse) = ^(NSModalResponse answer) {
        if (answer != NSModalResponseOK) return;
        add_files(panel.URLs);
        tell();
    };
    NSWindow *w = NSApplication.sharedApplication.mainWindow;
    if (w) [panel beginSheetModalForWindow:w completionHandler:done]; else [panel beginWithCompletionHandler:done];
}

uint32_t ox_paste(void) {
    NSPasteboard *board = NSPasteboard.generalPasteboard;
    NSArray<NSURL *> *urls = files_on(board);
    if (urls.count > 0) { add_files(urls); return 1; }
    // Text copied from a document can come with a picture of itself.
    if ([board availableTypeFromArray:@[NSPasteboardTypeString]]) return 0;
    NSData *png = [board dataForType:NSPasteboardTypePNG];
    if (!png) {
        NSData *tiff = [board dataForType:NSPasteboardTypeTIFF];
        png = tiff ? [[NSBitmapImageRep imageRepWithData:tiff] representationUsingType:NSBitmapImageFileTypePNG properties:@{}] : nil;
    }
    if (!png) return 0;
    // macOS clears this folder by itself.
    NSURL *dir = [[NSURL fileURLWithPath:NSTemporaryDirectory()] URLByAppendingPathComponent:NSUUID.UUID.UUIDString];
    NSURL *file = [dir URLByAppendingPathComponent:@"image.png"];
    if (![NSFileManager.defaultManager createDirectoryAtURL:dir withIntermediateDirectories:YES attributes:nil error:nil]) return 0;
    if (![png writeToURL:file atomically:YES]) return 0;
    add_files(@[file]);
    return 1;
}

size_t ox_file(uint8_t *out, size_t cap) {
    while (g_files.count > 0) {
        NSString *path = g_files.firstObject;
        [g_files removeObjectAtIndex:0];
        size_t n = give(path, out, cap);
        if (n > 0) return n;
    }
    return 0;
}
