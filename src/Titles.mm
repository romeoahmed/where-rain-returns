#include "Titles.hpp"

#import <CoreText/CoreText.h>
#include <algorithm>
#include <cmath>
#include <fstream>
#include <numbers>
#include <stdexcept>

namespace {
struct Ink {
    double r, g, b;

    Ink fade(Ink other, double x) const {
        return {std::lerp(r, other.r, x), std::lerp(g, other.g, x), std::lerp(b, other.b, x)};
    }
};

// Core Text uses baselines. Coordinates on the 2000 × 1000 board run down from the top.
struct Typography {
    CGContextRef ctx;
    double t;
    const Envelope& trace;
    NSCache<NSArray*, id>* lines;
    static constexpr double pi = std::numbers::pi;
    static constexpr Ink white{1, .987, .957}, night{.039, .084, .163}, accent{1, .524, .264},
        cinnabar{.87, .253, .043}, mist{.741, .831, .964};
    static constexpr auto italic = @"Baskerville-Italic";
    static constexpr auto sans = @"HelveticaNeue-Medium";
    static constexpr auto roman = @"Baskerville";
    static constexpr auto mono = @"Menlo";

    static double unit(double x) { return std::clamp(x, 0., 1.); }

    static double smooth(double x) {
        x = unit(x);
        return x * x * (3 - 2 * x);
    }

    static double ramp(double a, double b, double x) { return smooth((x - a) / (b - a)); }

    double enter(double start, double time = .54) const { return ramp(start, start + time, t); }

    double leave(double end, double time = .32) const { return ramp(end, end - time, t); }

    static double sq(double x) { return x * x; }

    void fill(Ink c, double a = 1.) const { CGContextSetRGBFillColor(ctx, c.r, c.g, c.b, unit(a)); }

    void rect(double x, double y, double w, double h, Ink ink, double a) const {
        fill(ink, a);
        CGContextFillRect(ctx, CGRectMake(x, 1000 - y - h, w, h));
    }

    double text(NSString* str, NSString* font, double size, double x, double y, Ink color,
                double alpha = 1., double kern = 0, double align = 0) const {
        if (str.length == 0)
            return 0.;
        NSArray* key = @[ str, font, @(size), @(kern) ];
        id cached = [lines objectForKey:key];
        if (!cached) {
            id face =
                CFBridgingRelease(CTFontCreateWithName((__bridge CFStringRef)font, size, nullptr));
            NSDictionary* attrs = @{
                (__bridge NSString*)kCTFontAttributeName : face,
                (__bridge NSString*)kCTForegroundColorFromContextAttributeName : @YES,
                (__bridge NSString*)kCTKernAttributeName : @(kern)
            };
            auto content = [[NSAttributedString alloc] initWithString:str attributes:attrs];
            cached = CFBridgingRelease(
                CTLineCreateWithAttributedString((__bridge CFAttributedStringRef)content));
            [lines setObject:cached forKey:key];
        }
        CTLineRef line = (__bridge CTLineRef)cached;
        double w = CTLineGetTypographicBounds(line, nullptr, nullptr, nullptr) - kern;
        if (alpha > .001) {
            fill(color, alpha);
            CGContextSetTextMatrix(ctx, CGAffineTransformIdentity);
            CGContextSetTextPosition(ctx, x - align * w, 1000 - y);
            CTLineDraw(line, ctx);
        }
        return w;
    }

    // Eight tapered rays, joined without a stroke. Used as the speaker mark.
    void star(double x, double y, double r, Ink ink, double alpha, double angle = 0) const {
        CGContextSaveGState(ctx);
        CGContextTranslateCTM(ctx, x, 1000 - y);
        CGContextRotateCTM(ctx, angle);
        fill(ink, alpha);
        auto point = [&](int k, double f = 1.) {
            double a = k * pi / 4;
            double radius = r * (k % 2 ? .67 : 1.) * f;
            return CGPointMake(radius * cos(a), radius * sin(a));
        };
        CGContextBeginPath(ctx);
        CGContextMoveToPoint(ctx, r, 0);
        for (int k = 0; k < 8; k++) {
            auto a = point(k, .225), b = point(k + 1, .225), c = point(k + 1);
            CGContextAddCurveToPoint(ctx, a.x, a.y, b.x, b.y, c.x, c.y);
        }
        CGContextFillPath(ctx);
        CGContextRestoreGState(ctx);
    }

