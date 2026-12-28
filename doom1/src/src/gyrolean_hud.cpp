// Gyro Lean: the carved status bar. gleancarve.dat holds only the shape of the carving, as light and shadow (made
// with doom1/tools/carve_hud.py); the stone it is cut from is the game's own marble, put under it here at startup.
#include <algorithm>
#include "gyrolean.h"
#include "filesystem.h"
#include "textures.h"
#include "texturemanager.h"
#include "image.h"
#include "palettecontainer.h"
#include "gi.h"
#include "v_draw.h"
#include "i_time.h"
#include "v_2ddrawer.h"
#include "g_levellocals.h"
#include "d_player.h"
#include <map>
#include "vm.h"
#include "colormatcher.h"

static const int CARVE_W = 128, CARVE_H = 50, GRIPS = 6;

// the colours of Doom's marbles, and its reds
static const uint8_t stoneColors[] = { 3, 5, 6, 7, 8, 9, 10, 11, 12, 45, 47, 81, 83, 88, 89, 90, 95, 96, 97, 98, 99, 101, 102, 103, 104, 105,
	106, 107, 108, 109, 110, 111, 123, 124, 125, 126, 127, 152, 153, 154, 155, 156, 157, 158, 159, 176, 177, 178, 179, 180, 181, 182, 183,
	184, 185, 186, 187, 188, 189 };

static FImageSource* GameImage(const char* name, ETextureType type)
{
	auto tex = TexMan.GetGameTexture(TexMan.CheckForTexture(name, type));
	return tex && tex->isValid() ? tex->GetTexture()->GetImage() : nullptr;
}

// One side of the carving: the demon, or its hand on the ammo.
// level: 0 = clean, dull eyes, a loose grip. LEVELS - 1 = covered in blood, blazing eyes, jaws closing, claws dug in
class FCarvedImage : public FImageSource
{
	int side, level;
public:
	static constexpr int LEVELS = 16;

	FCarvedImage(int side, int level) : side(side), level(level)
	{
		Width = CARVE_W;
		Height = CARVE_H;
		bUseGamePalette = true;
	}

	PalettedPixels CreatePalettedPixels(int, int) override
	{
		PalettedPixels out(Width * Height);
		std::fill_n(out.Data(), out.Size(), 0);
		const int lump = fileSystem.CheckNumForFullName("gleancarve.dat");
		if (lump < 0) return out;
		auto data = fileSystem.ReadFile(lump);
		if (data.size() < size_t(CARVE_W * CARVE_H * 4 * GRIPS * 2)) return out;
		const uint8_t* shape = data.bytes() + (side * GRIPS + (level * (GRIPS - 1) + LEVELS / 2) / (LEVELS - 1)) * CARVE_W * CARVE_H * 4;		// light, blood, eyes, solid

		auto marble = GameImage("MARBLE1", ETextureType::Wall);
		TArray<uint8_t> stone;
		if (marble) stone = marble->GetPalettedPixels(normal);
		const double amount = level / double(LEVELS - 1), glow = 0.75 * (1 + amount) / 1.5;
		for (int x = 0; x < Width; x++) for (int y = 0; y < Height; y++)
		{
			const uint8_t* p = shape + (y * CARVE_W + x) * 4;
			if (p[3] < 128) continue;
			const double light = p[0] / 100., high = std::clamp(light - 1.1, 0., 1.), eye = p[2] / 100. * glow;
			PalEntry m(80, 84, 58);
			if (stone.Size())
			{
				const int sx = (side ? CARVE_W - 1 - x + 64 : x + 14) % marble->GetWidth(), sy = (y + 34) % marble->GetHeight();
				m = GPalette.BaseColors[stone[sx * marble->GetHeight() + sy]];
			}
			const double r = (m.r * 0.45 + 80 * 0.62) * light * 1.12 + high * 28 + eye * 230;
			const double g = (m.g * 0.45 + 84 * 0.62) * light * 1.12 + high * 22 + eye * 30;
			const double b = (m.b * 0.45 + 58 * 0.62) * light * 1.12 + high * 16 + eye * 8;
			int best = 0;
			double least = 1e9;
			for (int i : stoneColors)
			{
				const PalEntry c = GPalette.BaseColors[i];
				const double d = (r - c.r) * (r - c.r) * 0.81 + (g - c.g) * (g - c.g) * 1.56 + (b - c.b) * (b - c.b) * 0.49;
				if (d < least) { least = d; best = i; }
			}
			// blood: the same carving in Doom's reds
			if (p[1] && p[1] <= amount * 250)
			{
				const PalEntry c = GPalette.BaseColors[best];
				best = 191 - std::clamp(int((c.r + c.g + c.b) / 3 / 9.5), 0, 15);
			}
			out[x * Height + y] = uint8_t(best);
		}
		return out;
	}
};

