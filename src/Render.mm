// Stream packed RGB48 to FFmpeg. Only diagnostics go to stderr.
#include "Frame.h"
#include "Titles.hpp"

#import <Metal/Metal.h>
#include <algorithm>
#include <array>
#include <charconv>
#include <chrono>
#include <cmath>
#include <cstddef>
#include <cstdint>
#include <cstdio>
#include <cstring>
#include <memory>
#include <stdexcept>
#include <string>
#include <string_view>

namespace {
void require(bool valid, const char* message, NSError* error = nil) {
    if (!valid)
        throw std::runtime_error(
            error ? std::string(message) + " — " + error.localizedDescription.UTF8String : message);
}

using Image = id<MTLTexture>;
using Kernel = id<MTLComputePipelineState>;
using Pipeline = id<MTLRenderPipelineState>;
using Buffer = id<MTLBuffer>;
using Command = id<MTL4CommandBuffer>;
using Table = id<MTL4ArgumentTable>;
using Compute = id<MTL4ComputeCommandEncoder>;
constexpr int shutterSamples = 4;
constexpr int frameSlots = 3;
constexpr int levels = 6;
constexpr auto pixelFormat = MTLPixelFormatRGBA16Float;

struct Slot {
    id<MTL4CommandAllocator> allocator;
    Command commands;
    Table inputs;
    Buffer uniforms, ink, pixels;
    std::unique_ptr<CGContext, decltype(&CGContextRelease)> context{nullptr, CGContextRelease};
    dispatch_semaphore_t complete = dispatch_semaphore_create(0);
    NSError* failure = nil;
    bool submitted = false;

    void wait() {
        dispatch_semaphore_wait(complete, DISPATCH_TIME_FOREVER);
        submitted = false;
        require(!failure, "Command buffer failed", failure);
    }

    void submit(id<MTL4CommandQueue> queue) {
        auto options = [MTL4CommitOptions new];
        [options addFeedbackHandler:^(id<MTL4CommitFeedback> result) {
            failure = result.error;
            dispatch_semaphore_signal(complete);
        }];
        [commands endCommandBuffer];
        submitted = true;
        Command list[] = {commands};
        [queue commit:list count:1 options:options];
    }

    ~Slot() {
        if (submitted)
            dispatch_semaphore_wait(complete, DISPATCH_TIME_FOREVER);
    }
};

class Renderer {
    id<MTLDevice> device = MTLCreateSystemDefaultDevice();
    id<MTL4CommandQueue> queue;
    id<MTLResidencySet> resident;
    id<MTLLibrary> library;
    MTL4RenderPassDescriptor* pass = [MTL4RenderPassDescriptor new];
    Image canvas, exposed;
    std::array<Image, levels> halo;
    Kernel background, integrate, down, up, finish;
    Pipeline particles, petals;
    Buffer layers;
    const int width, height;
    const size_t frameBytes;
    Titles titles;
    std::array<Slot, frameSlots> slots{};

    Buffer buffer(size_t length) {
        auto buf = [device newBufferWithLength:length options:MTLResourceStorageModeShared];
        require(buf != nil, "Failed to allocate shared buffer");
        [resident addAllocation:buf];
        return buf;
    }

    Image target(int w, int h, bool render = false) {
        auto desc = [MTLTextureDescriptor texture2DDescriptorWithPixelFormat:pixelFormat
                                                                       width:w
                                                                      height:h
                                                                   mipmapped:NO];
        desc.usage = MTLTextureUsageShaderRead | MTLTextureUsageShaderWrite;
        if (render)
            desc.usage |= MTLTextureUsageRenderTarget;
        desc.storageMode = MTLStorageModePrivate;
        auto tex = [device newTextureWithDescriptor:desc];
        require(tex != nil, "Failed to allocate HDR texture");
        [resident addAllocation:tex];
        return tex;
    }

    Kernel kernel(NSString* name) {
        NSError* error = nil;
        auto fn = [library newFunctionWithName:name];
        require(fn != nil, name.UTF8String);
        auto state = [device newComputePipelineStateWithFunction:fn error:&error];
        require(state != nil, name.UTF8String, error);
        return state;
    }

