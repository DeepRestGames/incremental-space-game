shader_type canvas_item;

uniform float shine_progress : hint_range(-0.5, 1.5) = -0.5;
uniform float shine_width : hint_range(0.05, 0.5) = 0.18;
uniform float shine_strength : hint_range(0.0, 2.0) = 0.75;
uniform vec4 shine_color : source_color = vec4(0.65, 0.98, 1.0, 1.0); // #A6FAFFFF

void fragment() {
	vec4 base = texture(TEXTURE, UV) * COLOR;
	// Slight slant via UV.y * 0.25 → diagonal left-to-right sheen.
	float pos = UV.x - UV.y * 0.25;
	float band = 1.0 - smoothstep(0.0, shine_width, abs(pos - shine_progress));
	// Multiply by base.a so transparent corners stay clean.
	base.rgb += shine_color.rgb * band * shine_strength * base.a;
	COLOR = base;
}
