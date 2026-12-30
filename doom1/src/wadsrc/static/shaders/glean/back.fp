// Gyro Lean: back through time. The picture is dragged outwards into its own colours, one behind the other, with the
// lines of a tape that is being wound back. force: 0 to 1, light: 0 to 1 white.
float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
vec3 hue(float h)
{
	h = mod(floor(h), 6.0);
	if (h < 1.0) return vec3(1.0, 0.14, 0.22);
	if (h < 2.0) return vec3(1.0, 0.52, 0.0);
	if (h < 3.0) return vec3(1.0, 0.91, 0.11);
	if (h < 4.0) return vec3(0.16, 0.93, 0.28);
	if (h < 5.0) return vec3(0.11, 0.59, 1.0);
	return vec3(0.77, 0.25, 1.0);
}

void main()
{
	vec2 res = vec2(textureSize(InputTexture, 0));
	float cell = max(1.0, floor(res.y / 240.0 + 0.5));
	vec2 at = floor(TexCoord * res / cell), uv = (at + 0.5) * cell / res;
	uv = mix(TexCoord, uv, step(0.12, force));
	// a tape: the lower edge flutters, bars of snow roll through
	float beat = floor(tick);
	float roll = fract(uv.y * 1.6 + tick * 0.045), bar = smoothstep(0.80, 0.86, roll) * smoothstep(1.0, 0.94, roll) * force;
	uv.x += (hash(vec2(at.y, beat)) - 0.5) * 0.05 * bar + sin(uv.y * 30.0 + tick * 0.7) * 0.0025 * force;
	vec2 d = uv - 0.5;
	vec3 c = texture(InputTexture, uv).rgb;
	if (force > 0.01)
	{
		vec3 sum = vec3(0.0), all = vec3(0.0);
		float grain = hash(at * 0.37) * 0.6;
		for (int i = 0; i < 12; i++)
		{
			float k = (float(i) + grain) / 12.0;
			vec3 tone = mix(vec3(1.0), hue(float(i / 2) + floor(tick / 2.0)) * 1.8, clamp(k * 1.6, 0.0, 1.0) * force);
			float w = 1.0 - k * 0.55;
			sum += texture(InputTexture, 0.5 + d * (1.0 - k * 0.42 * force)).rgb * tone * w;
			all += w;
		}
		float rim = smoothstep(0.03, 0.42, length(d * vec2(1.2, 1.0)));
		c = mix(c, sum / all * 1.25, rim * min(force * 1.4, 1.0));
		// light that is left behind
		float ray = floor((atan(d.y, d.x) / 6.2831853 + 0.5) * 180.0), r = length(d * vec2(res.x / res.y, 1.0));
		float run = fract(hash(vec2(ray, 3.0)) - tick * (0.02 + 0.05 * hash(vec2(ray, 5.0))));		// inwards: it goes back
		float line = step(1.0 - 0.30 * force, hash(vec2(ray, floor(tick / 9.0)))) * smoothstep(0.10, 0.0, abs(r - run * 1.1)) * smoothstep(0.12, 0.4, r);
		c += hue(hash(vec2(ray, 7.0)) * 6.0) * line * force * 0.9;
	}
	c = mix(c, vec3(hash(at + beat)), bar * 0.45);
	c *= 1.0 - 0.14 * force * step(0.5, fract(at.y / 2.0));
	FragColor = vec4(mix(c, vec3(1.0), light), texture(InputTexture, uv).a);
}
