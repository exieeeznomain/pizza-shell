#version 440

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 itemSize;
    vec4 radii;
    vec4 tintColor;
    float bezel;
    float thickness;
    float ior;
    float dispersion;
    float frost;
    float rim;
    float saturation;
    float tintAmount;
    vec4 srcRect;
    vec2 cursor;
    float hover;
    float clear;
    float glassPad;
    float shadowAmt;
    float energy;
    float nest;
    float morph;
    float motion;
    vec4 sampleBounds;
    float unpremul;
    vec4 fieldInfo;
    vec4 fs0;
    vec4 fs1;
    vec4 fs2;
    vec4 fs3;
    vec4 fs4;
    vec4 fs5;
    vec4 fr0;
    vec4 fr1;
    vec4 fr2;
    vec4 fr3;
    vec4 fr4;
    vec4 fr5;
    vec4 fk0;
    vec4 fk1;
    vec4 fo0;
    vec4 fo1;
};

layout(binding = 1) uniform sampler2D src;

const int TAPS = 12;
const float GOLDEN = 2.39996323;
const float GRAIN = 0.002;

float sdRoundBox(vec2 p, vec2 b, vec4 r) {
    float rad = p.x > 0.0 ? (p.y > 0.0 ? r.z : r.y) : (p.y > 0.0 ? r.w : r.x);
    rad = min(rad, min(b.x, b.y));
    vec2 q = abs(p) - b + rad;
    return min(max(q.x, q.y), 0.0) + length(max(q, 0.0)) - rad;
}

float sdfCard(vec2 p) {
    return sdRoundBox(p, itemSize * 0.5 - glassPad, radii);
}

float sdShape(vec2 p, vec4 s, vec4 r) {
    if (s.z <= 0.0 || s.w <= 0.0) return 1e9;
    vec2 h = s.zw * 0.5;
    return sdRoundBox(p - (s.xy + h), h, r);
}

float smin(float a, float b, float k) {
    return max(k, min(a, b)) - length(max(vec2(k) - vec2(a, b), vec2(0.0)));
}

vec2 screenPos(vec2 p) {
    return fieldInfo.zw + p + itemSize * 0.5;
}

vec4 pairK0;
vec4 pairK1;
vec4 pairK2;
vec4 pairK3;
vec4 pairX0;
vec4 pairX1;
vec4 pairX2;
vec4 pairX3;
vec4 ownX0;
vec2 ownX1;
vec4 upX0;
vec2 upX1;

float pairRadius(float ka, float kb, vec4 sa, vec4 sb) {
    return min(max(ka, kb), min(min(sa.z, sa.w), min(sb.z, sb.w)));
}

void prepareField() {
    ownX0 = step(vec4(1.5), fo0) * 1e9;
    ownX1 = step(vec2(1.5), fo1.xy) * 1e9;
    upX0 = (1.0 - vec4(greaterThan(fo0, vec4(0.5))) * vec4(lessThan(fo0, vec4(1.5)))) * 1e9;
    upX1 = (1.0 - vec2(greaterThan(fo1.xy, vec2(0.5))) * vec2(lessThan(fo1.xy, vec2(1.5)))) * 1e9;
    pairK0 = vec4(pairRadius(fk0.x, fk0.y, fs0, fs1), pairRadius(fk0.x, fk0.z, fs0, fs2), pairRadius(fk0.x, fk0.w, fs0, fs3), pairRadius(fk0.x, fk1.x, fs0, fs4));
    pairK1 = vec4(pairRadius(fk0.x, fk1.y, fs0, fs5), pairRadius(fk0.y, fk0.z, fs1, fs2), pairRadius(fk0.y, fk0.w, fs1, fs3), pairRadius(fk0.y, fk1.x, fs1, fs4));
    pairK2 = vec4(pairRadius(fk0.y, fk1.y, fs1, fs5), pairRadius(fk0.z, fk0.w, fs2, fs3), pairRadius(fk0.z, fk1.x, fs2, fs4), pairRadius(fk0.z, fk1.y, fs2, fs5));
    pairK3 = vec4(pairRadius(fk0.w, fk1.x, fs3, fs4), pairRadius(fk0.w, fk1.y, fs3, fs5), pairRadius(fk1.x, fk1.y, fs4, fs5), 0.0);
    pairX0 = vec4(max(ownX0.x, ownX0.y), max(ownX0.x, ownX0.z), max(ownX0.x, ownX0.w), max(ownX0.x, ownX1.x));
    pairX1 = vec4(max(ownX0.x, ownX1.y), max(ownX0.y, ownX0.z), max(ownX0.y, ownX0.w), max(ownX0.y, ownX1.x));
    pairX2 = vec4(max(ownX0.y, ownX1.y), max(ownX0.z, ownX0.w), max(ownX0.z, ownX1.x), max(ownX0.z, ownX1.y));
    pairX3 = vec4(max(ownX0.w, ownX1.x), max(ownX0.w, ownX1.y), max(ownX1.x, ownX1.y), 0.0);
}

