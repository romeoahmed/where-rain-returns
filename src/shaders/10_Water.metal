// A studio of luminous ribbons, with a low horizon reflected in the liquid.
float3 studio(float3 d, float t) {
    float z = d.z, y = d.y, x = d.x;
    float h = y + .10 + .075 * sin(x * 5. + z * 3. + t * 1.3) + .02 * x;
    float3 c = float3(.00065, .002, .009) + float3(.002, .021, .12) * (.5 + .5 * z);
    c += float3(.07, .25, .7) * bell((h - .22) * 3.8);
    c += float3(.48, .85, 1) * bell((h - .035) * 17.) * (.3 + .7 * sq(z));
    c += fire * 3.8 * bell((h + .025) * 35.) * bell((x - .19) * 2.);
    c *= .04 + .96 * ease(-.04, .01, h);
    c += float3(.1, .48, 1.6) * bell(16 * (h + .093)) * bell((x + .4) * 2);
    c += float3(.09, .27, .9) * bell(8 * (h + .37 - .22 * x));
    float a = sin(.6 * t) * .4;
    float3 l = normalize(float3(-.66, .53, z * .12 + .47 + a));
    c += float3(.68, .87, 1) * 16 * power(dot(d, l), 38);
    c += float3(.28, .68, 1) * 12 * power(dot(d, normalize(float3(.8, .24, -.6))), 90);
    c += milk * 34 * power(dot(d, normalize(float3(.3, -.15, 1.))), 180);
    c += float3(.26, .48, 1) * 2.2 * power(dot(d, normalize(float3(.1, -.95, -.44))), 14);
    c += float3(.45, .75, 1) * bell(15 * (x + .54 + .27 * y)) * ease(.21, .8, y) * 12;
    return c;
}

float3 bead(float3 bg, float2 p, float r, float a, float t, float blur) {
    float2 q = p / r;
    q.y /= a;
    q.x *= 1. + .085 * q.y * (a - 1.);
    float l = length(q);
    float w = min(.48, blur / r);
    if (l > 1. + w)
        return bg;
    float3 n = normalize(float3(q.x, q.y / a, sqrt(saturate(1. - l * l)) + .001));
    float3 eye = float3(0, 0, -1), refl = reflect(eye, n);
    // Internal chord and the outgoing ray at the far interface.
    float3 v = refract(eye, n, 1. / 1.336);
    float3 exitN = normalize(n - 2. * dot(v, n) * v);
    float3 through = refract(v, -exitN, 1.336);
    float f = .022 + .978 * power(1. - n.z, 4.);
    float3 transmitted = studio(through, t);
    transmitted.r = studio(normalize(through + .023 * float3(q, 0)), t).r;
    transmitted.b = studio(normalize(through - .032 * float3(q, 0)), t).b;
    float3 bounce = reflect(v, exitN);
    float3 backN = normalize(exitN - 2. * dot(bounce, exitN) * bounce);
    float3 secondary = studio(refract(bounce, -backN, 1.336), t);
    float shadow =
        .076 + .81 * ease(-.24, .13, through.y + .185 * through.x + .08 * cos(through.x * 7. + t));
    float3 c = mix(transmitted * float3(.42, .57, .84) * shadow, studio(refl, t) * 1.38, f) +
               (.008 + .27 * f) * secondary;
    c += float3(.16, .42, .74) * bell((l - .8) * 23.) * ease(.25, .8, -n.y) * .95;
    c += fire * .31 * bell((l - .92) * 122) * ease(-.32, .6, n.x);
    c += float3(.05, .28, 1) * bell((l - .925) * 30.) * sq(n.y + .48);
    c += float3(.65, .82, 1) * bell((l - .994) * 200.) * (.2 + 1.6 * abs(n.x + n.y));
    c += glint(q - float2(-.53, .79), .23) * .78;
    c += glint(q - float2(.49, -.66), .13) * .65;
    return mix(bg, c, aa(l - 1, w));
}

