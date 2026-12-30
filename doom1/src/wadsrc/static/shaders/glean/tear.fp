// Gyro Lean: a tear. Doom's world has a hole in it, nailed to one spot in the air, and behind it is somewhere else: an
// warehouse full of old arcade machines, seen from where you will wake up (GNTHALL is a picture of it). tearAt: its middle in the world, tearSize: half its width, half its height, how
// high its middle is above the floor, and the way it looks. open: x how far it has ripped upwards, y sideways, z how
// close you are, w how much of its light gets through to you.
const float PI = 3.14159265;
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

// ---- behind it. o: where you look in, seen from the middle of the hall's floor, v: which way (x right, y in, z up).
// The picture hangs on the walls, the floor and the roof that it was taken of, so that it moves the way a room does
const float SIDE = 78.0, TOP = 330.0, EYE = 41.0;
vec3 hall(vec3 o, vec3 v)
{
	if (v.y < 0.0) { v.y = -v.y; v.x = -v.x; o.x = -o.x; }		// from behind it looks the same
	v.y = max(v.y, 0.0001);
	float t = min((v.z < 0.0 ? -o.z : TOP - o.z) / (abs(v.z) < 0.0001 ? 0.0001 : v.z), (sign(v.x) * SIDE - o.x) / (abs(v.x) < 0.0001 ? 0.0001 * sign(v.x + 0.00001) : v.x));
	vec3 p = o + v * min(t, 6000.0);
	p.y = p.y * 0.42 + 50.0;									// narrower than it is, so that you see what stands in there
	vec2 at = vec2(p.x / p.y / 1.3333, (p.z - EYE) / p.y / 0.625) * 0.5 + 0.5;
	at = clamp(at, 0.002, 0.998);
	vec3 c = texture(Hall, vec2(at.x, 1.0 - at.y)).rgb;
	// screens never quite still
	c *= 1.25 + 0.12 * (hash(vec2(floor(time * 9.0), floor(at.x * 9.0))) - 0.5);
	return c;
}

// ---- the edge. q: seen from its middle, in units. More than 0: that far inside
float knot(float i, float side) { return hash(vec2(i, side + floor((tick + hash(vec2(i, 6.0)) * 40.0) / (hash(vec2(i, side)) > 0.7 ? 4.0 : 90.0)))); }
float rip(vec2 q, out float along)
{
	const float N = 17.0;
	float H = tearSize.y * open.x, W = tearSize.x * open.y, h = q.y / max(H, 0.01);
	along = q.y;
	if (abs(h) >= 1.0) { along += sign(q.x) * 40.0; return -length(vec2(q.x, (abs(h) - 1.0) * H)) - 0.5; }
	float k = (h * 0.5 + 0.5) * N, i = floor(k), f = k - i;
	float body = pow(1.0 - abs(h), 0.62) * (1.0 + 0.05 * sin(tick * 0.13));
	float sway = mix(hash(vec2(i, 21.0)), hash(vec2(i + 1.0, 21.0)), f) - 0.5;
	float a = mix(knot(i, 1.0), knot(i + 1.0, 1.0), f), b = mix(knot(i, 2.0), knot(i + 1.0, 2.0), f);
	float mid = sway * (W * 0.55 + 7.0) * (1.0 - h * h);
	float l = mid - W * body * (0.45 + 0.8 * a) - 0.6, r = mid + W * body * (0.45 + 0.8 * b) + 0.6;
	along = q.y + (q.x > mid ? 57.0 : 0.0);
	return min(q.x - l, r - q.x) * 0.82;
}

// hairline cracks in the air around it: how far to the nearest
float cracks(vec2 q)
{
	float H = tearSize.y * open.x, best = 99.0;
	for (int k = 0; k < 11; k++)
	{
		float n = float(k), s = mod(n, 2.0) * 2.0 - 1.0, seed = hash(vec2(n, 31.0));
		vec2 p = vec2(s * tearSize.x * open.y * 0.55, H * (hash(vec2(n, 32.0)) * 1.7 - 0.85));
		float way = (s > 0.0 ? 0.0 : PI) + (hash(vec2(n, 33.0)) - 0.5) * 1.9 + p.y / max(H, 1.0) * s * 0.7;
		float len = (8.0 + 13.0 * seed) * open.y;
		for (int j = 0; j < 3; j++)
		{
			float w = way + (hash(vec2(n, 40.0 + float(j))) - 0.5) * 1.7;
			vec2 e = p + vec2(cos(w), sin(w)) * len, d = e - p;
			best = min(best, length(q - p - d * clamp(dot(q - p, d) / max(dot(d, d), 0.01), 0.0, 1.0)) + float(j) * 0.22);
			p = e;
			len *= 0.72;
		}
	}
	return best;
}