void blendPair(float a, float b, float k, float x, inout float all, inout float own, inout float deep) {
    if (k <= 0.0) return;
    float hi = max(a, b);
    if (hi < k) {
        float s = smin(a, b, k);
        all = min(all, s);
        own = min(own, s + x);
    }
    float kIn = k + 3.0 * bezel;
    if (hi < kIn) deep = min(deep, smin(a, b, kIn));
}

void fieldEval(vec2 p, out float dist, out float cover) {
    vec2 q = screenPos(p);
    float d0 = sdShape(q, fs0, fr0);
    float d1 = sdShape(q, fs1, fr1);
    float d2 = sdShape(q, fs2, fr2);
    float d3 = sdShape(q, fs3, fr3);
    float d4 = sdShape(q, fs4, fr4);
    float d5 = sdShape(q, fs5, fr5);
    float all = min(min(min(d0, d1), min(d2, d3)), min(d4, d5));
    float own = min(min(min(d0 + ownX0.x, d1 + ownX0.y), min(d2 + ownX0.z, d3 + ownX0.w)), min(d4 + ownX1.x, d5 + ownX1.y));
    float up = min(min(min(d0 + upX0.x, d1 + upX0.y), min(d2 + upX0.z, d3 + upX0.w)), min(d4 + upX1.x, d5 + upX1.y));
    float deep = 1e9;
    blendPair(d0, d1, pairK0.x, pairX0.x, all, own, deep);
    blendPair(d0, d2, pairK0.y, pairX0.y, all, own, deep);
    blendPair(d0, d3, pairK0.z, pairX0.z, all, own, deep);
    blendPair(d0, d4, pairK0.w, pairX0.w, all, own, deep);
    blendPair(d0, d5, pairK1.x, pairX1.x, all, own, deep);
    blendPair(d1, d2, pairK1.y, pairX1.y, all, own, deep);
    blendPair(d1, d3, pairK1.z, pairX1.z, all, own, deep);
    blendPair(d1, d4, pairK1.w, pairX1.w, all, own, deep);
    blendPair(d1, d5, pairK2.x, pairX2.x, all, own, deep);
    blendPair(d2, d3, pairK2.y, pairX2.y, all, own, deep);
    blendPair(d2, d4, pairK2.z, pairX2.z, all, own, deep);
    blendPair(d2, d5, pairK2.w, pairX2.w, all, own, deep);
    blendPair(d3, d4, pairK3.x, pairX3.x, all, own, deep);
    blendPair(d3, d5, pairK3.y, pairX3.y, all, own, deep);
    blendPair(d4, d5, pairK3.z, pairX3.z, all, own, deep);
    dist = (all < 0.0 ? min(all, deep) : all) + glassPad;
    cover = max(clamp(0.5 - own - glassPad, 0.0, 1.0) - clamp(0.5 - up - glassPad, 0.0, 1.0), 0.0);
}

float sdf(vec2 p) {
    if (fieldInfo.x > 0.5) {
        float d;
        float c;
        fieldEval(p, d, c);
        return d;
    }
    return sdfCard(p);
}

vec4 fetchLod4(vec2 p, float lod) {
    vec2 uv = clamp((p + itemSize * 0.5) / itemSize, max(vec2(0.001), sampleBounds.xy), min(vec2(0.999), sampleBounds.zw));
    vec4 c = textureLod(src, srcRect.xy + uv * srcRect.zw, lod);
    return unpremul > 0.5 ? c : vec4(c.rgb, 1.0);
}

float ign(vec2 p) {
    return fract(52.9829189 * fract(dot(p, vec2(0.06711056, 0.00583715))));
}

float hash12(vec2 p) {
    vec3 p3 = fract(vec3(p.xyx) * 0.1031);
    p3 += dot(p3, p3.yzx + 33.33);
    return fract((p3.x + p3.y) * p3.z);
}

// 0-ss/MacShell 24-tap Golden-angle Gaussian blur with per-channel dispersion
vec3 blurredMacShell(vec2 p, vec2 disp, float disperse, float rad, int taps) {
    if (rad < 0.05 && dot(disp, disp) < 0.01) return fetchLod4(p, 0.0).rgb;
    float R = max(rad, 0.5) * 1.5;
    float gap = R * sqrt(3.14159265 / float(taps));
    float lod = clamp(log2(max(gap, 1.0)) + 0.35, 0.0, 6.0);
    float rot = ign(gl_FragCoord.xy) * 6.2831853;
    vec4 acc = vec4(0.0);
    float wsum = 0.0;
    for (int i = 0; i < TAPS; ++i) {
        if (i >= taps) break;
        float fi = float(i) + 0.5;
        float r = sqrt(fi / float(taps));
        float a = fi * GOLDEN + rot;
        float w = exp(-2.2 * r * r);
        vec2 o = vec2(cos(a), sin(a)) * r * R;
        if (disperse > 0.001 && dot(disp, disp) > 0.05) {
            vec4 cR = fetchLod4(p + o + disp * (1.0 + disperse), lod);
            vec4 cG = fetchLod4(p + o + disp, lod);
            vec4 cB = fetchLod4(p + o + disp * (1.0 - disperse), lod);
            acc += vec4(cR.r, cG.g, cB.b, cG.a) * w;
        } else {
            acc += fetchLod4(p + o + disp, lod) * w;
        }
        wsum += w;
    }
    return acc.a > 1e-4 * wsum ? acc.rgb / acc.a : vec3(0.0);
}