// Only the demon's eyes, wide open: drawn over it for a moment when you kill something. grip: how far it has bitten down
class FEyesImage : public FImageSource
{
	int grip;
public:
	FEyesImage(int grip) : grip(grip)
	{
		Width = CARVE_W;
		Height = CARVE_H;
		bUseGamePalette = true;
	}

	PalettedPixels CreatePalettedPixels(int, int) override
	{
		PalettedPixels out(Width * Height);
		std::fill_n(out.Data(), out.Size(), 0);
		const int lump = fileSystem.CheckNumForFullName("gleancarve.dat");
		if (lump < 0) return out;
		auto data = fileSystem.ReadFile(lump);
		if (data.size() < size_t(CARVE_W * CARVE_H * 4 * GRIPS * 2)) return out;
		const uint8_t* shape = data.bytes() + grip * CARVE_W * CARVE_H * 4;
		auto eye = [&](int x, int y) { return x >= 0 && y >= 0 && x < Width && y < Height ? shape[(y * CARVE_W + x) * 4 + 2] : 0; };
		for (int x = 0; x < Width; x++) for (int y = 0; y < Height; y++)
		{
			const int here = eye(x, y), nearW = std::max({ eye(x - 1, y), eye(x + 1, y), eye(x, y - 1), eye(x, y + 1) });
			out[x * Height + y] = here > 100 ? 4 : here > 50 ? 231 : here > 15 ? 216 : nearW > 50 ? 176 : 0;
		}
		return out;
	}
};

// The lettering of the status bar without the stone behind it.
class FLetterImage : public FImageSource
{
	bool table;
public:
	FLetterImage(bool table) : table(table)
	{
		Width = table ? 41 : 31;
		Height = table ? 27 : 7;
		bUseGamePalette = true;
	}

	PalettedPixels CreatePalettedPixels(int, int) override
	{
		PalettedPixels out(Width * Height);
		std::fill_n(out.Data(), out.Size(), 0);
		auto bar = GameImage("STBAR", ETextureType::MiscPatch);
		if (!bar || bar->GetWidth() < 320 || bar->GetHeight() < 32) return out;
		auto pixels = bar->GetPalettedPixels(normal);
		const int middle = (bar->GetWidth() - 320) / 2;		// the re-release has a wider one
		auto letters = [&](int fromx, int fromy, int w, int h, int tox, int toy, int color)
		{
			for (int x = 0; x < w; x++) for (int y = 0; y < h; y++)
			{
				const uint8_t i = pixels[(middle + fromx + x) * bar->GetHeight() + fromy + y];
				const PalEntry c = GPalette.BaseColors[i];
				if (std::min({ c.r, c.g, c.b }) >= 131) out[(tox + x) * Height + toy + y] = color ? color : i;
			}
		};
		if (!table)
		{
			letters(8, 23, 30, 6, 1, 1, 8);		// shadow
			letters(8, 23, 30, 6, 0, 0, 0);
		}
		else for (int row = 0; row < 4; row++)	// BULL, SHEL, RCKT, CELL and the lines between the numbers
		{
			letters(253, 5 + 6 * row, 20, 6, 0, 7 * row, 0);
			for (int i = 0; i < 5; i++) out[(36 + i) * Height + 7 * row + 4 - i] = 95;
		}
		return out;
	}
};

void GyroLean_AddTextures()
{
	if (!(gameinfo.gametype & GAME_DoomChex)) return;
	auto add = [](FImageSource* image, const char* name) { TexMan.AddGameTexture(MakeGameTexture(new FImageTexture(image), name, ETextureType::MiscPatch)); };
	for (int side = 0; side < 2; side++) for (int level = 0; level < FCarvedImage::LEVELS; level++)
	{
		FString name;
		name.Format("GLNC%c%d", side ? 'R' : 'L', level);
		add(new FCarvedImage(side, level), name.GetChars());
	}
	for (int grip = 0; grip < GRIPS; grip++)
	{
		FString name;
		name.Format("GLNCE%d", grip);
		add(new FEyesImage(grip), name.GetChars());
	}
	add(new FLetterImage(false), "GLNAMMO");
	add(new FLetterImage(true), "GLNTABLE");
}

