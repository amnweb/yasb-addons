#version 440
// The soft shadow around a rounded box. Nothing of it lies inside the box, as its glass would show it.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 size;      // of this item, logical pixels
    vec4 box;       // the box in it: x, y, width, height
    float radius;
    float soft;     // how far the shadow fades
    float drop;     // how far it lies below the box
    float strength;
    vec2 ends;      // over how many pixels it runs out at the item's top and bottom
};
float far(vec2 p, vec2 h, float r) {
    vec2 q = abs(p) - (h - r);
    return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}
void main() {
    vec2 p = qt_TexCoord0 * size;
    vec2 h = box.zw * 0.5;
    vec2 q = p - box.xy - h;
    float r = min(radius, min(h.x, h.y));
    float aa = max(0.35, 0.75 * fwidth(p.x));
    float outside = smoothstep(-aa, aa, far(q, h, r));
    if (outside <= 0.0) { fragColor = vec4(0.0); return; }
    // Close to a Gaussian blur: 0.5 at the shadow's edge, nothing left where it ends
    float x = clamp(0.5 - far(q - vec2(0.0, drop), h, max(r, soft * 0.5)) / (2.0 * soft), 0.0, 1.0);
    float a = strength * x * x * (3.0 - 2.0 * x) * outside;
    if (ends.x > 0.0) a *= smoothstep(0.0, ends.x, p.y);
    if (ends.y > 0.0) a *= smoothstep(0.0, ends.y, size.y - p.y);
    // A bar's window ends close beside its glass
    a *= smoothstep(0.0, 7.0, p.x) * smoothstep(0.0, 7.0, size.x - p.x);
    // #000814, and a little noise against steps in so faint a gradient
    a = max(0.0, a + (fract(52.9829189 * fract(dot(gl_FragCoord.xy, vec2(0.06711056, 0.00583715)))) - 0.5) / 255.0 * step(0.002, a));
    fragColor = vec4(0.0, 0.0314 * a, 0.0784 * a, a) * qt_Opacity;
}
