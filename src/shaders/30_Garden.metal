// The camera moves from inside the stamens to an establishing shot.
float2 heart(float t) {
    if (t < cue::macro)
        return float2(0., -.19 + .305 * ease(cue::rise, cue::macro, t));
    if (t < cue::bloom)
        return float2(-.44 + .38 * ease(cue::rise + 2.10, cue::rise + 5.80, t),
                      -.19 + .05 * (t - cue::macro));
    if (t < cue::sea)
        return float2(.12 * (1. - ease(cue::bloom, cue::title - 6.20, t)), .015);
    return mix(
        float2(.329 - .062 * ease(cue::sea, cue::title, t), .134 + .014 * cos((t - cue::sea) * 1.2)),
        float2(0, .154), ease(cue::title - 0.85, cue::title, t));
}

float petalScale(float t) {
    if (t < cue::bloom)
        return 1.23 - .45 * ease(cue::macro, cue::rise + 5.50, t);
    if (t < cue::sea)
        return .408 + .45 * exp(-(t - cue::bloom) * .93) + .027 * ease(cue::title - 6.50, cue::sea, t);
    return (.243 + .03 * ease(cue::sea, cue::title - 2.20, t)) *
           (1. - .98 * power(ease(cue::title - 1.34, cue::title + 0.05, t), 2.6));
}

float3 viewFlower(float3 p, float t) {
    float angle = t < cue::bloom ? -1.29 + .24 * (t - cue::macro)
                  : t < cue::sea ? .95 - .29 * (t - cue::bloom)
                                 : -.32 + .065 * (t - cue::sea);
    p.xy = rotate(p.xy, .17 * (t - cue::rise) + 4.896);
    p.yz = rotate(p.yz, angle);
    p.xz = rotate(p.xz, t < cue::sea ? .54 * cos((t - cue::rise) * .81 + 23.328)
                                     : .19 * sin(t - cue::rise + 28.8));
    p.xy = rotate(p.xy, t < cue::sea ? -.66 - .28 * (t - cue::macro) : .39);
    float pers = 3.55 / (3.55 - p.z);
    return float3(p.xy * pers * petalScale(t) + heart(t), p.z);
}

float unfold(float t) {
    if (t < cue::bloom)
        return .08 + .51 * ease(cue::rise + 2.20, cue::rise + 5.20, t);
    return .29 + .71 * ease(cue::rise + 4.58, cue::title - 6.53, t) -
           .31 * ease(cue::title - 1.20, cue::title - 0.05, t);
}

// A cup-shaped surface with a fluted edge and veins running from root to lip.
float3 blade(float u, float v, uint index, float time) {
    float3 h = seed(index + 1200);
    float layer = index < 12 ? 0. : index < 22 ? 1. : index < 30 ? 2. : 3.;
    float count = 12. - 2. * layer;
    float angle = tau * index / count + layer * 1.87 + .24 * (h.z - .5);
    float open = unfold(time);
    float theta = 1.6 - 1.62 * open + .29 * layer + (h.x - .5) * .34;
    float width = power(sin(pi * power(u, 1.24)), .61);
    float len = (1.07 - .136 * layer) * (.89 + .23 * h.y);
    float waves = sin(angle * 2. + time * 1.3 + u * 6. + v * 4.);
    float bend = theta + .49 * (1. - u) - .47 * u * u + .27 * sin(pi * u);
    float along = u * len;
    float3 p = float3(along * cos(bend) + .012, v * width * (.243 - .018 * layer),
                      along * sin(bend) + .094 * width * v * v + .045 * layer);
    p.y += .062 * sin(pi * u) * cos(time + angle) + .078 * u * u * sin(angle * 6.);
    p.z += .032 * waves * width + .014 * cos(v * 15. + 5. * u + angle) * u * u +
           .043 * u * sin(time * 1.1 + angle);
    p.xy = rotate(p.xy, angle + .21 * sq(u) + .11 * cos(angle + time * .6) * u);
    return p;
}

struct Fabric {
    float4 pos [[position]];
    float2 uv;
    float3 norm;

    float2 tint;
};

