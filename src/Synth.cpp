#include "Score.hpp"

#include <algorithm>
#include <array>
#include <cmath>
#include <numeric>
#include <utility>
#include <vector>

namespace sound {
// A slightly stretched string, with a felt attack and a second detuned course.
void Score::piano(double start, double key, double vol, double side, double life, double wet) {
    double f = freq(key);
    double shade = std::clamp((key - 48) / 36., 0., 1.);
    vol *= 1.03 - .17 * shade;
    Filter hammer;
    track(start, life, vol, side, wet, [&](double t) {
        double x = tau * f * t;
        double u = t / life;
        double env = gate(t, life, .005, .24 * life) * std::exp(-3.8 * u);
        double fundamental = .67 * std::sin(x) + .28 * std::sin(x * 1.0013 + .17);
        double struck = .43 * std::sin(2.00078 * x + .3) * std::exp(-4. * u) +
                        .21 * std::sin(3.0028 * x + .4) * std::exp(-5. * u) +
                        .088 * std::sin(4.008 * x + .9) * std::exp(-10. * u) +
                        .054 * std::sin(5.013 * x + .22) * std::exp(-14. * u);
        double action = .24 * hammer.low(white(), 3650) * std::exp(-100 * t);
        return (fundamental + struck + action) * env;
    });
}

// Air blown across glass. A short FM transient resolves to the notated pitch.
void Score::bell(double at, int key, double vol, double side, double life) {
    double f = freq(key);
    track(at, life, vol, side, .56, [&](double t) {
        double x = tau * f * t;
        double body = std::sin(x + .64 * std::sin(2.007 * x) * std::exp(-22 * t));
        double upper =
            .21 * std::sin(2.71 * x) * std::exp(-9 * t) + .21 * std::sin(4.02 * x) * std::exp(-16 * t);
        return gate(t, life, .002, .4) * (body + upper) * std::exp(-4.9 * t / life);
    });
}

void Score::bass(double at, int key, double vol, double life) {
    double f = freq(key);
    track(at, life, vol, 0, .074, [&](double t) {
        double a = tau * t * f + .41 * (1. - std::exp(-26 * t));
        double edge = .24 * std::sin(2. * a + .12) + .14 * std::sin(3. * a) + .072 * std::sin(4. * a);
        return gate(t, life, .051, .34) * (std::sin(a) + edge) * (.72 + .28 * std::exp(-4 * t));
    });
}

// A divisi section. Independent vibrato, bow position and gain per chair.
void Score::strings(double at, int key, double vol, double life, double swell, double release,
                    double position, double brightness) {
    for (int voice = 0; voice < 4; voice++) {
        double f = freq(key) * std::exp2((voice - 1.5) * .0034 + white() * .00145);
        double rate = 4.27 + .63 * white(), phase = tau * random01(), offset = tau * random01();
        double side = std::clamp(position + .21 * (voice - 1.5), -.97, .97);
        double onset = .058 * random01();
        track(at + onset, life, vol * .52, side, .49, [&](double t) {
            double env = gate(t, life, swell * (1. + .075 * voice), release) *
                         (.82 + .18 * std::cos(t * 3. + phase));
            double a = tau * f * t + phase + .00059 * f * std::sin(tau * rate * t + offset) +
                       .0031 * f * std::sin(1.53 * t + phase);
            double s = std::sin(a), c = std::cos(a);
            double h = 2. * s * c;
            double third = s * (3. - 4. * s * s), fourth = 2. * h * (2. * c * c - 1);
            double fifth = 2 * c * fourth - third, sixth = 2 * c * fifth - fourth;
            return env * (s + (.34 + .11 * std::cos(4.2 * t + offset)) * h +
                          brightness * (.28 * third + .165 * fourth + .12 * fifth + .083 * sixth));
        });
    }
}

void Score::orchestra(double at, Voicing chord, double v, double span, double attack, double tail,
                      double color) {
    constexpr std::array width{-.18, .33, -.47, .43, -.15};
    for (size_t i = 0; i < chord.size(); ++i)
        strings(at, chord[i], v * (1. - .092 * i), span, attack, tail, width[i], color);
}

// Filtered air, sprayed droplets and mechanical keystrokes.
void Score::air(double start, double duration, double level, double bottom, double top, double attack,
                double release, double wet) {
    for (int j = 0; j < 2; j++) {
        Filter a, b, c;
        track(start, duration, level, (j ? 1 : -1) * .87, wet, [&](double t) {
            double env = gate(t, duration, attack, release);
            double lfo = .92 + .08 * std::cos(1.7 * t + j);
            double y = a.low(white(), top * (.43 + .57 * env));
            return b.high(c.low(y, top), bottom) * env * lfo;
        });
    }
}

void Score::plop(double start, double f, double vol, double pos, double span) {
    Filter lp;
    track(start, span, vol, pos, .34, [&](double t) {
        double x = t / span;
        double sweep = tau * f * t * (1. + .29 * x);
        return (std::sin(sweep) + .24 * std::sin(sweep * 2.24) + .68 * lp.high(white(), 1600)) *
               std::exp(-6 * x) * gate(t, span, .0011, .018);
    });
}

void Score::shower(double at, double span, double v, int count) {
    air(at, span, v * .67, 480, 8400, .41, .55, .22);
    air(at, span, v * 1.54, 160, 1650, .45, .66, .19);
    for (int i = 0; i < count; i++) {
        double t = random01() * span, r = random01();
        plop(at + t, 570 + 3900 * random01(),
             v * (.06 + .58 * std::pow(r, 6)) * gate(t, span, .36, .46), .97 * white(),
             .008 + .054 * random01());
    }
}

void Score::typeKey(double at, double v, double side) {
    double f = 580 + 330 * random01();
    Filter lp, hp;
    track(at, .073, v, side, .17, [&](double t) {
        double a = t * f * tau;
        double b = std::sin(a) + .48 * std::sin(2.661 * a) + .26 * std::sin(4.77 * a);
        double key = hp.high(lp.low(white(), 8800), 800.);
        return ramp(t / .00086) * (.34 * b + 1.27 * key) * std::exp(-137. * t);
    });
    plop(at + .024, f * .53, v * .19, side, .037);
}

void Score::impact(double at, double v, double pitch, double len) {
    Filter drum;
    track(at, len, v, 0., .21, [&](double t) {
        double phase =
            tau * (pitch * t + 1.42 * (1. - std::exp(-59. * t)) + .34 * (1. - std::exp(-257 * t)));
        return (std::sin(phase) + .24 * std::sin(2. * phase) * std::exp(-17 * t) +
                .28 * drum.low(white(), 2100) * std::exp(-62 * t)) *
               std::exp(-5.1 * t / len) * gate(t, len, .0018, .1);
    });
}

void Score::transition(double at, double v, double width) {
    air(at - width, width + .61, v * 1.92, 138, 1030, width, .62, .33);
    air(at - width * .62, width * .62 + .48, v * .41, 1100, 8100, width * .62, .49, .39);
    for (int i = 0; i < 9; i++) {
        double speed = 110. + 137. * i + 26. * white();
        track(at - width, width + .32, v * (.055 - .004 * i), white() * .92, .45, [&](double t) {
            double x = t / width;
            return std::sin(tau * speed * t * (.5 + .34 * x)) * gate(t, width + .32, width, .32) *
                   ramp(x);
        });
    }
}

void Score::splash(double at) {
    impact(at, .61, 36.71, 1.85);
    air(at, .92, .49, 280, 2700, .037, .89, .43);
    air(at + .025, 1.51, .157, 1100, 10700, .14, 1.35, .48);
    for (int i = 0; i < 266; i++) {
        double t = std::pow(random01(), 1.63) * 1.4;
        plop(at + t, 245. + 2454. * random01(), (.012 + .083 * random01()) * std::exp(-t * 2.2),
             .96 * white(), .06 + .12 * random01());
    }
}

void Score::drums(double at, double level) {
    for (int i = 0; i < 16; i++) {
        double t = at + i * .15;
        if (i == 0 || i == 7 || i == 10)
            impact(t, level * (i == 0 ? .44 : .28), 52., .46);
        if (i == 4 || i == 12) {
            typeKey(t, .11 * level, .14);
            air(t, .22, .18 * level, 1400, 7400, .004, .21, .37);
            impact(t, .117 * level, 166., .16);
        }
        if (i % 2 == 0 || i == 11 || i == 15)
            air(t, .078, level * (i % 4 == 2 ? .066 : .032), 4500, 16600, .002, .077, .12);
    }
}

// The tuned steel comb has a short noisy excitation and two inharmonic
// bending modes. A lightly detuned sympathetic string extends the decay.
void Score::tine(double at, int key, double level, double pos, double life) {
    double f = freq(key);
    Filter attack;
    track(at, life, level, pos, .43, [&](double t) {
        double x = tau * f * t;
        double strike = attack.low(white(), 6900) * std::exp(-217. * t);
        double body = (std::sin(x) + .23 * std::sin(1.0028 * x + .43)) * std::exp(-4.76 * t / life);
        double partial = .28 * std::sin(2.008 * x + .12) * std::exp(-9.2 * t);
        partial += .25 * std::sin(6.267 * x) * std::exp(-30 * t) +
                   .087 * std::sin(12.36 * x) * std::exp(-51 * t);
        return (body + partial + .67 * strike) * gate(t, life, .00095, .14);
    });
}

// Eight delay lines with a lossless Householder scattering matrix.
// Low-frequency damping keeps the bass clear during chord changes.
namespace {
struct Delay {
    std::vector<double> z;
    size_t p = 0;
    Filter damping, rumble;