//==========================================================================
// The gun burns: the old trick of fire that is copied upwards row by row and cools on the way. It starts along
// the upper edge of the gun, wherever that is on the screen, so it needs nothing for each gun or frame.
//==========================================================================
static struct FGunShape
{
	FGameTexture* tex = nullptr;
	FVector2 at[4];			// upper left, lower left, upper right, lower right
	float u1, v1, u2, v2;
	bool fresh = false;
} gun;
static TArray<FGunShape> shapes;		// two when both fists are up

void GyroLean_GunShape(FGameTexture* tex, const FVector2* corners, float u1, float v1, float u2, float v2)
{
	if (!gun.fresh) shapes.Clear();
	gun.tex = tex;
	std::copy_n(corners, 4, gun.at);
	gun.u1 = u1; gun.v1 = v1; gun.u2 = u2; gun.v2 = v2;
	gun.fresh = tex != nullptr;
	if (tex) shapes.Push(gun);
}

// for every column of the picture the first row with something in it, -1 = none
static const TArray<int>& Outline(FGameTexture* tex)
{
	static std::map<FGameTexture*, TArray<int>> known;
	auto found = known.find(tex);
	if (found != known.end()) return found->second;
	TArray<int>& top = known[tex];
	auto image = tex->GetTexture() ? tex->GetTexture()->GetImage() : nullptr;
	if (!image) return top;
	const int w = image->GetWidth(), h = image->GetHeight();
	auto pixels = image->GetPalettedPixels(FImageSource::normal);
	if (pixels.Size() < unsigned(w * h)) return top;
	for (int x = 0; x < w; x++)
	{
		int y = 0;
		while (y < h && !pixels[x * h + y]) y++;
		top.Push(y < h ? y : -1);
	}
	return top;
}

static void FlashBang()
{
	static const FName marine("DoomPlayer"), tic("hopFlashTic");
	AActor* mo = players[consoleplayer].mo;
	if (!mo || !mo->IsKindOf(marine) || mo->IntVar(tic) <= 0) return;
	const double t = (mo->Level->maptime + I_GetTimeFrac() - mo->IntVar(tic)) / 16;
	if (t < 0 || t > 1) return;
	twod->AddColorOnlyQuad(0, 0, twod->GetWidth(), twod->GetHeight(), PalEntry(uint8_t(215 * (1 - t) * (1 - t)), 255, 250, 232));
}

