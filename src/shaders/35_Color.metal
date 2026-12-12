// BT.2100 inverse EOTF. Input is absolute display light in cd/m².
float3 pq(float3 nits) {
    constexpr float m1 = 2610.f / 16384.f, m2 = 2523.f / 32.f;
    constexpr float c1 = 3424.f / 4096.f, c2 = 2413.f / 128.f, c3 = 2392.f / 128.f;
    float3 p = pow(nits / 10000.f, float3(m1));
    return pow((c1 + c2 * p) / (1.f + c3 * p), float3(m2));
}

// Keep paper and type at diffuse white. Only light from the scene can exceed it.
// The second shoulder takes its energy from the original floating-point exposure.
float3 hdrGrade(float3 display, float3 light) {
    constexpr float white = 203.f, peak = 1000.f;
    const float3x3 to2020(float3(.627404, .069097, .016391), float3(.329283, .919540, .088013),
                          float3(.043313, .011363, .895596));
    float3 nits = white * pow(display, float3(2.4));
    nits += (peak - white) * (1.f - exp(-.23f * light));
    return pq(to2020 * nits);
}
