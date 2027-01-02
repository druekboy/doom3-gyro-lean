// Doom Zoom: arcade.fp, and with it all that the paint does in the last rooms of the first level. What it needs of the level it takes from there.
// No more than 128 bytes of uniforms may go in here: that is all that every Vulkan card has to take, and over 256 the driver of some gives up
// and the game is gone. So they are packed, and what never changes stands here
#define tick packA.x
#define raise mod(packA.y, 1000.0)
#define farFrom (floor(packA.y / 1000.0) * 10.0)
#define home packA.z
#define door vec3(0.0, 1.0, packA.w)
#define splash vec3(3008.0, -4648.0, packB.x)
#define lift vec2(packB.y, -24.0)
#define kegOf(n) (n < 0.0 ? vec3(0.0) : vec3(floor(n / 1024.0) - 330.0, mod(n, 1024.0), 1.0))
#define keg1 kegOf(packB.z)
#define keg2 kegOf(packB.w)
#define keg3 kegOf(packC.w)
#define body packC.xyz
const float reach = 2.0, radius = 60.0, power = 6.0;
#define time (tick / 35.0)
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
float lives(float a) { return a > 0.935 && a < 0.985 ? 1.0 : 0.0; }
vec3 middle(vec2 at, vec2 by)
{
	return (texture(InputTexture, at + by).rgb + texture(InputTexture, at - by).rgb + texture(InputTexture, at + vec2(by.x, -by.y)).rgb + texture(InputTexture, at + vec2(-by.x, by.y)).rgb) * 0.25;
}
// how many units one pixel is, there where we are looking. What is smaller than that isn't drawn: a thousand dots that come and go with every step
float grain = 0.0, pixel = 0.0;		// (pixel: the same, if you look straight at it)
bool tiny(float r, float which) { return r < grain * (0.35 + 0.8 * which); }
// (soft hills: what is pulled comes off in tongues, not in crumbs)
float hills(vec2 g, float many)
{
	vec2 c = floor(g), k = g - c;
	k = k * k * (3.0 - 2.0 * k);
	float a = mod(c.x, many), b = mod(c.x + 1.0, many);
	return mix(mix(hash(vec2(a, c.y + 71.0)), hash(vec2(b, c.y + 71.0)), k.x), mix(hash(vec2(a, c.y + 72.0)), hash(vec2(b, c.y + 72.0)), k.x), k.y);
}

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
			if (tiny(r, hash(n + layer + 6.0))) continue;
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
			if (tiny(r, hash(n + layer + 6.0))) continue;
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
	// most of it went for the door, and under it: one stream, from here to what is in the other room
	float aim = v.y < 0.0 ? exp(-yaw * yaw / 0.036) * smoothstep(150.0, 290.0, d) : 0.0;
	if (low && v.y < 0.0 && flat_ > 90.0)
	{
		float wide = 0.128 + 0.016 * sin(flat_ * 0.06 + 2.0) + 0.05 * (hash(vec2(floor(yaw * 150.0), 211.0)) - 0.5) + 0.03 * (hash(vec2(floor(yaw * 60.0), floor(flat_ / 34.0))) - 0.5);
		best = max(best, (wide - abs(yaw)) * flat_);
	}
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
			if (tiny(r, hash(w + layer + 9.0))) continue;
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
	if (!thing) need -= (top ? 0.10 : 0.21) * aim;
	float in3 = (thick - need) * 46.0;
	if (in3 > best) { best = in3; tint = 0.0; }
	// where it is thick it is darker, and it catches the light
	wet = thick > need + 0.20 ? 0.74 : thick > need + 0.10 ? 0.88 : 1.0;
	if (best > 2.0 && grain < 1.3 && hash(floor(vec2(yaw, up) * 90.0)) > 0.90 && fract(thick * 23.0) < 0.16) wet = mix(1.75, 1.0, smoothstep(0.6, 1.3, grain));
	if (best <= 0.0 && hash(floor(p.xy) * vec2(1.0, 1.7) + floor(p.z) * 5.3) < 0.12 * (1.0 - smoothstep(0.7, 1.4, grain)) * exp(max(best, -9.0) / 2.2)) best = 1.0;
	return best;
}