vertex Fabric blossom(uint k [[vertex_id]], uint strip [[instance_id]],
                      constant Frame& f [[buffer(0)]]) {
    uint index = strip / 64;
    float u = .0001 + .9998 * float(k / 2) / 160;
    float v = float(strip % 64 + (k % 2)) / 32. - 1.;
    float t = f.t;
    float3 a = viewFlower(blade(u, v, index, t), t);
    float3 du = viewFlower(blade(min(.99999f, u + .0008), v, index, t), t) - a;
    float3 dv = viewFlower(blade(u, v + .002, index, t), t) - a;
    float3 n = normalize(cross(du, dv));
    float hue = seed(index + 1200).z;
    return {float4(a.x, 2. * a.y, 0., 1.), float2(u, v), n, float2(hue, t)};
}

fragment half4 silk(Fabric i [[stage_in]]) {
    float u = i.uv.x, v = i.uv.y;
    float t = i.tint.y, h = i.tint.x;
    float3 n = normalize(i.norm);
    float rim = power(1. - abs(n.z), 3.5);
    float edge = 1. - abs(v);
    float filament = (v + .19 * u + .046 * sin(8. * u + h * 33. + v * 4.));
    float veins = power(.5 + .5 * cos(247. * filament), 7.) * ease(.25, .01, fwidth(filament) * 10.);
    float fibers = .6 + .32 * cos(67. * filament) + .08 * sin(123. * u + 94. * v);
    float silk = abs(dot(n, normalize(float3(.34, .79, .5))));
    float gleam = bell((silk - .65) * 16.);
    float tip = power(u, 6.);
    float lit = .47 + .53 * sq(sin(5. * u + 4. * n.y + 2. * h + t * 1.45));
    float3 color = mix(azure, cyan, .5 + .5 * n.x);
    color = mix(color, mix(violet, float3(1, .069, .045), h), ease(.36, .87, h + .29 * n.y));
    color = mix(color, mix(fire, milk, .41), ease(.38, .06, u));
    if (t < cue::bloom)
        color = mix(color, float3(1, .13, .005), .28);
    float density = .023 + .055 * gleam + .11 * veins + .14 * rim + .09 * bell(v * 37.);
    density += .036 * bell(edge * 17.);
    float3 c = (color + .1 * gleam) * density * lit * (.36 + fibers) * (.57 + .39 * u);
    c += color * (.69 * bell(edge * 129.) + .032 * tip);
    c += mix(color, milk, .37) * 1.26 * rim * (.14 + gleam);
    c += fire * .3 * bell((u - .184) * 7) * fibers;
    c += color * .076 * bell((u - fract(t * .83 + h)) * 30.);
    return half4(half3(c * (t < cue::bloom ? .32 : .69)), 1.h);
}

struct Spark {
    float4 pos [[position]];
    float2 q;
    half3 tint;
    float shape;
};

