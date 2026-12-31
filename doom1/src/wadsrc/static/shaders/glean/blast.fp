// Doom Zoom: arcade.fp, and with it all that the paint does in the last rooms of the first level. What it needs of the level it takes from there.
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

// ---- the blow. All the paint comes out of the gap under a door and flies straight, so whatever is in its way keeps it off what
// is behind: the frame of the door, and you. x: aside of the middle of the door, y: into the room, z: up. How far inside of it
// a spot is, in units. body: where you stood, and how long ago
const float FAN = 0.94;
float shadow(float way, float far, float up)			// 1 = it gets there
{
	float d = length(body.xy);
	if (d < 12.0 || far < d || body.y < 1.0) return 1.0;
	float off = sin(way - atan(body.x, body.y)) * d;
	if (cos(way - atan(body.x, body.y)) < 0.0 || abs(off) > min(13.0, d * 0.3)) return 1.0;
	return 4.0 + (up - 4.0) * d / far > (abs(off) < 5.0 ? 52.0 : 40.0) ? 1.0 : 0.0;		// (a head on shoulders)
}
float onFloor(vec2 q, out float tint)
{
	tint = 0.0;
	if (q.y < 24.0 && abs(q.x) < 33.0) return 9.0;
	q.y = max(q.y, 24.0);
	float gone = splash.z / 64.0, front = gone * 260.0, d = length(q), way = atan(q.x, q.y), best;
	// where most of it went: a pool with a torn edge, and what ran round the corner of the frame
	float t = way * 9.0 + sin(way * 23.0) * 0.4, f = floor(t), fr = fract(t) * 2.0 - 1.0;
	best = (40.0 + 26.0 * hash(vec2(f, 5.0)) * sqrt(max(0.0, 1.0 - fr * fr))) * gone - d;
	if (abs(way) > FAN) best = -9.0;
	best = max(best, (7.0 + 2.5 * sin(q.x * 0.5)) * gone - length(vec2(max(abs(q.x) - 32.0, 0.0) * 0.8, q.y - 24.0)));
	// the jets: long and thin, coming apart, a fat drop at the end
	const float STEP = 0.046;
	float cell = floor(way / STEP);
	for (int k = -2; k <= 2; k++)
	{
		float i = cell + float(k), a = (i + 0.15 + 0.7 * hash(vec2(i, 61.0))) * STEP;
		if (abs(a) > FAN) continue;
		float reach_ = 52.0 + 190.0 * pow(hash(vec2(i, 62.0)), 2.4), fat = 0.5 + hash(vec2(i, 63.0));
		if (shadow(a, 999.0, 0.0) < 0.5) reach_ = min(reach_, length(body.xy) - 9.0);
		reach_ = min(reach_, front);
		float side = d * sin(way - a) + 0.5 * sin(d * 0.21 + i), k_ = clamp(d / reach_, 0.0, 1.0);
		float wide = fat * mix(3.0, 0.75, sqrt(k_));
		if (k_ > 0.5 && hash(vec2(i, floor(d / (4.0 + 5.0 * fat)))) < (k_ - 0.4) * 0.95) wide = -1.0;
		best = max(best, min(wide - abs(side), reach_ - d));
		best = max(best, 0.7 + 1.7 * fat * min(1.0, 90.0 / reach_ + 0.3) - length(vec2(side, (d - reach_) * 0.42)));
	}
	// and the spray between them
	for (int l = 0; l < 2; l++)
	{
		float ways = l == 0 ? 0.030 : 0.066, rows = l == 0 ? 0.055 : 0.12, layer = float(l) * 40.0 + 70.0;
		vec2 c = floor(vec2(way / ways, log(d) / rows));
		for (int k = -1; k <= 1; k++)
		{
			vec2 n = c + vec2(float(k), 0.0);
			float a = (n.x + 0.2 + 0.6 * hash(n + layer)) * ways, far = exp((n.y + 0.35 + 0.3 * hash(n + layer + 1.0)) * rows);
			if (abs(a) > FAN + 0.05 || far > front || hash(n + layer + 2.0) > 0.62 * exp(-far / 170.0) || shadow(a, far, 0.0) < 0.5) continue;
			float r = (l == 0 ? 0.55 + 0.9 * hash(n + layer + 3.0) : 0.8 + 2.3 * pow(hash(n + layer + 3.0), 2.0));
			float in2 = r - length(vec2(d * sin(way - a), (d - far) / (1.3 + far / 70.0)));
			if (in2 > best) { best = in2; tint = in2 > 0.0 && hash(n + layer + 4.0) > 0.90 ? hash(n + layer + 5.0) : 0.0; }
		}
	}
	return best;
}
// q: x into the room, y up. The gap is at its corner
float onFrame(vec2 q, float whose, out float tint)
{
	tint = 0.0;
	float gone = splash.z / 64.0, front = gone * gone * 90.0, d = length(q), way = atan(q.y, q.x);
	float t = way * 4.6 + whose, f = floor(t), fr = fract(t) * 2.0 - 1.0;
	float best = min(front, 12.0 + 9.0 * hash(vec2(f, 5.0)) * sqrt(max(0.0, 1.0 - fr * fr)) + 1.5 * sin(way * 31.0)) - d;
	const float STEP = 0.105;
	float cell = floor(way / STEP);
	for (int k = -2; k <= 2; k++)
	{
		float i = cell + float(k), n = i + whose, a = (i + 0.15 + 0.7 * hash(vec2(n, 81.0))) * STEP;
		if (a < 0.0 || a > 1.52) continue;
		float reach_ = min(front, 17.0 + 46.0 * pow(hash(vec2(n, 82.0)), 1.5)), fat = 0.5 + hash(vec2(n, 83.0)), side = d * sin(way - a) + 0.4 * sin(d * 0.3 + n), k_ = clamp(d / reach_, 0.0, 1.0);
		float wide = fat * mix(2.6, 0.6, sqrt(k_));
		if (k_ > 0.55 && hash(vec2(n, floor(d / (3.0 + 3.0 * fat)))) < (k_ - 0.4) * 0.9) wide = -1.0;
		best = max(best, min(wide - abs(side), reach_ - d));
		best = max(best, 0.7 + 1.1 * fat - length(vec2(side, (d - reach_) * 0.45)));
	}
	vec2 c = floor(q / 4.0);
	for (int j = 0; j < 9; j++)
	{
		vec2 n = c + vec2(float(j % 3) - 1.0, float(j / 3) - 1.0), m = (n + 0.15 + 0.7 * vec2(hash(n + whose), hash(n + whose + 1.0))) * 4.0;
		float far = length(m);
		if (far > front || hash(n + whose + 2.0) > 0.75 * exp(-far / 42.0)) continue;
		vec2 v = q - m, go = m / max(far, 1.0);
		float along = dot(v, go), in2 = 0.45 + 1.1 * hash(n + whose + 3.0) - length(v - go * along * 0.5);
		if (in2 > best) { best = in2; tint = in2 > 0.0 && hash(n + whose + 7.0) > 0.92 ? hash(n + whose + 8.0) : 0.0; }
	}
	return best;
}
float onWall(vec3 p, out float tint)
{
	tint = 0.0;
	bool side = abs(p.x) > 94.8;
	float front = splash.z / 64.0 * 260.0, best = -99.0, on = floor(side ? p.y : p.x) + 0.5, z = floor(p.z) + 0.5, off = side ? (p.x > 0.0 ? 96.0 : -96.0) : 216.0, wall = side ? off : 300.0;
	for (int l = 0; l < 4; l++)
	{
		float size = l == 0 ? 3.4 : l == 1 ? 8.0 : l == 2 ? 19.0 : 42.0, layer = wall + float(l) * 31.0;
		vec2 c = floor(vec2(on, z) / size);
		for (int j = 0; j < (l == 2 ? 12 : 9); j++)
		{
			vec2 n = c + vec2(float(j % 3) - 1.0, float(j / 3) - 1.0), m = (n + 0.15 + 0.7 * vec2(hash(n + layer), hash(n + layer + 1.0))) * size;
			if (m.y < 1.0) continue;
			vec2 at_ = side ? vec2(off, m.x) : vec2(m.x, off);
			float far = length(at_), way = atan(at_.x, at_.y);
			float many = (l == 0 ? 0.80 : l == 1 ? 0.80 : l == 2 ? 0.75 : 0.62) * exp(-max(m.y - 12.0, 0.0) / (l < 2 ? 40.0 : 28.0)) * smoothstep(FAN, FAN - 0.10, abs(way));
			if (far > front || hash(n + layer + 2.0) > many || shadow(way, far, m.y) < 0.5) continue;
			float size_ = hash(n + layer + 3.0), r = l == 0 ? 0.45 + 0.5 * size_ : l == 1 ? 0.6 + 1.4 * size_ : l == 2 ? 1.8 + 4.4 * pow(size_, 1.6) : 4.5 + 6.0 * size_;
			// it hits: round, with a torn rim, and longer the way it was going
			vec2 v = vec2(on, z) - m, go = normalize(vec2(side ? at_.y / 96.0 : at_.x / 216.0, 0.25));
			float along = dot(v, go), ang = atan(v.y, v.x);
			float in2 = r * (1.0 + 0.20 * sin(ang * 5.0 + layer + n.x) + 0.16 * sin(ang * 9.0 + n.y * 3.0)) - length(v - go * along * (along > 0.0 ? 0.42 : 0.0));
			// and runs
			float heavy = r > 2.0 ? min(r - 1.4, 5.0) * (4.0 + 7.0 * hash(n + layer + 4.0)) : 0.0, run = heavy * (1.0 - exp(-max(body.z - 12.0, 0.0) / 60.0));
			for (int e = 0; e < (l < 2 ? 0 : 3); e++)
			{
				float x_ = floor((hash(n + layer + 5.0 + float(e)) - 0.5) * r * 1.2 + m.x) + 0.5, len = run * (e == 0 ? 1.0 : e == 1 ? 0.62 : 0.35);
				if (len < 1.0 || z > m.y) continue;
				in2 = max(in2, min(0.9 - abs(on - x_) * (z < m.y - len + 2.0 ? 0.55 : 1.0), z - (m.y - len)));
			}
			if (in2 > best) { best = in2; tint = in2 > 0.0 && l < 2 && hash(n + layer + 7.0) > 0.92 ? hash(n + layer + 8.0) : 0.0; }
		}
	}
	return best;
}

