float horizonAt(float t) {
    return t < cue::macro ? -.204 : -.167;
}

float3 seascape(float2 p, float t, float px) {
    float2 o = heart(t);
    float2 q = p - o;
    float y = p.y - horizonAt(t);
    float a = abs(y);
    float x = p.x - o.x;
    float3 c = float3(.00054, .0017, .0074);
    float drift = noise(float2(x * 3. + .066 * t, a * 7)) * 1.1 + .31 * noise(p * 12. - .13 * t);
    float h = abs(a + .017 * drift);
    c += float3(.006, .039, .166) * bell(h * 4.3);
    c += float3(.008, .068, .21) * bell((h - .03) * 12.) * drift;
    c += float3(.24, .07, .058) * bell((h - .019) * 19.) * bell(x * 1.4);
    c += fire * .57 * bell(x * 3.1) * bell(h * 69.6 + 3.80);
    c += milk * .57 * bell(x * 2.3) * bell(y * 420.);
    c += float3(.031, .079, .23) * bell(length(q) * 2.85) * (.27 + .84 * drift);
    float rad = length(q);
    if (t < cue::macro) {
        float fade = ease(cue::rise, cue::rise + 0.92, t);
        c *= .29 + .71 * fade;
        c += fire * (.46 * bell(rad * 8.) + .34 * bell(q.x * 106.) * bell(q.y * 4.));
        c += glint(q, .16) * .47;
        float r = .032 + .021 * ease(cue::rise + 0.20, cue::macro, t);
        c = bead(c, q, r, 1.18, t, px);
        c += milk * .94 * bell((rad - r) * 455.);
    } else {
        c += glint(q, .142 + .16 * ease(cue::title - 1.20, cue::title - 0.02, t)) * .52;
    }
    return c;
}

float3 background(float2 p, constant Frame& f, float px) {
    float t = f.t;
    if (t < cue::splash)
        return falling(p, t, px);
    if (t < cue::hello)
        return crown(p, t, px);
    if (t < cue::listen) {
        float2 q = p - center(t);
        float r = length(q);
        float3 c = float3(.0007, .0013, .0052);
        c += ice * .028 * bell((r - .28) * 5.);
        c += float3(.003, .011, .043) * bell((p.y - .72 * p.x + .28) * 3.7);
        c += glint(q, .052 + .018 * sin(t * 2.7)) * .72;
        c += fire * .11 * bell(r * 13.);
        c += ice * .029 * bell((r - .56 + .028 * sin(t * 3.)) * 5);
        return c;
    }
    if (t < cue::rhythm)
        return listening(p, t, px);
    if (t < cue::pitch)
        return rhythm(p, t, px);
    if (t < cue::code)
        return pitch(p, t, px);
    if (t < cue::request) {
        float v = p.x - .85 * p.y - .55;
        float3 c = float3(.00038, .0014, .0066) + float3(.001, .015, .063) * bell(v * 2.3);
        c += azure * .066 * bell((v + .4 + .13 * sin(5. * p.y - t)) * 7.);
        return c;
    }
    if (t >= cue::design && t < cue::again)
        return box::scene(p, f, px);
    if (t < cue::rise) {
        float r = length(p);
        return float3(.00064, .0015, .0045) + azure * .011 * bell(r * 3.) +
               fire * .049 * bell((p.y + .26) * 5.) * bell(p.x * 5.);
    }
    if (t < cue::macro || (t >= cue::sea && t < cue::title))
        return seascape(p, t, px);
    if (t < cue::sea) {
        float2 q = p - heart(t);
        float r = length(q);
        float3 c = float3(.00052, .0011, .0052);
        c += float3(.005, .029, .113) * bell((q.y - .46 * q.x + .26 * cos(t * .85)) * 3.);
        c += fire * .054 * bell(r * 5.);
        c += glint(q, .32) * .53;
        c += violet * .022 * bell((r - .38) * 3.);
        return c;
    }
    float r = length(p);
    float3 c = float3(.00046, .00092, .0035);
    c += ice * .009 * bell(r * 2.8);
    c += fire * .019 * bell(length(p - float2(0, .154)) * 9.);
    c += glint(p - float2(0, .154), .32) * .93 * exp(-6. * (t - cue::title));
    return c;
}

kernel void backdrop(texture2d<half, access::write> target [[texture(0)]],
                     constant Frame& f [[buffer(0)]], uint2 xy [[thread_position_in_grid]]) {
    float2 p = (float2(xy) + .5) / float(f.height) - float2(1., .5);
    p.y = -p.y;
    float3 c = background(p, f, 1. / f.height);
    target.write(half4(half3(max(c, 0.f)), 1.h), xy);
}

kernel void integrate(texture2d<half, access::read> input [[texture(0)]],
                      texture2d<half, access::read_write> result [[texture(1)]],
                      constant Frame& f [[buffer(0)]], uint2 xy [[thread_position_in_grid]]) {
    half4 c = input.read(xy);
    if (f.weight < 1.)
        c = mix(result.read(xy), c, half(f.weight));
    result.write(c, xy);
}

constexpr sampler bilinear(coord::normalized, address::clamp_to_edge, filter::linear);

