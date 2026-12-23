shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
global uniform float ora_giorno;
global uniform float ora_crepuscolo;
#define MURATURA
#include "superficie.gdshaderinc"
