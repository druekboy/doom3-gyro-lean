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
	float edge = reach * 1.15 - far, spill = 0.0;
	vec4 plain = texture(InputTexture, TexCoord);
	if (edge < 0.0)
	{
		FragColor = plain;
		return;
	}
	if (radius > 0.0)
	{
		// The leak: where this point of the picture is in the world, seen from your feet, in cubes of ten units
		float deep = min(texture(DepthOf, uv).r, 20000.0);
		vec2 see = (uv * 2.0 - 1.0) * tan;
		vec3 v = vec3(see.x, see.y / 1.2, 1.0) * deep;
		float ahead = v.z * cos(turn.y) - v.y * sin(-turn.y), high = v.y * cos(turn.y) - v.z * sin(turn.y);
		vec3 w = vec3(ahead * cos(turn.x) + v.x * sin(turn.x), ahead * sin(turn.x) - v.x * cos(turn.x), high + eye.z);
		float cube = clamp(deep / 40.0, 4.0, 24.0);
		cube = exp2(floor(log2(cube) + 0.5));
		vec3 q = floor((w + vec3(eye.xy, 0.0) + 0.01) / cube);
		vec2 mid = (q.xy + 0.5) * cube - eye.xy;
		float away = length(vec3(mid, max(0.0, abs((q.z + 0.5) * cube - 28.0) - 34.0) * 0.8));
		// it licks outwards, never the same twice
		float way = atan(mid.y, mid.x), beat = floor(tick / 2.0);
		float lick = sin(way * 5.0 + tick * 0.21) * 0.5 + sin(way * 9.0 - tick * 0.34) * 0.3 + sin(way * 17.0 + tick * 0.55) * 0.2;
		float rim = radius * (1.0 + 0.09 * lick) + pow(hash(vec2(floor(way * 13.0), beat)), 6.0) * (26.0 + radius * 0.16);
		// where it stands on the ground it burns: the fire of the bar's horns, from GNFRING, four pictures of 25 by 34
		float level = length(w.xy) / deep, slope = high / deep, turn_ = atan(w.y, w.x);
		if (door.x * door.x + door.y * door.y < 0.5)
		{
			float many = exp2(floor(log2(max(radius, 30.0) / 34.0) + 0.5)) * 1.2732395, spot = floor(turn_ * many);
			vec4 got = vec4(0.0);
			float whose = 0.0;
			for (int k = -1; k <= 1; k++)
			{
				float n = spot + float(k), seed = hash(vec2(n, 3.0)), at_ = (n + 0.5 + (seed - 0.5) * 0.4) / many;
				float wave = sin(tick * 0.11 + n * 1.9) * 0.5 + sin(tick * 0.063 + n * 4.1) * 0.5;
				float stand = radius * (1.0 + 0.09 * (sin(at_ * 5.0 + tick * 0.21) * 0.5 + sin(at_ * 9.0 - tick * 0.34) * 0.3)) * (0.94 + 0.12 * hash(vec2(n, 8.0)));
				float gone = stand / max(level, 0.001), foot = slope * gone + eye.z;
				if (gone > deep + 2.0 || foot < -4.0) continue;
				float tall = (25.0 + 15.0 * seed + 10.0 * wave) * (0.65 + 0.35 * min(radius / 200.0, 1.0) + 0.7 * min(max(radius - 260.0, 0.0) / 400.0, 1.0)), grain = tall / 34.0;		// low enough to see over while it is close
				float x = (turn_ - at_) * stand / grain + 12.5, y = 33.0 - (foot + 2.0) / grain;
				if (x < 0.0 || x >= 25.0 || y < 0.0 || y >= 34.0) continue;
				float shot = mod(floor(tick / 3.0 + n * 3.0), 4.0);
				vec4 f = texture(Flames, vec2((floor(x) + 0.5 + 25.0 * shot) / 100.0, (floor(y) + 0.5) / 34.0));
				if (f.a > 0.5 && (got.a < 0.5 || seed > whose)) { got = f; whose = seed + n * 0.0001; }
			}
			if (got.a > 0.5)
			{
				vec3 tone = vec3(1.0);
				if (got.b > 0.05 && got.b < 0.5) tone = vec3(0.05, 0.02, 0.10);
				else if (got.b < 0.05)
				{
					float layer = floor(got.r * 255.0 / 40.0 + 0.5);
					float inner = layer > 4.0 ? 0.0 : layer > 1.5 ? 2.0 : 1.0;		// from outside in, so that even two colours alternate
					tone = hue(600.0 * power - tick * 0.16 + floor(whose * 6.0) - inner);
					tone = power < 2.0 ? (layer > 4.0 ? tone * 0.72 : layer > 1.5 ? mix(tone, vec3(1.0), 0.5) : tone) : tone;
					if (got.g * 255.0 > 0.5) tone = mix(tone, vec3(1.0), 0.45);
				}
				FragColor = vec4(tone, plain.a);
				return;
			}
		}
		float in_ = rim - away + (hash(q.xy + q.z * 7.0) - 0.5) * cube * 1.3;
		if (door.x * door.x + door.y * door.y > 0.5)
		{
			// everything on that side of a door. Its edge crackles along the doorstep
			float along = dot(mid, vec2(-door.y, door.x));
			in_ = dot(mid, door.xy) - door.z + sin(along * 0.11 + tick * 0.23) * 4.0 + sin(along * 0.31 - tick * 0.41) * 2.0 + (hash(q.xy + q.z * 7.0 + beat) - 0.5) * cube * 1.6;
		}
		if (splash.z > 0.0 && w.z < 1.6)
		{
			// what the blow has shot through under the door: thin streaks on the floor, straight out of the gap. They stay there
			vec2 s = floor(w.xy / 1.5 + 0.5) * 1.5 - splash.xy;
			float into = -s.y;
			if (into > -20.0 && into < splash.z * 1.1 && abs(s.x) < 34.0 + max(into, 0.0) * 0.8)
			{
				float got = -99.0, who = 0.0;
				if (into < 3.0 + 5.0 * hash(vec2(floor(s.x / 3.0), 21.0)) && abs(s.x) < 32.0) got = 9.0;		// all of it, right at the sill
				else for (int k = 0; k < 56; k++)
				{
					float n = float(k), h1 = hash(vec2(n, 1.0)), h2 = hash(vec2(n, 2.0)), h3 = hash(vec2(n, 4.0));
					float from = -30.0 + 60.0 * (n + h1) / 56.0, lean = from / 30.0 * 0.30 + (h2 - 0.5) * 0.62;
					float long_ = splash.z * (0.22 + 0.78 * h3 * h3 + 0.14 * h1) * (1.0 - 0.35 * abs(from) / 30.0);
					float at_ = into / long_;
					if (at_ > 1.0) continue;
					float x = from + lean * into + sin(into * 0.05 + n * 2.4) * 2.2 * at_;
					float wide = mix(2.4, 0.9, at_) + (at_ > 0.92 ? 1.2 * h2 : 0.0);		// it runs out in a drop
					float here = wide - abs(s.x - x) * inversesqrt(1.0 + lean * lean);
					if (here > got) { got = here; who = n; }
				}
				if (got > 0.0 && got < 9.0 && in_ < 0.0)
				{
					// violet, like all that side is, and now and then a light runs out along it
					float run_ = fract(into / 46.0 - tick / 34.0 + hash(vec2(who, 6.0)));
					vec3 tone = mix(vec3(0.42, 0.13, 0.86), vec3(0.72, 0.30, 1.0), hash(vec2(who, 7.0)));
					tone = mix(tone, vec3(0.95, 0.75, 1.0), got > 1.4 ? 0.45 : 0.0);
					if (run_ > 0.86) tone = mix(hue(who), vec3(1.0), 0.35);
					FragColor = vec4(tone, plain.a);
					return;
				}
				if (got >= 9.0) in_ = max(in_, 9.0);
				spill = 0.5 * exp(-length(vec2(max(abs(s.x) - 28.0, 0.0), max(into, 0.0))) / 16.0);
			}
		}
		float band = splash.z > 0.0 && w.z < 1.6 && in_ > 0.0 ? 1.7 : 5.0 + radius * 0.03;
		if (in_ < 0.0)
		{
			// sparks that have jumped over, and its light on what is still Doom's
			float spark = hash(q.xy * 1.7 + q.z * 3.0 + beat * 0.37);
			vec3 tone = hue(floor(way * 2.0) + floor(tick / 5.0) + q.z);
			float glow = exp(in_ / (24.0 + radius * 0.12));
			if (in_ > -band * 5.0 && spark > 0.965 - 0.05 * glow) FragColor = vec4(spark > 0.985 ? vec3(1.0) : tone, plain.a);
			else FragColor = vec4(plain.rgb * (1.0 + tone * glow * 0.9) + tone * glow * 0.07, plain.a);
			return;
		}
		if (in_ < band)
		{
			vec3 tone = hue(q.x + q.y + q.z + floor(tick / 3.0));
			float hot = hash(q.xy + q.z * 5.0 + beat);
			FragColor = vec4(in_ < band * 0.45 && hot > 0.35 ? vec3(1.0) : mix(tone, vec3(1.0), hot > 0.8 ? 0.5 : 0.0), plain.a);
			return;
		}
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
	made += hue(floor(tick / 7.0) + floor(at.x / 24.0)) * spill;
	if (mod(at.y, 2.0) > 0.5) made *= 0.93;
	FragColor = vec4(made, plain.a);
}