// ---- It isn't paint. Where it has hit, the world has a hole, and this is what it is made of. All the holes look into one and the same place: whatever
// floats in there has its depth behind the wall, so it moves against the edge when you move (they call it interior mapping)
float bitAt(vec2 g, float one)			// a nought or a one, three by five
{
	if (g.x < 0.0 || g.x >= 3.0 || g.y < 0.0 || g.y >= 5.0) return 0.0;
	float x = floor(g.x), y = floor(g.y);
	if (one > 0.5) return x == 1.0 || (y == 0.0) || (y == 3.0 && x == 0.0) ? 1.0 : 0.0;
	return x != 1.0 || y == 0.0 || y == 4.0 ? 1.0 : 0.0;
}
// a sheet of them: columns that run, each at its own pace. s: how big a dot is, px: how big a pixel of yours is out there
vec3 sheet(vec2 q, float s, float id, float often, float px, vec3 cold, vec3 hot)
{
	vec2 g = q / s, c = floor(g / vec2(5.0, 7.0)), in_ = g - c * vec2(5.0, 7.0) - vec2(1.0, 1.0);
	float who = hash(vec2(c.x, id)), runs = hash(vec2(c.x, id + 1.0));
	float blur = smoothstep(1.3, 3.0, px / s);
	if (who > often) return cold * 0.13 * often * blur;
	float long_ = 11.0 + floor(13.0 * hash(vec2(c.x, id + 2.0))), pace = (0.10 + 0.26 * runs) * (hash(vec2(c.x, id + 3.0)) > 0.35 ? 1.0 : -1.0);
	float at_ = fract((c.y - floor(tick * pace)) / long_ + runs * 7.0);
	if (pace < 0.0) at_ = 1.0 - at_;
	float tail = at_ * at_ * at_, head = step(1.0 - 1.01 / long_, at_);
	float flips = floor(tick * (0.03 + 0.10 * hash(c + id)) + 9.0 * hash(c.yx + id)), on = bitAt(in_, step(0.5, hash(c + flips * 1.7 + id)));
	// (too small to read: then it is only as bright as it would be on the whole)
	on = mix(on, 0.30, smoothstep(0.75, 1.5, px / s));
	// (and further yet the columns, too, are only a glow)
	return mix(mix(cold * (0.16 + 1.0 * tail), hot, head) * on, cold * 0.13 * often, blur);
}
float clouds(vec2 q) { vec2 c = floor(q), k = q - c; k = k * k * (3.0 - 2.0 * k); return mix(mix(hash(c), hash(c + vec2(1.0, 0.0)), k.x), mix(hash(c + vec2(0.0, 1.0)), hash(c + 1.0), k.x), k.y); }
// w: where the hole is, n: which way its wall looks, near_: how far it is to its edge, deep: how far away you are
vec3 behindIt(vec3 w, vec3 n, float near_, float deep)
{
	vec3 eye = camPos - vec3(splash.xy, lift.y), way = normalize(w - eye), side = abs(n.z) > 0.5 ? vec3(1.0, 0.0, 0.0) : normalize(vec3(-n.y, n.x, 0.0)), up = abs(n.z) > 0.5 ? vec3(0.0, 1.0, 0.0) : vec3(0.0, 0.0, 1.0);
	float into = max(0.16, abs(dot(way, n)));			// (along the wall you would see for miles)
	vec2 at = vec2(dot(w, side), dot(w, up)), goes = vec2(dot(way, side), dot(way, up)) / into;
	float wall = dot(w, n) * 0.013, pace = length(vec3(goes, 1.0)) / max(deep, 1.0);
	#define ON(d) (at + goes * (d))
	#define PX(d) (grain * (1.0 + (d) * pace))
	// now and then something tears in there, and a strip of it jumps
	float beat = floor(tick / 5.0), strip = floor(ON(40.0).y / 9.0), jumps = hash(vec2(strip, beat)) > 0.975 ? (hash(vec2(beat, strip)) - 0.5) * 26.0 : 0.0;
	at.x += jumps;
	// the furthest: nothing but a glow, and it goes with you
	vec2 far = ON(420.0) / 150.0;
	float fog = clouds(far + tick * 0.0016) * 0.6 + clouds(far * 2.3 - tick * 0.0023) * 0.4;
	fog = floor(fog * 7.0 + 0.5) / 7.0;
	vec3 c = mix(vec3(0.035, 0.010, 0.120), vec3(0.230, 0.070, 0.560), smoothstep(0.25, 0.80, fog));
	c += vec3(0.02, 0.10, 0.30) * smoothstep(0.62, 0.90, clouds(far * 1.7 + 31.0 + tick * 0.0012));
	// what it is all strung up on, and a pulse that runs along it
	vec2 q = ON(190.0), l = abs(fract(q / 56.0 + 0.5) - 0.5) * 56.0, run = vec2(hash(vec2(floor(q.y / 56.0 + 0.5), 5.0)), hash(vec2(floor(q.x / 56.0 + 0.5), 6.0)));
	float thin = max(1.1, PX(190.0) * 0.6), seen = 1.0 - smoothstep(4.0, 11.0, PX(190.0));
	vec2 pulse = pow(fract(vec2(q.x, q.y) / 560.0 - tick * (0.004 + 0.005 * run) + run * 5.0), vec2(14.0));
	c += vec3(0.20, 0.16, 0.85) * ((l.y < thin ? 0.35 + 2.2 * pulse.x : 0.0) + (l.x < thin ? 0.35 + 2.2 * pulse.y : 0.0)) * 0.55 * seen;
	// and the numbers, in three depths
	c += sheet(ON(118.0) + wall * 31.0, 3.0, 11.0, 0.62, PX(118.0), vec3(0.22, 0.16, 0.80), vec3(0.50, 0.55, 1.00)) * 0.60;
	// blocks of it, that haven't been used for anything yet
	q = ON(74.0) + vec2(0.0, tick * 0.05);
	vec2 b = floor(q / 30.0), m = abs(fract(q / 30.0) - 0.5 - 0.30 * (vec2(hash(b + 3.0), hash(b + 4.0)) - 0.5)) * 30.0;
	float big = 2.5 + 4.0 * hash(b + 5.0), d = max(m.x, m.y);
	if (hash(b + 2.0) > 0.66 && d < big) c = mix(c, d > big - 1.4 ? vec3(0.52, 0.30, 1.00) : vec3(0.15, 0.06, 0.36), 0.75);
	c += sheet(ON(52.0) + wall * 17.0, 2.0, 23.0, 0.42, PX(52.0), vec3(0.44, 0.20, 1.00), vec3(0.86, 0.80, 1.00)) * 0.85;
	vec3 odd = hue(floor(hash(vec2(floor(ON(20.0).x / 7.5), 77.0)) * 30.0 + tick * 0.01));
	c += sheet(ON(20.0) + wall * 7.0, 1.5, 37.0, 0.20, PX(20.0), mix(vec3(0.62, 0.34, 1.00), odd, 0.40), mix(odd, vec3(1.0), 0.45)) * 1.15;
	// dust, right behind the edge
	q = ON(7.0) + vec2(3.0 * sin(tick * 0.011), tick * 0.035);
	b = floor(q / 11.0);
	m = abs(q - (b + 0.2 + 0.6 * vec2(hash(b + 51.0), hash(b + 52.0))) * 11.0);
	float winks = sin(tick * (0.06 + 0.10 * hash(b + 53.0)) + 40.0 * hash(b + 54.0));
	if (hash(b + 55.0) > 0.80 && max(m.x, m.y) < max(0.7, PX(7.0) * 0.55) && winks > 0.1) c += mix(vec3(0.75, 0.62, 1.00), hue(floor(hash(b + 56.0) * 60.0)), 0.5) * winks;
	// a skin is stretched over it, thin as soap: light runs over it when you move
	float turns = dot(way, side) * 5.0 + dot(way, up) * 3.0 + (w.x + w.y) * 0.010 + w.z * 0.016 + tick * 0.006, band = pow(0.5 + 0.5 * sin(turns * 6.2831853), 10.0), flat_ = pow(1.0 - min(1.0, abs(dot(way, n))), 2.0);
	c += mix(vec3(0.30, 0.18, 0.95), vec3(0.10, 0.60, 1.00), 0.5 + 0.5 * sin(turns * 2.1)) * (band * (0.16 + 0.34 * flat_) + 0.05 * flat_);
	// the edge: the world has a thickness, and where it is broken it still glows
	float wide = clamp(pixel * 0.9, 0.7, 1.3), lit = 0.72 + 0.28 * sin((w.x + w.y * 1.3 + w.z * 1.7) * 0.16 - tick * 0.09);
	if (near_ < wide) return mix(mix(vec3(0.66, 0.42, 1.00), vec3(0.72, 0.90, 1.00), 0.5 + 0.5 * sin((w.x - w.y + w.z) * 0.07 + tick * 0.03)) * lit, vec3(0.26, 0.11, 0.58), 0.85 * smoothstep(1.1, 2.4, grain / max(pixel, 0.01)));
	if (near_ < wide * 2.2) return mix(c * 0.45, vec3(0.20, 0.07, 0.48), 0.65);
	return c;
}

