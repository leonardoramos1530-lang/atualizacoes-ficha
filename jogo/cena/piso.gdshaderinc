// As texturas do chão e das paredes, e as chaves de qualidade que valem para o mundo todo.
#include "res://cena/comum.gdshaderinc"
#include "res://cena/tom.gdshaderinc"
uniform sampler2DArray piso_cor : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray piso_rel : filter_linear_mipmap, repeat_enable;
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
global uniform vec4 grafico;      // x: relevo fino, y: aspereza, z: variação que tira a repetição, w: 0 leve, 1 normal, 2 alto
global uniform vec4 clima;        // x: neve em cima das coisas, y: janelas acesas, z: vento, w: molhado
vec3 tingir(vec3 c) { return sai(c); }
