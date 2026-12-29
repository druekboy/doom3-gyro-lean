// Gyro Lean: the world as an arcade sees it while an ult runs. Doom's own colours become a few steps of night blue,
// violet and cyan with lit edges; whatever is a pure, bright colour (creatures, shots, blocks) stays as it is.
// It rolls out from the gun in big pixels, and rolls back the same way.
float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
vec3 hue(float h)
{
	h = mod(floor(h), power);		// one colour for every arrow
	if (h < 1.0) return vec3(1.0, 0.14, 0.22);
	if (h < 2.0) return vec3(1.0, 0.52, 0.0);
	if (h < 3.0) return vec3(1.0, 0.91, 0.11);
	if (h < 4.0) return vec3(0.16, 0.93, 0.28);
	if (h < 5.0) return vec3(0.11, 0.59, 1.0);
	return vec3(0.77, 0.25, 1.0);
}
float light(vec3 c) { return dot(c, vec3(0.35, 0.45, 0.2)); }

void main()
{
	vec2 res = vec2(textureSize(InputTexture, 0));
	float cell = max(1.0, floor(res.y / 240.0 + 0.5));
	vec2 at = floor(TexCoord * res / cell), uv = (at + 0.5) * cell / res;
	vec2 grid = res / cell;
	// where the wave is: from the gun, low in the middle, in blocks of eight
	vec2 block = floor(at / 8.0), from = vec2(grid.x * 0.5, grid.y * 0.12) / 8.0;
	float far = length(block - from) / (length(grid) / 8.0) + hash(block) * 0.12;
	float edge = reach * 1.15 - far;
	vec4 plain = texture(InputTexture, TexCoord);
	if (edge < 0.0)
	{
		FragColor = plain;
		return;
	}
	vec3 c = texture(InputTexture, uv).rgb;
	if (edge < 0.07 && reach < 1.0)
	{
		// the front of it: every block alight in one colour
		FragColor = vec4(mix(hue(block.x + block.y + time * 20.0), vec3(1.0), edge < 0.025 ? 0.7 : 0.0), plain.a);
		return;
	}
	vec2 one = cell / res;
	float l = light(c), r = light(texture(InputTexture, uv + vec2(one.x, 0.0)).rgb), d = light(texture(InputTexture, uv + vec2(0.0, one.y)).rgb);
	float lift = pow(clamp(l * 1.35, 0.0, 1.0), 0.6);
	// four by four, the way few colours were stretched
	vec2 q = mod(at, 4.0);
	float bayer = mod(q.x * 2.0 + q.y * 3.0 + floor(q.x * 0.5) * 5.0 + floor(q.y * 0.5) * 7.0, 16.0) / 16.0 - 0.47;
	float s = clamp(floor(lift * 6.0 + bayer * 0.8 + 0.5) / 6.0, 0.0, 1.0);
	vec3 night = s < 0.17 ? mix(vec3(0.05, 0.03, 0.16), vec3(0.11, 0.05, 0.31), s * 6.0)
		: s < 0.5 ? mix(vec3(0.11, 0.05, 0.31), vec3(0.31, 0.12, 0.62), (s - 0.17) * 3.0)
		: s < 0.8 ? mix(vec3(0.31, 0.12, 0.62), vec3(0.16, 0.46, 0.86), (s - 0.5) * 3.33)
		: mix(vec3(0.16, 0.46, 0.86), vec3(0.62, 0.95, 1.0), (s - 0.8) * 5.0);
	float line = smoothstep(0.05, 0.16, max(abs(l - r), abs(l - d)));
	night += hue(at.y / 40.0 + time * 2.0) * line * (0.14 + 0.04 * power);
	// what stays
	float most = max(c.r, max(c.g, c.b)), least = min(c.r, min(c.g, c.b));
	float pure = smoothstep(0.62, 0.8, (most - least) / max(most, 0.01)) * smoothstep(0.55, 0.72, most);
	pure = max(pure, smoothstep(0.9, 0.97, least));		// and white
	// ... and what is one of its own: creatures are drawn not quite solid, 248 of 255
	float a = texture(InputTexture, uv).a;
	if (a > 0.935 && a < 0.985) pure = 1.0;
	vec3 made = mix(night, c, pure);
	if (mod(at.y, 2.0) > 0.5) made *= 0.93;
	FragColor = vec4(made, plain.a);
}
