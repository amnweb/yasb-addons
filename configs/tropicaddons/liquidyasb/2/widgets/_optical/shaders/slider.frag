#version 440
// The slider in one drawing: the rail, and a drop of glass on it that bends the part of the rail under it.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 size;      // of the drawing, in logical pixels
    vec2 rail;      // where the rail starts and ends
    vec2 filled;    // where its fill starts and ends
    vec2 lens;      // half of the drop's width and height
    float at;       // the middle of the drop
    float railHalf; // half of the rail's height
    float press;    // 0 at rest, 1 held
    float hover;
    float ring;
    float bright;   // 1 on light panels
    vec4 railInk;
    vec4 fillInk;
};
float capsule(vec2 p, vec2 h) {
    float r = min(h.x, h.y);
    vec2 q = abs(p) - (h - r);
    return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}
float cover(float d, float aa) { return 1.0 - smoothstep(-aa, aa, d); }
vec4 over(vec4 top, vec4 under) { return top + under * (1.0 - top.a); }
vec4 railAt(vec2 p, float aa) {
    float mid = size.y * 0.5;
    vec4 c = railInk * cover(capsule(p - vec2((rail.x + rail.y) * 0.5, mid), vec2((rail.y - rail.x) * 0.5, railHalf)), aa);
    float len = filled.y - filled.x;
    if (len > 0.01)
        c = over(fillInk * cover(capsule(p - vec2((filled.x + filled.y) * 0.5, mid), vec2(max(len * 0.5, 0.01), railHalf)), aa), c);
    return c;
}
void main() {
    vec2 p = qt_TexCoord0 * size;
    float aa = max(0.35, 0.75 * fwidth(p.y));
    vec2 c = vec2(at, size.y * 0.5);
    vec2 q = p - c;
    float d = capsule(q, lens);
    vec4 outside = railAt(p, aa);
    // A soft shadow lifts the drop off the rail
    float shade = exp(-pow(max(0.0, capsule(q - vec2(0.0, 1.2 + press), lens)) / (2.6 + 2.0 * press), 1.4)) * (0.30 + 0.10 * press);
    outside = over(vec4(0.0, 0.0, 0.0, shade), outside);

    // The way out of the glass, from the shape itself
    vec2 e = vec2(0.5, 0.0);
    vec2 n = normalize(vec2(capsule(q + e.xy, lens) - capsule(q - e.xy, lens), capsule(q + e.yx, lens) - capsule(q - e.yx, lens)) + vec2(1e-5));
    float depth = max(0.0, -d);
    // Flat in the middle, falling away towards the rim like a drop
    float bevel = lens.y * 0.92;
    float t = clamp(1.0 - depth / bevel, 0.0, 1.0);
    float slope = 1.0 - sqrt(max(0.0, 1.0 - t * t * t));
    float bend = slope * lens.y * 1.55;
    float zoom = 1.0 + 0.22 * press + 0.10;
    vec2 seen = c + q / zoom;
    // Red, green and blue bend a little differently
    float split = 0.03 + 0.03 * press;
    vec4 r = railAt(seen - n * bend * (1.0 - split), aa);
    vec4 g = railAt(seen - n * bend, aa);
    vec4 b = railAt(seen - n * bend * (1.0 + split), aa);
    vec4 inside = vec4(r.r, g.g, b.b, max(g.a, max(r.a, b.a)));

    // The glass itself: milky at rest, clear while held
    float milk = mix(0.58, 0.05, press) + 0.05 * hover;
    float body = milk * (1.0 - 0.35 * smoothstep(-lens.y, lens.y, q.y));
    inside = over(vec4(vec3(body), body), inside);
    float dusk = (0.10 + 0.10 * bright) * t * t;
    inside = over(vec4(0.0, 0.0, 0.0, dusk), inside);
    // Light runs along the rim, strongest above on the left and answered below on the right
    vec2 sun = normalize(vec2(-0.45, -0.89));
    float facing = dot(n, sun);
    float rim = exp(-pow((depth - 0.75) / 0.72, 2.0));
    float glow = rim * (0.20 + 0.72 * pow(max(facing, 0.0), 1.6) + 0.52 * pow(max(-facing, 0.0), 2.2));
    glow += 0.16 * exp(-pow((depth - lens.y * 0.32) / (lens.y * 0.20), 2.0)) * pow(max(facing, 0.0), 2.0);
    glow = min(1.0, glow * (0.92 + 0.14 * press + 0.10 * hover));
    inside = over(vec4(vec3(glow), glow), inside);

    float m = cover(d, aa);
    vec4 col = mix(outside, inside, m);
    float halo = ring * cover(abs(d - 2.6) - 0.8, aa);
    col = over(mix(vec4(1.0), vec4(0.0, 0.0, 0.0, 1.0), bright) * halo, col);
    fragColor = col * qt_Opacity;
}
