// Gyro Lean: her fire, behind your hand. On the sword as long as it burns, and the breath that lights it. Big dots, a hundred and twenty of
// them from top to bottom; white low down and in the middle, darker outwards, and every colour goes up through it.
// It belongs to the blade, not to the world: it runs from the guard to the point and on, however the sword is held, and gets smaller with it where it goes
// into the picture. blade: where the guard is, in dots, and the way from there to the point (sculpt/swordfire.py). how: how wide at the guard, how far up
// it burns already (0 to 1), the time, and how much further off the point is than the guard. flat_: how wide and how long it is when you see it from the side
// jetA: her mouth, and where the jet bends; jetB: where it ends, how far it has got (0: no jet), and where it begins by now
const float DOTS = 120.0;
const vec3 RAMP[60] = vec3[60](
	vec3(1.000, 0.878, 0.890), vec3(1.000, 0.525, 0.569), vec3(1.000, 0.180, 0.255), vec3(0.718, 0.098, 0.157), vec3(0.400, 0.055, 0.086),
	vec3(1.000, 0.906, 0.875), vec3(1.000, 0.627, 0.510), vec3(1.000, 0.361, 0.153), vec3(0.718, 0.235, 0.078), vec3(0.400, 0.129, 0.043),
	vec3(1.000, 0.929, 0.859), vec3(1.000, 0.733, 0.447), vec3(1.000, 0.541, 0.047), vec3(0.718, 0.373, 0.000), vec3(0.400, 0.204, 0.000),
	vec3(1.000, 0.957, 0.867), vec3(1.000, 0.839, 0.478), vec3(1.000, 0.725, 0.102), vec3(0.718, 0.514, 0.039), vec3(0.400, 0.282, 0.020),
	vec3(1.000, 0.984, 0.875), vec3(1.000, 0.949, 0.510), vec3(1.000, 0.914, 0.153), vec3(0.718, 0.655, 0.078), vec3(0.400, 0.361, 0.043),
	vec3(0.945, 1.000, 0.886), vec3(0.792, 1.000, 0.565), vec3(0.643, 1.000, 0.251), vec3(0.451, 0.718, 0.149), vec3(0.251, 0.400, 0.082),
	vec3(0.882, 1.000, 0.902), vec3(0.541, 1.000, 0.616), vec3(0.208, 1.000, 0.333), vec3(0.118, 0.718, 0.216), vec3(0.067, 0.400, 0.118),
	vec3(0.882, 1.000, 0.976), vec3(0.541, 1.000, 0.914), vec3(0.212, 1.000, 0.851), vec3(0.122, 0.718, 0.604), vec3(0.067, 0.400, 0.337),
	vec3(0.875, 0.941, 1.000), vec3(0.510, 0.773, 1.000), vec3(0.153, 0.608, 1.000), vec3(0.078, 0.424, 0.718), vec3(0.043, 0.235, 0.400),
	vec3(0.918, 0.918, 1.000), vec3(0.690, 0.678, 1.000), vec3(0.467, 0.447, 1.000), vec3(0.314, 0.302, 0.718), vec3(0.173, 0.165, 0.400),
	vec3(0.965, 0.894, 1.000), vec3(0.871, 0.584, 1.000), vec3(0.776, 0.286, 1.000), vec3(0.553, 0.180, 0.718), vec3(0.306, 0.098, 0.400),
	vec3(1.000, 0.890, 0.953), vec3(1.000, 0.569, 0.827), vec3(1.000, 0.255, 0.702), vec3(0.718, 0.157, 0.494), vec3(0.400, 0.086, 0.275)
);
float h3(float a, float b, float c)
{
	vec3 p = fract(vec3(a, b, c) * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}
float vn(float x, float y, float k)
{
	float i = floor(x), j = floor(y), f = x - i, g = y - j;
	f = f * f * (3.0 - 2.0 * f);
	g = g * g * (3.0 - 2.0 * g);
	return mix(mix(h3(i, j, k), h3(i + 1.0, j, k), f), mix(h3(i, j + 1.0, k), h3(i + 1.0, j + 1.0, k), f), g);
}
// torn by its own wind: x across, h along, its licks lean out and on towards the point
float torn(float x, float h, float t, float L, float W)
{
	float u = h / L, up = clamp(u, 0.0, 1.5), z = W * 0.76, side = x > 0.0 ? 0.0 : 40.0, g = h - abs(x) * 1.15;
	if (u < -0.05 || u > 1.32) return -1.0;
	x += (vn(h / z * 0.34 - t * 0.24, 3.0, 1.0) - 0.5) * W * 0.4 * clamp(u - 0.35, 0.0, 1.0);
	float wide = W * sqrt(clamp((u + 0.05) / 0.16, 0.0, 1.0)) * (1.0 - 0.22 * clamp(u, 0.0, 1.0)) * pow(1.0 - clamp((u - 0.80) / 0.52, 0.0, 1.0), 0.8);
	if (wide < 0.4) return -1.0;
	float n = 0.66 * vn(abs(x) / z * 0.55 + side + 9.0, g / z * 0.62 - t * 0.43, 3.0) + 0.34 * vn(abs(x) / z * 1.5 + side + 15.0, g / z * 1.25 - t * 0.67, 4.0);
	return (1.0 - abs(x) / max(wide, 0.35)) * (1.10 - 0.38 * up) + (n - 0.5) * 2.0 * (0.36 + 0.34 * up) - 0.20 * up;
}
// and drawn: every tongue a point, they start on the steel and let go of it
float tongues(float x, float h, float t, float L, float W)
{
	float u = h / L, best = -1.0;
	if (u > -0.04 && u < 1.06) best = 1.0 - abs(x) / (W * 0.62 * sqrt(clamp((u + 0.05) / 0.14, 0.05, 1.0)) * (1.0 - 0.35 * clamp(u, 0.0, 1.0)));
	for (int k = 0; k < 11; k += 2)
	{
		float i = float(k), q = t / (13.0 + 6.0 * h3(i, 5.0, 0.0)) + h3(i, 6.0, 0.0), n = floor(q), o = q - n, j = i + mod(n, 97.0) * 17.0;
		bool tip = k == 0 || k == 5 || k == 10;
		float way = (k & 1) == 0 ? 1.0 : -1.0, from = (tip ? 1.0 : (i + 0.6 * h3(j, 7.0, 0.0)) / 11.0 * 0.92) * L + o * L * 0.13;
		float tall = (tip ? 0.30 + 0.14 * h3(j, 8.0, 0.0) : 0.18 + 0.14 * h3(j, 9.0, 0.0)) * L * pow(min(1.0, o * 3.0), 0.8);
		float s = (h - from + 0.10 * L) / max(tall, 0.001);
		if (s <= 0.0 || s >= 1.0) continue;
		float mid = way * W * (tip ? 0.10 : 0.42 + 0.55 * sin(s * 2.3) - 0.25 * s * s) * (1.0 - 0.25 * from / L) + sin(h * 0.33 - t * 0.5 + j * 1.9) * W * 0.07 * s;
		float w = W * (tip ? 0.50 : 0.42) * pow(min(1.0, (1.0 - o) * 2.2), 0.7) * sqrt(min(1.0, s / 0.2)) * pow(clamp(1.0 - (s - 0.12) / 0.88, 0.0, 1.0), 0.9);
		best = max(best, (1.0 - abs(x - mid) / max(w, 0.3)) * (1.0 - 0.55 * s));
	}
	return best;
}
vec2 bow(float u) { return mix(mix(jetA.xy, jetA.zw, u), mix(jetA.zw, jetB.xy, u), u); }
// out of her mouth: the nearest spot of the bow, and from there as above
float breath(vec2 p, float t, out float h)
{
	float near = 1e9, at = 0.0, L = 0.0, along = 0.0;
	vec2 a = jetA.xy, way = vec2(0.0), rel = vec2(0.0);
	h = 0.0;
	for (int k = 1; k <= 18; k++)
	{
		vec2 b = bow(float(k) / 18.0), d = b - a;
		float l = max(length(d), 0.001), q = clamp(dot(p - a, d) / (l * l), 0.0, 1.0);
		vec2 o = p - a - d * q;
		float far = dot(o, o);
		if (far < near) { near = far; at = (float(k - 1) + q) / 18.0; h = L + q * l; rel = o; way = d / l; }
		L += l;
		a = b;
	}
	float x = rel.x * way.y - rel.y * way.x, side = x > 0.0 ? 0.0 : 40.0;
	x += (vn(h * 0.09 - t * 0.55, 8.0, 1.0) - 0.5) * 7.0 * at;
	float wide = mix(1.6, 7.0, pow(at, 0.8)) * sqrt(clamp((jetB.z - at) / 0.14, 0.0, 1.0)) * sqrt(clamp((at - jetB.w) / 0.08 + 0.02, 0.0, 1.0));
	if (wide < 0.4 || near > 260.0) return -1.0;
	float g = h - abs(x) * 1.3, n = 0.62 * vn(abs(x) * 0.10 + side, g * 0.10 - t * 0.95, 3.0) + 0.38 * vn(abs(x) * 0.26 + side, g * 0.21 - t * 1.5, 4.0);
	return (1.0 - abs(x) / wide) * 1.05 + (n - 0.5) * 2.0 * (0.40 + 0.75 * at) - 0.06;
}
vec4 burn(vec4 c, float f, float h, float per, float t)
{
	if (f <= 0.0) return c;
	int s = f > 0.74 ? 0 : f > 0.52 ? 1 : f > 0.30 ? 2 : f > 0.12 ? 3 : 4;
	int i = int(mod(floor(h / per - t * 0.05 + 0.35 * min(f, 1.0)) + floor(float(4 - s) * 0.75), 12.0));
	return vec4(RAMP[i * 5 + s], 0.955);			// (so that the arcade knows it: arcade.fp)
}
void main()
{
	vec4 c = texture(InputTexture, TexCoord);
	vec2 wide = vec2(textureSize(InputTexture, 0)), size = vec2(DOTS * wide.x / wide.y, DOTS);
	vec2 p = vec2(TexCoord.x, 1.0 - TexCoord.y) * size;
	p = floor(p) + 0.5;
	float t = how.z;
	if (how.y > 0.0)
	{
		float m = max(length(blade.zw), 0.5);
		vec2 e = blade.zw / m, q = p - blade.xy;
		// where on the blade, as the sword itself has it
		float on = dot(q, e), rest = m - on * how.w, s = rest > 0.0 ? on / rest : 9.0, deep = 1.0 + s * how.w;
		float h = s * flat_.y, x = dot(q, vec2(-e.y, e.x)) * deep * flat_.x / how.x;
		if (s > -0.1 && s < 1.8 && deep > 0.1 && abs(x) < flat_.x * 2.2 + 3.0 && s < how.y * 1.8)
			c = burn(c, max(tongues(x, h, t, flat_.y, flat_.x * 0.92), torn(x, h, t, flat_.y, flat_.x) - 0.08), h, 11.0, t);
	}
	if (jetB.z > 0.0)
	{
		float h, f = breath(p, t, h);
		c = burn(c, f, h, 11.0, t * 1.6);
	}
	FragColor = c;
}
