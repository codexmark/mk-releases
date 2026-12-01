#version 440
// A onda da ilha (Bar.qml), desenhada na GPU: o preenchimento abaixo da
// borda, o rastro (só traço, mais fraco) e a linha da borda por cima. A conta
// da altura é a do Wave.at() (testada no node); mudou uma, muda a outra.
// Antes a borda era um Shape refeito a cada quadro, e isso custava ~6% de CPU
// com música tocando (docs/baseline-mare.md). Aqui a CPU só passa as 28
// faixas. Para recompilar (precisa do qt6-shadertools):
//   qsb --glsl "100 es,120,150" --hlsl 50 --msl 12 -o wave.frag.qsb wave.frag
// Tudo em unidades do item: `size` é o tamanho dele; a borda reta fica em
// y = pad e vai de x = side a size.x - side (em volta, só o espaço para o
// traço, que tem ponta quadrada como o do Shape, não ser cortado).
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 size;
    float pad;
    float side;
    float amp;
    // As 28 faixas da onda (l) e do rastro (t), de quatro em quatro.
    vec4 l0; vec4 l1; vec4 l2; vec4 l3; vec4 l4; vec4 l5; vec4 l6;
    vec4 t0; vec4 t1; vec4 t2; vec4 t3; vec4 t4; vec4 t5; vec4 t6;
    // O contraste do quadro (Wave.contrast): piso, faixa, ganho.
    vec4 lc;
    vec4 tc;
    // Cores sem pré-multiplicar (r, g, b, a).
    vec4 fill;
    vec4 ghostColor;
    vec4 edgeColor;
    float edgeWidth;
};

const float PI = 3.14159265;
const int N = 28;

float band(vec4 v[7], int i) {
    vec4 q = v[i / 4];
    int r = i - (i / 4) * 4;
    return r == 0 ? q.x : (r == 1 ? q.y : (r == 2 ? q.z : q.w));
}

// Wave.at(): a altura em t, de 0 a 1.
float height(vec4 v[7], vec4 c, float t) {
    if (t <= 0.0 || t >= 1.0)
        return 0.0;
    float p = t * float(N - 1);
    int a = int(floor(p));
    int b = min(N - 1, a + 1);
    float k = (1.0 - cos((p - float(a)) * PI)) / 2.0;
    float raw = mix(clamp(band(v, a), 0.0, 1.0), clamp(band(v, b), 0.0, 1.0), k);
    float h = min(1.0, pow(max(0.0, (raw - c.x) / c.y), 0.6) * c.z);
    return h * pow(max(0.0, sin(t * PI)), 0.6);
}

// Quanto do pixel um traço de largura w centrado em yc cobre (a distância é
// medida na perpendicular, pela inclinação da curva).
// A ponta é quadrada: o traço passa meia largura além das pontas (`ends` é a
// distância até a ponta mais perto, negativa fora).
float stroke(float y, float yc, float w, float px, float slope, float ends) {
    float d = abs(y - yc) / sqrt(1.0 + slope * slope);
    return clamp((w * 0.5 - d) / px + 0.5, 0.0, 1.0) * clamp((ends + w * 0.5) / px + 0.5, 0.0, 1.0);
}

void main() {
    vec2 p = qt_TexCoord0 * size;
    float y = p.y - pad;
    float span = size.x - 2.0 * side;
    float t = (p.x - side) / span;
    float ends = min(p.x - side, size.x - side - p.x);
    vec4 L[7] = vec4[7](l0, l1, l2, l3, l4, l5, l6);
    vec4 T[7] = vec4[7](t0, t1, t2, t3, t4, t5, t6);
    float ye = height(L, lc, t) * amp;
    float yg = height(T, tc, t) * amp;

    // O tamanho de um pixel em unidades do item, e a inclinação das curvas.
    float px = max(fwidth(p.y), 1e-4);
    float dx = max(abs(dFdx(p.x)), 1e-4);
    float se = dFdx(ye) / dx;
    float sg = dFdx(yg) / dx;

    // O preenchimento: da borda reta (y = 0) até a curva.
    float fa = clamp(y / px + 0.5, 0.0, 1.0)
        * clamp((ye - y) / (px * sqrt(1.0 + se * se)) + 0.5, 0.0, 1.0);
    vec4 c = vec4(fill.rgb * fill.a, fill.a) * fa;
    vec4 g = vec4(ghostColor.rgb * ghostColor.a, ghostColor.a) * stroke(y, yg, 1.0, px, sg, ends);
    c = g + c * (1.0 - g.a);
    vec4 e = vec4(edgeColor.rgb * edgeColor.a, edgeColor.a) * stroke(y, ye, edgeWidth, px, se, ends);
    c = e + c * (1.0 - e.a);
    fragColor = c * qt_Opacity;
}
