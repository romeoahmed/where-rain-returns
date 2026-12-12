#include "Frame.h"

#include <algorithm>
#include <cmath>
#include <fstream>
#include <iostream>
#include <span>

int main(int argc, char** argv) {
    Envelope peaks{};
    if (argc != 2 || !std::ifstream(argv[1], std::ios::binary)
                          .read(reinterpret_cast<char*>(peaks.data()), sizeof(peaks)))
        return 1;

    // The dry track, replay and rotating mechanism must agree with the same score.
    for (int i = 0; i < noteCount; ++i) {
        const auto& note = phrase[i];
        auto bin = static_cast<size_t>(note.time * envelopeBins / cue::period);
        auto tail = std::span(peaks).subspan(bin);
        if (std::ranges::max(tail.first(std::min<size_t>(6, tail.size()))) < .22f) {
            std::cerr << "Missing rain attack at " << note.time << " s\n";
            return 1;
        }
        for (double start : {cue::design, cue::refine, cue::recital}) {
            auto frame = makeFrame(3840, start + note.time);
            if (frame.pins[i].light < .999f || frame.ringing[note.key - lowestKey] < .999f) {
                std::cerr << "Missed tine at " << start + note.time << " s\n";
                return 1;
            }
        }
    }
    // The two drops heard in the replay should be 1.20 seconds apart.
    double interval = phrase[pairIndex + 1].time - phrase[pairIndex].time;
    if (std::abs(interval / cue::replayRate - 1.2) > 1. / hz) {
        std::cerr << "Replay interval differs by more than one sample\n";
        return 1;
    }
}
