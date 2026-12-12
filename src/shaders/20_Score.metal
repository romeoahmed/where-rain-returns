constant float3 graphite = float3(.072, .11, .18);
constant float3 orange = float3(.99, .285, .049);
constant float3 paper = float3(.957, .951, .93);

float3 printDrop(float3 c, float2 p, float r, float a, float t, float aaWidth) {
    if (length(p) > r * a * 1.1 + aaWidth)
        return c;
    float3 col = bead(float3(.89, .94, 1), p, r, a, t, aaWidth);
    col = sqrt(saturate(col / (.35 + col)));
    return mix(c, col, aa(length(p / float2(1, a)) - r, aaWidth));
}

float3 rhythm(float2 p, float t, float px) {
    float s = t - cue::rhythm;
    float2 q = p + float2(.094, .103);
    float3 c = paper + float3(-.111, -.048, .018) * bell((p.x + p.y - .66 + .1 * s) * 1.88);
    float2 grid = abs(fract((q + float2(0, .021)) / .0296 + .5) - .5) * .0296;
    float area = ease(.012, .094, .477 - abs(q.x - .43)) * ease(.01, .075, .341 - abs(p.y));
    c = mix(c, graphite, .22 * aa(length(grid) - .00072, px * .6) * area);
    float lineY = 0.;
    for (int i = 0; i < noteCount; i++) {
        Drop n = phrase[i];
        float dt = s - n.time;
        float x = .94 * n.time / cue::period;
        float dx = q.x - x;
        float radius = radiusOf(n.key) * .126 + .007;
        float y = radius * 1.18 + .67 * sq(max(-dt, 0.f)) + .12 * max(-dt, 0.f);
        float strike = exp(-4.5 * abs(dt));
        float zoom = 1. + .14 * strike;
        lineY += .052 * strike * bell(dx * 24.) * sin(dx * 148. - dt * 19.);
        float guide = aa(abs(dx) - .00037, px * .65) * ease(.455, .32, q.y) * ease(-.02, .013, q.y);
        c = mix(c, graphite, guide * .21);
        if (dt < 0.) {
            c = printDrop(c, float2(dx, q.y - y), radius * zoom, 1.18, t + float(i) * 2, px * .78);
            c = mix(c, graphite,
                    aa(abs(dx) - .0012, px * .76) * ease(-.02, -.016, q.y) * ease(-.003, -.008, q.y) *
                        .65);
        } else {
            float len = .052 + .137 * (n.key - lowestKey) / (tineCount - 1);
            float endy = len * (1. - exp(-dt * 16.) * cos(dt * 22.));
            float2 k = float2(dx, q.y - endy);
            float m =
                aa(abs(dx) - .00105, px * .72) * ease(.0, .002, q.y) * ease(endy + .001, endy, q.y);
            float3 ink = mix(graphite, orange, exp(-dt * 2.2));
            c = mix(c, ink, m);
            c = mix(c, ink, aa(length(k) - (.008 + .006 * strike), px * .7));
            c = mix(c, orange,
                    .77 * aa(abs(length(k) - .078 * (1. - exp(-dt * 2.5))) - .0009, px) *
                        exp(-dt * 2.75));
            c = mix(c, orange,
                    aa(abs(dx) - .002, px) * ease(-.027, -.024, q.y) * ease(-.006, -.009, q.y));
        }
    }
    float head = q.x - .94 * s / cue::period;
    float ink = aa(abs(head) - .001, px) * ease(.45, .42, q.y) * ease(-.17, -.14, q.y);
    c = mix(c, orange, .85 * ink);
    c = mix(c, orange, aa(abs(head) - .008, px) * ease(.45, .447, q.y) * ease(.44, .443, q.y));
    float line =
        aa(abs(q.y - lineY) - .00087, px * .72) * ease(-.036, -.033, q.x) * ease(.951, .949, q.x);
    c = mix(c, graphite, line);
    return c;
}

float3 pitch(float2 p, float t, float px) {
    float s = t - cue::pitch;
    float2 slope = 0.;
    float contour = 0., centerDot = 0.;
    for (int i = 0; i < noteCount; i++) {
        Drop note = phrase[i];
        float dt = s - note.time;
        if (dt < -.7 || dt > 2.8)
            continue;
        float2 q = p - poolXY(note);
        float r = length(q);
        float R = radiusOf(note.key);
        float age = max(dt, 0.f);
        float scale = R * (1. - exp(-age * 6.)) + .017 * age;
        float amp = ease(-.01, .05, dt) * exp(-1.22 * age);
        float w = (r - scale) / (.018 + .13 * R);
        float wave =
            amp * (.42 * sin(4. * w) * bell(.52 * w) + .15 * sin(4.1 * w) * bell(.27 * (w + 3.4)));
        slope += q / max(r, .0001) * wave;
        float ring = aa(abs(r - scale) - .00097, px * .8);
        contour = max(contour, ring * ease(-.01, .02, dt) * ease(1.1, .38, dt));
        centerDot = max(centerDot, aa(r - .006 - .005 * exp(-7. * age), px * .8) * ease(-.1, 0., dt) *
                                       ease(1.35, .7, dt));
    }
    float h = p.y + .27 * p.x + .24 * sin(p.x * 3. - t * .6);
    slope += float2(.2 * noise(p * 4 + t * .15) - .14, .09 * sin(8. * h));
    float3 d = reflect(float3(0, 0, -1), normalize(float3(slope, 1.)));
    float a = d.y - .49 * d.x + .12 * sin(5. * d.x + t);
    float3 c = mix(float3(.32, .59, .88), float3(.99, .984, .965), ease(-.74, .13, a));
    c += .14 * bell((a + .09) * 25.);
    c = mix(c, float3(.09, .18, .36), bell((a + .48) * 16.) * .91);
    c = mix(c, float3(.95, .69, .44), bell((a - .36) * 15.));
    c = mix(paper, c, ease(-.4, -.04, p.x) * .95);
    c = mix(c, graphite, .45 * contour);
    c = mix(c, orange, centerDot);
    return c;
}
