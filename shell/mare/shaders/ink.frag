#version 440
// A troca de papel de parede "tinta" (Backdrop.qml): a imagem nova se espalha
// a partir da ilha (o alto da tela, no meio) como tinta na água, com a borda
// irregular e uma linha fina de cobre que some no fim. Os mesmos uniformes do
// tide.frag: `progress` de 0 a 1, `size` do item, `image` da imagem.
// Para recompilar (precisa do qt6-shadertools):
//   qsb --glsl "100 es,120,150" --hlsl 50 --msl 12 -o ink.frag.qsb ink.frag
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 size;
    vec2 image;
    float progress;
    vec4 foam;
};
layout(binding = 1) uniform sampler2D source;

float hash(vec2 p) {
    return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

// Ruído de valor, suave: a borda da mancha.
float noise(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    vec2 u = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x),
               mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

void main() {
    vec2 uv = qt_TexCoord0;
    // PreserveAspectCrop: a parte da imagem que cabe no item, centrada.
    float scale = max(size.x / max(image.x, 1.0), size.y / max(image.y, 1.0));
    vec2 seen = size / (max(image, vec2(1.0)) * scale);
    vec2 tuv = (uv - 0.5) * seen + 0.5;

    // A mancha: nasce embaixo da ilha e cresce até cobrir o canto mais longe.
    float aspect = size.x / max(size.y, 1.0);
    vec2 p = vec2((uv.x - 0.5) * aspect, uv.y);
    float far = length(vec2(0.5 * aspect, 1.0));
    float rough = 0.11 * noise(p * 3.5) + 0.05 * noise(p * 9.0 + 4.0) + 0.02 * noise(p * 23.0);
    float edge = progress * (far + 0.24) - 0.06 - length(p) - rough;
    float m = smoothstep(0.0, 0.035, edge);

    vec4 c = texture(source, tuv) * m;
    // A linha de cobre na borda, que some no fim.
    float f = (1.0 - smoothstep(0.0, 0.004, abs(edge - 0.004))) * foam.a * (1.0 - progress);
    c = vec4(foam.rgb * f, f) + c * (1.0 - f);
    fragColor = c * qt_Opacity;
}
