#version 440

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 itemSize;
    float frost;
    float refraction;
    float rim;
    float saturation;
    float darkness;
};

layout(binding = 1) uniform sampler2D src;
layout(binding = 2) uniform sampler2D mask;

const vec2 lightDir = vec2(-0.7071, -0.7071);

vec3 sampleBlurred(vec2 uv, float lod) {
    vec2 px = (1.5 + frost * 2.2) / max(itemSize, vec2(1.0));
    vec3 c = textureLod(src, uv, lod).rgb * 0.28;
    c += textureLod(src, clamp(uv + vec2( px.x,  px.y), 0.001, 0.999), lod).rgb * 0.18;
    c += textureLod(src, clamp(uv + vec2(-px.x,  px.y), 0.001, 0.999), lod).rgb * 0.18;
    c += textureLod(src, clamp(uv + vec2( px.x, -px.y), 0.001, 0.999), lod).rgb * 0.18;
    c += textureLod(src, clamp(uv + vec2(-px.x, -px.y), 0.001, 0.999), lod).rgb * 0.18;
    return c;
}

void main() {
    float m = texture(mask, qt_TexCoord0).a;
    vec2 texel = 1.6 / max(itemSize, vec2(1.0));
    float shadowM = texture(mask, clamp(qt_TexCoord0 - vec2(0.0, texel.y * 1.6), 0.0, 1.0)).a;
    float shadow = shadowM * 0.24 * (1.0 - m);

    if (m <= 0.01) {
        fragColor = vec4(0.0, 0.0, 0.0, shadow) * qt_Opacity;
        return;
    }

    float mR = texture(mask, clamp(qt_TexCoord0 + vec2(texel.x, 0.0), 0.0, 1.0)).a;
    float mL = texture(mask, clamp(qt_TexCoord0 - vec2(texel.x, 0.0), 0.0, 1.0)).a;
    float mD = texture(mask, clamp(qt_TexCoord0 + vec2(0.0, texel.y), 0.0, 1.0)).a;
    float mU = texture(mask, clamp(qt_TexCoord0 - vec2(0.0, texel.y), 0.0, 1.0)).a;

    vec2 grad = vec2(mL - mR, mU - mD);
    float gLen = length(grad);
    vec2 g = gLen > 0.001 ? grad / gLen : vec2(0.0, -1.0);

    // Refract background inward along glyph edges
    float edgeBand = clamp(gLen * 1.45, 0.0, 1.0);
    vec2 refrUv = clamp(qt_TexCoord0 - g * edgeBand * (0.022 * refraction), 0.001, 0.999);

    float lod = clamp(frost * 1.15, 0.0, 4.0);
    vec3 col = sampleBlurred(refrUv, lod);

    float lum = dot(col, vec3(0.2126, 0.7152, 0.0722));
    col = mix(vec3(lum), col, saturation);

    // Clear, translucent iOS glass body (more transparent in center, bright crisp edge)
    vec3 glassBody = mix(col, vec3(1.0), 0.10);

    // Crisp Apple-style specular rim on glyph edge
    float facing = dot(g, lightDir);
    float spec = 0.45 + 0.55 * pow(max(facing, 0.0), 1.6) + 0.30 * pow(max(-facing, 0.0), 1.8);
    float rimLight = edgeBand * spec * 0.85 * rim;

    // Screen-blend rim highlight
    vec3 lit = glassBody + vec3(rimLight) - glassBody * rimLight;
    lit = clamp(lit, 0.0, 1.0);

    float bodyAlpha = mix(0.62, 0.96, edgeBand) * m;
    float outA = clamp(bodyAlpha + shadow, 0.0, 1.0);
    vec3 premul = lit * bodyAlpha;
    fragColor = vec4(premul, outA) * qt_Opacity;
}
