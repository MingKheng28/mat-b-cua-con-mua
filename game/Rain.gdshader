shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
void vertex() {
    float phase = fract(INSTANCE_CUSTOM.r - TIME * (0.78 + INSTANCE_CUSTOM.g * 0.4));
    VERTEX.y += phase * 7.0;
    VERTEX.x += phase * 0.48;
}
void fragment() {
    ALBEDO = vec3(0.40, 0.48, 0.52);
    // Sợi mưa sát mắt bị phóng đại thành vệt dày, nên cho tan dần trong 1,6 m đầu.
    ALPHA = 0.085 * smoothstep(0.55, 1.6, length(VERTEX));
}
