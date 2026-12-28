// Luce e foschia calcolate sui vertici: la GPU Mali-G31 non regge l'illuminazione per pixel di Godot.
// TO_SUN deve coincidere con World.TO_SUN e con TO_SUN in tools/make_textures.py.
const vec3 TO_SUN = vec3(-0.739, 0.549, 0.390);
const vec3 SUN = vec3(1.55, 1.27, 0.92);
const vec3 SKY = vec3(0.43, 0.53, 0.64);
const vec3 BOUNCE = vec3(0.29, 0.24, 0.16);
const vec3 HAZE = vec3(0.47, 0.54, 0.55);
const float WORLD_SIZE = 200.0;

vec3 ambient(vec3 n) {
	return mix(BOUNCE, SKY, n.y * 0.5 + 0.5);
}

float haze_amount(vec3 world, vec3 camera) {
	return 1.0 - exp(-distance(world, camera) * 0.0105);
}

// Dove il raggio di sole che passa per il punto tocca il suolo, nella mappa delle ombre.
vec2 shade_uv(vec3 world, float ground) {
	vec2 hit = world.xz - TO_SUN.xz / TO_SUN.y * max(world.y - ground, 0.0);
	return hit / WORLD_SIZE + 0.5;
}
