// A conta contrária do tom da tela (medida por ferramentas/tom.py): a pintura aparece com a cor com que foi feita.
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
// Medido: no modo econômico as cores entram e saem do desenho já em sRGB. lin() e sai() fazem a ida e a volta.
vec3 lin(vec3 c) { return mix(c / 12.92, pow((max(c, vec3(0.0)) + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c)); }
vec3 sai(vec3 c) { return mix(c * 12.92, 1.055 * pow(max(c, vec3(0.0)), vec3(1.0 / 2.4)) - 0.055, step(vec3(0.0031308), c)); }
// No econômico a tela não muda a cor (curva reta): o que se pede é o que aparece, em qualquer qualidade.
vec3 desfaz(vec3 y) { return sai(clamp(y, vec3(0.0), vec3(1.0))); }
#else
vec3 lin(vec3 c) { return c; }
vec3 sai(vec3 c) { return c; }
vec3 desfaz(vec3 y) { vec3 u = clamp(mat3(vec3(0.5372,0.1774,0.0955), vec3(0.3934,0.7752,0.1668), vec3(0.0694,0.0474,0.7377)) * y, vec3(0.00001), vec3(1.0)); return max(mat3(vec3(2.5066,-0.5648,-0.1615), vec3(-1.4154,1.7554,-0.2897), vec3(-0.0912,-0.1906,1.4512)) * (0.5623 * pow(u, vec3(0.8484)) / pow(vec3(1.001) - 0.9993 * u, vec3(0.9857))), vec3(0.0)); }
#endif
