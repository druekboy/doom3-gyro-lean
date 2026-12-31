// Gyro Lean: the moment before the blast, and the one after it: colour drains out of the world and the rim goes dark.
void main()
{
	vec4 c = texture(InputTexture, TexCoord);
	float l = dot(c.rgb, vec3(0.3, 0.56, 0.14));
	vec2 d = TexCoord - 0.5;
	float rim = smoothstep(0.12, 0.62, dot(d, d) * 2.0);
	// but not out of her gold
	float most = max(c.r, max(c.g, c.b)), least = min(c.r, min(c.g, c.b)), pure = (most - least) / max(most, 0.01), warm = c.g / max(c.r, 0.01);
	float gold = most == c.r ? smoothstep(0.50, 0.66, pure) * smoothstep(0.50, 0.58, warm) * smoothstep(0.06, 0.16, most) : 0.0;
	gold = max(gold, smoothstep(0.80, 0.92, c.r) * smoothstep(0.80, 0.90, warm) * smoothstep(0.12, 0.22, pure));
	vec3 pale = mix(c.rgb, vec3(l) * vec3(0.93, 0.97, 1.06), grey * (1.0 - gold));
	FragColor = vec4(pale * (1.0 - dim * (1.0 - 0.85 * gold)) * (1.0 - rim * min(1.0, dim * 1.5) * (1.0 - 0.7 * gold)), c.a);
}
