// Gyro Lean: at high speed the rim of the picture is pulled outwards, in Doom sized pixels.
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
	float ray = floor((atan(d.y, d.x) / 6.2831853 + 0.5) * 300.0);
	float t = floor(time * 14.0);
	float start = mix(1.15 - 0.4 * strength, 1.3, hash(ray + 7.0, t));
	float side = abs(d.x) / half_.x;
	if (hash(ray, t) < 1.0 - 0.6 * strength || r < start || side < 0.45)
	{
		FragColor = plain;
		return;
	}
	vec4 pulled = texture(InputTexture, (half_ + d * (start / r)) / res);
	float seen = clamp((r - start) * 7.0, 0.0, 1.0) * clamp((side - 0.45) * 6.0, 0.0, 1.0) * (0.55 + 0.45 * strength);
	FragColor = vec4(mix(plain.rgb, pulled.rgb * 1.12, seen), plain.a);
}