// ---- the big room it came from. It went off in the middle of it, and flew straight: whatever stood in its way kept what is behind it clean.
// (x, y: from the foot of the last door; the hole is at 426 beyond it, and what flew came out of its lower half)
const vec3 HOLE = vec3(0.0, 426.0, 30.0);
float behind(sampler2D what, vec2 size, vec2 off, vec2 at_, vec3 v)
{
	// the shape of a thing, as the hole sees it
	vec2 d = at_ - HOLE.xy;
	float far = length(d), along = dot(v.xy, d) / far;
	if (along < far + 7.0) return 0.0;
	float k = far / along;
	vec2 t = floor(vec2(dot(v.xy, vec2(d.y, -d.x)) / far * k + off.x, off.y - HOLE.z - v.z * k));
	if (t.x < 0.0 || t.y < 0.0 || t.x >= size.x || t.y >= size.y) return 0.0;
	return texelFetch(what, ivec2(t), 0).a;
}
bool flewTo(vec3 p)
{
	vec3 v = p - HOLE;
	float ax = max(abs(v.x), 0.001), ay = max(abs(v.y), 0.001);
	if (p.y > 617.0 || abs(p.x) > 321.0) return false;			// (that door was shut)
	// out of the middle: by the sides, through the grates; or north and south, between the posts
	float kx = 151.5 / ax, ky = (v.y > 0.0 ? 61.5 : 129.5) / ay;
	if (min(kx, ky) < 1.0)
	{
		if (HOLE.z + v.z * min(kx, ky) > 72.0) return false;
		if (ky < kx)
		{
			if (ax * ky > 96.0) return false;
			if (v.y < -162.5 && ax * 162.0 / ay > 96.0) return false;
			if (v.y < -322.5 && ax * 322.0 / ay > 64.0) return false;
			if (v.y < -386.5 && (ax * 386.0 / ay > 32.0 || HOLE.z + v.z * 386.0 / ay > 72.0)) return false;
		}
	}
	float kg = 120.0 / ax;
	if (kg < 0.995 && kg < ky)
	{
		float y = HOLE.y + v.y * kg, row = 128.0 - HOLE.z - v.z * kg, u = v.x < 0.0 ? y - 296.0 : 488.0 - y;
		if (row >= 0.0 && row < 128.0 && u >= 0.0 && u < 192.0)
		{
			ivec2 t = ivec2(u < 32.0 ? u : u < 160.0 ? u - 32.0 : u - 160.0, row);
			if ((u < 32.0 ? texelFetch(GrateL, t, 0) : u < 160.0 ? texelFetch(GrateC, t, 0) : texelFetch(GrateR, t, 0)).a > 0.5) return false;
		}
	}
	const vec2 LAMP = vec2(23.0, 48.0), LAMP_ = vec2(9.0, 43.0), HORN = vec2(29.0, 61.0), HORN_ = vec2(15.0, 57.0), KEG = vec2(23.0, 32.0), KEG_ = vec2(10.0, 28.0);
	float in_ = behind(Lamp, LAMP, LAMP_, vec2(-96.0, 472.0), v) + behind(Lamp, LAMP, LAMP_, vec2(96.0, 472.0), v) + behind(Lamp, LAMP, LAMP_, vec2(-288.0, 296.0), v) + behind(Lamp, LAMP, LAMP_, vec2(288.0, 296.0), v);
	in_ += behind(Candles, HORN, HORN_, vec2(-80.0, 120.0), v) + behind(Candles, HORN, HORN_, vec2(80.0, 120.0), v);
	if (keg1.z > 0.0) in_ += behind(Keg, KEG, KEG_, keg1.xy, v);
	if (keg2.z > 0.0) in_ += behind(Keg, KEG, KEG_, keg2.xy, v);
	if (keg3.z > 0.0) in_ += behind(Keg, KEG, KEG_, keg3.xy, v);
	return in_ < 0.5;
}
float wet = 1.0;
float flung(vec3 p, bool low, bool top, bool thing, out float tint)
{
	const float ROUND = 6.2831853;
	tint = 0.0;
	vec3 v = p - HOLE;
	float flat_ = length(v.xy), d = length(v), yaw = atan(v.x, -v.y), up = atan(v.z, flat_), best;
	// what it stands in: soaked, with a torn edge
	float t = yaw * 34.0 / ROUND, f = floor(t), fr = fract(t) * 2.0 - 1.0;
	best = 104.0 + 58.0 * hash(vec2(mod(f, 34.0), 15.0)) * sqrt(max(0.0, 1.0 - fr * fr)) + 7.0 * sin(yaw * 41.0) - d;
	if (top) best -= 34.0;
	if (!low) best = min(best, 6.0);
	if (thing) best = -9.0;
	if (low)
	{
		// the jets
		const float MANY = 150.0;
		float cell = floor(yaw * MANY / ROUND);
		for (int k = -2; k <= 2; k++)
		{
			float i = cell + float(k), w = mod(i + MANY, MANY), a = (i + 0.15 + 0.7 * hash(vec2(w, 161.0))) * ROUND / MANY;
			float reach_ = 130.0 + 330.0 * pow(hash(vec2(w, 162.0)), 1.8), fat = 0.6 + 1.1 * hash(vec2(w, 163.0));
			float side = flat_ * sin(yaw - a) + 0.6 * sin(flat_ * 0.15 + i), k_ = clamp(flat_ / reach_, 0.0, 1.0), wide = fat * mix(4.5, 0.8, sqrt(k_));
			if (k_ > 0.5 && hash(vec2(w, floor(flat_ / (5.0 + 6.0 * fat)))) < (k_ - 0.4) * 0.9) wide = -1.0;
			best = max(best, min(wide - abs(side), reach_ - flat_));
			best = max(best, 0.8 + 2.0 * fat - length(vec2(side, (flat_ - reach_) * 0.38)));
		}
	}
	// and what flew: it is thrown into all directions, and it is where it hit
	for (int l = 0; l < (thing ? 2 : 4); l++)
	{
		float many = l == 0 ? 250.0 : l == 1 ? 96.0 : l == 2 ? 44.0 : 19.0, size = ROUND / many, layer = 300.0 + float(l) * 31.0;
		vec2 c = floor(vec2(yaw, up) / size);
		float often = (l == 0 ? 0.80 : l == 1 ? 0.80 : l == 2 ? 0.74 : top ? 0.0 : 0.66) * exp(-max(d - 260.0, 0.0) / 420.0);
		for (int j = 0; j < 9; j++)
		{
			vec2 n = c + vec2(float(j % 3) - 1.0, float(j / 3) - 1.0), w = vec2(mod(n.x + many, many), n.y);
			if (hash(w + layer + 2.0) > often) continue;
			vec2 m = (n + 0.2 + 0.6 * vec2(hash(w + layer), hash(w + layer + 1.0))) * size, o = vec2(yaw, up) - m;
			float s_ = hash(w + layer + 3.0), r = l == 0 ? 0.6 + 0.9 * s_ : l == 1 ? 1.1 + 2.4 * s_ : l == 2 ? 2.6 + 6.0 * pow(s_, 1.6) : 7.0 + 12.0 * s_;
			r = min(r, 0.62 * size * d);
			o.x *= cos(up);
			float ang = atan(o.y, o.x), in2 = r * (1.0 + 0.20 * sin(ang * 5.0 + layer + w.x) + 0.16 * sin(ang * 9.0 + w.y * 3.0)) - length(o) * d;
			if (l > 1 && !low && !top)
			{
				// and runs
				float from_ = HOLE.z + sin(m.y) / cos(m.y) * flat_, heavy = min(r - 1.4, 7.0) * (4.0 + 7.0 * hash(w + layer + 4.0));
				for (int e = 0; e < 3; e++)
				{
					float x_ = o.x * d + (hash(w + layer + 5.0 + float(e)) - 0.5) * r * 1.2, len = heavy * (e == 0 ? 1.0 : e == 1 ? 0.62 : 0.35);
					if (len < 1.0 || p.z > from_) continue;
					in2 = max(in2, min(1.1 - abs(x_) * (p.z < from_ - len + 2.0 ? 0.55 : 1.0), p.z - (from_ - len)));
				}
			}
			if (in2 > best) { best = in2; tint = in2 > 0.0 && l < 2 && hash(w + layer + 7.0) > 0.93 && (l == 0 || !top) ? hash(w + layer + 8.0) : 0.0; }
		}
	}
	// between it all, a mist of it: that is what draws the shadows
	// (it hangs together: a coat with holes in it near the hole, islands and then specks of it further off)
	float thick = 0.0, all_ = 0.0;
	for (int l = 0; l < 3; l++)
	{
		float many = l == 0 ? 46.0 : l == 1 ? 118.0 : 290.0, part = l == 0 ? 0.5 : l == 1 ? 0.3 : 0.2;
		vec2 g = vec2(yaw, up) * many / ROUND, c = floor(g), k = g - c;
		k = k * k * (3.0 - 2.0 * k);
		c += 7.0 + float(l) * 50.0;
		vec2 a = vec2(mod(c.x, many), c.y), b = vec2(mod(c.x + 1.0, many), c.y);
		thick += part * mix(mix(hash(a), hash(b), k.x), mix(hash(a + vec2(0.0, 1.0)), hash(b + vec2(0.0, 1.0)), k.x), k.y);
	}
	float need = (thing ? 0.24 : top ? 0.08 : 0.0) + mix(0.40, 0.535, clamp((d - 110.0) / 260.0, 0.0, 1.0)) + 0.10 * clamp((d - 390.0) / 120.0, 0.0, 1.0);
	float in3 = (thick - need) * 46.0;
	if (in3 > best) { best = in3; tint = 0.0; }
	// where it is thick it is darker, and it catches the light
	wet = thick > need + 0.20 ? 0.74 : thick > need + 0.10 ? 0.88 : 1.0;
	if (best > 2.0 && hash(floor(vec2(yaw, up) * 90.0)) > 0.90 && fract(thick * 23.0) < 0.16) wet = 1.75;
	if (best <= 0.0 && hash(floor(p.xy) * vec2(1.0, 1.7) + floor(p.z) * 5.3) < 0.30 * exp(max(best, -9.0) / 2.2)) best = 1.0;
	return best;
}

