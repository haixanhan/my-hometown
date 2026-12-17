shader_type canvas_item;

uniform vec4 coat_dark : source_color;
uniform vec4 coat_light : source_color;
uniform int pattern = 0;

void fragment() {
	vec4 source = texture(TEXTURE, UV);
	vec2 pixel = mod(floor(UV / TEXTURE_PIXEL_SIZE), vec2(48.0, 32.0));
	float brightness = dot(source.rgb, vec3(0.30, 0.58, 0.12));
	vec3 coat = mix(coat_dark.rgb, coat_light.rgb, smoothstep(0.25, 0.85, brightness));
	if (pattern == 1 && brightness > 0.31) {
		float dark_patch = length((pixel - vec2(21.0, 21.0)) / vec2(5.0, 4.0));
		float gold_patch = length((pixel - vec2(31.0, 18.0)) / vec2(5.0, 5.0));
		if (dark_patch < 1.0) {
			coat *= 0.61;
		} else if (gold_patch < 1.0) {
			coat *= vec3(1.0, 0.78, 0.57);
		}
	}
	if (pattern == 2 && pixel.x >= 30.0 && pixel.y < 17.0) {
		coat *= vec3(0.76, 0.79, 0.84);
	}
	COLOR = vec4(coat, source.a);
}
