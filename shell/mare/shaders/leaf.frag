#version 440
// A troca de papel de parede "folha" (Backdrop.qml): a imagem nova se
// desdobra da esquerda para a direita, como uma folha de papel aberta sobre
// a mesa. A dobra é uma linha levemente inclinada que se endireita; do lado
// já aberto, perto dela, a folha ainda está na sombra, e na dobra passa um
// fio de cobre que some no fim. Os mesmos uniformes do tide.frag.
// Para recompilar (precisa do qt6-shadertools):
//   qsb --glsl "100 es,120,150" --hlsl 50 --msl 12 -o leaf.frag.qsb leaf.frag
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

    // A dobra: sai de antes da borda esquerda e passa da direita; inclinada no
    // começo (o alto vai na frente), reta no fim.
    float tilt = 0.10 * (1.0 - progress) * (0.5 - uv.y);
    float fold = progress * 1.22 - 0.11 + tilt;
    float px = 1.0 / max(size.x, 1.0);
    float m = 1.0 - smoothstep(fold - 2.0 * px, fold + 2.0 * px, uv.x);

    // A sombra da dobra sobre a parte já aberta: forte junto dela, some em
    // 9% da largura.
    float behind = max(fold - uv.x, 0.0);
    float shade = 1.0 - 0.42 * exp(-behind / 0.09) * (1.0 - progress * 0.6);

    vec4 c = vec4(texture(source, tuv).rgb * shade, 1.0) * m;
    // O fio de cobre na dobra, que some no fim.
    float f = (1.0 - smoothstep(0.0, 2.0 * px, abs(uv.x - fold))) * foam.a * (1.0 - progress);
    c = vec4(foam.rgb * f, f) + c * (1.0 - f);
    fragColor = c * qt_Opacity;
}
