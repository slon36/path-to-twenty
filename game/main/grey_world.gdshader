shader_type canvas_item;
// Grey world of a natural 20 (T-011, D-033): a full-screen rect that reads what is drawn under it
// and takes the colour away. The cast die and the gold spell effect are drawn on a layer above.

uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap;
// 0 — normal colours, 1 — fully grey.
uniform float amount : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	vec3 colour = textureLod(screen_texture, SCREEN_UV, 0.0).rgb;
	float grey = dot(colour, vec3(0.299, 0.587, 0.114));
	COLOR = vec4(mix(colour, vec3(grey), amount), 1.0);
}
