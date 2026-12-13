#ifndef MEGADRIVE_ZIPCART_H
#define MEGADRIVE_ZIPCART_H

#include <stdint.h>
#include <stdbool.h>
#include "libapi.h"

struct SvcFile;

// Pulls one cartridge image out of a .zip (store or deflate). *data is api->mem
// malloc; the caller frees it. why is a short reason on failure.
bool zip_extract_cart(const LibApi *api, struct SvcFile *f, uint64_t zsz, uint8_t **data, uint32_t *len, char *why, int whylen);

#endif