half3 blur(texture2d<half> tex, float2 uv, float rad) {
    float2 d = rad / float2(tex.get_width(), tex.get_height());
    half3 c = tex.sample(bilinear, uv).xyz * 4.h;
    c += tex.sample(bilinear, uv + d).xyz + tex.sample(bilinear, uv - d).xyz;
    c += tex.sample(bilinear, uv + float2(-d.x, d.y)).xyz +
         tex.sample(bilinear, uv + float2(d.x, -d.y)).xyz;
    c += 2.h * (tex.sample(bilinear, uv + float2(d.x, 0)).xyz +
                tex.sample(bilinear, uv - float2(d.x, 0)).xyz);
    c += 2.h * (tex.sample(bilinear, uv + float2(0, d.y)).xyz +
                tex.sample(bilinear, uv - float2(0, d.y)).xyz);
    return c * .0625h;
}

kernel void shrink(texture2d<half> input [[texture(0)]],
                   texture2d<half, access::write> target [[texture(1)]],
                   uint2 xy [[thread_position_in_grid]]) {
    float2 uv = (float2(xy) + .5) / float2(target.get_width(), target.get_height());
    target.write(half4(min(blur(input, uv, 1.33), half3(13.h)), 1.h), xy);
}

kernel void expandBloom(texture2d<half> input [[texture(0)]],
                        texture2d<half, access::read_write> target [[texture(1)]],
                        uint2 xy [[thread_position_in_grid]]) {
    float2 uv = (float2(xy) + .5) / float2(target.get_width(), target.get_height());
    target.write(half4(.93h * blur(input, uv, 1.23) + target.read(xy).xyz, 1.h), xy);
}

float3 expose(texture2d<half> base, texture2d<half> glow, float2 uv) {
    return float3(base.sample(bilinear, uv).xyz) + .062 * float3(glow.sample(bilinear, uv).xyz);
}

float3 ocean(texture2d<half> base, texture2d<half> glow, float2 uv, float t) {
    float horizon = .5 - horizonAt(t);
    float z = uv.y - horizon;
    float2 p = float2(uv.x * 2. - 1., z);
    float dist = 1. / (.22 + z);
    float2 q = float2(p.x * 6., 31.) * dist;
    float waves = .62 * noise(q + float2(t * .43, 1.8 * t)) + .26 * noise(q * 2.21 - .95 * t) +
                  .12 * noise(q * 5.7 + t);
    float disp = (waves - .5) * (.65 + z * 1.12) * ease(0., .085, z);
    float2 ref = float2(uv.x + .103 * disp, horizon - abs(z * 1.03 + disp));
    float3 c = expose(base, glow, ref) * (.39 + .51 * waves) * (.93 - z);
    c += fire * .19 * bell((p.x - heart(t).x + disp) * 14.) * power(1.29 * waves, 7.);
    c += ice * .16 * power(1.21 * waves, 12.);
    return c;
}

kernel void finish(texture2d<half> base [[texture(0)]], texture2d<half> glow [[texture(1)]],
                   constant Frame& f [[buffer(0)]], device const uchar4* type [[buffer(1)]],
                   device packed_ushort3* output [[buffer(2)]], uint2 xy [[thread_position_in_grid]]) {
    uint index = xy.y * f.width + xy.x;
    float2 uv = (float2(xy) + .5) / float2(f.width, f.height);
    float t = f.t;
    float v = length((uv - .5) * float2(1.24, 1.));
    float3 c;
    float3 highlights = 0.;
    if (cue::onPaper(t)) {
        c = float3(base.read(xy).rgb) - .024 * v;
    } else {
        c = expose(base, glow, uv);
        if (((t >= cue::rise && t < cue::macro) || (t >= cue::sea && t < cue::title)) &&
            uv.y > .5 - horizonAt(t))
            c = ocean(base, glow, uv, t);
        c *= 1. - .68 * smoothstep(.31, .86, v);
        highlights = max(c - .52f, 0.f);
        c = pow(c / (c + .61), float3(.548));
        c = saturate((c - .035) * 1.055 + .019);
    }
    // Optical transitions into the two changes of palette.
    float wash =
        .97 * ease(cue::rhythm - .25, cue::rhythm, t) * ease(cue::rhythm + .31, cue::rhythm, t);
    c = mix(c, paper, wash);
    c += milk * .12 * bell((t - cue::refine) * 11.);
    c += milk * .14 * bell((t - cue::splash - .02) * 12.);
    c += milk * .16 * bell((t - cue::macro) * 13.);
    float4 ink = float4(type[index]) / 255.;
    c = ink.rgb + (1. - ink.a) * c;
    float grain = hash2(float2(xy) + fract(t * .64) * 937.) + hash2(float2(xy.yx) + t * 239.) - 1.;
    c += grain * .0085 + (hash2(float2(xy)) - .5) * .004;
    float fade = ease(-.07, .51, t) * ease(cue::end, cue::title + 3.87, t);
    c = saturate(c * fade);
    if (HDR) {
        float visibility = fade * (1. - ink.a) * (1. - wash);
        c = hdrGrade(c, highlights * visibility);
    }
    output[index] = packed_ushort3(c * 65535.f + .5f);
}
