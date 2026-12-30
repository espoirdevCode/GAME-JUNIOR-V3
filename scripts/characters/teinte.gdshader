// Recolore un vêtement en gardant les plis de sa texture d'origine.
shader_type spatial;
render_mode cull_disabled;  // pas de jour à la ceinture

uniform sampler2D albedo : source_color;
uniform sampler2D normale : hint_normal;
uniform vec4 teinte : source_color;
// Luminosité moyenne du tissu d'origine (sombre sur Ch28).
uniform float reference = 0.03;

void fragment() {
	float lumiere = dot(texture(albedo, UV).rgb, vec3(0.299, 0.587, 0.114));
	ALBEDO = teinte.rgb * clamp(0.85 + (lumiere - reference) * 4.0, 0.6, 1.1);
	NORMAL_MAP = texture(normale, UV).rgb;
	ROUGHNESS = 0.85;
}