    Pipeline additive(NSString* vs, NSString* fs) {
        auto desc = [MTLRenderPipelineDescriptor new];
        desc.vertexFunction = [library newFunctionWithName:vs];
        desc.fragmentFunction = [library newFunctionWithName:fs];
        auto color = desc.colorAttachments[0];
        color.pixelFormat = pixelFormat;
        color.blendingEnabled = YES;
        color.sourceRGBBlendFactor = MTLBlendFactorOne;
        color.destinationRGBBlendFactor = MTLBlendFactorOne;
        NSError* error = nil;
        auto state = [device newRenderPipelineStateWithDescriptor:desc error:&error];
        require(state != nil, vs.UTF8String, error);
        return state;
    }

    void loadShaders(const char* path, bool hdr) {
        NSError* error = nil;
        auto source = [NSString stringWithContentsOfFile:@(path)
                                                encoding:NSUTF8StringEncoding
                                                   error:&error];
        require(source != nil, "Shader source missing", error);
        auto options = [MTLCompileOptions new];
        options.languageVersion = MTLLanguageVersion4_0;
        options.preprocessorMacros = @{@"HDR" : @(int(hdr))};
        library = [device newLibraryWithSource:source options:options error:&error];
        require(library != nil, "Shader compilation failed", error);
        background = kernel(@"backdrop");
        integrate = kernel(@"integrate");
        down = kernel(@"shrink");
        up = kernel(@"expandBloom");
        finish = kernel(@"finish");
        particles = additive(@"points", @"light");
        petals = additive(@"blossom", @"silk");
    }

    void prepare(Slot& s, CGColorSpaceRef space) {
        s.allocator = [device newCommandAllocator];
        s.commands = [device newCommandBuffer];
        require(s.allocator && s.commands, "Metal 4 command allocation failed");
        s.ink = buffer(size_t(width) * height * 4);
        s.pixels = buffer(frameBytes);
        s.uniforms = buffer(sizeof(Frame) * (shutterSamples + 1));
        s.context.reset(CGBitmapContextCreate(s.ink.contents, width, height, 8, 4 * width, space,
                                              kCGImageAlphaPremultipliedLast));
        require(bool(s.context), "Could not create title surface");
        CGContextScaleCTM(s.context.get(), height / 1000., height / 1000.);
        auto d = [MTL4ArgumentTableDescriptor new];
        d.maxBufferBindCount = 3;
        d.maxTextureBindCount = 2;
        d.initializeBindings = YES;
        NSError* error = nil;
        s.inputs = [device newArgumentTableWithDescriptor:d error:&error];
        require(s.inputs != nil, "Argument table allocation failed", error);
    }

    // Both the uniforms and their slot stay alive through commit feedback.
    void bind(Slot& s, int index, double t, float weight) const {
        auto frame = makeFrame(width, t, weight);
        size_t offset = index * sizeof(Frame);
        std::memcpy(static_cast<std::byte*>(s.uniforms.contents) + offset, &frame, sizeof(Frame));
        [s.inputs setAddress:s.uniforms.gpuAddress + offset atIndex:0];
    }

    static Compute beginCompute(Slot& s) {
        auto encoder = [s.commands computeCommandEncoder];
        require(encoder != nil, "Compute encoder unavailable");
        // The scratch textures are reused across exposures and frames.
        [encoder barrierAfterQueueStages:MTLStageDispatch | MTLStageFragment
                            beforeStages:MTLStageDispatch
                       visibilityOptions:MTL4VisibilityOptionDevice];
        [encoder setArgumentTable:s.inputs];
        return encoder;
    }

    static void dispatch(Compute enc, Table table, Kernel state, Image src, Image dst, Image grid) {
        [table setTexture:src.gpuResourceID atIndex:0];
        if (dst)
            [table setTexture:dst.gpuResourceID atIndex:1];
        [enc setComputePipelineState:state];
        [enc dispatchThreads:MTLSizeMake(grid.width, grid.height, 1)
            threadsPerThreadgroup:MTLSizeMake(16, 16, 1)];
    }

