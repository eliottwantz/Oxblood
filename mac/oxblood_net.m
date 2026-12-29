#import <Foundation/Foundation.h>
#include "oxblood_net.h"

// How long a token is trusted once you've been away.
static const NSTimeInterval DOUBT_S = 60;

@interface OxReply : NSObject
@property uint32_t status;
@property NSData *body;
@property NSString *link;
@end
@implementation OxReply
@end

// Follows redirects, and keeps the token from following them to anyone else.
@interface OxNet : NSObject <NSURLSessionTaskDelegate>
@property (atomic, copy) NSString *token;
@property (atomic) NSTimeInterval since;
@property (atomic) BOOL doubted;
@property NSURLSession *session;
@end

static BOOL is_web(NSURL *u) { return [u.scheme.lowercaseString isEqualToString:@"https"]; }

// Logs and pictures live on other servers, whose addresses let you in by themselves.
static BOOL takes_token(NSURL *u) {
    NSString *host = u.host.lowercaseString;
    return is_web(u) && (!u.port || u.port.intValue == 443) && ([host isEqualToString:@"api.github.com"] || [host isEqualToString:@"github.com"]);
}

@implementation OxNet
+ (OxNet *)shared {
    static OxNet *net;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        net = [OxNet new];
        // Ephemeral: no cookies, passwords or answers reach the disk.
        NSURLSessionConfiguration *c = NSURLSessionConfiguration.ephemeralSessionConfiguration;
        c.URLCache = nil;
        c.HTTPCookieStorage = nil;
        c.URLCredentialStorage = nil;
        c.timeoutIntervalForRequest = 30;
        c.timeoutIntervalForResource = 60;
        c.HTTPAdditionalHeaders = @{@"User-Agent": @"Oxblood"};
        net.session = [NSURLSession sessionWithConfiguration:c delegate:net delegateQueue:nil];
    });
    return net;
}

- (void)URLSession:(NSURLSession *)s task:(NSURLSessionTask *)task willPerformHTTPRedirection:(NSHTTPURLResponse *)r newRequest:(NSURLRequest *)next completionHandler:(void (^)(NSURLRequest *))go {
    if (!is_web(next.URL)) { go(nil); return; }
    NSMutableURLRequest *to = [next mutableCopy];
    NSString *signedAs = [task.originalRequest valueForHTTPHeaderField:@"Authorization"];
    [to setValue:takes_token(next.URL) ? signedAs : nil forHTTPHeaderField:@"Authorization"];
    go(to);
}
@end

uint32_t ox_has_token(void) {
    OxNet *net = OxNet.shared;
    return net.token.length > 0 && !net.doubted;
}

void ox_set_token(const uint8_t *token, size_t n) {
    @autoreleasepool {
        OxNet *net = OxNet.shared;
        net.token = n > 0 ? [[NSString alloc] initWithBytes:token length:n encoding:NSUTF8StringEncoding] : nil;
        net.since = NSProcessInfo.processInfo.systemUptime;
        net.doubted = NO;
    }
}

void ox_doubt_token(void) {
    OxNet *net = OxNet.shared;
    if (NSProcessInfo.processInfo.systemUptime - net.since > DOUBT_S) net.doubted = YES;
}

static NSString *text_of(const uint8_t *p, size_t n) {
    return [[NSString alloc] initWithBytes:p length:n encoding:NSUTF8StringEncoding] ?: @"";
}

uint64_t ox_send(const uint8_t *url, size_t url_n, const uint8_t *accept, size_t accept_n, const uint8_t *body, size_t body_n, uint32_t is_signed) {
    @autoreleasepool {
        OxReply *reply = [OxReply new];
        NSURL *to = [NSURL URLWithString:text_of(url, url_n)];
        OxNet *net = OxNet.shared;
        NSString *token = is_signed ? net.token : nil;
        if (to && is_web(to) && (token || !is_signed)) {
            NSMutableURLRequest *r = [NSMutableURLRequest requestWithURL:to];
            [r setValue:accept_n > 0 ? text_of(accept, accept_n) : @"*/*" forHTTPHeaderField:@"Accept"];
            if (token && takes_token(to)) [r setValue:[@"Bearer " stringByAppendingString:token] forHTTPHeaderField:@"Authorization"];
            if ([to.host isEqualToString:@"api.github.com"]) [r setValue:@"2022-11-28" forHTTPHeaderField:@"X-GitHub-Api-Version"];
            if (body_n > 0) {
                r.HTTPMethod = @"POST";
                r.HTTPBody = [NSData dataWithBytes:body length:body_n];
                [r setValue:@"application/json" forHTTPHeaderField:@"Content-Type"];
            }
            dispatch_semaphore_t here = dispatch_semaphore_create(0);
            [[net.session dataTaskWithRequest:r completionHandler:^(NSData *data, NSURLResponse *answer, NSError *e) {
                if (e) {
                    reply.status = e.code == NSURLErrorTimedOut ? 1 : 0;
                } else {
                    NSHTTPURLResponse *http = (NSHTTPURLResponse *)answer;
                    reply.status = (uint32_t)http.statusCode;
                    reply.body = data;
                    reply.link = [http valueForHTTPHeaderField:@"Link"];
                }
                dispatch_semaphore_signal(here);
            }] resume];
            dispatch_semaphore_wait(here, DISPATCH_TIME_FOREVER);
        }
        return (uint64_t)CFBridgingRetain(reply);
    }
}

static OxReply *reply_of(uint64_t reply) { return (__bridge OxReply *)(void *)reply; }

uint32_t ox_status(uint64_t reply) { return reply_of(reply).status; }
size_t ox_size(uint64_t reply) { return reply_of(reply).body.length; }

void ox_read(uint64_t reply, uint8_t *out, size_t cap) {
    @autoreleasepool {
        NSData *d = reply_of(reply).body;
        if (d.length > 0) [d getBytes:out length:MIN(cap, d.length)];
    }
}

size_t ox_link(uint64_t reply, uint8_t *out, size_t cap) {
    @autoreleasepool {
        NSData *d = [reply_of(reply).link dataUsingEncoding:NSUTF8StringEncoding];
        if (!d || d.length > cap) return 0;
        memcpy(out, d.bytes, d.length);
        return d.length;
    }
}

void ox_done(uint64_t reply) { CFRelease((void *)reply); }