void GyroLean_GunFire()
{
	FlashBang();
	static const int HOT = 36;
	static const uint8_t ramp[HOT + 1] = { 0, 191, 191, 190, 190, 189, 188, 187, 186, 185, 184, 183, 182, 181, 180, 179, 178, 177, 176, 235, 234, 233, 232,
		221, 220, 219, 218, 217, 216, 215, 214, 213, 231, 230, 228, 226, 225 };		// Doom's reds, oranges and yellows
	static const uint8_t cold[HOT + 1] = { 0, 207, 207, 207, 206, 206, 206, 205, 205, 205, 204, 204, 204, 203, 203, 203, 202, 202, 202, 201, 201, 201, 200, 200, 199, 199,
		198, 198, 197, 197, 196, 195, 194, 193, 192, 192, 4 };			// the plasma's blues
	static bool blue = false;
	static TArray<uint8_t> heat;
	static int cols = 0, rows = 0, last = -1;
	static uint32_t seed = 1;
	static bool burning = false;
	const bool fresh = gun.fresh;
	bool spent;
	const double hot = fresh ? GyroLean_GunHeat(spent) : 0;
	if (hot <= 0 && !burning) { blue = false; return; }
	if (hot > 0) blue = GyroLean_BlueFire();

	const double cell = twod->GetHeight() / 200.;		// one of Doom's pixels
	const int w = int(twod->GetWidth() / cell) + 1, h = 200;
	if (w != cols || h != rows)
	{
		cols = w; rows = h;
		heat.Resize(w * h);
		std::fill_n(heat.Data(), heat.Size(), 0);
	}
	const int now = primaryLevel->maptime;
	auto dice = [&]() { seed = seed * 1664525 + 1013904223; return seed >> 16; };
	const int steps = last < 0 || now < last ? 1 : std::min(now - last, 3);
	last = now;
	for (int step = 0; step < steps; step++)
	{
		burning = false;
		// everything moves up a row, drifts and cools; faster in the middle of the view, where you aim
		for (int x = 0; x < w; x++)
		{
			const double off = fabs(x + 0.5 - w / 2.) / 14;
			const int cool = off < 1 ? 5 : 4;
			for (int y = 0; y < h - 1; y++)
			{
				const int r = dice(), from = std::clamp(x + int(r % 3) - 1, 0, w - 1);
				const int v = heat[(y + 1) * w + from] - int(dice() % cool);
				heat[y * w + x] = uint8_t(std::max(v, 0));
				if (v > 0) burning = true;
			}
			heat[(h - 1) * w + x] = 0;
		}
		if (hot <= 0) continue;
		for (const FGunShape& shape : shapes)
		{
			const TArray<int>& top = Outline(shape.tex);
			const int tw = int(top.Size()), th = shape.tex->GetTexelHeight();
			const FVector2 right = shape.at[2] - shape.at[0], down = shape.at[1] - shape.at[0];
			if (tw == 0 || right.LengthSquared() < 1) continue;
			const int across = int(right.Length() / cell) + 1;
			for (int i = 0; i <= across; i++)
			{
				const float f = i / float(across);
				const int tx = int((shape.u1 + (shape.u2 - shape.u1) * f) * (tw + 2) - 1);
				if (tx < 0 || tx >= tw || top[tx] < 0) continue;
				const float g = ((top[tx] + 1.f) / (th + 2) - shape.v1) / (shape.v2 - shape.v1);
				const FVector2 p = shape.at[0] + right * f + down * std::clamp(g, 0.f, 1.f);
				const int x = int(p.X / cell), y = int(p.Y / cell);
				if (x < 0 || x >= w || y < 1) continue;
				// little of it only smoulders, here and there
				const bool lit = hot >= 1 || (dice() % 100) < hot * 130;
				const int v = !lit ? 0 : int(HOT * (spent ? 1. : hot >= 0.4 ? 0.72 + 0.28 * hot : 0.35 + hot));
				const int lick = v * int(74 + dice() % 27) / 100;		// uneven, so that it flickers
				for (int k = 0; k < 2; k++) if (y + k < h) heat[(y + k) * w + x] = uint8_t(std::max<int>(heat[(y + k) * w + x], lick));
				if (v > 0) burning = true;
			}
		}
	}

	for (int y = 0; y < h; y++) for (int x = 0; x < w;)
	{
		const int v = heat[y * w + x];
		int run = x + 1;
		while (run < w && heat[y * w + run] == v) run++;
		if (v > 3)
		{
			PalEntry c = GPalette.BaseColors[(blue ? cold : ramp)[std::min(v, HOT)]];
			c.a = uint8_t(std::min(235, 60 + v * 8));
			const int l = int(x * cell), t = int(y * cell);
			twod->AddColorOnlyQuad(l, t, int(run * cell) - l, int((y + 1) * cell) - t, c);
		}
		x = run;
	}
}

//==========================================================================
// The arrows: blades with a stone rim and the game's own lava running in them. A spent one is only a spirit.
// x, y, dx, dy: where on the screen and how big one of its pixels is. lit: 0 - 1, the light that runs through
//==========================================================================
static const int BLADE_W = 14, BLADE_H = 15;

static bool Blade(int x, int y)
{
	if (x < 0 || y < 0 || x >= BLADE_W || y >= BLADE_H) return false;
	const int k = abs(y - 7);
	return x >= (k < 6 ? 5 - k : 0) && x < 13 - k;
}

