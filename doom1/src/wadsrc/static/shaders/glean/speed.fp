// Gyro Lean: at high speed the rim of the picture is pulled outwards, in Doom sized pixels, and streaks shoot past.
// The middle, where you aim, and the column with the gun stay as they are.
float hash(float a, float b) { return fract(sin(a * 12.9898 + b * 78.233) * 43758.5453); }

void main()
{
	vec2 res = vec2(textureSize(InputTexture, 0));
	vec4 plain = texture(InputTexture, TexCoord);
	float cell = max(1.0, floor(res.y / 240.0));
	vec2 half_ = res * 0.5;
	vec2 d = (floor(TexCoord * res / cell) + 0.5) * cell - half_;
	float r = length(d / half_);
	float ray = floor((atan(d.y, d.x) / 6.2831853 + 0.5) * 260.0);
	float t = floor(time * 16.0);
	float start = mix(1.05 - 0.5 * strength, 1.2, hash(ray + 7.0, t));
	float side = abs(d.x) / half_.x;
	float clear = 0.42 - 0.08 * strength;
	if (hash(ray, t) < 1.0 - 0.8 * strength || r < start || side < clear)
	{
		FragColor = plain;
		return;
	}
	vec4 pulled = texture(InputTexture, (half_ + d * (start / r)) / res);
	float seen = clamp((r - start) * 8.0, 0.0, 1.0) * clamp((side - clear) * 7.0, 0.0, 1.0) * (0.6 + 0.4 * strength);
	// some of them carry light of their own, so that they show in the dark too
	float spark = step(0.5, hash(ray + 31.0, t)) * (0.3 + 0.7 * strength) * (0.35 + 0.65 * hash(ray + 3.0, t + 5.0));
	vec3 glow = vec3(0.46, 0.38, 0.27);
	if (arrows > 0.5)
	{
		// the arrows' colours, as many as there are
		float h = floor(hash(ray + 11.0, t) * arrows);
		vec3 c = h < 1.0 ? vec3(1.0, 0.14, 0.22) : h < 2.0 ? vec3(1.0, 0.52, 0.0) : h < 3.0 ? vec3(1.0, 0.91, 0.11) : h < 4.0 ? vec3(0.16, 0.93, 0.28) : h < 5.0 ? vec3(0.11, 0.59, 1.0) : vec3(0.77, 0.25, 1.0);
		glow = mix(glow, c * 0.6, arrows / 6.0);
	}
	vec3 streak = pulled.rgb * (1.12 + 0.3 * strength) + glow * spark;
	FragColor = vec4(mix(plain.rgb, streak, seen), plain.a);
}
