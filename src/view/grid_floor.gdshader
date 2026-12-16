shader_type spatial;
// Concrete hall floor: light grey, fine cell lines, a muted yellow band on
// the edge cells (where docks go). Lit, so machines cast soft shadows on it.

uniform vec4 base_color : source_color = vec4(0.60, 0.62, 0.64, 1.0);
uniform vec4 line_color : source_color = vec4(0.49, 0.51, 0.54, 1.0);
uniform vec4 edge_color : source_color = vec4(0.72, 0.64, 0.42, 1.0);
uniform vec2 cells = vec2(20.0, 20.0);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 g = UV * cells;
	vec2 f = fract(g);
	vec2 w = fwidth(g) * 1.2;
	vec2 a = smoothstep(vec2(0.0), w, f) * smoothstep(vec2(0.0), w, vec2(1.0) - f);
	float line = 1.0 - min(a.x, a.y);
	float fade = clamp(1.0 - (max(w.x, w.y) - 0.15) * 3.0, 0.0, 1.0);
	vec2 c = floor(g);
	float edge = (c.x < 0.5 || c.y < 0.5 || c.x > cells.x - 1.5 || c.y > cells.y - 1.5) ? 1.0 : 0.0;
	// slight per-slab variation, like poured concrete
	float slab = (hash(c) - 0.5) * 0.015;
	vec3 col = base_color.rgb + slab;
	col = mix(col, edge_color.rgb, edge * 0.85);
	col = mix(col, line_color.rgb, line * fade * 0.8);
	ALBEDO = col;
	ROUGHNESS = 0.9;
	METALLIC = 0.0;
}
