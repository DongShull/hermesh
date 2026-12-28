#pragma once

#include <algorithm>
#include <array>
#include <cstdint>
#include <cstring>
#include <vector>

// Parts.swift sends two columns of twelve macroblock-aligned tiles in a
// continuous H.264 stream. A picture only replaces the tiles in its mask.
struct ScreenParts {
    int width = 0, height = 0;
    std::vector<uint8_t> pixels;
    std::array<std::vector<uint8_t>, 8> pages;

    bool update(uint32_t mask, const uint8_t *src, int length, int w, int h, int stride, int slice) {
        if (!src || w <= 0 || h <= 0 || w > 8192 || h > 8192 || (w | h) & 1 ||
            w * h > 4096 * 2160 || stride < w || slice < h ||
            int64_t(stride) * (int64_t(slice) + h / 2) > length) return false;
        if (width != w || height != h) {
            width = w;
            height = h;
            pixels.assign(w * h * 3 / 2, 128);
            pages = {};
        }
        int mid = w * 8 / 15 & ~15;
        for (int i = 0; i < 24; ++i) {
            if (!(mask & (1u << i))) continue;
            int x = i % 2 ? mid : 0;
            int count = i % 2 ? w - mid : mid;
            int top = i / 2 * h / 12 & ~15;
            int end = i >= 22 ? h : ((i / 2 + 1) * h / 12 & ~15);
            for (int y = top; y < end; ++y)
                memcpy(pixels.data() + y * w + x, src + y * stride + x, count);
            for (int y = top / 2; y < end / 2; ++y)
                memcpy(pixels.data() + (h + y) * w + x, src + (slice + y) * stride + x, count);
        }
        return true;
    }

    bool page(uint8_t op, uint8_t id) {
        if (id >= pages.size() || pixels.empty()) return false;
        if (op == 's') pages[id] = pixels;
        else if (op == 'r' && !pages[id].empty()) pixels = pages[id];
        else return false;
        return true;
    }

    // Limited-range BT.709 NV12 to opaque RGBA for the XComponent window.
    void draw(uint8_t *dst, int stride) const {
        for (int y = 0; y < height; ++y) {
            const auto *uv = pixels.data() + (height + y / 2) * width;
            for (int x = 0; x < width; ++x) {
                int l = 298 * (pixels[y * width + x] - 16) + 128;
                int u = uv[x & ~1] - 128, v = uv[x | 1] - 128;
                dst[4*x] = std::clamp((l + 459*v) >> 8, 0, 255);
                dst[4*x+1] = std::clamp((l - 55*u - 136*v) >> 8, 0, 255);
                dst[4*x+2] = std::clamp((l + 541*u) >> 8, 0, 255);
                dst[4*x+3] = 255;
            }
            dst += stride;
        }
    }
};
