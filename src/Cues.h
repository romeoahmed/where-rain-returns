// Shared by C++, Objective-C++ and Metal. Cues are expressed in seconds.
#ifdef __METAL_VERSION__
#define SCORE_CONST constant
using Time = float;
#else
#pragma once
#include <algorithm>
#include <array>
#define SCORE_CONST inline constexpr
using Time = double;
#endif

namespace cue {
SCORE_CONST Time splash = 4.8;
SCORE_CONST Time hello = 7.2;
SCORE_CONST Time listen = 12;
SCORE_CONST Time replay = 16.8;
SCORE_CONST Time rhythm = 21.6;
SCORE_CONST Time pitch = 26.4;
SCORE_CONST Time code = 31.2;
SCORE_CONST Time request = 36;
SCORE_CONST Time design = 38.4;
SCORE_CONST Time refine = 43.2;
SCORE_CONST Time recital = 48;
SCORE_CONST Time again = 52.8;
SCORE_CONST Time rise = 55.2;
SCORE_CONST Time macro = 57.6;
SCORE_CONST Time bloom = 60;
SCORE_CONST Time sea = 64.8;
SCORE_CONST Time title = 69.6;
SCORE_CONST Time end = 74.4;
SCORE_CONST Time beat = .6;
SCORE_CONST Time period = 8 * beat;
SCORE_CONST Time replayStart = 2.10;
SCORE_CONST Time replayRate = .25;

// These shots contain display-referred artwork, so both compositors skip bloom.
inline bool onPaper(Time t) {
    return (t >= rhythm && t < code) || (t >= design && t < refine);
}
} // namespace cue

struct Drop {
    float time;
    int key;
    float x, y;
};

// Two bars of D major. x and y give the position on the water.
SCORE_CONST int noteCount = 12;
SCORE_CONST Drop phrase[noteCount] = {{0.00, 62, .27, .64}, {.45, 69, .68, .36},  {.75, 74, .49, .78},
                                      {1.20, 76, .30, .29}, {1.50, 78, .80, .68}, {1.95, 73, .52, .46},
                                      {2.40, 66, .19, .60}, {2.70, 71, .68, .77}, {3.30, 74, .77, .26},
                                      {3.60, 81, .40, .38}, {4.05, 78, .56, .71}, {4.35, 76, .88, .49}};

SCORE_CONST int pairIndex = 6;
SCORE_CONST int tineCount = 20;
SCORE_CONST int lowestKey = 62;
SCORE_CONST Time pitchStep = .052;
SCORE_CONST float combCenter = (tineCount - 1) * .5f;
SCORE_CONST int highestKey = lowestKey + tineCount - 1;
SCORE_CONST Time contact = -.454;
SCORE_CONST Time pinRadius = .272;
#undef SCORE_CONST

#ifndef __METAL_VERSION__
inline constexpr int fps = 30;
inline constexpr int hz = 48000;
inline constexpr int frameCount = int(cue::end * fps + .5);
inline constexpr int sampleCount = frameCount * (hz / fps);
inline constexpr int ticksPerBar = int(4 * cue::beat * fps + .5);
inline constexpr int clipSamples = int(cue::period * hz);
inline constexpr int envelopeBins = 1920;
using Envelope = std::array<float, envelopeBins>;

static_assert(hz % fps == 0 && clipSamples % envelopeBins == 0);
static_assert(std::ranges::is_sorted(phrase, {}, &Drop::time));
static_assert(std::ranges::all_of(phrase, [](Drop d) {
    return d.key >= lowestKey && d.key <= highestKey && d.time >= 0 && d.time < cue::period;
}));
// Linear interpolation reads the next sample as well as the current one.
static_assert(cue::replayStart >= 0 && cue::replayRate > 0 &&
              cue::replayStart * hz + (clipSamples - 1) * cue::replayRate < clipSamples - 1);
#endif
