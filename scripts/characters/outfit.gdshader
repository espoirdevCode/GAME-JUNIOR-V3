// Vêtements peints sur le corps de base. COLOR = couverture haut / bas / chaussures.
shader_type spatial;

uniform sampler2D peau : source_color, filter_linear_mipmap;
uniform sampler2D relief : hint_normal, filter_linear_mipmap;
uniform vec3 haut : source_color;
uniform vec3 bas : source_color;
uniform vec3 chaussures : source_color;
uniform bool haut_porte = true;
uniform vec3 teint : source_color = vec3(0.72, 0.64, 0.6);
uniform float relief_force = 0.4;
uniform float ampleur = 0.008; // épaisseur du tissu, en mètres

varying float tissu;

void vertex() {
	float h = haut_porte ? COLOR.r : 0.0;
	tissu = smoothstep(0.45, 0.55, max(max(h, COLOR.g), COLOR.b));
	VERTEX += NORMAL * ampleur * tissu;
}

void fragment() {
	vec3 couleur = texture(peau, UV).rgb * teint;
	float vetu = 0.0;
	if (haut_porte && COLOR.r > 0.5) { couleur = haut; vetu = 1.0; }
	if (COLOR.g > 0.5) { couleur = bas; vetu = 1.0; }
	if (COLOR.b > 0.5) { couleur = chaussures; vetu = 1.0; }
	ALBEDO = couleur;
	ROUGHNESS = mix(0.65, 0.95, vetu);
	NORMAL_MAP = texture(relief, UV).rgb;
	NORMAL_MAP_DEPTH = relief_force * (1.0 - 0.7 * vetu); // le tissu masque les muscles
}