void main()
{
	vec4 plain = texture(InputTexture, TexCoord);
	vec2 res = vec2(textureSize(InputTexture, 0));
	vec2 spot = TexCoord;
	float beat = floor(tick / 2.0);
	FragColor = plain;
	if (open.x <= 0.0) return;

	vec2 see = (spot - camPart.zw) / camPart.xy * 2.0 - 1.0;
	vec3 ray = camAhead + camSide * see.x + camUp * see.y, to = tearAt - camPos;
	float deep = texture(DepthOf, spot).r;
	vec2 n = normalize(-to.xy + vec2(0.001, 0.0)), right = vec2(-n.y, n.x);		// it always looks at you
	float t = dot(to.xy, n) / min(dot(ray.xy, n), -0.0001);
	bool front = dot(ray.xy, n) < -0.0001 && t > 0.0;

	// what it throws on everything around it
	{
		vec3 w = ray * min(deep, 9000.0) - to;
		float up = max(0.0, abs(w.z) - tearSize.y * 0.7), d = length(vec3(w.xy, up));
		float glow = open.w * open.y * (0.85 + 0.15 * hash(vec2(beat, 7.0))) / (1.0 + pow(d / 95.0, 2.0)) * smoothstep(520.0, 160.0, d);
		if (deep < 8000.0 && glow > 0.003)
		{
			// soft, it is Doom's light; only its colour is wrong, and wanders
			float h = 60.0 + sin(atan(w.y, w.x) + time * 0.5) * 0.9 + d / 150.0 - time * 0.9;
			vec3 tone = mix(hue(h), hue(h + 1.0), smoothstep(0.0, 1.0, fract(h)));
			float l = dot(plain.rgb, vec3(0.35, 0.45, 0.2));
			plain.rgb = mix(plain.rgb, vec3(l) * tone * 1.7, min(glow * 0.62, 0.6)) + plain.rgb * tone * glow * 0.9;
		}
		FragColor = plain;
	}
	if (!front || t > deep) return;

	vec3 at = ray * t - to;
	vec2 q = vec2(dot(at.xy, right), at.z);
	float grain = 1.25, reach_ = 46.0;
	if (abs(q.x) > tearSize.x * 1.6 + reach_ || abs(q.y) > tearSize.y + reach_) return;
	vec2 b = (floor(q / grain) + 0.5) * grain;
	float along, d = rip(b, along);

	if (d > 0.0)
	{
		// in: the picture of an old tube, 240 lines
		float cell = max(1.0, floor(res.y / 240.0 + 0.5));
		vec2 c = (floor(spot * res / cell) + 0.5) * cell / res, s2 = (c - camPart.zw) / camPart.xy * 2.0 - 1.0;
		vec3 r2 = camAhead + camSide * s2.x + camUp * s2.y;
		vec3 a2 = r2 * (dot(to.xy, n) / min(dot(r2.xy, n), -0.0001)) - to;
		vec2 in_ = -vec2(cos(tearSize.w), sin(tearSize.w)), si = vec2(in_.y, -in_.x);
		vec3 o = vec3(dot(a2.xy, si), dot(a2.xy, in_), a2.z + tearSize.z), v = vec3(dot(r2.xy, si), dot(r2.xy, in_), r2.z);
		float slip = step(0.985, hash(vec2(floor(c.y * 40.0), beat))) * (hash(vec2(beat, 3.0)) - 0.5) * 22.0;
		o.x += slip;
		o.y = max(o.y, 0.0);
		vec3 inside = hall(o, v);
		inside *= 2.0;
		if (mod(floor(spot.y * res.y / cell), 2.0) > 0.5) inside *= 0.86;
		// the edge burns
		vec3 tone = hue(along / 7.0 + tick * 0.22);
		if (d < 1.4) inside = vec3(1.0);
		else if (d < 3.2) inside = mix(tone, vec3(1.0), hash(b + beat) > 0.75 ? 0.6 : 0.12);
		else inside += tone * 0.34 * exp(-(d - 3.0) / 2.2);
		FragColor = vec4(inside, plain.a);
		return;
	}
	// out: Doom's picture is being pulled in
	float off = -d, pull = exp(-off / 11.0) * open.y;
	vec2 toward = normalize(-q + vec2(0.001));
	float row = floor(q.y / 3.75), jump = (hash(vec2(row, beat)) - 0.5) * step(0.72, hash(vec2(row, beat + 4.0)));
	vec2 bend = vec2(-toward.x * pull * 9.0 + jump * pull * 26.0, -toward.y * pull * 5.0);
	vec2 px = bend / (t * vec2(length(camSide), length(camUp)) * 2.0) * camPart.xy;
	float apart = pull * 1.6 / (t * length(camSide) * 2.0);
	vec3 c = vec3(texture(InputTexture, spot + px + vec2(apart, 0.0)).r, texture(InputTexture, spot + px).g, texture(InputTexture, spot + px - vec2(apart, 0.0)).b);
	c *= 1.0 + (plain.rgb - texture(InputTexture, spot).rgb) * 1.5;
	c *= 1.0 - 0.45 * pull * step(0.5, fract(q.y / 2.5));
	vec3 tone = hue(along / 7.0 + tick * 0.22 + 3.0);
	float k = cracks(b);
	if (k < 0.75) c = hash(vec2(floor(length(b) / 5.0), beat)) > 0.55 ? mix(hue(length(b) / 6.0 - tick * 0.3 + 60.0), vec3(1.0), 0.35) : vec3(0.01, 0.0, 0.03);
	else if (k < 2.0) c *= 0.62;
	if (off < 1.3) c = vec3(0.02, 0.0, 0.05);
	else if (off < 2.6 && hash(b * 1.3 + beat) > 0.4) c = tone;
	else c += tone * 0.30 * exp(-off / 8.0) * open.y;
	// pixels that have come loose
	vec2 g = floor(vec2(q.x, q.y - tick * 0.55) / 2.5);
	float loose = hash(g);
	if (loose > 1.0 - 0.035 * exp(-off / 13.0) * open.y) c = loose > 0.992 ? vec3(1.0) : hue(loose * 6000.0);
	FragColor = vec4(c, plain.a);
}
