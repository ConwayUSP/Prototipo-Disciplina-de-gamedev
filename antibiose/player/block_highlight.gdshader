shader_type canvas_item;

uniform vec4 border_color : source_color = vec4(1.0, 1.0, 1.0, 0.8);
uniform vec4 fill_color : source_color = vec4(1.0, 1.0, 1.0, 0.15);
uniform float border_width : hint_range(0.01, 0.25) = 0.08;
uniform float pulse_speed : hint_range(0.0, 10.0) = 4.5;

void fragment() {
	vec2 edge_dist = min(UV, 1.0 - UV);
	float min_dist = min(edge_dist.x, edge_dist.y);
	float pulse = 0.75 + 0.25 * sin(TIME * pulse_speed);
	float is_border = step(min_dist, border_width);

	vec4 base = mix(fill_color, border_color, is_border);
	COLOR = vec4(base.rgb, base.a * pulse);
}