void main()
{
	vec2 res = vec2(textureSize(InputTexture, 0));
	float cell = max(1.0, floor(res.y / 240.0 + 0.5));
	vec2 at = floor(TexCoord * res / cell), uv = (at + 0.5) * cell / res;
	vec2 grid = res / cell;
	// where the wave is: from the gun, low in the middle, in blocks of eight
	vec2 block = floor(at / 8.0), from = vec2(grid.x * 0.5, grid.y * 0.12) / 8.0;
	float far = length(block - from) / (length(grid) / 8.0) + hash(block) * 0.12;
	float edge = reach * 1.15 - far, coat = 0.0;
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
		if (splash.z > 0.0)
		{
			// (seen from the foot of the door, with the camera of this very frame: it lies still while everything shakes)
			vec2 on = (uv - camPart.zw) / camPart.xy * 2.0 - 1.0;
			w = camPos - vec3(splash.xy, lift.y) + (camAhead + camSide * on.x + camUp * on.y) * deep;
			q = floor((w + 0.01) / cube);
			mid = (q.xy + 0.5) * cube;
		}
		if (splash.z > 0.0 && w.y > (camPos.y < splash.y ? 17.0 : 0.6))
		{
			float own = texture(InputTexture, uv).a, tint = 0.0;
			vec3 p = w;
			bool low = p.z < 1.6, top = p.z > 126.4 || p.z > 70.6 && p.z < 73.4 && (abs(p.x) > 152.0 || p.y < 296.0 || p.y > 488.0);
			if (p.y > 615.0 && p.y < 617.0 && abs(p.x) < 64.0) p.z -= raise;		// (it is on the door, and goes up with it)
			p.xy -= sign(p.xy - HOLE.xy) * 0.4;
			p = vec3(floor(p.xy) + 0.5, low ? 0.0 : floor(p.z) + 0.5);
			if (own > 0.935 && own < 0.985 || !flewTo(p)) { FragColor = plain; return; }
			bool thing = !low && (length(abs(p.xy - vec2(0.0, 120.0)) - vec2(80.0, 0.0)) < 13.5 || length(abs(p.xy - vec2(0.0, 472.0)) - vec2(96.0, 0.0)) < 11.0 && p.y < 487.0 || length(abs(p.xy - vec2(0.0, 296.0)) - vec2(288.0, 0.0)) < 12.0
				|| length(p.xy - keg1.xy) < 11.5 || length(p.xy - keg2.xy) < 11.5 || length(p.xy - keg3.xy) < 11.5);
			// when the hole shuts it takes all of it back, the furthest first: it is drawn out into fingers, and they let go
			float left = 9999.0;
			if (home < 900.0)
			{
				vec3 v = p - HOLE;
				float yaw = atan(v.x, -v.y), up = atan(v.z, length(v.xy)), one = floor(yaw * 58.0), two = low ? 0.0 : floor(up * 34.0);
				left = home * (1.0 + 0.10 * sin(yaw * 5.0 + 1.0)) + 74.0 * pow(hash(vec2(one, two + 7.0)), 2.0) + 20.0 * hash(vec2(floor(yaw * 170.0), two)) - length(v);
				if (left < 0.0) { FragColor = plain; return; }
			}
			float near_ = flung(p, low, top, thing, tint);
			if (left < 60.0) near_ = min(near_, near_ - 5.0 + left * 0.10);			// (thinner towards the end of it)
			if (near_ <= 0.0)
			{
				FragColor = vec4(plain.rgb * (1.0 + vec3(0.55, 0.30, 0.95) * 0.7 * exp(near_ / 6.0)), plain.a);
				return;
			}
			if (tint > 0.0) { FragColor = vec4(hue(floor(tint * 97.0)) * (near_ < 1.0 ? 0.80 : 1.0), plain.a); return; }
			if (near_ < 1.0 && hash(p.xy + p.z * 3.0) > 0.74)
			{
				FragColor = vec4(mix(vec3(0.50, 0.27, 0.95), hue(floor(p.x * 0.13 + p.y * 0.17 + p.z * 0.11 + tick * 0.03)), 0.26) + 0.06, plain.a);
				return;
			}
			if (left < 7.0) { FragColor = vec4(mix(hue(floor(length(p - HOLE) * 0.05 - tick * 0.5)), vec3(1.0), left < 3.0 ? 0.55 : 0.0), plain.a); return; }
			if (!low) coat = 1.0;
		}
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
			if (splash.z > 0.0 && dot(w.xy, door.xy) > door.z + (abs(abs(w.x) - 32.0) < 0.8 || w.z < 1.6 ? -0.8 : 0.6)) in_ = 99.0;		// all there is behind the door's face, however little of it you see yet
			else in_ = dot(mid, door.xy) - door.z - (splash.z > 0.0 ? mix(61.0, 17.0, lift.x) : 0.0) + sin(along * 0.11 + tick * 0.23) * 4.0 + sin(along * 0.31 - tick * 0.41) * 2.0 + (hash(q.xy + q.z * 7.0 + beat) - 0.5) * cube * 1.6;
		}
		float foot_ = w.z, wall = -w.y;
		if (splash.z > 0.0 && foot_ >= 1.6 && foot_ < 72.0 && wall > -0.2 && wall < 23.7 && abs(abs(w.x) - 32.0) < 1.0)
		{
			// the two walls beside it have it worst: nothing between them and the gap
			float tint = 0.0, near_ = onFrame(vec2(floor(wall) + 0.5, floor(foot_) + 0.5), w.x > 0.0 ? 50.0 : 0.0, tint);
			if (near_ > 0.0)
			{
				if (tint > 0.0) { FragColor = vec4(hue(floor(tint * 97.0)) * (near_ < 1.0 ? 0.80 : 1.0), plain.a); return; }
				if (near_ < 1.0 && hash(vec2(floor(wall), floor(foot_))) > 0.70)
				{
					FragColor = vec4(mix(vec3(0.50, 0.27, 0.95), hue(floor(foot_ * 0.15 + tick * 0.03)), 0.26) + 0.08, plain.a);
					return;
				}
				in_ = 99.0;
				coat = 1.0;
			}
			else
			{
				FragColor = vec4(plain.rgb * (1.0 + vec3(0.55, 0.30, 0.95) * 0.7 * exp(near_ / 5.0)), plain.a);
				return;
			}
		}
		if (splash.z > 0.0 && w.y < 0.2 && wall < 217.5 && abs(w.x) < 97.5)
		{
			// and everything else in this room that it could fly to
			vec3 p = vec3(w.x, wall, foot_);
			bool low = foot_ < 1.6, steel = low && abs(abs(p.x) - 32.0) < 0.6 && wall < 23.7;
			float tint = 0.0, near_ = -99.0;
			if (low) near_ = onFloor(floor(p.xy) + 0.5, tint);
			else if (foot_ < 86.0 && (abs(p.x) > 94.8 || wall > 214.8)) near_ = onWall(p, tint);
			else if (wall > 24.6) near_ = -100.0;
			if (near_ > 0.0)
			{
				float at_ = floor(p.x) * 0.13 + floor(p.y) * 0.17 + floor(p.z) * 0.11;
				if (tint > 0.0) { FragColor = vec4(hue(floor(tint * 97.0)) * (near_ < 1.0 ? 0.80 : 1.0), plain.a); return; }
				if (near_ < 1.0 && wall > 24.0 && hash(floor(p.xy) + floor(p.z) * 3.0) > 0.74)
				{
					FragColor = vec4(mix(vec3(0.50, 0.27, 0.95), hue(floor(at_ + tick * 0.03)), 0.26) + (hash(floor(p.yx) + 9.0) > 0.86 ? 0.35 : 0.04), plain.a);
					return;
				}
				in_ = 99.0;
				if (!low || steel) coat = 1.0;
			}
			else if (low || near_ > -90.0)
			{
				FragColor = vec4(plain.rgb * (1.0 + vec3(0.55, 0.30, 0.95) * (low ? 0.8 * exp(near_ / 9.0) : 0.5 * exp(near_ / 4.0))), plain.a);
				return;
			}
		}
		if (splash.z > 0.0 && w.y > (camPos.y < splash.y ? 17.0 : 0.6)) in_ = 99.0;
		float band = splash.z > 0.0 && foot_ < 1.6 ? 3.0 : 5.0 + radius * 0.03;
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
	if (coat > 0.0) s = 0.47 + (s - 0.5) * 0.12;			// wet: its own colour, whatever is under it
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
	if (coat > 0.0) { night = mix(vec3(0.11, 0.05, 0.31), vec3(0.31, 0.12, 0.62), (s - 0.17) * 3.0); night *= wet; pure = 0.0; }
	vec3 made = mix(night, c, pure);
	if (mod(at.y, 2.0) > 0.5) made *= 0.93;
	FragColor = vec4(made, plain.a);
}