void main() {
    vec2 p = qt_TexCoord0 * itemSize - itemSize * 0.5;
    float dist;
    float coverage;
    if (fieldInfo.x > 0.5) {
        prepareField();
        fieldEval(p, dist, coverage);
        if (coverage <= 0.0) {
            fragColor = vec4(0.0);
            return;
        }
    } else {
        dist = sdfCard(p);
        coverage = clamp(0.5 - dist, 0.0, 1.0);
    }

    if (dist > 1.0) {
        fragColor = vec4(0.0);
        return;
    }

    float isNested = smoothstep(0.0, 0.45, nest);
    float t = max(-dist, 0.0);
    float bz = max(bezel, 1.0) * 0.92;
    vec2 g = vec2(0.0, -1.0);
    if (t < bz + 2.0) {
        const vec2 e = vec2(0.75, 0.0);
        vec2 grad = vec2(sdf(p + e.xy) - sdf(p - e.xy), sdf(p + e.yx) - sdf(p - e.yx));
        if (length(grad) > 0.0001) g = normalize(grad);
    }

    // Real Apple Liquid Glass convex squircle bezel -> surface normal
    float u = clamp(t / bz, 0.0, 1.0);
    float om = 1.0 - u;
    float om4 = om * om * om * om;
    float slope = min((om * om * om) / pow(max(1.0 - om4, 1e-3), 0.75), 3.6) * smoothstep(0.0, 0.5, t) * (1.0 - isNested);
    vec3 n = normalize(vec3(g * slope, 1.0));

    // Snell's law refraction + chromatic dispersion along curved bezel
    vec3 rd = refract(vec3(0.0, 0.0, -1.0), n, 1.0 / max(ior, 1.01));
    vec2 rawDisp = rd.xy / max(-rd.z, 0.28) * thickness * 0.78 * (1.0 + 0.25 * energy + 0.2 * motion) * (1.0 - isNested);
    float maxDisp = max(min(bz * 0.85, min(itemSize.x, itemSize.y) * 0.28), 2.0);
    float dispLen = length(rawDisp);
    vec2 disp = dispLen > 0.001 ? rawDisp * (maxDisp * tanh(dispLen / maxDisp) / dispLen) : vec2(0.0);

    float baseBlur = max(frost * 2.8, 2.4);
    float rad = baseBlur * mix(0.42, 1.0, smoothstep(0.0, bz, t));
    int taps = (t >= bz && isNested > 0.5) ? 12 : TAPS;
    vec3 col = blurredMacShell(p, disp, 0.032 * (1.0 - isNested), rad, taps);

    // Luminous Apple Liquid Glass tint
    float l = dot(col, vec3(0.2126, 0.7152, 0.0722));
    col = mix(vec3(l), col, max(saturation, 1.18));
    float tintLuma = dot(tintColor.rgb, vec3(0.2126, 0.7152, 0.0722));
    float tintMix = tintLuma > 0.72 ? clamp(tintAmount * 0.58, 0.0, 0.72) : clamp(tintAmount * 0.28, 0.0, 0.52);
    col = mix(col, tintColor.rgb, tintMix);
    col += (tintLuma > 0.72 ? 0.075 : 0.055) * (1.0 - isNested);

    // Soft 3D dome ambient light + inner bezel depth
    float ty = clamp((p.y + itemSize.y * 0.5) / max(itemSize.y, 1.0), 0.0, 1.0);
    col += (1.0 - ty) * 0.045 * (1.0 - isNested) * smoothstep(0.12, 0.42, rim);

    // Authentic silky Apple Liquid Glass directional specular rim + inner meniscus glow
    vec2 L = normalize(vec2(-0.7071, -0.7071));
    float facing = dot(g, L);
    float spec = pow(max(facing, 0.0), 2.6) * 0.78 + pow(max(-facing, 0.0), 3.2) * 0.42;
    float hair = exp(-t / 1.15);
    float meniscus = exp(-t / 5.0) * (0.045 + 0.11 * spec);
    float effRim = max(rim, 0.0);
    float rimScale = mix(1.0, 0.30, isNested);
    float edgeHi = (hair * (0.04 + spec * 0.75) * 0.44 + meniscus * 0.90) * effRim * rimScale;
    col = mix(col, vec3(0.98, 0.99, 1.0), clamp(edgeHi, 0.0, 0.55));

    col += energy * 0.025;

    float gn = hash12(gl_FragCoord.xy) + hash12(gl_FragCoord.xy * 1.7 + 17.0) - 1.0;
    col += gn * GRAIN * (1.0 - 0.7 * nest);

    col = clamp(col, 0.0, 1.0);

    float alpha = mix(1.0, clamp(0.88 + tintAmount * 0.12, 0.0, 1.0), clear);
    alpha = mix(alpha, 1.0, isNested);
    float a = coverage * qt_Opacity;
    fragColor = vec4(col * alpha * a, alpha * a);
}