vec3 spot(vec2 at)
{
	vec2 on = (at - camPart.zw) / camPart.xy * 2.0 - 1.0;
	return (camAhead + camSide * on.x + camUp * on.y) * min(texture(DepthOf, at).r, 20000.0);
}
vec3 sideways(vec3 w, float deep, vec2 uv)
{
	vec2 one = 3.0 / vec2(textureSize(InputTexture, 0));
	vec3 o = spot(uv), a = spot(uv + vec2(one.x, 0.0)) - o, b = o - spot(uv - vec2(one.x, 0.0)), d = dot(a, a) < dot(b, b) ? a : b;
	vec2 n = vec2(-d.y, d.x);
	if (dot(n, o.xy) > 0.0) n = -n;
	// (Doom's walls mostly stand straight)
	if (abs(n.x) > abs(n.y) * 3.0) return vec3(sign(n.x), 0.0, 0.0);
	if (abs(n.y) > abs(n.x) * 3.0) return vec3(0.0, sign(n.y), 0.0);
	return vec3(normalize(n), 0.0);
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
	float edge = reach * 1.15 - far, coat = 0.0, hole = -1.0, deep_ = 0.0;
	vec3 faces = vec3(0.0, 1.0, 0.0), where_ = vec3(0.0);
	vec4 plain = texture(InputTexture, TexCoord);
	// What is far away gets smaller pixels, half as wide and no less: there are only a handful of them for a whole machine. And it is the middle of all
	// that lies in one, not whatever its center happens to hit: that is what flickered. (uv, at: the big ones; uv2: the small ones)
	float small = max(1.0, floor(cell * 0.5 + 0.5)), away_ = 0.0, mean = 0.0;
	vec2 uv2 = (floor(TexCoord * res / small) + 0.5) * small / res;
	if (edge < 0.0)
	{
		FragColor = plain;
		return;
	}
	if (radius > 0.0)
	{
		// The leak: where this point of the picture is in the world, seen from your feet, in cubes of ten units
		float deep = min(texture(DepthOf, uv).r, 20000.0);
		float cube = clamp(deep / 40.0, 4.0, 24.0);
		cube = exp2(floor(log2(cube) + 0.5));
		// (seen from the foot of the door, with the camera of this very frame: it lies still while everything shakes)
		vec2 on = (uv - camPart.zw) / camPart.xy * 2.0 - 1.0;
		vec3 w = camPos - vec3(splash.xy, lift.y) + (camAhead + camSide * on.x + camUp * on.y) * deep;
		grain = 2.0 * length(camUp) * deep / (camPart.y * grid.y);
		if (farFrom > 0.0)
		{
			float deep2 = min(texture(DepthOf, uv2).r, 20000.0), near_ = min(deep, deep2);
			away_ = smoothstep(farFrom, farFrom * 2.2, near_);
			mean = smoothstep(farFrom * 0.35, farFrom, near_);
			// (the paint itself goes over in patches that lie still in the room, so there is no line on the floor)
			if (away_ > 0.05 + 0.9 * hash(floor(w.xy / 12.0) + floor(w.z / 12.0) * 7.0))
			{
				deep = deep2;
				on = (uv2 - camPart.zw) / camPart.xy * 2.0 - 1.0;
				w = camPos - vec3(splash.xy, lift.y) + (camAhead + camSide * on.x + camUp * on.y) * deep;
				grain *= small / cell;
			}
		}
		// (a floor or a ceiling you look along is that much finer yet)
		pixel = grain;
		if (w.z < 1.6 || w.z > 70.6) grain *= clamp(0.45 * deep / max(abs(w.z - camPos.z + lift.y), 1.0), 1.0, 5.0);
		vec3 q = floor((w + 0.01) / cube);
		where_ = w;
		deep_ = deep;
		vec2 mid = (q.xy + 0.5) * cube;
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
				float yaw = atan(v.x, -v.y), up = atan(v.z, length(v.xy)), lap = (yaw / 6.2831853 + 0.5) * 72.0;
				left = home * (1.0 + 0.10 * sin(yaw * 5.0 + 1.0)) + 80.0 * pow(hills(vec2(lap * 2.0, low ? 0.0 : up * 18.0), 144.0), 2.2) + 18.0 * hash(vec2(floor(yaw * 90.0), low ? 0.0 : floor(up * 50.0))) - length(v);
				if (left < 0.0) { FragColor = plain; return; }
				// (and then something has fallen out of it: that isn't painted)
				if (home < 125.0 && !low && length(v.xy) < 31.0) { FragColor = plain; return; }
			}
			float near_ = flung(p, low, top, thing, tint);
			if (left < 60.0) near_ = min(near_, near_ - 3.0 + left * 0.06);			// (thinner towards the end of it)
			if (near_ <= 0.0)
			{
				FragColor = vec4(plain.rgb * (1.0 + vec3(0.55, 0.30, 0.95) * 0.7 * exp(near_ / 6.0)), plain.a);
				return;
			}
			if (tint > 0.0) { FragColor = vec4(hue(floor(tint * 97.0)) * (near_ < 1.0 ? 0.80 : 1.0), plain.a); return; }
			hole = near_;
			faces = low ? vec3(0.0, 0.0, 1.0) : top ? vec3(0.0, 0.0, -1.0) : thing ? vec3(-normalize((w - camPos + vec3(splash.xy, lift.y)).xy), 0.0) : sideways(w, deep, uv);
			if (false)
			{
				FragColor = vec4(mix(vec3(0.50, 0.27, 0.95), hue(floor(p.x * 0.13 + p.y * 0.17 + p.z * 0.11 + tick * 0.03)), 0.26) + 0.04, plain.a);
				return;
			}
			// its edge: bits of color, each of them in its own time (all at once, and the whole room blinks), and fewer of them where they are small.
			// Most of it is only lighter paint
			if (left < 7.0)
			{
				vec3 bit_ = floor(p / 2.0);
				float who = hash(bit_.xy + bit_.z * 3.7), many = (home > 118.5 ? 0.62 : 0.42) * (1.0 - 0.7 * smoothstep(0.9, 2.6, grain));
				vec3 tone = who < many ? hue(floor(length(p - HOLE) * 0.05 + who * 40.0 - tick * (home > 118.5 ? 0.25 : 0.10))) : vec3(0.50, 0.27, 0.95);
				FragColor = vec4(mix(tone, vec3(1.0), left < 3.0 ? 0.40 : 0.0), plain.a);
				return;
			}
			if (!low) coat = 1.0;
		}
		float away = length(vec3(mid, max(0.0, abs((q.z + 0.5) * cube - 28.0) - 34.0) * 0.8));
		// it licks outwards, never the same twice
		float way = atan(mid.y, mid.x), beat = floor(tick / 2.0);
		float lick = sin(way * 5.0 + tick * 0.21) * 0.5 + sin(way * 9.0 - tick * 0.34) * 0.3 + sin(way * 17.0 + tick * 0.55) * 0.2;
		float rim = radius * (1.0 + 0.09 * lick) + pow(hash(vec2(floor(way * 13.0), beat)), 6.0) * (26.0 + radius * 0.16);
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
				hole = near_;
				faces = vec3(w.x > 0.0 ? -1.0 : 1.0, 0.0, 0.0);
				if (false)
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
				hole = near_;
				faces = low ? vec3(0.0, 0.0, 1.0) : abs(p.x) > 94.8 ? vec3(p.x > 0.0 ? -1.0 : 1.0, 0.0, 0.0) : vec3(0.0, 1.0, 0.0);
				if (false && hash(floor(p.xy) + floor(p.z) * 3.0) > 0.74)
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
			vec3 tone = hue(floor(way * 2.0) + floor(tick / 7.0) + q.z);
			float glow = exp(in_ / (24.0 + radius * 0.12));
			if (in_ > -band * 5.0 && spark > 0.974 - 0.038 * glow) FragColor = vec4(spark > 0.989 ? vec3(1.0) : tone, plain.a);
			else FragColor = vec4(plain.rgb * (1.0 + tone * glow * 0.9) + tone * glow * 0.07, plain.a);
			return;
		}
		if (in_ < band)
		{
			vec3 tone = hue(q.x + q.y + q.z + floor(tick / 5.0));
			float hot = hash(q.xy + q.z * 5.0 + beat);
			FragColor = vec4(in_ < band * 0.40 && hot > 0.5 ? vec3(1.0) : mix(tone, vec3(1.0), hot > 0.8 ? 0.5 : 0.0), plain.a);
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
	float alive = lives(texture(InputTexture, away_ > 0.5 ? uv2 : uv).a), own = light(c), lo = own, hi = own;
	vec4 right = texture(InputTexture, uv + vec2(one.x, 0.0)), up_ = texture(InputTexture, uv + vec2(0.0, one.y));
	// only what is far away AND crammed with little things (a heap of machines) is made calm. A wall keeps all of its life
	if (away_ + mean > 0.0) for (int k = 0; k < 8; k++)
	{
		float a = float(k) * 0.7853982, x = light(texture(InputTexture, uv + vec2(cos(a), sin(a)) * one * (k % 2 == 0 ? 1.5 : 3.5)).rgb);
		lo = min(lo, x);
		hi = max(hi, x);
	}
	float busy = smoothstep(0.11, 0.28, hi - lo), calm = away_ * busy;
	if (alive > 0.5) c = texture(InputTexture, away_ > 0.5 ? uv2 : uv).rgb;
	else
	{
		c = mix(c, middle(uv, one * 0.3), mean * busy);
		if (away_ > 0.0) c = mix(c, middle(uv2, small * 0.55 / res), away_);
	}
	float l = light(c), r = light(right.rgb), d = light(up_.rgb), soft = l;
	// (there: what is light and what is dark, of a whole piece at a time)
	if (calm > 0.0) soft = mix(l, 0.35 * l + 0.35 * light(middle(uv2, small * 1.3 / res)) + 0.30 * light(middle(uv2, small * 2.4 / res)), calm);
	float lifted = mix(pow(clamp(soft * 1.35, 0.0, 1.0), 0.6), 0.36, 0.28 * calm);
	// four by four, the way few colours were stretched
	vec2 q = mod(at, 4.0);
	float bayer = mod(q.x * 2.0 + q.y * 3.0 + floor(q.x * 0.5) * 5.0 + floor(q.y * 0.5) * 7.0, 16.0) / 16.0 - 0.47;
	float s = clamp(floor(lifted * 6.0 + bayer * 0.8 * (1.0 - 0.8 * calm) + 0.5) / 6.0, 0.0, 1.0);
	if (coat > 0.0) s = 0.47 + (s - 0.5) * 0.12;			// wet: its own colour, whatever is under it
	vec3 night = s < 0.17 ? mix(vec3(0.05, 0.03, 0.16), vec3(0.11, 0.05, 0.31), s * 6.0)
		: s < 0.5 ? mix(vec3(0.11, 0.05, 0.31), vec3(0.31, 0.12, 0.62), (s - 0.17) * 3.0)
		: s < 0.8 ? mix(vec3(0.31, 0.12, 0.62), vec3(0.16, 0.46, 0.86), (s - 0.5) * 3.33)
		: mix(vec3(0.16, 0.46, 0.86), vec3(0.62, 0.95, 1.0), (s - 0.8) * 5.0);
	float line = smoothstep(0.05, 0.16, max(abs(own - r), abs(own - d)));
	line *= max(1.0 - 0.9 * max(max(calm, 0.45 * away_), mean * busy * 0.5), max(lives(right.a), lives(up_.a)));
	night += hue(at.y / 40.0 + time * 2.0) * line * (0.14 + 0.04 * power);
	// what stays
	float most = max(c.r, max(c.g, c.b)), least = min(c.r, min(c.g, c.b));
	float pure = smoothstep(0.62, 0.8, (most - least) / max(most, 0.01)) * smoothstep(0.55, 0.72, most);
	pure = max(pure, smoothstep(0.9, 0.97, least));		// and white
	// ... and what is one of its own: creatures are drawn not quite solid, 248 of 255
	pure = max(pure, alive);
	if (coat > 0.0) { night = mix(vec3(0.11, 0.05, 0.31), vec3(0.31, 0.12, 0.62), (s - 0.17) * 3.0); night *= wet; pure = 0.0; }
	vec3 made = mix(night, c, pure);
	if (hole > 0.0) made = behindIt(where_, faces, hole, deep_);
	if (mod(at.y, 2.0) > 0.5) made *= 0.93;
	FragColor = vec4(made, plain.a);
}
