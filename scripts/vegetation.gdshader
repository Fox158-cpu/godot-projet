shader_type spatial;
// Arbres : couleur par instance + « trou » autour du groupe quand un arbre
// se trouve entre la caméra et les randonneurs (sinon on ne les voit plus).

uniform vec4 teinte : source_color = vec4(1.0);
uniform bool couleur_instance = true;
uniform float profondeur_joueur = 15.0;
uniform float rayon_trou = 0.22;

void fragment() {
	vec3 c = teinte.rgb;
	if (couleur_instance) {
		// la couleur d'instance est donnée en sRGB : on la passe en linéaire
		c *= pow(COLOR.rgb, vec3(2.2));
	}
	ALBEDO = c;
	ROUGHNESS = 0.95;
	vec2 ecart = (SCREEN_UV - vec2(0.5, 0.5)) * vec2(VIEWPORT_SIZE.x / VIEWPORT_SIZE.y, 1.0);
	float profondeur = -VERTEX.z;
	if (profondeur < profondeur_joueur - 1.5 && length(ecart) < rayon_trou) {
		// tramage : on retire un pixel sur deux près du bord, tout au centre
		float bord = smoothstep(rayon_trou * 0.6, rayon_trou, length(ecart));
		float trame = fract((FRAGCOORD.x + FRAGCOORD.y) * 0.5);
		if (bord < 0.5 || trame < 0.5) {
			discard;
		}
	}
}
