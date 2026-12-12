// Two playbacks of the same take. At quarter speed the camera moves closer.
float strikeX(Drop drop) {
    return .093 + .67 * drop.x;
}

float strikeSize(Drop drop) {
    return .61 + (highestKey - drop.key) * .021;
}

float3 listening(float2 p, float t, float px) {
    bool slow = t >= cue::replay;
    float clock = slow ? cue::replayStart + (t - cue::replay) * cue::replayRate : t - cue::listen;
    float zoom = slow ? 1.58 : 1.;
    float2 q = (p - float2(.425, .018)) / zoom + float2(.408, 0.);
    float2 slope = float2(0.);
    float light = 0.;
    float2 ground = float2(q.x, q.y * 3.45);
    for (auto hit : phrase) {
        float age = clock - hit.time;
        if (age < 0. || age > 1.24)
            continue;
        float2 v = ground - float2(strikeX(hit), 0);
        float d = length(v);
        float dist = d - .56 * sqrt(age);
        float strength = exp(-age * 2.47) * strikeSize(hit);
        slope += v / max(d, .0001) * strength * bell(dist * 7.) *
                 (.61 * cos(dist * 128.) + .19 * sin(dist * 271.));
        light += strength * (bell(dist * 102.) + .28 * bell(d * 9.));
    }
    float h = q.y + .009 * sin(7. * q.x - clock);
    float n = noise(float2(q.x * 12., q.y * 87. - clock));
    float shine = slope.y + .09 * slope.x + .04 * n;
    float3 c = float3(.0006, .0015, .0051) + ice * .019 * bell(h * 5.);
    c += float3(.009, .064, .22) * bell((h - .08) * 8.) * bell((q.x - .38) * 2.4);
    c += fire * .164 * bell((q.x - .66) * 5.) * bell((h - .07) * 15.);
    c += float3(.03, .19, .44) * bell((shine + .11 + .13 * h) * 26.);
    c += milk * .66 * bell((shine - .15) * 34.) * bell((q.x - .43) * 2.);
    c += fire * .26 * light + cyan * .072 * light;
    for (auto hit : phrase) {
        float dt = clock - hit.time;
        if (dt < -.72 || dt > .31)
            continue;
        float rr = .061 * strikeSize(hit);
        float y = rr - .45 * dt + 1.96 * sq(min(dt, 0.));
        float2 b = float2(q.x - strikeX(hit), q.y - y);
        if (dt < .11) {
            float coverage = ease(.094, .017, dt);
            float2 beadUV = b / float2(1. + ease(.0, .12, dt), 1.);
            c = mix(
                c, bead(c, beadUV, rr, 1.16 - .51 * ease(.0, .11, dt), clock + strikeX(hit), px / zoom),
                coverage);
            c += glint(b - float2(-.53, .91) * rr, .03) * .31 * coverage;
            float2 mirror = float2(b.x, q.y + y * .61);
            c += ice * .18 * bell(mirror.x / rr) * bell(mirror.y / (rr * .57)) * coverage *
                 (.3 + .7 * n);
        }
        if (dt >= 0.) {
            float2 impact = q - float2(strikeX(hit), .0);
            c += glint(impact, .116) * .72 * exp(-22. * dt);
            for (int k = 0; k < 22; k++) {
                float3 h = seed(k + int(strikeX(hit) * 100.));
                float2 offset = float2(h.x - .5, .26 + .91 * h.y) * dt;
                offset.y -= 3.86 * dt * dt;
                float r = length(impact - offset);
                if (offset.y > 0.)
                    c += mix(ice, milk, h.z) * bell(r / (.001 + .005 * h.z)) * ease(.30, .11, dt);
            }
        }
    }
    return mix(float3(.0006, .0015, .0068), c, ease(-.215, .127, p.x) * ease(-.26, -.04, p.y));
}
