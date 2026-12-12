#pragma once
#include "Cues.h"

#include <algorithm>
#include <array>
#include <cmath>
#include <numbers>
#include <random>
#include <span>
#include <vector>

namespace sound {
constexpr double tau = 2 * std::numbers::pi;

struct Stereo {
    double l = 0, r = 0;

    Stereo operator*(double k) const { return {k * l, k * r}; }

    Stereo operator+(Stereo v) const { return {l + v.l, r + v.r}; }
};

inline double freq(double pitch) {
    return 440 * std::exp2((pitch - 69) / 12);
}

inline double ramp(double v) {
    v = std::clamp(v, 0., 1.);
    return v * v * (3. - 2. * v);
}

inline double gate(double t, double duration, double a, double r) {
    return ramp(t / a) * ramp((duration - t) / r);
}

inline Stereo pan(double v, double p) {
    return {v * std::sqrt((1. - p) * .5), v * std::sqrt((1. + p) * .5)};
}

using Voicing = std::array<int, 5>;

struct Filter {
    double v = 0;

    double low(double x, double f) {
        double a = (tau / hz) * f;
        return v += (x - v) * a / (1. + a);
    }

    double high(double x, double f) { return x - low(x, f); }
};

class Score final {
    std::vector<Stereo> dry = std::vector<Stereo>(sampleCount);
    std::vector<Stereo> send = std::vector<Stereo>(sampleCount);
    std::mt19937 random{0x41535452};

    double random01() { return std::generate_canonical<double, 32>(random); }

    double white() { return 2 * random01() - 1; }

    // Arrangement
    void opening();
    void demonstration();
    void listening(const char* tracePath);
    void mechanical();
    void finale();
    static void write(const char* path, std::span<const float> audio);

    template <class Instrument>
    void track(double start, double duration, double vol, double placement, double wet,
               Instrument sample) {
        Stereo gain = pan(vol, placement);
        int at = std::lround(start * hz);
        int n = std::min(sampleCount - at, int(hz * duration));
        for (int i = 0; i < n; i++) {
            Stereo x = gain * sample(i / double(hz));
            if (i + at < 0)
                continue;
            dry[i + at] = dry[i + at] + x;
            send[i + at] = send[i + at] + x * wet;
        }
    }

    // Instruments and mix
    void piano(double start, double key, double vol, double side = 0, double life = 2.18,
               double wet = .36);
    void bell(double at, int key, double vol, double side, double life = 2.2);
    void bass(double at, int key, double vol, double life = 2.4);
    void strings(double at, int key, double vol, double life, double swell, double release,
                 double position, double brightness);
    void orchestra(double at, Voicing chord, double v, double span, double attack, double tail,
                   double color = .76);
    void air(double start, double duration, double level, double bottom, double top, double attack,
             double release, double wet = .16);
    void plop(double start, double f, double vol, double pos, double span = .093);
    void shower(double at, double span, double v, int count);
    void typeKey(double at, double v, double side);
    void impact(double at, double v, double pitch = 46.25, double len = .78);
    void transition(double at, double v, double width = 1.15);
    void splash(double at);
    void drums(double at, double level);
    void space();
    void master(const char* mixPath);
    void tine(double at, int key, double level, double pos, double life);
    void sweep(double at, double end, int tonic, double level);

  public:
    void compose(const char* mixPath, const char* tracePath);
};
} // namespace sound
