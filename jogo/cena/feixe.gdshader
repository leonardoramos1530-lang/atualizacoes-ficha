shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://cena/piso.gdshaderinc"
uniform vec3 cor : source_color = vec3(1.0); uniform float forca = 1.0;
void fragment() { float b = abs(dot(normalize(NORMAL), normalize(VIEW))); float h = 1.0 - UV.y; float n = texture(ruido, vec2(UV.x * 1.0 + TIME * 0.012, h * 0.10 - TIME * 0.02)).x; ALBEDO = sai(cor * (0.55 + 0.9 * n) * 0.95 * forca); ALPHA = pow(b, 2.2) * (1.0 - h * 0.85) * smoothstep(1.0, 0.6, h) * clamp(forca, 0.0, 1.0); }