DEFINE_ACTION_FUNCTION(_DoomPlayer, DrawBlade)
{
	PARAM_PROLOGUE;
	PARAM_FLOAT(left); PARAM_FLOAT(top); PARAM_FLOAT(dx); PARAM_FLOAT(dy);
	PARAM_INT(index); PARAM_FLOAT(lit); PARAM_FLOAT(seen); PARAM_BOOL(ghost); PARAM_FLOAT(time);
	static const uint8_t ramp[] = { 191, 189, 187, 185, 183, 181, 179, 177, 176, 235, 234, 233, 232, 220, 218, 216, 214, 212, 231, 229, 227, 225, 4 };
	static const double heats[] = { .18, .28, .42, .55, .72, .9 };
	if (seen <= 0) return 0;
	auto dot = [&](int x, int y, int w, PalEntry c, double alpha)
	{
		c.a = uint8_t(std::clamp(alpha * seen, 0., 1.) * 255);
		const int l = int(left + x * dx), t = int(top + y * dy);
		twod->AddColorOnlyQuad(l, t, int(left + (x + w) * dx) - l, int(top + (y + 1) * dy) - t, c);
	};
	auto rim = [](int x, int y) { return !Blade(x - 1, y) || !Blade(x + 1, y) || !Blade(x, y - 1) || !Blade(x, y + 1); };
	index = std::clamp(index, 0, 5);
	if (ghost)
	{
		// smoky at the edge and pale inside, so that it shows on dark and on bright; it wavers and breathes
		const double breath = 0.75 + 0.25 * sin(time * 0.09 + index * 1.1);
		for (int y = 0; y < BLADE_H; y++)
		{
			const int sway = int(lround(1.1 * sin(time * 0.09 + y * 0.5 + index)));
			for (int x = 0; x < BLADE_W; x++) if (Blade(x, y))
			{
				if (rim(x, y)) dot(x + sway, y, 1, PalEntry(70, 80, 100), 0.34 * breath + lit * 0.2);
				else dot(x + sway, y, 1, PalEntry(168, 188, 214), 0.30 * breath + lit * 0.3);
			}
		}
		return 0;
	}
	static FImageSource* lava[4];
	static TArray<uint8_t> flow[4];
	static bool looked = false;
	if (!looked)
	{
		looked = true;
		for (int i = 0; i < 4; i++)
		{
			FString name;
			name.Format("LAVA%d", i + 1);
			lava[i] = GameImage(name.GetChars(), ETextureType::Flat);
			if (lava[i]) flow[i] = lava[i]->GetPalettedPixels(FImageSource::normal);
		}
	}
	// its shadow
	for (int y = 0; y < BLADE_H; y++) for (int x = 0; x < BLADE_W; x++) if (Blade(x, y) && !Blade(x + 1, y + 1)) dot(x + 1, y + 1, 1, PalEntry(0, 0, 0), 0.55);
	const int now = int(time), f = now / 10 % 4, run = int(time * 0.8);
	for (int y = 0; y < BLADE_H; y++) for (int x = 0; x < BLADE_W; x++) if (Blade(x, y))
	{
		int c;
		if (rim(x, y))
		{
			const bool up = y < BLADE_H / 2;
			auto level = [&](double v, double more) { return int(std::min(v + lit * more, 255.)); };
			c = ColorMatcher.Pick(level(up ? 118 : 52, 120), level(up ? 110 : 47, 70), level(up ? 86 : 36, 10));
		}
		else
		{
			double v = 0.33;
			if (flow[f].Size())
			{
				const int w = lava[f]->GetWidth(), h = lava[f]->GetHeight();
				const PalEntry p = GPalette.BaseColors[flow[f][((x * 3 - run + index * 17) % w + w) % w * h + (y * 3 + index * 9) % h]];
				v = (p.r + p.g + p.b) / 765.;
			}
			const double heat = heats[index] + (v - 0.33) * 1.5 + lit * 0.5;
			c = ramp[int(std::clamp(heat, 0., 1.) * (sizeof(ramp) - 1))];
		}
		dot(x, y, 1, GPalette.BaseColors[c], 1);
	}
	return 0;
}

