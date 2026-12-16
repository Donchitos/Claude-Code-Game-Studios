shader_type spatial;
render_mode unshaded;

uniform vec4 base_color : source_color = vec4(0.16, 0.18, 0.21, 1.0);
uniform vec4 line_color : source_color = vec4(0.30, 0.36, 0.42, 1.0);
uniform vec4 edge_color : source_color = vec4(0.17, 0.25, 0.29, 1.0);
uniform vec2 cells = vec2(20.0, 20.0);

void fragment() {
	vec2 g = UV * cells;
	vec2 f = fract(g);
	vec2 w = fwidth(g) * 1.2;
	vec2 a = smoothstep(vec2(0.0), w, f) * smoothstep(vec2(0.0), w, vec2(1.0) - f);
	float line = 1.0 - min(a.x, a.y);
	// fade lines out where cells get smaller than a few pixels
	float fade = clamp(1.0 - (max(w.x, w.y) - 0.15) * 3.0, 0.0, 1.0);
	vec2 c = floor(g);
	float edge = (c.x < 0.5 || c.y < 0.5 || c.x > cells.x - 1.5 || c.y > cells.y - 1.5) ? 1.0 : 0.0;
	vec3 col = mix(base_color.rgb, edge_color.rgb, edge);
	col = mix(col, line_color.rgb, line * fade);
	ALBEDO = col;
}
