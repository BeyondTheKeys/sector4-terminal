shader_type canvas_item;

uniform sampler2D SCREEN_TEXTURE : hint_screen_texture, filter_linear_mipmap;
uniform float scanline_count : hint_range(0.0, 800.0) = 300.0;
uniform float scanline_intensity : hint_range(0.0, 1.0) = 0.25;
uniform float warp_amount : hint_range(0.0, 0.5) = 0.05;
uniform float vignette_intensity : hint_range(0.0, 2.0) = 0.4;

vec2 uv_curve(vec2 uv) {
	uv = (uv - 0.5) * 2.0;
	uv.x *= 1.0 + pow((abs(uv.y) * warp_amount), 2.0);
	uv.y *= 1.0 + pow((abs(uv.x) * warp_amount), 2.0);
	return (uv / 2.0) + 0.5;
}

void fragment() {
	vec2 warped_uv = uv_curve(SCREEN_UV);

	// Use if-else instead of return to handle curved monitor corners safely
	if (warped_uv.x < 0.0 || warped_uv.x > 1.0 || warped_uv.y < 0.0 || warped_uv.y > 1.0) {
		COLOR = vec4(0.0, 0.0, 0.0, 1.0);
	} else {
		vec4 color = texture(SCREEN_TEXTURE, warped_uv);

		// Add scanlines
		float scanline = sin(warped_uv.y * scanline_count * 3.14159) * 0.5 + 0.5;
		color.rgb -= scanline * scanline_intensity * color.rgb;

		// Darken edges (Vignette)
		float vignette = warped_uv.x * warped_uv.y * (1.0 - warped_uv.x) * (1.0 - warped_uv.y);
		vignette = clamp(pow(16.0 * vignette, vignette_intensity), 0.0, 1.0);
		color.rgb *= vignette;

		COLOR = color;
	}
}