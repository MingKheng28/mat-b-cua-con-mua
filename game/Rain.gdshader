shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
void vertex() {
    float phase = fract(INSTANCE_CUSTOM.r - TIME * (0.78 + INSTANCE_CUSTOM.g * 0.4));
    VERTEX.y += phase * 7.0;
    VERTEX.x += phase * 0.48;
}
void fragment() {
    ALBEDO = vec3(0.61, 0.72, 0.77);
    ALPHA = 0.17;
}