//==========================================================================
// The plasma rifle's beam, from the muzzle to where it hits. While it charges a thin line shows the way and
// sparks gather at the muzzle.
//==========================================================================
void GyroLean_Beam()
{
	const bool fresh = gun.fresh;
	gun.fresh = false;
	const double stage = GyroLean_BeamStage();
	if (stage <= 0 || !fresh) return;
	const double cell = twod->GetHeight() / 200., frame = primaryLevel->maptime + I_GetTimeFrac();
	const int tic = primaryLevel->maptime;
	double bx, by, reach;
	GyroLean_BeamEnd(bx, by, reach);
	bx /= cell; by /= cell;
	const FVector2 mouth = (gun.at[0] + gun.at[2]) * 0.5f + (gun.at[1] - gun.at[0]) * 0.12f;
	const double ax = mouth.X / cell, ay = mouth.Y / cell, dx = bx - ax, dy = by - ay, len = std::max(sqrt(dx * dx + dy * dy), 1.);
	const int w = int(twod->GetWidth() / cell) + 1, h = 200;
	const bool fire = stage >= 2;
	// swells when it starts, and thins out at the end
	const double grow = fire ? std::min({ 1., (stage - 2) * 14 + 0.4, (3 - stage) * 5 + 0.15 }) : stage;
	auto noise = [](int x, int y, int t) { uint32_t n = uint32_t(x) * 374761393u + uint32_t(y) * 668265263u + uint32_t(t) * 1274126177u; n = (n ^ (n >> 13)) * 1274126177u; return ((n ^ (n >> 16)) & 1023) / 1023.; };
	auto dot = [&](int x, int y, int run, int color, double alpha)
	{
		PalEntry c = GPalette.BaseColors[color];
		c.a = uint8_t(std::clamp(alpha, 0., 1.) * 255);
		const int l = int(x * cell), t = int(y * cell);
		twod->AddColorOnlyQuad(l, t, int((x + run) * cell) - l, int((y + 1) * cell) - t, c);
	};
	if (!fire)
	{
		// the line, flickering ever faster
		const int every = stage < 0.4 ? 6 : stage < 0.75 ? 4 : 2;
		if (tic % every < every / 2 || stage > 0.92)
			for (int i = 0; i < len; i++) if ((i + tic) % 4) dot(int(ax + dx * i / len), int(ay + dy * i / len), 1, stage > 0.75 ? 4 : 194, 0.25 + 0.5 * stage);
		for (int i = 0; i < 26; i++)
		{
			const double t = fmod(noise(i, 1, 0) + frame / 16, 1.), r = (1 - t) * (24 + 26 * noise(i, 2, 0)), a = noise(i, 3, int(frame / 16 + noise(i, 1, 0))) * M_PI * 2 + t * 1.5;
			if (t > 0.1 && i < 6 + 20 * stage) dot(int(ax + cos(a) * r), int(ay + sin(a) * r * 0.8), 1, t > 0.6 ? 192 : 198, t);
		}
	}
	const double nearW = fire ? 15 * grow : 0, tip = std::clamp(700 / std::max(reach, 60.), 1.2, 9.) * grow;
	const double glowA = fire ? 17 * grow : 3 + 8 * stage, glowB = fire ? tip * 2.2 + 3 : 0;
	for (int y = 0; y < h; y++)
	{
		int from = 0, last = 0;
		double seen = 0;
		for (int x = 0; x <= w; x++)
		{
			int color = 0;
			double alpha = 0;
			if (x < w)
			{
				const double px = x + 0.5 - ax, py = y + 0.5 - ay, t = (px * dx + py * dy) / (len * len), n = noise(x, y, tic / 2);
				if (fire && t > 0 && t < 1)
				{
					const double side = (px * dy - py * dx) / len, wide = nearW + (tip - nearW) * t, deep = 1 / (1 - 0.94 * t);
					const double e = fabs(side) / std::max(wide, 0.7) + (n - 0.5) * 0.3 + 0.08 * sin(deep * 3 - frame * 1.4);
					if (e < 0.38) { color = 4; alpha = 1; }
					else if (e < 0.6) { color = 192; alpha = 0.95; }
					else if (e < 0.82) { color = 196; alpha = 0.85; }
					else if (e < 1) { color = 201; alpha = 0.65; }
					// strands wind around it
					for (int k = 0; k < 2; k++)
					{
						const double s = sin(deep * 2.2 - frame * 0.75 + k * M_PI) * wide * 1.45;
						if (fabs(side - s) < std::max(0.6, wide * 0.09)) { color = k ? 193 : 195; alpha = 0.9; }
					}
				}
				const double ra = sqrt(px * px + py * py) / glowA + (n - 0.5) * 0.5;
				if (ra < 1 && ra < (fire ? 1. : 0.95)) { const int c = ra < 0.4 ? 4 : ra < 0.65 ? 193 : 198; if (!color || c < color) { color = c; alpha = ra < 0.65 ? 0.9 : 0.55; } }
				if (glowB > 0)
				{
					const double qx = x + 0.5 - bx, qy = y + 0.5 - by, rb = sqrt(qx * qx + qy * qy) / glowB + (n - 0.5) * 0.6;
					if (rb < 1) { const int c = rb < 0.5 ? 4 : rb < 0.75 ? 193 : 199; if (!color || c < color) { color = c; alpha = rb < 0.75 ? 0.9 : 0.5; } }
				}
			}
			if (color == last && alpha == seen && x < w) continue;
			if (last) dot(from, y, x - from, last, seen);
			from = x; last = color; seen = alpha;
		}
	}
}