    void cursor(double x, double y, double height, double a) const {
        double pulse = .28 + .72 * smooth(.5 + .5 * cos(t * 10.472));
        rect(x, y - height * .79, 3.5, height, accent, a * pulse);
    }

    NSString* typed(NSString* str, double onset, double rate) const {
        int count = std::clamp(1 + int(std::floor((t - onset) / rate)), 0, int(str.length));
        return [str substringToIndex:count];
    }

    // Reserve the full width so the question never re-centers mid-word.
    void question(NSString* str, double at, double start, double end, double rate) const {
        double a = enter(start, .16) * leave(end, .19);
        double w = text(str, roman, 91, 0, 0, white, 0, -1.8);
        double x = 1000. - w * .5;
        double advance = text(typed(str, at, rate), roman, 91, x, 530, white, a, -1.8);
        cursor(x + advance + 11, 530, 80, a);
    }

    void prompt() const {
        double a = leave(cue::splash - .38, .43);
        auto line = [&](NSString* value, NSString* face, double base, double onset, double finish,
                        double size, bool cursorVisible) {
            double speed = (finish - onset) / value.length;
            double width = text(typed(value, onset, speed), face, size, 152, base, white, a, -2.);
            if (cursorVisible)
                cursor(163 + width, base, size * .88, a * enter(.03, .29));
        };
        line(@"Could you set", roman, 449, .4, 1.35, 106, t < 1.41);
        line(@"the rain to music?", italic, 584, 1.41, 2.88, 107, t >= 1.41);
    }

    void hello() const {
        double a = leave(cue::listen - .10, .49);
        auto first = enter(cue::hello + .47, .54);
        text(@"Hello, I’m", italic, 76, 161, 318 + 27 * sq(1. - first), white, a * first, -.9);
        double v = enter(cue::hello + .78, .79);
        double w =
            text(@"Astra", roman, 298, 147, 584 + 38 * sq(1. - v), white, a * v, -6. + 14. * (1. - v));
        double k = enter(cue::hello + 1.14, .48);
        star(147 + w + 46, 418, 49 * k, accent, k * a, .28 * (t - 9.2) - .72 * (1. - k));
        double sub = a * enter(cue::hello + 1.34, .52);
        double base = 680 + 15 * (1. - sub);
        auto advance = text(@"GPT-6.3", sans, 34, 162, base, white, sub, 1.1);
        rect(190 + advance, base - 26, 1.4, 32, mist, .74 * sub);
        text(@"A reasoning model by OpenAI", sans, 33, 218 + advance, base, mist, sub, -.32);
    }

    void heading(NSString* label, NSString* one, NSString* two, double start, double size,
                 bool dark = true, double y = 342) const {
        double a = leave(start + cue::period, .27);
        double b = a * enter(start, .33);
        Ink ink = dark ? white : night, gold = dark ? accent : cinnabar;
        star(171, y - 10, 24., gold, b, .48 * t);
        rect(216, y - 10, 57 * enter(start, .45), 1.6, gold, b);
        text(label, sans, 24, 299, y, ink, b, 3.6);
        double v = enter(start + .09, .55), w = enter(start + .43, .65);
        text(one, roman, size, 148, y + 133 + 31 * sq(1. - v), ink, v * a, -size * .022);
        text(two, italic, size * 1.04, 147, y + 133 + size * 1.10 + 31 * sq(1. - w), ink, w * a,
             -size * .017);
    }

