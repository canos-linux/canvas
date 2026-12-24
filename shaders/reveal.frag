#version 440
// circle that opens over the old picture; build: qsb --glsl "100 es,120,150" --hlsl 50 --msl 12 -o reveal.frag.qsb reveal.frag
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float radius;   // in pixels
    float soft;
    float glow;
    vec2 center;
    vec2 size;
    vec4 tint;
};
layout(binding = 1) uniform sampler2D source;
void main() {
    float d = distance(qt_TexCoord0 * size, center);
    float a = 1.0 - smoothstep(radius - soft, radius, d);
    float ring = smoothstep(radius - soft * 5.0, radius - soft, d) * a * glow;
    vec4 c = texture(source, qt_TexCoord0);
    fragColor = vec4(mix(c.rgb, tint.rgb, ring), 1.0) * a * qt_Opacity;
}
