// Gyro Lean: the moment before the blast, and the one after it: colour drains out of the world and the rim goes dark.
void main()
{
	vec4 c = texture(InputTexture, TexCoord);
	float l = dot(c.rgb, vec3(0.3, 0.56, 0.14));
	vec2 d = TexCoord - 0.5;
	float rim = smoothstep(0.12, 0.62, dot(d, d) * 2.0);
	vec3 pale = mix(c.rgb, vec3(l) * vec3(0.93, 0.97, 1.06), grey);
	FragColor = vec4(pale * (1.0 - dim) * (1.0 - rim * min(1.0, dim * 1.5)), c.a);
}