    void listen() const {
        bool slow = t >= cue::replay;
        double start = slow ? cue::replay : cue::listen;
        double rate = slow ? cue::replayRate : 1.;
        double length = cue::period * rate;
        constexpr double interval = phrase[pairIndex + 1].time - phrase[pairIndex].time;
        double first = slow ? cue::replayStart : 0;
        double a = enter(start, .29) * leave(start + cue::period, .21);
        if (slow) {
            auto caption = [NSString stringWithFormat:@"%.2f seconds apart.", interval];
            heading(@"SLOW MOTION", @"Two drops.", caption, start, 98);
        } else
            heading(@"VIDEO & AUDIO", @"I can match a sound", @"to a moment on film.", start, 87);
        double progress = (t - start) / cue::period;
        constexpr double x0 = 993, width = 849, y = 800;
        auto speed = [NSString stringWithFormat:@"%@    × %.2f", slow ? @"REPLAY" : @"ORIGINAL", rate];
        text(speed, mono, 21, x0, 718, mist, a, .5);
        auto readout = [NSString stringWithFormat:@"%04.2f s", first + length * progress];
        text(readout, mono, 22, x0 + width, 718, white, a, .4, 1.);
        // Each vertical mark is the measured peak in this interval of the dry track.
        constexpr int marks = 320;
        for (int i = 0; i < marks; i++) {
            double u = double(i) / marks;
            int lo = (first + u * length) * envelopeBins / cue::period;
            int hi = std::min(envelopeBins, int(std::ceil((first + (i + 1.) / marks * length) *
                                                          envelopeBins / cue::period)));
            double amp = *std::max_element(trace.begin() + lo, trace.begin() + hi);
            double h = 1.5 + 53 * std::sqrt(amp);
            rect(x0 + width * u, y - h, 1.72, 2 * h, u <= progress ? accent : mist,
                 a * (u <= progress ? .97 : .69));
        }
        rect(x0 + progress * width, y - 58, 2., 116, white, a);
        if (!slow)
            return;
        auto locate = [&](Drop s) { return x0 + width * (s.time - first) / length; };
        double left = locate(phrase[pairIndex]), right = locate(phrase[pairIndex + 1]);
        double b = a * enter(start + .57, .65);
        rect(left, 889, right - left, 1.4, accent, b);
        for (auto x : {left, right})
            rect(x, 868, 1.6, 30, accent, b);
        text([NSString stringWithFormat:@"%.0f ms", 1000. * interval], mono, 23, (left + right) * .5,
             924, white, b, 0, .5);
    }

    void beats() const {
        heading(@"RHYTHM", @"Between the drops,", @"a rhythm.", cue::rhythm, 90, false);
        for (int i = 0; i < 8; i++) {
            double amount = enter(cue::rhythm + i * cue::beat, .10);
            text([NSString stringWithFormat:@"%d", i % 4 + 1], mono, 25, 906 + 940. * i / 8., 726,
                 night.fade(cinnabar, amount), (.47 + .53 * amount) * leave(cue::pitch), 0, .5);
        }
    }

    void pitches() const {
        heading(@"PITCH", @"The smaller the ring,", @"the higher the note.", cue::pitch, 85, false);
        NSArray* names =
            @[ @"C", @"C♯", @"D", @"D♯", @"E", @"F", @"F♯", @"G", @"G♯", @"A", @"A♯", @"B" ];
        for (auto drop : phrase) {
            double dt = t - cue::pitch - drop.time;
            double vis = ramp(0., .12, dt) * ramp(1.12, .59, dt) * leave(cue::code, .26);
            if (vis < .01)
                continue;
            auto pitch = [NSString stringWithFormat:@"%@%d", names[drop.key % 12], drop.key / 12 - 1];
            text(pitch, sans, 26, 880. + 1075. * drop.x, drop.y * 1000. - 12, night, vis, 1);
        }
    }

