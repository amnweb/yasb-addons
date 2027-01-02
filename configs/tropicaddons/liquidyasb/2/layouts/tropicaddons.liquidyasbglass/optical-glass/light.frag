#version 440
// Bar and popup hover light in one pass: one capsule distance, one texture read.
layout(location=0) in vec2 qt_TexCoord0;
layout(location=0) out vec4 fragColor;
layout(std140,binding=0) uniform buf {
    mat4 qt_Matrix; float qt_Opacity;
    float radius; float fluid; float press;
    vec2 size; vec2 light;
    vec2 imageSize; vec2 imageOffset;
    vec4 shine;   // radius, first, middle, last alpha
    vec4 rim;     // radius, first, middle, last alpha
    vec4 shape;   // middle stop of the shine, line width, refraction 0..1, body shade 0..1
    vec2 lift;    // how far above the pointer shine and rim are centred
};
layout(binding=1) uniform sampler2D wallpaper;
float stops(float t, vec3 a, float m) { t=clamp(t,0.0,1.0); return t<m ? mix(a.x,a.y,t/m) : mix(a.y,a.z,(t-m)/(1.0-m)); }
void main() {
    vec2 p=qt_TexCoord0*size, h=size*0.5, q=abs(p-h)-(h-radius);
    float d=length(max(q,0.0))+min(max(q.x,q.y),0.0)-radius;
    float px=max(fwidth(p.y),1e-4);
    float body=clamp(0.5-(d+0.5)/px,0.0,1.0);
    vec4 c=vec4(0.0);
    if(shape.z>0.0) {
        float t=(p.y-h.y)/h.y, bend=0.07+0.11*abs(t*t*t);
        vec2 at=imageOffset+vec2(size.x*bend*0.5+(light.x-h.x)*0.035+p.x*(1.0-bend), h.y+(p.y-h.y)*0.9);
        c=texture(wallpaper,at/imageSize)*shape.z;
    }
    float s=stops(distance(p,light-vec2(0.0,lift.x))/shine.x,shine.yzw,shape.x);
    c=vec4(s)+c*(1.0-s);
    float y=p.y/size.y, up=max(0.0,0.045*(1.0-y/0.6))*shape.w, down=max(0.0,0.085*(y-0.6)/0.4)*shape.w;
    c=vec4(up)+c*(1.0-up); c=vec4(0.0,0.0,0.0,down)+c*(1.0-down);
    c*=body;
    vec2 rc=vec2(light.x,max(-4.0,light.y-lift.y));
    float line=clamp(0.5+(shape.y*0.5-abs(d+0.65))/px,0.0,1.0)*stops(distance(p,rc)/rim.x,rim.yzw,0.5);
    fragColor=(vec4(line)+c*(1.0-line))*qt_Opacity;
}