vertex Spark points(uint vertexId [[vertex_id]], uint idx [[instance_id]],
                    constant Frame& f [[buffer(0)]], constant int& layer [[buffer(1)]]) {
    float t = f.t;
    float2 p = 0., size = 0.;
    float angle = 0, kind = 0;
    float3 col = 0.;
    float3 rnd = seed(idx);
    float3 rnd2 = seed(idx + 47319);
    float px = 1. / f.height;
    if (layer == 0) {
        // Rain or embers outside the focal plane.
        float z = power(rnd.z, 5);
        float speed = mix(.04, .27, rnd2.z);
        bool fall = t < cue::hello;
        float y = fract(rnd.y + t * speed * (fall ? -1. : .42));
        p = float2(2.2 * (rnd.x - .5) + .049 * cos(t * .58 + idx), 1.3 * (y - .5));
        float bokeh = power(rnd2.x, 22.);
        float width = .00033 + .0013 * z + .023 * bokeh * z;
        size = float2(width) + (px * .5);
        if (fall && bokeh < .01) {
            size.y += .021 * rnd.z * speed * 6.;
            angle = .085;
        }
        col = mix(ice, milk, rnd2.y) * (.3 + .7 * sq(sin(t * 1.36 + idx))) * (.018 + .53 * z) *
              (.06 + .94 * bell(6. * bokeh));
        if (bokeh > .1)
            kind = 1.;
        if (t < cue::splash)
            col *= .29 * ease(-.46, .38, p.x);
        if (t >= cue::splash && t < cue::hello)
            col *= .46;
        if (t >= cue::hello && t < cue::listen)
            col *= .32 * ease(-.55, .25, p.x);
        if (t >= cue::code && t < cue::request)
            col *= .54 * ease(-.62, .32, p.x);
        if (t >= cue::request && t < cue::rise)
            col *= .052;
        if (t >= cue::sea)
            col *= .63 * ease(-.18, .08, p.y);
    } else if (layer == 1) {
        float s = t - cue::splash;
        float a = rnd.y * tau;
        float r = (.04 + .39 * sqrt(1.7 * s)) * (.68 + .64 * rnd.x);
        float tilt = .32 + .68 * ease(.35, 2.4, s);
        float h = (.45 + 1.08 * power(rnd.z, 3.)) * s - 1.32 * s * s;
        p = float2(cos(a), sin(a) * tilt) * r + float2(0, -.105 * (1. - ease(.1, 2.4, s)) + h);
        float w = .00084 + .006 * power(rnd2.y, 4.);
        size = float2(w, 1.21 * w);
        kind = 2.;
        col = mix(ice, milk, rnd2.x) * ease(0., .025, h) * (.03 + 1.52 * power(rnd2.z, 4.));
    } else if (layer == 2) {
        // A torus of fine, illuminated fibres. Each strand takes a slightly
        // different path, so the silhouette changes even at constant radius.
        uint strand = idx / 1100;
        float3 h = seed(strand);
        float s = t - cue::hello;
        float a = tau * float(idx % 1100) / 1100.;
        float b = tau * h.x;
        float open = ease(0., 1.44, s);
        float twist = 3. * a + .66 * s + .49 * sin(2. * a - s * .51);
        float tube = .102 * (.59 + .41 * cos(5. * a + .7 * s)) + .019;
        float radius = .252 + .039 * sin(5. * a + s * .69);
        float d = b + twist;
        float inner = cos(b) * tube;
        float outer = sin(b) * (.042 + .04 * sin(4. * a + s));
        float2 local = rotate(float2(inner, outer), twist);
        float r = radius + local.x;
        float3 pt = float3(r * cos(a), r * sin(a), local.y + .095 * sin(3. * a + s * .87));
        pt.yz = rotate(pt.yz, .51 * cos(.84 * s));
        pt.xz = rotate(pt.xz, .54 * sin(.98 * s));
        pt.xy = rotate(pt.xy, .49 * s);
        float pull = power(1. - open, 2.);
        p = center(t) + pt.xy / (1. - pt.z * .94) * (1.024 + .072 * cos(1.9 * s) + 1.85 * pull);
        p += .036 * (h.xy - .5) * pull;
        float w = .00111 + .00068 * h.y + .00094 * abs(pt.z);
        size = float2(w + px * .3);
        float phase = fract(a / tau - .18 * s + h.y);
        float runner = bell((phase - .49) * 104.);
        float3 tint = mix(azure, cyan, .5 + .49 * sin(d + .8 * s));
        tint = mix(tint, mix(fire, milk, .19), ease(.32, .91, cos(b + .48 * s)));
        if (h.z > .83)
            tint = mix(tint, float3(.94, .92, 1.), .69);
        float value =
            (.014 + .16 * power(h.z, 6.)) * (.59 + .41 * cos(d * 2.4 + a)) * (1.12 + 2.8 * pt.z);
        col = tint * (value + runner * .91) * sq(w / size.x) * ease(-.06, .46, s);
    } else if (layer == 3) {
        float s = t - cue::code;
        uint j = idx / 1600;
        float u = float(idx % 1600) / 1599.;
        float v = float(j) / 108.;
        float3 h = seed(j);
        float dt = s - phrase[j % noteCount].time;
        float excitation = exp(-3.3 * max(0.f, dt)) * ease(-.05, 0., dt);
        float phase = s * 1.1 + 23.76 + u * 5.7 + v * 3.;
        float3 strand = float3((u - .5) * 2.42, (v - .5) * .54, .21 * cos(v * 5.6 + s * .71));
        strand.yz = rotate(strand.yz, phase);
        strand.y += .146 * sin(u * 6. - s * .83 + v * 1.28) +
                    .086 * excitation * sin(51. * u + dt * 27.) * bell((u - .64) * 6);
        strand.xy = rotate(strand.xy, .77);
        p = strand.xy / (1. - strand.z * .62) + float2(.49, -.069);
        float depth = bell((strand.z - .103) * 7.);
        float w = .00144 + .0041 * (1. - depth);
        size = float2(w) + px * .34;
        float3 tint = mix(azure, ice, h.y);
        if (j % 11 == 0)
            tint = milk;
        col = mix(tint, fire, excitation) * (.12 + .92 * depth) * (.17 + .69 * h.x);
        col += milk * 7 * bell((u - .34 - dt * .94) * 160.) * excitation;
        col *= sq(.00165 / size.x) * ease(-.37, .13, p.x);
    } else if (layer == 4) {
        float s = t - cue::rise;
        float z = rnd.z;
        float speed = .12 + 1.21 * power(rnd2.y, 3.);
        float v = fract(rnd.y + speed * s * .475);
        float radius = (.001 + 1.4 * power(rnd.x, 1.34));
        float a = tau * rnd2.x;
        float g = v - .46;
        if (t < cue::macro || t >= cue::sea) {
            float2 o = t < cue::macro ? float2(0., -.20) : float2(heart(t).x, -.165);
            p = o + float2(cos(a) * radius * (1. + .4 * v), v * 1.25 + radius * sin(a) * .079);
            p.x += .045 * sin(2.7 * v + 4. * a + s) * v;
            float w = .00038 + .00136 * power(z, 5);
            size = float2(w + px * .41, w * 1.5 + .042 * speed * power(z, 4.));
            col = mix(ice, fire, rnd2.z) * (.007 + .21 * power(z, 4.)) * ease(0., .05, v) *
                  ease(.73, .04, v);
            if (t >= cue::sea)
                col *= .6 * ease(cue::title, cue::title - 1.10, t);
            if (t < cue::macro)
                col *= 1. + 2. * bell(radius * 7);
        } else {
            float d = .07 + 1.55 * power(v, 1.38);
            float3 pos = float3(cos(a), sin(a), g) * d;
            pos.z += z - .5;
            pos.xy = rotate(pos.xy, .36 * s + .51 * d);
            p = pos.xy / (1.06 - .49 * pos.z) + heart(t);
            float w = .00057 + .0028 * power(z, 4.) + .012 * power(z, 22.);
            size = float2(w, w + .004 * speed * d) + px * .32;
            angle = a + .36 * s + .51 * d - pi * .5;
            kind = z > .86 ? 1. : 0.;
            col = mix(ice, fire, rnd2.z) * (.002 + .95 * power(rnd.x, 6.)) * bell((z - .43) * 2.8) *
                  ease(.05, .26, d);
        }
    } else {
        // Fine gold stamens and pollen at the centre of the flower.
        uint j = idx / 960;
        float3 h = seed(j + 6767);
        float u = float(idx % 960) / 960.;
        float a = h.x * tau + u * .76 + .42 * sin(t + h.y * 6.);
        float r = power(u, 1.35) * (.076 + .236 * h.y) * (.76 + .24 * unfold(t));
        float3 pt = float3(r * cos(a), r * sin(a), u * (.19 + .21 * h.z) + .046 * sin(pi * u));
        if (h.y > .91)
            pt.z *= .49;
        float3 v = viewFlower(pt, t);
        float tip = ease(.965, .995, u);
        p = v.xy;
        float w = .0013 * petalScale(t);
        size = float2(w * (1. + 3.6 * tip) + .00032 + px * .43);
        col = mix(fire, milk, tip) * (.0047 + tip * .39) * (.14 + .86 * power(h.z, 2.));
        col *= min(1.f, sq(.00156 / size.x)) * smoothstep(.0, .31, u);
    }
    float2 q = float2(vertexId & 1, vertexId >> 1) * 2. - 1.;
    p += rotate(q * size, angle);
    return {float4(p.x, p.y * 2., 0., 1.), q, half3(col), kind};
}

fragment half4 light(Spark i [[stage_in]]) {
    float v = dot(i.q, i.q);
    float alpha = sq(max(0.f, 1. - v));
    if (i.shape == 1.)
        alpha = (.22 + .34 * bell((v - .82) * 9.)) * aa(v - .85, .15);
    if (i.shape == 2.)
        alpha = (.03 + bell((v - .65) * 8.) + .99 * bell(length(i.q - float2(-.35, .39)) * 4.)) *
                aa(v - .83, .17);
    return half4(i.tint * half(alpha), 1.h);
}
