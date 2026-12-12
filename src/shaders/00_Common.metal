#include <metal_stdlib>
using namespace metal;

constant float pi = M_PI_F;
constant float tau = M_PI_F * 2;
constant float3 fire = float3(1, .33, .055);
constant float3 ice = float3(.18, .51, 1);
constant float3 azure = float3(.028, .17, 1);
constant float3 cyan = float3(.07, .79, 1);
constant float3 milk = float3(1, .83, .62);
constant float3 violet = float3(.46, .2, 1);

float ease(float a, float b, float t) {
    return smoothstep(0.f, 1.f, (t - a) / (b - a));
}

float bell(float x) {
    return exp(-x * x);
}

float sq(float x) {
    return x * x;
}

float hash2(float2 v) {
    float3 p = fract(v.xyx * float3(.1031, .1030, .0973));
    p += dot(p, p.yzx + 33.33);
    return fract((p.x + p.y) * p.z);
}

float3 seed(uint id) {
    uint3 v = uint3(id, id + 341417, id + 110847);
    v = v * 747796405u + 2891336453u;
    v = ((v >> ((v >> 28u) + 4u)) ^ v) * 277803737u;
    return float3((v >> 22u) ^ v) * 2.32830644e-10;
}

float noise(float2 v) {
    float2 i = floor(v), f = fract(v);
    f = f * f * (3. - 2. * f);
    return mix(mix(hash2(i), hash2(i + float2(1, 0)), f.x),
               mix(hash2(i + float2(0, 1)), hash2(i + 1), f.x), f.y);
}

float2 rotate(float2 v, float a) {
    float c = cos(a), s = sin(a);
    return float2(c * v.x - s * v.y, s * v.x + c * v.y);
}

float power(float v, float n) {
    return pow(max(v, 0.f), n);
}

float aa(float x, float w) {
    return 1. - smoothstep(-w, w, x);
}

float3 glint(float2 p, float scale) {
    p /= scale;
    float r = length(p);
    float rays = bell(p.x * 80) * bell(p.y * 1.8) + bell(p.y * 90) * bell(p.x * 1.2);
    float2 q = rotate(p, .7854);
    rays += .5 * (bell(q.x * 120) * bell(q.y * 4) + bell(q.y * 120) * bell(q.x * 4));
    return float3(1, .83, .54) * (2.2 * rays + 12 * bell(12 * r)) + fire * .19 * bell(1.45 * r);
}

float2 center(float t) {
    return float2(.39, 0.) * ease(cue::hello, 8.55, t);
}

float radiusOf(float pitch) {
    return .046 + (.008 * (highestKey - pitch));
}

float2 poolXY(Drop note) {
    return float2(-.135 + 1.075 * note.x, .5 - note.y);
}
