shader_type canvas_item;
render_mode unshaded;

uniform sampler2D map_texture : filter_nearest, repeat_disable;
uniform vec2 center_uv = vec2(0.5);
uniform vec2 window_uv = vec2(0.3);

void fragment() {
	vec2 local = UV - vec2(0.5);
	vec2 point = center_uv + local * window_uv;
	vec3 chart = vec3(0.10, 0.15, 0.16);
	if (all(greaterThanEqual(point, vec2(0.0))) && all(lessThan(point, vec2(1.0)))) {
		chart = texture(map_texture, point).rgb;
	}
	float opacity = 1.0 - smoothstep(0.488, 0.504, length(local));
	COLOR = vec4(chart, opacity);
}
