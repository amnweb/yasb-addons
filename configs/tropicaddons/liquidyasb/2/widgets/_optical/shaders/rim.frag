#version 440
// The rim of a panel's glass: a darker edge, light that falls on it from above, and, where nothing but the wallpaper
// lies behind the panel, the wallpaper bent at that edge. Drawn only when the panel is drawn anyway.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 size;        // of the panel, logical pixels
    float radius;
    float light;      // 1: the darker edge and the light
    float strip;      // 0 to 1: the bent wallpaper
    vec2 origin;      // the panel's corner on its screen
    vec2 screenSize;  // of the screen
    vec4 tint;        // the panel's own colour, laid over the wallpaper as over the blur
};
layout(binding = 1) uniform sampler2D wall;

float box(vec2 p, vec2 h, float r) {
    vec2 q = abs(p) - (h - r);
    return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}
vec4 over(vec4 top, vec4 under) { return top + under * (1.0 - top.a); }
vec3 seen(vec2 p) { return texture(wall, clamp((origin + p) / screenSize, vec2(0.0), vec2(1.0))).rgb; }

void main() {
    vec2 p = qt_TexCoord0 * size;
    vec2 h = size * 0.5;
    vec2 q = p - h;
    float r = min(radius, min(h.x, h.y));
    float d = box(q, h, r);
    float aa = max(0.35, 0.75 * fwidth(p.x));
    float inside = -d;
    float cover = 1.0 - smoothstep(-aa, aa, d);
    // Most of a panel is far from its edge
    if (inside > 16.0 || cover <= 0.0) { fragColor = vec4(0.0); return; }
    vec2 e = vec2(0.5, 0.0);
    vec2 n = normalize(vec2(box(q + e.xy, h, r) - box(q - e.xy, h, r), box(q + e.yx, h, r) - box(q - e.yx, h, r)) + vec2(1e-6));

    vec4 col = vec4(0.0);
    if (strip > 0.0) {
        // The same edge as the bar's glass in refresh-glass.ps1
        float slope = clamp(1.0 - inside / 13.0, 0.0, 1.0);
        float shift = slope * slope * 22.0;
        vec2 at = p - n * shift;
        // Sharp at the very edge, softer the further in, so it turns into the panel's blur without a line
        float soft = mix(0.9, 11.0, smoothstep(1.0, 14.0, inside));
        vec3 c = vec3(0.0);
        for (int i = 0; i < 16; i++) {
            float k = float(i);
            float turn = k * 2.39996;
            c += seen(at + vec2(cos(turn), sin(turn)) * soft * sqrt((k + 0.5) / 16.0));
        }
        c /= 16.0;
        c = mix(c, vec3(11.0, 20.0, 32.0) / 255.0, 0.06);
        // Half of the panel's darkening at the edge, all of it where the strip ends
        c = mix(c, tint.rgb / max(tint.a, 0.001), tint.a * mix(0.5, 1.0, smoothstep(2.0, 13.0, inside)));
        float a = (1.0 - smoothstep(1.5, 15.5, inside)) * strip;
        col = vec4(c * a, a);
    }
    if (light > 0.0) {
        float dark = 0.34 * exp(-pow((inside - 0.3) / 0.9, 2.0)) * light;
        col = over(vec4(0.0, 0.0, 0.0, dark), col);
        vec2 sun = normalize(vec2(-0.40, -0.92));
        float facing = max(dot(n, sun), 0.0);
        float back = max(-dot(n, sun), 0.0);
        float rim = exp(-pow((inside - 1.35) / 0.8, 2.0));
        float glow = rim * (0.07 + 0.55 * pow(facing, 2.0) + 0.32 * pow(back, 3.0))
            + 0.06 * exp(-pow((inside - 3.6) / 2.2, 2.0)) * facing;
        glow = min(1.0, glow) * light;
        col = over(vec4(glow), col);
    }
    fragColor = col * cover * qt_Opacity;
}
