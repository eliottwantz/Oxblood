// What Oxblood asks of macOS that Blood's window library has no way to: notifications, files to
// attach, its part of the menu bar, and whether the Mac is set to light. Everything here is called from the main thread,
// except `ox_poke`.
#pragma once
#include <stddef.h>
#include <stdint.h>

/// Whether this is a packaged app, and no terminal shows its standard error.
uint32_t ox_needs_log(void);
/// Empties the file and has standard error go there, below a line with the versions of Oxblood and macOS.
void ox_keep_log(const uint8_t *path, size_t n);

/// Starts listening. The file this returns can be read whenever something below has news, or it's -1.
int32_t ox_start(void);
/// Empties that file, so that it waits for the next news.
void ox_drain(void);
/// Makes it readable, from any thread.
void ox_poke(void);

uint32_t ox_mac_light(void);
/// Oxblood is the app in front.
uint32_t ox_in_front(void);

/// Shows a number on the Dock icon, or none for 0.
void ox_badge(uint32_t n);

/// What macOS says about notifications: 0 it can't show any, 1 it hasn't asked yet, 2 off, 3 on.
uint32_t ox_notes(void);
/// Shows a notification, asking you first the first time. One with the same `link` is replaced.
void ox_note(const uint8_t *title, size_t title_n, const uint8_t *body, size_t body_n, const uint8_t *link, size_t link_n);
/// The link of the notification you clicked, or the oxblood:// one that was opened, or 0 bytes. Taking it forgets it.
size_t ox_clicked(uint8_t *out, size_t cap);

/// Fills the menus Go, Pull Request and Repository, as `State.write_bar` in `src/menus.blood` writes them.
void ox_menus(const uint8_t *text, size_t n);
/// The number of the item you chose in one of those, 9999 for "Settings…", or -1. Taking it forgets it.
int32_t ox_chosen(void);

/// Whether you chose "Check for Updates…" in the menu bar. Taking it forgets it.
uint32_t ox_wants_update(void);

/// Asks which images and videos to attach. The answer is news.
void ox_choose(void);
/// Takes the files on the clipboard, or saves the picture there as one. 0 when it holds neither, or text.
uint32_t ox_paste(void);
/// The next file you chose, pasted or dropped on the window, or 0 bytes. Taking it forgets it.
size_t ox_file(uint8_t *out, size_t cap);

/// How many times larger two fingers on the trackpad made what's under them, or 1. Taking it forgets it.
float ox_pinched(void);
/// Where in the window the last pinch was, in points from its top left.
float ox_pinch_x(void);
float ox_pinch_y(void);

/// Has two fingers sideways go back and forward. In `oxblood_swipe.m`.
void ox_swipe_start(void);
/// Whether there's a page to go back to, and one to go forward to.
void ox_swipe_set(uint32_t back, uint32_t ahead);
/// How far the fingers are, from 0 to 1 and a bit more, or below 0 on the way forward. From 1 on, letting go turns the page. News.
float ox_swiping(void);
/// 1 when they went back, -1 when they went forward, or 0. Taking it forgets it. News.
int32_t ox_swiped(void);

/// Has the preview of an artifact over these points of the window, counted from its top left. Another `run` than before
/// loads `html`, and 0 takes it away. 1 when a web view came or went. In `oxblood_web.m`.
uint32_t ox_web(uint64_t run, const uint8_t *html, size_t n, float x, float y, float w, float h);
/// The link you followed in it, or 0 bytes. Taking it forgets it. News.
size_t ox_followed(uint8_t *out, size_t cap);
/// Takes the keyboard from it, if it has it.
void ox_leave_web(void);

/// Starts Sparkle, if the app is packed with it. 1 when it's on, so this copy can update itself, 0 in a
/// development build, which has none, and 2 when it didn't start. In `oxblood_sparkle.m`.
uint32_t ox_updates_start(void);
/// Looks for an update, in Sparkle's window.
void ox_updates_look(void);
/// Whether it looks by itself, and whether a restart has to wait. One that waited goes on once it doesn't.
void ox_updates_set(uint32_t looks, uint32_t busy);
/// Whether you asked for a restart that has to wait. Taking it forgets it. News.
uint32_t ox_updates_wait(void);