    void coding() const {
        heading(@"PROGRAMMING", @"I write the score", @"in code.", cue::code, 97, true, 268);
        NSArray<NSString*>* code = @[ @"for (auto drop : phrase)", @"    play(drop.key, drop.time);" ];
        double a = leave(cue::request, .27);
        for (int i = 0; i < 2; i++) {
            NSString* line = code[i];
            int n = std::clamp(int((t - cue::code - 1.05 - i * .94) * 32.), 0, int(line.length));
            double y = 695 + i * 52;
            for (int j = 0; j < n; j++) {
                bool hot = (i == 0 && j < 3) || (i == 1 && j >= 4 && j < 8);
                text([line substringWithRange:NSMakeRange(j, 1)], mono, 32, 154 + 19.28 * j, y,
                     hot ? accent : mist, a);
            }
            if (n > 0 && n < int(line.length))
                cursor(154 + 19.28 * n, y, 31, a);
        }
    }

    void instrument() const {
        if (t < cue::refine) {
            heading(@"DESIGN", @"A pin for each note.", @"One turn, one tune.", cue::design, 88, false);
            double a = enter(cue::design + .65, .62) * leave(cue::refine, .22);
            auto label =
                [NSString stringWithFormat:@"%d PINS    /    %.1f s PER TURN", noteCount, cue::period];
            text(label, mono, 25, 152, 673, night, a, 1.16);
        } else {
            heading(@"PERSISTENT MODE", @"I can spend hours", @"refining a design.", cue::refine, 89);
            text(@"Codex    /    Responses API", sans, 30, 152, 663, mist,
                 enter(cue::refine + 1.05, .5) * leave(cue::recital, .27), .55);
        }
    }

    void answer() const {
        double a = leave(cue::title - .35, .56);
        star(185, 286, 36., accent, a * enter(cue::sea + .13, .4), .33 * t);
        double s = enter(cue::sea + .3, .83), v = enter(cue::sea + 1.09, .92);
        text(@"Let the rain fall", roman, 96, 147, 437 + 24 * (1. - s), white, a * s, -2.);
        text(@"back into the stars.", italic, 100, 147, 557 + 24 * (1. - v), white, a * v, -1.7);
    }

    void signature() const {
        double a = enter(cue::title + .07, .66);
        double b = enter(cue::title + .33, .75);
        star(1000, 346, 62 * a, accent, a, (a - 1.) * .81 + .107 * (t - cue::title));
        double g = text(@"GPT-6.3", sans, 125, 0, 0, white, 0, -5.);
        double h = text(@"Astra", roman, 156, 0, 0, white, 0, -5.);
        double x = 1000. - (g + h + 40.) * .5;
        double y = 581 + 31 * sq(1. - b);
        text(@"GPT-6.3", sans, 125, x, y, white, b, -5.);
        text(@"Astra", roman, 156, x + g + 40., y, white, b, -5.);
        double c = enter(cue::title + 1.21, .64);
        text(@"What shall we make next?", italic, 53, 1000, 692 + 12 * (1. - c), mist, c, .45, .5);
    }

    void draw() const {
        if (t < cue::splash)
            prompt();
        else if (t >= cue::hello && t < cue::listen)
            hello();
        else if (t >= cue::listen && t < cue::rhythm)
            listen();
        else if (t >= cue::rhythm && t < cue::pitch)
            beats();
        else if (t >= cue::pitch && t < cue::code)
            pitches();
        else if (t >= cue::code && t < cue::request)
            coding();
        else if (t >= cue::request && t < cue::design)
            question(@"Could it fit in a music box?", cue::request + .13, cue::request, cue::design,
                     .044);
        else if (t >= cue::design && t < cue::recital)
            instrument();
        else if (t >= cue::again && t < cue::rise)
            question(@"A little more starlight?", cue::again + .21, cue::again, cue::rise, .051);
        else if (t >= cue::sea && t < cue::title)
            answer();
        else if (t >= cue::title)
            signature();
    }
};

} // namespace

Titles::Titles(const char* path) {
    std::ifstream file(path, std::ios::binary);
    if (!file.read(reinterpret_cast<char*>(trace.data()), sizeof(trace)))
        throw std::runtime_error("Could not read the rain envelope");
    lines.countLimit = 512;
}

void Titles::draw(CGContextRef context, double time) const {
    CGContextClearRect(context, CGRectMake(0, 0, 2000, 1000));
    Typography{context, time, trace, lines}.draw();
    CGContextFlush(context);
}