float3 falling(float2 p, float t, float pixel) {
    float down = power(ease(3.81, 5.12, t), 2.2);
    float r = .251 - .042 * ease(0., cue::splash, t);
    float2 o = float2(.36 + .04 * cos(t * .84), .122 - .054 * t - .84 * down);
    float2 v = rotate(p, -.25 + .035 * t);
    float cloud = noise(v * float2(2.7, 5.) + t * .18) * .28;
    float stripe = v.y + .05 * sin(v.x * 4. - t * .7) + cloud * .35;
    float3 c = float3(.0004, .0018, .008);
    c += float3(.006, .049, .23) * bell((stripe - .37) * 4) * ease(-.63, .55, p.x);
    c += float3(.018, .16, .53) * bell((stripe + .27) * 6.1) * ease(-.28, .89, p.x);
    c += float3(.096, .33, .57) * bell((stripe + .32) * 8.) * bell((p.x - .65) * 2);
    c += fire * .23 * bell((stripe + .32) * 10) * bell((p.x - .78) * 7.);
    c += azure * .058 * bell((p.y + .39) * 7.) * bell((p.x + .64) * 2.3);
    c += float3(.016, .07, .16) * bell(length(p - o) / r * 1.04);
    float a = 1.037 + .026 * sin(4 * t) + down * .36;
    c = bead(c, p - o, r, a, t, pixel * .76);
    c += glint(p - o - float2(-.53, .79 * a) * r, .095) * .38;
    for (int k = 0; k < 14; k++) {
        float3 n = seed(k + 5);
        float2 d = float2(.38 + .46 * sin(float(k) * 2.4) + .033 * cos(t + n.x * 5),
                          -.65 + 1.3 * fract(n.y + 1. - t * .055 - down * .46));
        float rr = mix(.003, .037, pow(n.z, 2.));
        if (length(p - d) < rr * 1.4 && length(d - o) > r + rr)
            c = mix(c, bead(c, p - d, rr, 1.09, t + .5 * k, pixel),
                    ease(r + rr, 1.34 * r + rr, length(d - o)));
    }
    return c;
}

// Close-up of a crater rim. Perspective ellipses and ballistic droplets
// share the same launch speed and fall time.
float3 crown(float2 p, float t, float pixel) {
    float s = t - cue::splash;
    float r = .035 + .355 * sqrt(1.7 * s + .003);
    float tilt = .32 + .68 * ease(.35, 2.4, s);
    float2 q = p - float2(0, -.105 * (1. - ease(.1, 2.4, s)));
    float2 a = q / float2(1, tilt);
    float dist = length(a);
    float angle = atan2(a.y, a.x);
    float dr = dist - r;
    float ripple =
        22 * dr - 4.2 * s + .32 * sin(9. * angle + dist * 24.) + .11 * sin(19. * angle + s * 3.);
    float amp = exp(-abs(dr) * 3.2);
    float slope = amp * (sin(ripple) + .46 * cos(ripple * 1.94) + .15 * sin(4.4 * ripple));
    slope += .073 * noise(rotate(a, .3) * 26. - t) + .032 * noise(a * 75. + t);
    float3 normal = normalize(float3(a / max(dist, .0001) * slope * .68, 1));
    float3 rd = normalize(float3(p.x * .31, -sqrt(1. - tilt * tilt) + p.y * .32, -tilt));
    float3 wr = reflect(rd, normal);
    float3 c = studio(wr, t) * .084 + ice * .008;
    float l = wr.y - .11 + .3 * wr.x;
    c += float3(.16, .54, 1.) * (.06 * bell(l * 2.8) + .36 * bell(l * 18));
    c += milk * .68 * bell(l * 25) * bell((a.x - .09) * 4.);
    c += fire * .32 * bell((l - .13) * 19) * bell((a.x + .1) * 3.);
    float mask = ease(.0, .12, s) * ease(1.69, .80, s);
    // The near and far sheets spread radially and collapse into the pool.
    float band = .124 * mask;
    if (band > .0005 && abs(q.x) < r + .025) {
        for (int i = 0; i < 2; i++) {
            float side = i == 0 ? 1. : -1.;
            float x = clamp(q.x / (r + .025), -1., 1.);
            float theta = asin(x) * side;
            float root = sqrt(1. - x * x);
            float base = r * root * tilt * side;
            float h = band * (1.13 + .21 * sin(theta * 16. + s * 2) + .18 * sin(theta * 29. - s) +
                              .11 * cos(theta * 48.));
            float y = (q.y - base) / h;
            if (y > -.1 && y < 1.15) {
                float u = theta * 24. + sin(y * 3.2 + theta * 7.) + .86 * noise(q * 36. + s * .7);
                float z = sin(u) + .43 * cos(2.2 * u) + .5 * sin(u * 3.2);
                float3 rimN =
                    normalize(float3(.7 * z, 1.2 * cos(y * 5. + .5 * z + .36 * sin(u * 2.)), 1.));
                float3 water = studio(reflect(rd, rimN), s) * .43 + float3(.006, .047, .12);
                water += float3(.44, .72, 1.2) * bell((y - .98) * 24.) * (1. + sq(z));
                water += ice * .16 * bell((y - .08) * 14.);
                c = mix(c, water,
                        mask * ease(-.08, .29, y) * aa(y - 1., pixel / h * 1.2) * ease(0., .25, root));
            }
        }
    }
    c *= .7 + .3 * bell(a.x);
    c += ice * (.18 * bell(dr * 58) + 1.5 * bell(dist * 6) * bell((s - .04) * 12));
    c += glint(q, .22) * bell(s * 17.);
    return c * ease(2.62, 1.2, s);
}
