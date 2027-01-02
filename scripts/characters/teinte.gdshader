// Recolore un vêtement en gardant les plis de sa texture d'origine.
shader_type spatial;
render_mode cull_disabled;  // pas de jour à la ceinture

uniform sampler2D albedo : source_color;
uniform sampler2D normale : hint_normal;
uniform vec4 teinte : source_color;
// Luminosité moyenne du tissu d'origine (sombre sur Ch28).
uniform float reference = 0.03;
uniform float contraste = 1.0; // part des nuances de la texture d'origine
uniform bool details = false;  // patte, boutons et poche de la chemise d'uniforme
uniform float ampleur = 0.0; // le tissu s'écarte du corps : pas d'effet moulant

void vertex() {
	VERTEX += NORMAL * ampleur;
}

void fragment() {
	float lumiere = dot(texture(albedo, UV).rgb, vec3(0.299, 0.587, 0.114));
	vec3 tissu = teinte.rgb * mix(1.0, clamp(0.85 + (lumiere - reference) * 4.0, 0.6, 1.1), contraste);
	if (details && COLOR.r > 0.5) {
		vec2 p = UV2; // x : depuis le milieu, y : depuis le col (en hauteurs de chemise)
		// Patte de boutonnage.
		if (abs(abs(p.x) - 0.028) < 0.005 && p.y > 0.14) tissu *= 0.55;
		for (int i = 0; i < 5; i++) {
			if (distance(p, vec2(0.0, 0.24 + 0.15 * float(i))) < 0.017) tissu = vec3(0.75, 0.75, 0.78);
		}
		// Poche de poitrine avec son rabat.
		vec2 q = abs(p - vec2(0.14, 0.36)) - vec2(0.07, 0.08);
		if (abs(max(q.x, q.y)) < 0.006) tissu *= 0.5;
		if (max(q.x, abs(p.y - 0.32)) < 0.005) tissu *= 0.5;
		if (distance(p, vec2(0.14, 0.30)) < 0.012) tissu = vec3(0.75, 0.75, 0.78);
	}
	ALBEDO = tissu;
	NORMAL_MAP = texture(normale, UV).rgb;
	ROUGHNESS = 0.85;
}
