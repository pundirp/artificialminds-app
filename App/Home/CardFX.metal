// The website's card shaders (cards 8 and 9), as SwiftUI distortion effects: for each point of the drawing, where
// in the still drawing to take its colour from. Weight maps (RGB pictures the size of the drawing) say how much
// each point moves with each part. WRITTEN, NEVER COMPILED (sitting 5): see NOTES.md.
#include <metal_stdlib>
#include <SwiftUI/SwiftUI_Metal.h>
using namespace metal;

static float2 turn(float2 q, float a) {
    float c = cos(a), s = sin(a);
    return float2(c * q.x - s * q.y, s * q.x + c * q.y);
}

// Card 9: the arm turns `theta` radians about its joint (weight in red), the cuff `phi` about its pinch (blue).
// `view` is the view's size in points; `size` the drawing's units (1290 x 1200).
[[ stitchable ]] float2 amArmShake(float2 position, texture2d<half> weights, float2 view, float2 size,
                                  float2 joint, float2 pinch, float theta, float phi) {
    constexpr sampler s(address::clamp_to_edge, filter::linear);
    float2 uv = position / view;
    float2 p = uv * size;
    half4 w = weights.sample(s, uv);
    float2 q1 = p - joint, q2 = p - pinch;
    float2 d = float(w.r) * (turn(q1, theta) - q1) + float(w.b) * (turn(q2, phi) - q2);
    return (p - d) / size * view;
}

// Card 8: the gust. Weights in `wt` (red: the van turns `theta` about `piv`; blue: the awning lifts; green: the
// breath) and `wt2` (red: the head tilts about `neck`; green: the apron). The website's FS with one sample.
[[ stitchable ]] float2 amGust(float2 position, texture2d<half> wt, texture2d<half> wt2, float2 view, float2 size,
                              float2 piv, float2 neck, float theta, float awA, float awB, float ph,
                              float br, float ap, float tilt) {
    constexpr sampler s(address::clamp_to_edge, filter::linear);
    float2 uv = position / view;
    float2 p = uv * size;
    half4 w = wt.sample(s, uv);
    float2 q = p - piv;
    float2 d = float(w.r) * (turn(q, theta) - q);
    float dy = float(w.b) * (awA + awB * sin(p.x * 0.018 - ph));
    d = d + float2(0.25 * dy, dy);
    half4 w2 = wt2.sample(s, uv);
    float2 qn = p - neck;
    d = d + float(w2.r) * (turn(qn, tilt) - qn);
    d = d + float2(float(w2.g) * ap, -float(w.g) * br);
    return (p - d) / size * view;
}
