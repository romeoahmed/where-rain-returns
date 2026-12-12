#ifndef __METAL_VERSION__
#pragma once
#include "Cues.h"

#include <algorithm>
#include <cmath>
#include <numbers>
#include <type_traits>
#endif

// Shared buffer layout. Keep scalar fields packed identically on the CPU and GPU.
struct Pin {
    float x, y, z, light;
};

struct Frame {
    int width, height;
    float t, weight;
    Pin pins[noteCount];
    float ringing[tineCount];
};

#ifndef __METAL_VERSION__
static_assert(std::is_trivially_copyable_v<Frame> &&
              sizeof(Frame) == 16 + noteCount * 16 + tineCount * 4);

// Schedule the entire mechanism once per exposure, never per fragment.
inline Frame makeFrame(int width, double time, float weight = 1.f) {
    Frame state{.width = width, .height = width / 2, .t = static_cast<float>(time), .weight = weight};
    if (time < cue::design || time >= cue::again)
        return state;
    constexpr double tau = 2 * std::numbers::pi;
    for (int i = 0; i < noteCount; ++i) {
        const auto& note = phrase[i];
        int tine = note.key - lowestKey;
        double age = std::fmod(time - cue::design - note.time + cue::period + 1e-6, cue::period);
        double angle = contact - tau * age / cue::period;
        auto& ring = state.ringing[tine];
        ring = std::max(ring, static_cast<float>(std::exp(-9 * age)));
        state.pins[i] = {float((tine - combCenter) * pitchStep), float(pinRadius * std::sin(angle)),
                         float(pinRadius * std::cos(angle)), float(std::exp(-12 * age))};
    }
    return state;
}
#endif
