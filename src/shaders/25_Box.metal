// Analytic solid geometry for the movement. The x axis runs down the axle.
// The drum turns once per phrase. A pin reaches the comb at phase zero.
namespace box {
constant float3 brass = float3(.93, .49, .149);
constant float3 nickel = float3(.29, .36, .48);
constant float3 enamel = float3(.027, .061, .095);
constant float3 axis = float3(0., .115, 0.);

struct Hit {
    float d;
    float3 normal;
    float3 metal;
    float edge;
    float glow;
};

struct Ray {
    float3 o, v;
};

float3 orient(float3 v, float yaw, float tilt, float bank) {
    v.xy = rotate(v.xy, bank);
    v.yz = rotate(v.yz, -tilt);
    v.xz = rotate(v.xz, -yaw);
    return v;
}

float3 lights(float3 d) {
    float s = d.y - .15 * d.x;
    float3 c = float3(.042, .065, .108) + float3(.126, .232, .45) * bell((s - .22) * 4.);
    c += float3(.64, .88, 1.) * (2.9 * bell((s - .41) * 16.) + .41 * bell((s - .42) * 4.)) *
         ease(1., -.18, d.x);
    c += float3(1., .76, .54) * (2. * bell((s + .32) * 14.) + .54 * bell((s + .52) * 3.));
    c += milk * 6. * bell((d.x + .4) * 24.) * bell((d.z - .52) * 2.);
    c += ice * 3. * bell((s + .77) * 41.);
    c += milk * .91 * bell((s - .83) * 6.);
    return c;
}

// Intersect the side wall and the two end caps of a closed spindle.
void cylinder(Ray ray, float x, float halfWidth, float radius, float3 pigment, float turn,
              thread Hit& hit, bool main = false) {
    float3 o = ray.o - axis - float3(x, 0, 0);
    float3 v = ray.v;
    float a = dot(v.yz, v.yz), b = dot(o.yz, v.yz);
    float disc = b * b - a * (dot(o.yz, o.yz) - radius * radius);
    if (disc <= 0.)
        return;
    float side = (-b - sqrt(disc)) / a;
    float inv = 1. / (v.x + (v.x >= 0 ? .000001 : -.000001));
    float2 ends = (float2(-halfWidth, halfWidth) - o.x) * inv;
    float cap = min(ends.x, ends.y);
    float t = max(side, cap);
    if (t > min(max(ends.x, ends.y), (-b + sqrt(disc)) / a) || t >= hit.d)
        return;
    float3 q = o + v * t;
    float r = length(q.yz);
    float angle = atan2(q.y, q.z) + turn;
    float rim = radius - r;
    float end = halfWidth - abs(q.x);
    float3 outward = float3(0., q.yz / max(.0001, r));
    float3 lateral = float3(sign(q.x), 0, 0);
    float edge = side > cap ? end : rim;
    float3 n = side > cap ? normalize(outward + .49 * lateral * bell(end * 204.))
                          : normalize(lateral + outward * .8 * bell(rim * 200.));
    if (side > cap) {
        if (main) {
            float tooth = q.x / pitchStep;
            float ring = .5 - abs(fract(tooth) - .5);
            float measure = fract((angle - contact) / tau * 32.);
            float notches = bell((measure - .5) * 24.) * ease(.445, .484, abs(q.x));
            pigment *= .84 + .16 * sin(tooth * 6.283);
            pigment = mix(pigment, brass, .58 * bell((ring - .5) * 16.) + notches);
            pigment += float3(.07, .046, .03) * power(.5 + .5 * cos(angle * 32.), 13.);
            n = normalize(n + float3(.022 * sin(258. * q.x), 0, 0));
            edge = min(edge, abs(ring - .5) * pitchStep + .0014);
        } else {
            pigment *= .73 + .27 * sq(sin(angle * 27.));
            float k = sin(54. * angle);
            n.yz = rotate(n.yz, .063 * k);
        }
    } else {
        float rings = bell((r - radius * .85) * 329.) + bell((r - radius * .68) * 254.);
        float slots = bell(sin(angle * 9.) * 4.) * bell((r - radius * .55) * 66.);
        pigment *= 1. - .73 * max(rings, slots);
        n = normalize(n + outward * (.17 * rings + .026 * sin(r * 264.)));
        edge *= 1. - .92 * rings;
    }
    hit = {t, n, pigment, edge, 0.};
}

void block(Ray ray, float3 center, float3 halfSize, float3 pigment, float glow, thread Hit& hit) {
    float3 inv = 1. / (ray.v + float3(1e-7));
    float3 at = (center - ray.o) * inv, span = abs(inv) * halfSize;
    float3 near = at - span;
    float t = max(near.x, max(near.y, near.z));
    if (t > min(at.x + span.x, min(at.y + span.y, at.z + span.z)) || t > hit.d)
        return;
    float3 p = ray.o + t * ray.v - center;
    float3 b = halfSize - abs(p);
    float3 face = 1. - smoothstep(.0, .004, b);
    float3 n = normalize(face * sign(p));
    float edge = b.x + b.y + b.z - max(b.x, max(b.y, b.z));
    hit = {t, n, pigment, edge, glow};
}

void pin(Ray ray, float3 center, float r, float glow, thread Hit& hit) {
    float3 o = ray.o - center;
    float b = dot(o, ray.v), d = b * b - dot(o, o) + r * r;
    if (d <= 0.)
        return;
    float t = -b - sqrt(d);
    if (t > hit.d)
        return;
    float3 n = normalize(o + t * ray.v);
    hit = {t, n, brass * 1.52, sqrt(d) * .25, glow};
}

float3 scene(float2 uv, constant Frame& frame, float px) {
    float time = frame.t;
    bool drawing = time < cue::refine;
    bool solo = time >= cue::recital;
    float u = (time - cue::design) / cue::period;
    float beat = fract(u + 1e-6);
    float turn = beat * tau;
    float split = drawing ? .094 * (1. - ease(.19, .85, u)) : 0.;
    float yaw = drawing ? .75 - .69 * ease(0., 1., u)
                : solo  ? .45 * cos(3.06 * beat)
                        : -.52 + .48 * beat;
    float tilt = drawing ? .34 : .22 + .12 * sin(u * 3. + .67);
    float bank = drawing ? .08 : solo ? -.22 + .33 * beat : .11;
    float scale = drawing ? .485
                  : solo  ? .718 + .92 * exp(-6.4 * beat)
                          : .625 + .073 * ease(0., 1., beat);
    float2 location = drawing ? float2(.417, .081)
                      : solo  ? float2(0., .036)
                              : float2(.529 + .021 * beat, .042);
    float2 p = (uv - location) / scale;
    float3 ro = orient(float3(0., 0., 3.45), yaw, tilt, bank);
    float3 rd = orient(normalize(float3(p, -3.45)), yaw, tilt, bank);
    Ray ray = {ro, rd};
    Hit hit = {100., float3(0), float3(0), 1., 0.};
    cylinder(ray, 0., .535, .261, float3(.13, .24, .32), turn, hit, true);
    cylinder(ray, 0., .91 + split, .043, brass, turn, hit);
    for (int j = -1; j <= 1; j += 2) {
        float x = .55 + split;
        cylinder(ray, j * x, .026, .295, brass, turn, hit);
        cylinder(ray, j * (x + .047), .021, .277, enamel, turn, hit);
        cylinder(ray, j * (x + .088 + split), .018, .306, brass, turn, hit);
        cylinder(ray, j * (x + .132 + split), .024, .121, nickel, turn, hit);
        cylinder(ray, j * (x + .171 + split), .018, .092, brass, turn, hit);
        // Bearing blocks, brass inlay and bosses.
        block(ray, float3(j * .755, -.136 - split * 2., 0), float3(.036, .314, .11), enamel, 0., hit);
        cylinder(ray, j * .807, .034, .127, brass, turn, hit);
        cylinder(ray, j * .852, .012, .082, enamel, turn, hit);
    }
    float loudest = 0.;
    float3 keyLight = 0.;
    for (int i = 0; i < noteCount; ++i) {
        Pin peg = frame.pins[i];
        float extension = 1. + split / pinRadius;
        float3 tip = axis + float3(peg.x, peg.y * extension, peg.z * extension);
        pin(ray, tip, .018, peg.light * 3., hit);
        if (peg.light > loudest) {
            keyLight = tip;
            loudest = peg.light;
        }
    }
    float lower = split * 1.58;
    // A ray crosses only a few adjacent tines in the comb's thin depth slab.
    float combX = ro.x + rd.x * (pinRadius - ro.z) / rd.z;
    int first = int(round(combX / pitchStep + combCenter));
    for (int j = max(0, first - 2); j <= min(tineCount - 1, first + 2); ++j) {
        float fire = frame.ringing[j];
        float x = (j - combCenter) * pitchStep;
        float y = -.188 - lower;
        float z = .269 + .009 * fire * sin(beat * 313.);
        block(ray, float3(x, y, z), float3(.020, .181, .010), nickel, fire * 1.42, hit);
        block(ray, float3(x, y + .161, z + .010), float3(.021, .016, .008), brass, fire * 3.2, hit);
        block(ray, float3(x, y - .139, z + .008), float3(.019, .033 - .001 * j, .009), brass, 0., hit);
    }
    block(ray, float3(0, -.414 - lower, .22), float3(.619, .056, .125), enamel, 0., hit);
    block(ray, float3(0, -.373 - lower, .31), float3(.615, .018, .041), brass, 0., hit);
    block(ray, float3(0, -.501 - lower, -.018), float3(.856, .046, .402), enamel, 0., hit);
    block(ray, float3(0, -.488 - lower, -.018), float3(.86, .005, .404), brass, 0., hit);
    for (int j = -1; j <= 1; j += 2)
        pin(ray, float3(j * .566, -.407 - lower, .343), .023, 0., hit);
    if (drawing) {
        float2 grid = abs(fract((uv - .01) * 25. + .5) - .5) * .04;
        float line = aa(min(grid.x, grid.y) - .00035, px * .73) * ease(-.41, .56, uv.x);
        float3 paperColor =
            paper - line * float3(.14, .109, .063) - float3(.091, .036, -.016) * ease(-.18, .83, uv.x);
        if (hit.d > 10.)
            return paperColor;
        float stroke = aa(hit.edge - .0018, px * 1.4);
        float3 ink = mix(graphite, orange, saturate(hit.glow));
        float lit = dot(hit.normal, normalize(float3(-.2, .78, .54)));
        float3 c = mix(paperColor, ink, .15 + .22 * (1. - lit));
        return mix(c, ink, max(.92 * stroke, hit.glow * .33));
    }
    float3 room = float3(.00057, .00136, .0047) +
                  float3(.006, .037, .104) * bell(length(p - float2(.0, .26)) * 1.4) +
                  float3(.12, .028, .009) * bell(length(p + float2(.58, .18)) * 2.);
    if (hit.d > 10.)
        return room;
    float3 pos = ro + hit.d * rd;
    float3 n = hit.normal;
    float3 r = reflect(rd, n);
    float rim = power(1. - abs(dot(n, rd)), 4.);
    float3 albedo = hit.metal;
    float anisotropy = .84 + .16 * noise(pos.xy * float2(181., 300.) + pos.z * 93.);
    // The drum and rail occlude the comb. Alternate ground steel and brass reflections.
    float bevel = bell(hit.edge * 461.);
    float occ = .96 - .72 * bell((pos.y + .025) * 16.) * ease(.32, .237, pos.z);
    occ *= 1. - .68 * bell((pos.y + .33) * 21.) * ease(.35, .27, pos.z);
    float3 c = albedo * lights(r) * anisotropy * .77 + .014 * albedo;
    if (pos.z > .253 && pos.z < .30 && pos.y < 0.) {
        c *= .25 + .45 * sq(cos(pos.x * 5. + 3. * u + pos.y * 7.));
        c += bevel * float3(.14, .221, .39);
    }
    c *= occ;
    c += albedo * .24 * power(abs(dot(n, normalize(float3(.42, .36, .71)))), 31.);
    c += float3(.026, .046, .071) * bell((pos.y + .386) * 16.) * ease(.24, .28, pos.z);
    c += milk * (.045 + .22 * rim) * bell(hit.edge * 448.);
    c += float3(1., .36, .054) * hit.glow * (1. + bell(hit.edge * 253.) * 2.);
    c += float3(.78, .31, .074) * .13 * loudest * bell((pos.y + .04) * 11.);
    c += ice * .42 * rim + fire * .101 * power(-r.y, 3.);
    c *= .32 + .68 * ease(-.68, .19, pos.y);
    // A pin catches the key light only as it brushes the steel.
    float3 at = keyLight - ro;
    float distanceToPin = length(at - rd * dot(at, rd));
    c += loudest * (milk * 4. * bell(distanceToPin * 68.) +
                    float3(1., .31, .02) * .63 * bell(distanceToPin * 11.));
    return mix(room, c, solo ? 1. : ease(-.084, .128, uv.x));
}
} // namespace box
