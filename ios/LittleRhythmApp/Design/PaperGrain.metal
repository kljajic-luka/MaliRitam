#include <metal_stdlib>
using namespace metal;

/// Subtle warm paper grain for Day canvas (~2.5% total luminance variation, ADR-034).
/// Uses a trig-free GPU hash to prevent banding and respects premultiplied alpha.
[[ stitchable ]] half4 paperGrain(float2 position, half4 color, float intensity) {
    float2 coord = floor(position);
    float3 hashSeed = fract(float3(coord.xyx) * 0.1031);
    hashSeed += dot(hashSeed, hashSeed.yzx + 33.33);
    float noise = fract((hashSeed.x + hashSeed.y) * hashSeed.z);
    half delta = half((noise - 0.5) * intensity) * color.a;
    return half4(clamp(color.rgb + delta, half3(0.0), half3(color.a)), color.a);
}
