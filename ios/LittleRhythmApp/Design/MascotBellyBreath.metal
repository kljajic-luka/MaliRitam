#include <metal_stdlib>
using namespace metal;

/// Hedgehog belly breath (`ADR-034`, Spec §7): swells the belly region by `swell` (≈ 0.018 day, ≤ 0.01 night)
/// with a soft Gaussian falloff, while the feet stay planted (zero warp near the floor line).
/// All region parameters are in unit canvas coordinates; sampling inward makes the belly grow outward.
/// Max displacement is |uv - center| * swell ≤ 0.02 * size, which the caller passes as `maxSampleOffset`.
[[ stitchable ]] float2 mascotBellyBreath(
    float2 position, float2 size, float2 center, float2 radius, float floorY, float swell
) {
    float2 uv = position / size;
    float2 delta = (uv - center) / radius;
    float weight = exp(-2.0 * dot(delta, delta));
    weight *= 1.0 - smoothstep(floorY - 0.14, floorY - 0.02, uv.y);
    return position - (uv - center) * swell * weight * size;
}
