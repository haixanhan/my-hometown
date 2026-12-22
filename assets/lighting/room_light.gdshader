shader_type canvas_item;

// One texel per source pixel, even at the indoor camera's 2x zoom.
uniform sampler2D illumination : filter_nearest, repeat_disable;
uniform float day = 1.0;
uniform float cloud = 0.0;
uniform float sunset = 0.0;
uniform bool shop = false;
uniform bool desk = false;

void fragment() {
	vec3 map = texture(illumination, UV).rgb;
	vec3 base = COLOR.rgb;
	float daylight = day * (1.0 - cloud * 0.78);
	vec3 sky = mix(vec3(0.53, 0.50, 0.59), vec3(0.92, 0.89, 0.87), day);
	sky += day * (vec3(-0.12, -0.08, -0.025) * cloud + vec3(0.03, -0.06, -0.14) * sunset);
	// Overhead fill stays warm as daylight recedes. Preserve dark ink.
	vec3 bounce = vec3(0.59, 0.45, 0.27) * map.g * (1.0 - 0.85 * daylight);
	vec3 light = sky + bounce;
	float side = min(1.0, map.b * 2.0);
	if (shop) {
		light += side * vec3(0.28, 0.48, 0.52) * (1.0 - 0.72 * daylight);
	} else if (desk) {
		light += side * vec3(0.70, 0.47, 0.19) * (1.0 - 0.89 * daylight);
	}
	if (map.b > 0.9) {
		light = mix(vec3(0.21, 0.30, 0.52), vec3(1.05, 1.02, 0.98), day);
		light -= day * (cloud * vec3(0.25, 0.17, 0.08) + sunset * vec3(0.0, 0.22, 0.41));
	}
	vec3 sun = vec3(0.24, 0.23, 0.15) * map.r * daylight;
	COLOR.rgb = base * min(vec3(1.23), light + sun);
}
