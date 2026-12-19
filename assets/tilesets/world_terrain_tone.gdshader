shader_type canvas_item;

uniform sampler2D terrain_tone : filter_nearest, repeat_enable;
varying vec2 world_position;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec2 pixel = floor(world_position);
	float large_patch = texture(terrain_tone, pixel / 708.0).r - 0.5;
	float small_patch = texture(terrain_tone, (pixel + vec2(137.0, 29.0)) / 251.0).r - 0.5;
	vec3 tile = COLOR.rgb;
	float vegetation = smoothstep(0.01, 0.13, tile.g - tile.r) * step(tile.b, tile.r);
	float cool = smoothstep(0.01, 0.12, tile.b - tile.r);
	float variation = large_patch * 0.17 + small_patch * 0.07;
	COLOR.rgb = tile * (1.0 + variation * mix(1.0 - cool * 0.45, 1.7, vegetation));
}