    double out() const { return z[p]; }

    void insert(double value) {
        z[p] = rumble.high(damping.low(value, 8000), 126);
        if (++p == z.size())
            p = 0;
    }
};
} // namespace

void Score::space() {
    constexpr std::array lengths{1493, 1867, 1987, 2287, 2591, 2791, 3253, 3779};
    std::array<Delay, lengths.size()> line;
    for (size_t i = 0; i < line.size(); ++i)
        line[i].z.resize(lengths[i]);
    for (int n = 0; n < sampleCount; n++) {
        std::array<double, lengths.size()> x;
        for (size_t i = 0; i < line.size(); ++i)
            x[i] = line[i].out();
        double total = std::accumulate(x.begin(), x.end(), 0.);
        auto s = send[n];
        for (size_t i = 0; i < line.size(); ++i) {
            double signal = (i & 1 ? s.l : s.r) * (i & 4 ? -.44 : .44);
            line[i].insert(signal + (x[i] - .25 * total) * .856);
        }
        Stereo late{x[0] + x[3] - x[5] + x[6], x[1] - x[2] + x[4] + x[7]};
        dry[n] = dry[n] + late * .61;
        for (int k = 1; k <= 3; k++) {
            int before = n - k * int(hz * .45);
            if (before < 0)
                break;
            Stereo echo = send[before];
            if (k % 2)
                std::swap(echo.r, echo.l);
            dry[n] = dry[n] + echo * (k == 1 ? .296 : k == 2 ? .152 : .077);
        }
    }
}

void Score::master(const char* mixPath) {
    Filter l, r;
    double follower = 0;
    std::vector<float> out(2 * sampleCount);
    for (int n = 0; n < sampleCount; n++) {
        double t = n / double(hz);
        Stereo x = {l.high(dry[n].l, 26.), r.high(dry[n].r, 26.)};
        double power = .5 * (x.l * x.l + x.r * x.r);
        follower += (power - follower) * (power > follower ? .0018 : .000086);
        double compressor = std::pow(1. + follower / .046, -.28);
        double gain = 1.86 * compressor * gate(t, cue::end, .127, 1.48);
        out[2 * n] = .864 * std::tanh(x.l * gain);
        out[2 * n + 1] = .864 * std::tanh(x.r * gain);
    }
    write(mixPath, out);
}

} // namespace sound
