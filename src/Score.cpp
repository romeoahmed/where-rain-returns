// Where Rain Returns. The score is synthesized at 48 kHz in stereo.
#include "Score.hpp"

#include <algorithm>
#include <array>
#include <cmath>
#include <cstdio>
#include <exception>
#include <fstream>
#include <span>
#include <stdexcept>

namespace sound {
using cue::beat;
constexpr Voicing d9{50, 57, 62, 66, 76}, b7{47, 54, 62, 69, 73}, g9{43, 50, 59, 66, 69},
    a9{45, 52, 59, 61, 69}, e7{40, 47, 55, 62, 66};

void Score::opening() {
    shower(0, 7.37, .065, 1127);
    strings(-.27, 50, .061, 5.7, 1.32, 1.7, -.24, .28);
    strings(0, 57, .042, 5.48, 1.7, 1.33, .32, .21);
    piano(.24, 62, .21, -.26, 3.8, .58);
    bell(.3, 81, .052, .38, 3.18);
    for (int i = 0; i < 30; ++i) {
        double at = i < 13 ? .40 + .95 * i / 13 : 1.41 + 1.47 * (i - 13) / 17;
        typeKey(at, .049 + .025 * random01(), -.37 + .018 * i);
    }
    piano(1.50, 69, .155, .17, 3.46, .61);
    piano(2.56, 73, .13, -.07, 2.84, .48);
    plop(3.12, 1320, .063, .62, .124);
    transition(4.77, .111, 1.12);
    splash(cue::splash);
    bass(cue::splash, 38, .197, 2.46);
    orchestra(4.76, b7, .062, 2.91, .86, .87, .38);
    piano(cue::splash, 54, .21, -.18, 2.4);
    bell(4.83, 78, .196, .31, 2.75);
    // A rising arpeggio meets the first appearance of the star.
    constexpr std::array ascent{50, 57, 61, 64, 66, 69, 73, 76};
    for (int i = 0; i < 8; i++)
        piano(6. + i * .15, ascent[i], .052 + .011 * i, -.61 + .17 * i, 1.48, .43);
    transition(cue::hello, .095, 1.03);
    impact(cue::hello, .52, 49., 1.44);
    orchestra(7.08, g9, .087, 2.99, .62, 1.06);
    orchestra(9.47, a9, .078, 2.73, .78, .76);
    bass(cue::hello, 31, .223);
    bass(9.6, 33, .206);
    constexpr std::array notes{55, 62, 69, 66, 57, 61, 69, 71};
    for (int i = 0; i < 8; i++) {
        piano(cue::hello + i * beat, notes[i], i % 2 ? .129 : .184, .21 * white());
    }
    bell(cue::hello, 78, .115, -.1);
    bell(8.35, 81, .107, .37);
    bell(9.6, 76, .098, .06);
    bell(10.5, 73, .102, -.35);
    transition(cue::listen - .02, .079, .96);
}

void Score::demonstration() {
    // First the rhythm, then its pitches, then the orchestrated loop.
    for (int i = 0; i < 8; i++) {
        double t = cue::rhythm + i * beat;
        impact(t, i % 4 == 0 ? .29 : .137, 65., .27);
        typeKey(t, .068, -.27 + .07 * i);
        if (i % 2)
            air(t, .13, .069, 2800, 9100, .006, .125);
    }
    for (auto n : phrase) {
        double side = n.time / cue::period - .5;
        double f = 507. + 6. * (n.key - lowestKey) + 18. * white();
        plop(cue::rhythm + n.time, f, .106, side, .093);
        track(cue::rhythm + n.time, .27, .134, side, .31, [&](double t) {
            double a = tau * 293.665 * t;
            return (std::sin(a) + .34 * std::sin(a * 3.21) * std::exp(-38 * t)) * std::exp(-23 * t) *
                   gate(t, .27, .001, .032);
        });
        typeKey(cue::rhythm + n.time, .105, side);
        double pos = (n.x - .5) * 1.1;
        plop(cue::pitch + n.time, freq(n.key) * 1.98, .045, pos, .084);
        bell(cue::pitch + n.time, n.key, .206, pos, 1.57);
        piano(cue::pitch + n.time, n.key - 12, .131, pos * .62, 1.13);
        double tail = std::min(1.91, cue::period - n.time);
        piano(cue::code + n.time, n.key, .213, -pos, tail, .31);
        bell(cue::code + n.time, n.key + 12, .056, pos, std::min(tail, 1.12));
    }
    strings(cue::rhythm - 0.02, 50, .045, 4.92, 1.69, 1.05, .18, .33);
    strings(cue::rhythm, 57, .031, 4.92, 1.69, .95, -.21, .33);
    piano(cue::rhythm, 38, .2, .11, 3.08);
    piano(cue::rhythm + 2.40, 35, .204, -.09, 2.7);
    piano(cue::rhythm + 2.41, 54, .142, .17, 2.22);
    transition(cue::pitch, .045, .66);
    orchestra(cue::pitch - 0.13, d9, .049, 2.85, .74, .79, .32);
    orchestra(cue::pitch + 2.28, b7, .054, 2.79, .75, .82, .32);
    bass(cue::pitch, 38, .182);
    bass(cue::pitch + 2.40, 35, .176);
    transition(cue::code, .073, .74);
    drums(cue::code, .88);
    drums(cue::code + 2.40, .88);
    bass(cue::code, 31, .252);
    bass(cue::code + 2.40, 35, .213, 1.2);
    bass(cue::code + 3.60, 33, .228, 1.14);
    orchestra(cue::code - 0.12, g9, .074, 2.89, .62, .85);
    orchestra(cue::code + 2.30, b7, .063, 1.69, .34, .51);
    orchestra(cue::code + 3.47, a9, .072, 1.31, .35, .21);
    for (int line = 0; line < 2; ++line)
        for (int j = 0; j < 12; ++j)
            typeKey(cue::code + 1.05 + line * .94 + j * .063, .048 + .017 * white(), -.26 + .03 * j);
    for (int i = int((cue::request - .17) * hz); i < int(cue::request * hz); i++)
        dry[i] = dry[i] * ramp((cue::request - i / double(hz)) / .17);
    for (int i = 0; i < 27; i += 2)
        typeKey(cue::request + .13 + .044 * i + .014 * white(), .059 + .015 * white(), -.26 + .019 * i);
}

void Score::finale() {
    // The first two bars play the same notes more slowly. The counterline
    // opens into the original tempo at the wide shot of the flower.
    transition(cue::rise, .121, .97);
    shower(cue::rise - 0.08, 3.09, .047, 569);
    impact(cue::rise, .55, 39., 1.63);
    bass(cue::rise, 35, .267);
    bass(cue::macro, 33, .244);
    orchestra(cue::rise - 0.06, b7, .091, 2.88, .89, .8, .51);
    orchestra(cue::macro - 0.18, a9, .099, 3.05, .81, .81, .84);
    for (auto n : phrase) {
        if (n.time < 2.4) {
            piano(cue::rise + 2. * n.time, n.key, .212, .29 * white(), 2.3, .55);
            bell(cue::rise + 2. * n.time, n.key + 12, .063, .51 * white(), 2.4);
        }
        piano(cue::bloom + n.time, n.key, .24, (n.x - .5) * .71, 1.7, .42);
        bell(cue::bloom + n.time, n.key + 12, .077, -(n.x - .5), 1.21);
    }
    constexpr std::array climb{45, 52, 57, 59, 61, 64, 69, 71, 73, 76, 81, 83, 85, 88, 90, 93};
    for (int i = 0; i < 16; i++) {
        piano(cue::macro + .15 * i, climb[i], .065 + (.073 * std::sin(i * .184)),
              .59 * std::sin(i * .63), 1.68, .47);
        if (i % 4 == 0)
            impact(cue::macro + .15 * i, .235, 55., .59);
    }
    transition(cue::bloom - 0.01, .177, 1.72);
    impact(cue::bloom, .46, 48.99, 1.48);
    air(cue::bloom, 2.71, .097, 1910, 12200, .016, 2.68, .48);
    bass(cue::bloom, 31, .28);
    bass(cue::bloom + 2.40, 35, .27, 1.2);
    bass(cue::bloom + 3.60, 33, .27, 1.24);
    orchestra(cue::bloom - 0.07, g9, .123, 3.04, .32, 1.04, 1.21);
    orchestra(cue::bloom + 2.26, b7, .105, 1.88, .36, .77, 1.06);
    orchestra(cue::bloom + 3.48, a9, .116, 1.79, .41, .55, 1.);
    strings(cue::bloom, 81, .065, 3.13, .87, 1.04, -.12, 1.);
    strings(cue::bloom + 2.35, 78, .058, 1.51, .38, .43, .17, 1.);
    strings(cue::bloom + 3.48, 76, .066, 1.71, .31, .78, .13, 1.);
    drums(cue::bloom, .82);
    drums(cue::bloom + 2.40, .81);
    // Broken chords travel across the stereo field.
    constexpr std::array pattern{43, 50, 57, 59, 62, 66, 69, 74, 76, 74, 69, 66, 62, 59, 57, 50,
                                 47, 54, 59, 62, 66, 69, 71, 74, 45, 52, 57, 61, 64, 69, 73, 76};
    for (int i = 0; i < 32; i++)
        piano(cue::bloom + .15 * i, pattern[i], i % 4 == 0 ? .131 : .091, .48 * std::sin(i * .49), 1.1,
              .29);
    transition(cue::sea, .105, 1.12);
    impact(cue::sea, .53, 36.7, 1.82);
    bass(cue::sea, 38, .266);
    bass(cue::sea + 2.40, 28, .19, 1.11);
    bass(cue::sea + 3.60, 33, .19, 1.12);
    orchestra(cue::sea - 0.12, d9, .102, 3.1, .62, 1.06);
    orchestra(cue::sea + 2.22, e7, .07, 1.65, .44, .62);
    orchestra(cue::sea + 3.49, a9, .069, 1.49, .44, .63);
    shower(cue::sea + 0.02, 4.73, .046, 726);
    constexpr std::array resolve{74, 76, 78, 81, 83, 78, 76, 73};
    for (int i = 0; i < 8; i++) {
        double at = cue::sea + beat * i;
        piano(at, resolve[i], .211, .26 * std::cos(i * 1.63), 2.38, .58);
        if (i % 2 == 0)
            bell(at, resolve[i] + 12, .066, .19, 1.32);
    }
    transition(cue::title - 0.02, .087, .72);
    impact(cue::title, .267, 36.71, 1.3);
    bass(cue::title, 38, .167, 3.39);
    orchestra(cue::title - 0.02, d9, .054, 4.06, .84, 1.94, .36);
    for (int i = 0; i < 3; i++) {
        auto n = phrase[i];
        piano(cue::title + n.time, n.key, .228, -.27 + .26 * i, 3.6, .64);
        bell(cue::title + n.time, n.key + 12, .093, .18 - .14 * i, 3.16);
    }
    bell(cue::title + 1.32, 81, .095, .23, 3.1);
}

// Make the rain stem in isolation so the replay and the on-screen peak trace
// both come from the same samples. No music leaks into the measurement.
void Score::listening(const char* tracePath) {
    constexpr int first = int(cue::listen * hz);
    for (auto n : phrase) {
        auto pos = (n.x - .5) * 1.59;
        auto at = cue::listen + n.time;
        double base = freq(n.key) * 1.48;
        Filter skin;
        track(at, .148, .161, pos, .47, [&](double t) {
            double x = tau * base * t * (1. + .053 * (1. - std::exp(-84 * t)));
            double impact = skin.low(white(), 4100) * std::exp(-89 * t);
            return (.77 * std::sin(x) + .17 * std::sin(2.42 * x) + .55 * impact) *
                   gate(t, .148, .002, .039) * std::exp(-41. * t);
        });
        plop(at + .036, base * 1.74, .021, pos, .082);
        air(at, .141, .063, 1700, 7400, .007, .13, .11);
        track(at, .148, .079, pos, .31, [&](double t) {
            double x = tau * base * .43 * t * (1. + .71 * t);
            return std::sin(x) * gate(t, .148, .003, .055) * std::exp(-26. * t);
        });
    }
    auto clip = std::span<const Stereo>{dry}.subspan(first, clipSamples);
    Envelope peaks{};
    for (size_t i = 0; i < clip.size(); i++) {
        auto& peak = peaks[i / (clipSamples / envelopeBins)];
        peak = std::max(peak, float(std::max(std::abs(clip[i].l), std::abs(clip[i].r))));
    }
    double norm = std::ranges::max(peaks);
    if (norm <= 0.)
        throw std::runtime_error("Empty rain stem");
    for (auto& value : peaks)
        value /= norm;
    write(tracePath, peaks);

    constexpr int replay = int(cue::replay * hz);
    for (int i = 0; i < clipSamples; i++) {
        double z = cue::replayStart * hz + i * cue::replayRate;
        size_t n = static_cast<size_t>(z);
        double k = z - n;
        Stereo x = (clip[n] * (1. - k) + clip[n + 1] * k) * gate(double(i) / hz, cue::period, .03, .14);
        dry[replay + i] = x;
        send[replay + i] = x * .37;
    }
    // Low strings sustain beneath the isolated transients.
    bass(cue::listen, 38, .154, 4.6);
    strings(cue::listen, 57, .054, 5.3, 1.08, 1.54, .18, .44);
    strings(cue::listen, 66, .036, 5.6, 1.4, 1.3, -.27, .37);
    strings(cue::listen, 62, .044, 4.65, 1.04, 1.24, .39, .28);
    air(cue::listen, cue::period, .035, 680, 8600, .73, .64);
    transition(cue::replay, .047, 1.08);
    piano(cue::replay, 47, .18, -.21, 4.38, .61);
    strings(cue::replay, 54, .057, 4.73, 1.15, 1.23, .19, .38);
    strings(cue::replay, 61, .052, 4.68, 1.63, 1.16, -.23, .27);
    strings(cue::replay + 2.29, 64, .054, 2.38, .71, .88, .34, .39);
    transition(cue::rhythm, .091, 1.07);
}

// A rising harp run with increasingly close intervals in time.
void Score::sweep(double at, double end, int tonic, double level) {
    constexpr std::array intervals{0, 7, 12, 14, 16, 19, 23, 26, 28, 31, 35, 38};
    for (size_t i = 0; i < intervals.size(); ++i) {
        double k = double(i) / intervals.size();
        double t = std::lerp(at, end, k * (1.42 - .42 * k));
        piano(t, tonic + intervals[i], level * (1. - .46 * k), k * 1.42 - .71, 1.33, .57);
    }
}

void Score::mechanical() {
    // A quiet wind-up, three revolutions and a held breath.
    for (int i = 0; i < 19; i++) {
        double k = i / 19.;
        typeKey(cue::design - .67 + .62 * std::pow(k, 1.4), .069 + .013 * white(), .32);
    }
    piano(cue::design, 50, .144, -.17, 3.31, .5);
    piano(cue::design + 2.4, 47, .141, .11, 2.42, .42);
    for (int j = 0; j < 3; ++j) {
        double at = cue::design + cue::period * j;
        for (int i = 0; i < 32; ++i) {
            auto t = at + .15 * i;
            typeKey(t, (i % 4 == 0 ? .069 : .032) * (1. - .12 * j), .32 * std::cos(i * .19635));
            if (i % 4 == 2)
                impact(t, .084, 147, .133);
        }
        for (auto note : phrase) {
            double t = at + note.time;
            int octave = j == 1 ? 0 : 12;
            double place = (note.key - lowestKey - combCenter) * pitchStep;
            double level = j == 0 ? .109 : j == 1 ? .145 : .168;
            double duration = std::min(1.72, cue::again + .16 - t);
            tine(t, note.key + octave, level, place, duration);
            if (j == 1)
                bell(t, note.key + 12, .049, -place, .94);
            if (j == 2)
                piano(t, note.key, .128, -place * .6, duration, .3);
        }
    }
    constexpr auto a = cue::refine, b = cue::recital;
    transition(a, .089, .78);
    impact(a, .35, 49., 1.23);
    bass(a, 31, .184);
    bass(a + 2.4, 33, .167);
    orchestra(a - .07, g9, .062, 2.88, .47, .83, .48);
    orchestra(a + 2.28, a9, .066, 2.66, .47, .59, .47);
    constexpr std::array counter{55, 62, 66, 69, 74, 69, 66, 62, 57, 64, 69, 71, 73, 69, 64, 57};
    for (int i = 0; i < 16; i++)
        piano(a + .3 * i, counter[i], .097, .45 * std::sin(.58 * i), 1.51);
    transition(b, .085, .92);
    bass(b, 38, .212);
    bass(b + 2.4, 35, .17, 2.04);
    impact(b, .37, 36.71, 1.11);
    orchestra(b - .09, d9, .081, 2.77, .53, .76);
    orchestra(b + 2.22, b7, .082, 2.54, .44, .52);
    for (int i = 0; i < 8; ++i) {
        constexpr std::array counterline{62, 66, 69, 73, 71, 69, 66, 62};
        strings(b + i * beat, counterline[i], .064, .87, .18, .38, .23, .43);
        if (i % 2 == 0)
            impact(b + i * beat, .23, 55., .64);
    }
    for (int i = 0; i < 24; i += 2)
        typeKey(cue::again + .21 + .051 * i + .014 * white(), .061 + .014 * white(), (i - 12) * .024);
}

void Score::write(const char* path, std::span<const float> audio) {
    std::ofstream file;
    file.exceptions(std::ios::failbit | std::ios::badbit);
    file.open(path, std::ios::binary);
    file.write(reinterpret_cast<const char*>(audio.data()), audio.size_bytes());
    file.close();
}

void Score::compose(const char* mixPath, const char* tracePath) {
    listening(tracePath);
    opening();
    demonstration();
    mechanical();
    finale();
    // The metal comb returns as scattered pinpoints of light in the coda.
    sweep(cue::macro - .99, cue::macro, 47, .087);
    sweep(cue::title - 1.21, cue::title, 50, .087);
    for (int i = 0; i < 8; ++i) {
        constexpr std::array arc{66, 69, 74, 76, 78, 76, 73, 69};
        double t = cue::bloom + i * beat;
        strings(t, arc[i], .069, .91, .21, .37, -.34, .71);
        tine(t + .29, arc[i] + 12, .043, .39 * std::sin(2.4 * i), 1.05);
    }
    air(cue::bloom - .12, 5.15, .056, 480, 5700, .77, 1.09);
    space();
    master(mixPath);
}
} // namespace sound

int main(int argc, char** argv) {
    try {
        if (argc != 3)
            throw std::invalid_argument("Usage: compose MIX TRACE");
        sound::Score{}.compose(argv[1], argv[2]);
    } catch (const std::exception& e) {
        std::fprintf(stderr, "Score error: %s\n", e.what());
        return 1;
    }
}
