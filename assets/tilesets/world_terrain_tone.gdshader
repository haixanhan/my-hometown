shader_type canvas_item;

uniform sampler2D terrain_tone : filter_nearest, repeat_enable;
uniform sampler2D terrain_atlas : source_color, filter_nearest, repeat_disable;
uniform sampler2D terrain_index : filter_nearest, repeat_disable;
uniform vec2 origin_tile;
varying vec2 world_position;
varying vec4 tint;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	tint = COLOR;
}

// Little broken ribbons of reflected sky move independently of the shore.
float glints(vec2 pixel) {
	float tick = floor(TIME * 3.0);
	float band = floor(pixel.y / 13.0);
	float phase = mod(band * 17.0, 23.0);
	float x = mod(pixel.x + band * 37.0 + floor(tick * (0.5 + mod(band, 3.0) * 0.25)), 97.0);
	float y = mod(pixel.y, 13.0);
	float length_px = floor(10.0 + 6.0 * sin(tick * 0.38 + phase));
	if (y == floor(phase * 0.4) && x < length_px) {
		return x < 4.0 ? 0.40 : 0.18;
	}
	return (y == floor(phase * 0.4) + 2.0 && x > 9.0 && x < 15.0) ? 0.20 : 0.0;
}

void fragment() {
	vec2 pixel = floor(world_position);
	// Four lossless 8px blocks on each axis of a 32px map tile.
	ivec2 cell = ivec2(floor(pixel / 8.0) - origin_tile * 4.0);
	ivec2 size = textureSize(terrain_index, 0);
	if (all(greaterThanEqual(cell, ivec2(0))) && all(lessThan(cell, size))) {
		// Byte-addressed lookup, independent of tile UV, padding and camera zoom.
		ivec3 entry = ivec3(round(texelFetch(terrain_index, cell, 0).rgb * 255.0));
		if (entry.x > 0) {
			ivec2 uv = (entry.xy - 1) * 8 + ivec2(mod(pixel, 8.0));
			vec3 paint = texelFetch(terrain_atlas, uv, 0).rgb;
			if (entry.z > 0 && paint.b > paint.r + 0.08) {
				paint = mix(paint, vec3(0.84, 0.96, 0.83), glints(pixel));
			}
			COLOR = vec4(paint, 1.0) * tint;
		}
	}
	float large_patch = texture(terrain_tone, pixel / 708.0).r - 0.5;
	float small_patch = texture(terrain_tone, (pixel + vec2(137.0, 29.0)) / 251.0).r - 0.5;
	vec3 tile = COLOR.rgb;
	float vegetation = smoothstep(0.01, 0.13, tile.g - tile.r) * step(tile.b, tile.r);
	float cool = smoothstep(0.01, 0.12, tile.b - tile.r);
	float variation = large_patch * 0.17 + small_patch * 0.07;
	COLOR.rgb = tile * (1.0 + variation * mix(1.0 - cool * 0.45, 1.7, vegetation));
}
