shader_type canvas_item;

uniform bool has_highlight = false;
uniform vec2 highlight_min = vec2(0.0);
uniform vec2 highlight_max = vec2(0.0);

uniform vec4 tint_color : source_color = vec4(0.95, 0.72, 0.85, 1.0);
uniform float tint_strength : hint_range(0.0, 1.0) = 0.4;
uniform float brightness_boost : hint_range(0.0, 1.0) = 0.18;
uniform float pulse_speed : hint_range(0.0, 10.0) = 3.0;

varying vec2 v_world_pos;

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec4 base_color = COLOR;

	if (has_highlight && base_color.a > 0.0) {
		bool inside_x = v_world_pos.x > highlight_min.x + 0.05 && v_world_pos.x < highlight_max.x - 0.05;
		bool inside_y = v_world_pos.y > highlight_min.y + 0.05 && v_world_pos.y < highlight_max.y - 0.05;

		if (inside_x && inside_y) {
			float pulse = 0.65 + 0.35 * sin(TIME * pulse_speed);
			vec3 target_rgb = base_color.rgb * tint_color.rgb + vec3(brightness_boost);
			base_color.rgb = mix(base_color.rgb, target_rgb, tint_strength * pulse);
		}
	}

	COLOR = base_color;
}