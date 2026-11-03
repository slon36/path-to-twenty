shader_type canvas_item;
// Red screen edges when the hero is hurt (T-011): transparent centre, red towards the edges.
// intensity 0..1 is set by Hud.advance (the edges fade out).

uniform vec4 edge_color : source_color = vec4(0.9, 0.05, 0.05, 1.0);
uniform float intensity : hint_range(0.0, 1.0) = 0.0;
// Share of the half-screen where the red starts and where it is full.
uniform float inner = 0.55;
uniform float outer = 1.05;

void fragment() {
	vec2 from_centre = (UV - vec2(0.5)) * 2.0;
	float edge = smoothstep(inner, outer, length(from_centre));
	COLOR = vec4(edge_color.rgb, edge_color.a * edge * intensity);
}