    void drawLight(Slot& s, double t) const {
        auto enc = [s.commands renderCommandEncoderWithDescriptor:pass];
        require(enc != nil, "Render encoder unavailable");
        [enc barrierAfterQueueStages:MTLStageDispatch
                        beforeStages:MTLStageFragment
                   visibilityOptions:MTL4VisibilityOptionDevice];
        [enc setArgumentTable:s.inputs atStages:MTLRenderStageVertex];
        auto cloud = [&](int layer, int count) {
            [s.inputs setAddress:layers.gpuAddress + sizeof(int) * layer atIndex:1];
            [enc setRenderPipelineState:particles];
            [enc drawPrimitives:MTLPrimitiveTypeTriangleStrip
                    vertexStart:0
                    vertexCount:4
                  instanceCount:count];
        };
        cloud(0, 3600);
        if (t >= cue::splash && t < cue::hello)
            cloud(1, 1150);
        if (t >= cue::hello && t < cue::listen)
            cloud(2, 432 * 1100);
        if (t >= cue::code && t < cue::request)
            cloud(3, 108 * 1600);
        if (t >= cue::rise && t < cue::title)
            cloud(4, 37000);
        if (t >= cue::macro && t < cue::title) {
            [enc setRenderPipelineState:petals];
            [enc drawPrimitives:MTLPrimitiveTypeTriangleStrip
                    vertexStart:0
                    vertexCount:2 * 161
                  instanceCount:64 * 36];
            cloud(5, 165 * 960);
        }
        [enc endEncoding];
    }

    void expose(Slot& s, double time, int taps) const {
        const bool downbeat = std::llround(time * fps) % ticksPerBar == 0;
        for (int i = 0; i < taps; ++i) {
            // The shutter opens at the cut instead of sampling the previous shot.
            double dt = ((i + .5) / taps - .5) * .38 / fps;
            if (downbeat)
                dt = std::max(dt, 0.);
            bind(s, i, time + dt, 1.f / (i + 1));
            auto enc = beginCompute(s);
            dispatch(enc, s.inputs, background, canvas, nil, canvas);
            [enc endEncoding];
            if (time < cue::listen || (time >= cue::code && time < cue::design) ||
                (time >= cue::again && time < cue::title))
                drawLight(s, time);
            if (taps > 1) {
                auto sum = beginCompute(s);
                dispatch(sum, s.inputs, integrate, canvas, exposed, exposed);
                [sum endEncoding];
            }
        }
    }

    void composite(Slot& s, Image frame, double t) const {
        bind(s, shutterSamples, t, 1);
        [s.inputs setAddress:s.ink.gpuAddress atIndex:1];
        [s.inputs setAddress:s.pixels.gpuAddress atIndex:2];
        auto enc = beginCompute(s);
        auto filter = [&](Kernel state, Image input, Image output) {
            dispatch(enc, s.inputs, state, input, output, output);
            [enc barrierAfterEncoderStages:MTLStageDispatch
                       beforeEncoderStages:MTLStageDispatch
                         visibilityOptions:MTL4VisibilityOptionDevice];
        };
        if (!cue::onPaper(t)) {
            for (int i = 0; i < levels; ++i)
                filter(down, i ? halo[i - 1] : frame, halo[i]);
            for (int i = levels - 1; i > 0; --i)
                filter(up, halo[i], halo[i - 1]);
        }
        dispatch(enc, s.inputs, finish, frame, halo.front(), frame);
        [enc endEncoding];
    }

    int samples(double t) const {
        if (width < 1920)
            return 1;
        bool motion = (t > 4.1 && t < cue::listen) || (t >= cue::code && t < cue::request) ||
                      (t >= cue::rise && t < cue::title);
        if (motion)
            return shutterSamples;
        if ((t >= cue::listen && t < cue::replay) || (t >= cue::refine && t < cue::again))
            return 2;
        return 1;
    }

