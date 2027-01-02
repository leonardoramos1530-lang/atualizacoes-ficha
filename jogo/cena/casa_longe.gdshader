shader_type spatial;
// As casas vistas de muito longe: uma caixa com telhado, que some quando a casa de verdade aparece.
#include "res://cena/piso.gdshaderinc"
uniform vec2 centro = vec2(0.0); uniform sampler2D perto : filter_nearest, repeat_enable;
varying float t; varying flat float nv;
void vertex() { vec3 o = MODEL_MATRIX[3].xyz; if (all(lessThan(abs(floor(o.xz / 48.0) - floor(centro / 48.0)), vec2(15.5))) && texelFetch(perto, ivec2(mod(floor(o.xz / 48.0), 32.0)), 0).r > 0.5) VERTEX = vec3(0.0); t = step(0.5, UV.x); nv = fract(sin(dot(o.xz, vec2(12.9898, 78.233))) * 437.585); }
void fragment() { vec3 c = mix(vec3(0.52, 0.46, 0.38), tingir(COLOR.rgb), t); if (t > 0.5) c = mix(c, vec3(0.84, 0.88, 0.94), clima.x * (0.28 + 0.5 * nv)); else EMISSION = vec3(1.0, 0.7, 0.34) * clima.y * 0.18; ALBEDO = c; ROUGHNESS = 0.95; SPECULAR = 0.05; }
