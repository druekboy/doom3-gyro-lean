// Gyro Lean: you die in the arcade and somebody pulls the plug. stage 0 to 1: the picture loses its hold, 1 to 2: it
// falls into a line, 2 to 3: the line into a dot, 3 to 4: the dot goes out, 5 to 6: your eyes get used to the dark.
float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

vec3 look(vec2 uv, float apart)
{
	vec2 a = vec2(apart, 0.0);
	return vec3(texture(InputTexture, uv + a).r, texture(InputTexture, uv).g, texture(InputTexture, uv - a).b);
}

void main()
{
	vec4 plain = texture(InputTexture, TexCoord);
	vec2 res = vec2(textureSize(InputTexture, 0)), p = TexCoord * 2.0 - 1.0;
	if (stage >= 4.0)
	{
		float open = clamp(stage - 5.0, 0.0, 1.0);
		FragColor = vec4(plain.rgb * open * open, plain.a);
		return;
	}
	float sick = clamp(stage, 0.0, 1.0);
	// it bulges like glass
	vec2 bulge = p * (1.0 + 0.10 * sick * dot(p, p) * vec2(0.5, 0.8));
	float high = stage < 1.0 ? 1.0 : stage < 2.0 ? max(0.004, pow(2.0 - stage, 3.0)) : 0.004;
	float wide = stage < 2.0 ? 1.0 + 0.12 * max(0.0, stage - 1.0) : stage < 3.0 ? max(0.006, pow(3.0 - stage, 2.0)) : 0.006;
	vec2 q = vec2(bulge.x / wide, bulge.y / high);
	vec3 c = vec3(0.0);
	if (abs(q.x) < 1.0 && abs(q.y) < 1.0)
	{
		vec2 uv = q * 0.5 + 0.5;
		float row = floor(uv.y * res.y / 3.0), t = floor(time * 30.0);
		// lines lose their place, a bar rolls through, colours come apart
		float tear = (hash(vec2(floor(row / 7.0), t)) - 0.5) * step(0.86 - 0.35 * sick, hash(vec2(floor(row / 11.0), t + 3.0)));
		uv.x += tear * 0.16 * sick * sick + sin(uv.y * 14.0 + time * 9.0) * 0.012 * sick * sick;
		uv.y = fract(uv.y + max(0.0, sick - 0.55) * max(0.0, sick - 0.55) * 3.2 * step(stage, 1.0));
		c = look(uv, 0.012 * sick * sick);
		float snow = hash(floor(TexCoord * res / 3.0) + t);
		c = mix(c, vec3(snow), 0.34 * sick * sick * sick);
		c *= 1.0 - 0.28 * sick * step(0.5, fract(uv.y * res.y / 6.0));
		c *= 1.0 - 0.35 * sick * smoothstep(0.35, 1.0, abs(fract(uv.y - time * 0.7) * 2.0 - 1.0));
		float hot = clamp(stage - 1.0, 0.0, 1.0);
		c = mix(c, vec3(0.93, 0.97, 1.0), hot) * (1.0 + 1.3 * hot);
	}
	// what burns on in the glass
	if (stage >= 1.0)
	{
		float a = res.x / res.y, line = exp(-abs(p.y) * 26.0) * (1.0 - smoothstep(wide * 0.9, wide * 1.1 + 0.04, abs(p.x)));
		float d = length(vec2(p.x * a, p.y)), out_ = clamp(4.0 - stage, 0.0, 1.0);
		if (stage < 3.0) c += vec3(0.55, 0.72, 1.0) * line * (stage < 2.0 ? stage - 1.0 : 1.0);
		if (stage >= 2.0) c += (vec3(0.6, 0.75, 1.0) * exp(-d * 13.0) + vec3(1.0) * smoothstep(0.022, 0.010, d)) * (stage < 3.0 ? stage - 2.0 : out_ * out_);
	}
	FragColor = vec4(c, plain.a);
}
