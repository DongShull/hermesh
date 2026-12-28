// Run with c++ -std=c++17 tests/screen_parts_test.cpp -o /tmp/screen_parts_test && /tmp/screen_parts_test
#include "../entry/src/main/cpp/screen_parts.h"
#include <cassert>

int main() {
    constexpr int w = 480, h = 384, stride = 512, slice = 400;
    std::vector<uint8_t> frame(stride * (slice + h/2), 128);
    std::fill_n(frame.begin(), stride * slice, 16);
    ScreenParts parts;
    assert(!parts.page('r', 0));
    assert(!parts.update(1, frame.data(), 12, w, h, stride, slice));
    assert(!parts.update(1, frame.data(), frame.size(), w, h, w-1, slice));
    assert(parts.update(0xffffff, frame.data(), frame.size(), w, h, stride, slice));
    assert(parts.page('s', 7));
    assert(!parts.page('s', 8));
    std::fill_n(frame.begin(), stride * slice, 235);
    frame[stride * slice] = 129;
    assert(parts.update(1 | (1 << 23), frame.data(), frame.size(), w, h, stride, slice));
    for (int y = 0; y < h; ++y) {
        for (int x = 0; x < w; ++x) {
            bool white = (x < 256 && y < 32) || (x >= 256 && y >= h-32);
            assert(parts.pixels[y*w+x] == (white ? 235 : 16));
        }
    }
    assert(parts.pixels[w*h] == 129);
    std::vector<uint8_t> rgba(w*h*4);
    parts.draw(rgba.data(), w*4);
    assert(rgba.back() == 255 && rgba[rgba.size()-2] == 255);
    assert(parts.page('r', 7));
    parts.draw(rgba.data(), w*4);
    assert(rgba.back() == 255 && rgba[rgba.size()-2] == 0);
    assert(parts.update(1, frame.data(), frame.size(), 320, 192, stride, slice));
    assert(!parts.page('r', 7));
}
