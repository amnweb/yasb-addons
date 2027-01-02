#version 440
// The edge of one box in the Control Center: a thin glint along its top and a faint dark line along its bottom.
// Fainter than the panel's own rim, and nothing in it moves.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 size;
    float radius;
};
float box(vec2 p, vec2 h, float r) {
    vec2 q = abs(p) - (h - r);
    return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}
void main() {
    vec2 h = size * 0.5;
    vec2 q = qt_TexCoord0 * size - h;
    float r = min(radius, min(h.x, h.y));
    float d = box(q, h, r);
    float aa = max(0.35, 0.75 * fwidth(qt_TexCoord0.x * size.x));
    float cover = 1.0 - smoothstep(-aa, aa, d);
    float inside = -d;
    if (inside > 5.0 || cover <= 0.0) { fragColor = vec4(0.0); return; }
    vec2 e = vec2(0.5, 0.0);
    vec2 n = normalize(vec2(box(q + e.xy, h, r) - box(q - e.xy, h, r), box(q + e.yx, h, r) - box(q - e.yx, h, r)) + vec2(1e-6));
    float up = max(dot(n, normalize(vec2(-0.40, -0.92))), 0.0);
    float down = max(n.y, 0.0);
    float glint = exp(-pow((inside - 1.1) / 0.8, 2.0)) * 0.30 * up * up;
    float dark = exp(-pow((inside - 0.6) / 1.0, 2.0)) * 0.20 * down;
    vec4 col = vec4(0.0, 0.0, 0.0, dark);
    col = vec4(glint) + col * (1.0 - glint);
    fragColor = col * cover * qt_Opacity;
}
