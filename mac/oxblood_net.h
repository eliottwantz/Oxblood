// Requests to GitHub over connections that stay open. All of it can be called from any thread, and
// `ox_send` waits for the answer.
#pragma once
#include <stddef.h>
#include <stdint.h>

/// There's a token, and no reason to think that it's an old one.
uint32_t ox_has_token(void);
/// Keeps it in memory, and nowhere else. 0 bytes forgets it.
void ox_set_token(const uint8_t *token, size_t n);
/// You came back to the app, and may have changed accounts meanwhile.
void ox_doubt_token(void);

/// A GET, or a POST of `body`. One that `is_signed` is only sent when there's a token. The answer has to go back to `ox_done`.
uint64_t ox_send(const uint8_t *url, size_t url_n, const uint8_t *accept, size_t accept_n, const uint8_t *body, size_t body_n, uint32_t is_signed);
/// The HTTP status, 0 when no answer came, or 1 when it took too long.
uint32_t ox_status(uint64_t reply);
size_t ox_size(uint64_t reply);
void ox_read(uint64_t reply, uint8_t *out, size_t cap);
/// Its `Link` header, which names the next page.
size_t ox_link(uint64_t reply, uint8_t *out, size_t cap);
void ox_done(uint64_t reply);
