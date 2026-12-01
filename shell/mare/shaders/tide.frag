#version 440
// A troca de papel de parede (Backdrop.qml), como uma maré: a imagem nova
// sobe de baixo para cima atrás de uma frente ondulada, com uma linha fina de
// cobre na espuma. `progress` vai de 0 a 1. A imagem é recortada como o
// Image.PreserveAspectCrop faria (`size` é o do item, `image` o da imagem).
// Para recompilar (precisa do qt6-shadertools):
//   qsb --glsl "100 es,120,150" --hlsl 50 --msl 12 -o tide.frag.qsb tide.frag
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

void main() {
    vec2 uv = qt_TexCoord0;
    // PreserveAspectCrop: a parte da imagem que cabe no item, centrada.
    float scale = max(size.x / max(image.x, 1.0), size.y / max(image.y, 1.0));
    vec2 seen = size / (max(image, vec2(1.0)) * scale);
    vec2 tuv = (uv - 0.5) * seen + 0.5;

    // A frente: sai de baixo da tela e passa do alto, ondulando.
    float x = uv.x * size.x / max(size.y, 1.0);
    float wave = 0.022 * sin(x * 5.0 + progress * 6.0) + 0.010 * sin(x * 13.0 - progress * 9.0);
    float front = 1.08 - progress * 1.2 + wave;
    float px = 1.0 / max(size.y, 1.0);
    float m = smoothstep(front - 3.0 * px, front + 3.0 * px, uv.y);

    vec4 c = texture(source, tuv) * m;
    // A espuma: uma linha de cobre na frente, que some no fim.
    float f = (1.0 - smoothstep(0.0, 2.5 * px, abs(uv.y - front))) * foam.a * (1.0 - progress);
    c = vec4(foam.rgb * f, f) + c * (1.0 - f);
    fragColor = c * qt_Opacity;
}
