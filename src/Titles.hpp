#pragma once
#include "Cues.h"

#import <CoreGraphics/CoreGraphics.h>
#import <Foundation/Foundation.h>

// Layouts persist across frames. Each in-flight frame owns its drawing surface.
class Titles {
    Envelope trace{};
    NSCache<NSArray*, id>* lines = [NSCache new];

  public:
    explicit Titles(const char* path);
    void draw(CGContextRef context, double time) const;
};
