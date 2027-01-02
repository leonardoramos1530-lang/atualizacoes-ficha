shader_type spatial;
render_mode cull_disabled;
// Água com chão embaixo: rasa e clara na beirada, funda e escura no meio, com espuma na praia.
#define TRANSLUCIDA
#define MARGEM
#include "res://cena/agua.gdshaderinc"