    void encode(Slot& s, double t) const {
        titles.draw(s.context.get(), t);
        [s.allocator reset];
        [s.commands beginCommandBufferWithAllocator:s.allocator];
        int taps = samples(t);
        expose(s, t, taps);
        composite(s, taps > 1 ? exposed : canvas, t);
        s.submit(queue);
    }

  public:
    Renderer(const char* shader, const char* trace, int w, bool hdr)
        : width(w), height(w / 2), frameBytes(size_t(w) * height * 3 * sizeof(uint16_t)),
          titles(trace) {
        require(device && [device supportsFamily:MTLGPUFamilyMetal4],
                "Metal 4 unavailable. Run in a Mac session with GPU access.");
        queue = [device newMTL4CommandQueue];
        require(queue != nil, "Metal 4 command queue unavailable");
        NSError* error = nil;
        resident = [device newResidencySetWithDescriptor:[MTLResidencySetDescriptor new] error:&error];
        require(resident != nil, "Residency set unavailable", error);
        loadShaders(shader, hdr);
        canvas = target(width, height, true);
        exposed = target(width, height);
        auto attachment = pass.colorAttachments[0];
        attachment.texture = canvas;
        attachment.loadAction = MTLLoadActionLoad;
        attachment.storeAction = MTLStoreActionStore;
        int x = width, y = height;
        for (auto& level : halo) {
            x = (x + 1) / 2;
            y = (y + 1) / 2;
            level = target(x, y);
        }
        constexpr std::array ids{0, 1, 2, 3, 4, 5};
        layers = buffer(sizeof(ids));
        std::memcpy(layers.contents, ids.data(), sizeof(ids));
        const std::unique_ptr<CGColorSpace, decltype(&CGColorSpaceRelease)> space(
            CGColorSpaceCreateWithName(kCGColorSpaceSRGB), CGColorSpaceRelease);
        for (auto& slot : slots)
            prepare(slot, space.get());
        [resident commit];
        [queue addResidencySet:resident];
        std::fprintf(stderr, "%s · Metal 4 · %d × %d\n", device.name.UTF8String, width, height);
    }

    // Drain in submission order, including the last partial batch.
    void render(double start, int frames) {
        using namespace std::chrono;
        auto began = steady_clock::now();
        for (int i = 0; i < frames + frameSlots; ++i)
            @autoreleasepool {
                auto& slot = slots[i % frameSlots];
                if (slot.submitted) {
                    slot.wait();
                    require(std::fwrite(slot.pixels.contents, 1, frameBytes, stdout) == frameBytes,
                            "Video pipe closed");
                }
                if (i < frames)
                    encode(slot, start + double(i) / fps);
                if (i > 0 && i % (2 * ticksPerBar) == 0)
                    std::fprintf(stderr, "%4d / %d   %.1f s\n", i, frames,
                                 duration<double>(steady_clock::now() - began).count());
            }
        require(std::fflush(stdout) == 0, "Video flush failed");
    }
};

template <class T> T number(std::string_view arg) {
    T n{};
    auto [end, ec] = std::from_chars(arg.data(), arg.data() + arg.size(), n);
    require(ec == std::errc{} && end == arg.data() + arg.size(), "Invalid numeric argument");
    return n;
}
} // namespace

int main(int argc, char** argv) {
    try {
        @autoreleasepool {
            require(argc == 5 || argc == 6, "Usage: render SHADER TRACE WIDTH sdr|hdr [SECOND]");
            int width = number<int>(argv[3]);
            require(width >= 128 && width <= 7680 && width % 4 == 0,
                    "Width must be a multiple of 4 in [128,7680]");
            std::string_view mode = argv[4];
            require(mode == "sdr" || mode == "hdr", "Expected sdr or hdr");
            double start = argc == 6 ? number<double>(argv[5]) : 0.;
            require(start >= 0 && start < cue::end, "Snapshot time outside the film");
            Renderer renderer(argv[1], argv[2], width, mode == "hdr");
            renderer.render(start, argc == 6 ? 1 : frameCount);
        }
    } catch (const std::exception& e) {
        std::fprintf(stderr, "Render error: %s\n", e.what());
        return 1;
    }
}
