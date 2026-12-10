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
