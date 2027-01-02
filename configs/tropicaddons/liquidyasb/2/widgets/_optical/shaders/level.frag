#version 440
// A level: a pane of glass that fills from below, or from the left when it lies on its side. The surface of the fill bends where the pane curves away.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 size;
    float corner;
    float level;   // 0 to 1
    float press;
    float hover;
    float ring;
    float bright;
    float lying;   // 1 on its side
    vec4 paneInk;
    vec4 fillInk;
};
float box(vec2 p, vec2 h, float r) {
    vec2 q = abs(p) - (h - r);
    return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}
vec4 over(vec4 top, vec4 under) { return top + under * (1.0 - top.a); }
float fillAt(vec2 p, float aa, float high) {
    float top = high * (1.0 - level);
    return level <= 0.0 ? 0.0 : level >= 1.0 ? 1.0 : smoothstep(top - aa, top + aa, p.y);
}
void main() {
    // It is worked out standing up; one that lies has its left end where the bottom is
    vec2 s = lying > 0.5 ? size.yx : size;
    vec2 at = qt_TexCoord0 * size;
    vec2 p = lying > 0.5 ? vec2(at.y, size.x - at.x) : at;
    float aa = max(0.35, 0.75 * max(fwidth(at.x), fwidth(at.y)));
    vec2 h = s * 0.5 - 1.0;
    vec2 q = p - s * 0.5;
    float r = min(corner, min(h.x, h.y));
    float d = box(q, h, r);
    vec2 e = vec2(0.5, 0.0);
    vec2 n = normalize(vec2(box(q + e.xy, h, r) - box(q - e.xy, h, r), box(q + e.yx, h, r) - box(q - e.yx, h, r)) + vec2(1e-5));
    float depth = max(0.0, -d);
    float bevel = 15.0;
    float t = clamp(1.0 - depth / bevel, 0.0, 1.0);
    float slope = 1.0 - sqrt(max(0.0, 1.0 - t * t * t));
    // Sideways the pane lifts the surface, so it climbs the walls like water in a glass
    vec2 bend = n * slope * 13.0 + vec2(0.0, -slope * 9.0 * (1.0 - abs(n.y)));
    vec3 f = vec3(fillAt(p - bend * 0.92, aa, s.y), fillAt(p - bend, aa, s.y), fillAt(p - bend * 1.08, aa, s.y));
    vec4 fill = vec4(fillInk.rgb * f, fillInk.a * max(f.r, max(f.g, f.b)));
    vec4 col = over(fill, paneInk);
    // A bright line where the fill ends
    float top = s.y * (1.0 - level);
    float line = level > 0.0 && level < 1.0 ? exp(-pow((p.y - bend.y - top - 0.9) / 0.9, 2.0)) * 0.35 : 0.0;
    col = over(vec4(line), col);
    col = over(vec4(0.0, 0.0, 0.0, 0.10 * t * t), col);
    // The light always comes from above
    vec2 seen = lying > 0.5 ? vec2(-n.y, n.x) : n;
    float facing = dot(seen, normalize(vec2(-0.40, -0.92)));
    float rim = exp(-pow((depth - 0.7) / 0.75, 2.0));
    float glow = rim * (0.13 + 0.46 * pow(max(facing, 0.0), 1.8) + 0.30 * pow(max(-facing, 0.0), 2.4)) * (1.0 + 0.35 * press + 0.2 * hover);
    glow = min(1.0, glow + ring * 0.8 * exp(-pow((depth - 1.2) / 1.0, 2.0)));
    col = over(vec4(glow), col);
    fragColor = col * (1.0 - smoothstep(-aa, aa, d)) * qt_Opacity;
}
