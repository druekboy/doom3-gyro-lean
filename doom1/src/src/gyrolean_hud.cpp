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

EXTERN_CVAR(Int, glean_arcade)
PalEntry GyroLean_Hue(int i);

// an ult goes off: one white moment, then a breath of colour
static void UltFlash()
{
	static const FName marine("DoomPlayer"), tic("hopSpentTic"), arrows("hopSpent");
	AActor* mo = players[consoleplayer].mo;
	if (glean_arcade != 1 || !mo || !mo->IsKindOf(marine) || mo->IntVar(tic) <= 0) return;
	const int n = mo->IntVar(arrows);
	const double t = (mo->Level->maptime + I_GetTimeFrac() - mo->IntVar(tic)) / (4 + n);
	if (t < 0 || t > 1) return;
	PalEntry c = t < 0.2 ? PalEntry(255, 255, 255, 255) : GyroLean_Hue(int(t * 6));
	c.a = uint8_t((14 + 10 * n) * (1 - t) * (1 - t));
	twod->AddColorOnlyQuad(0, 0, twod->GetWidth(), twod->GetHeight(), c);
}

// The arrows' colours: red, orange, yellow, green, blue, violet
static const PalEntry hues[] = { PalEntry(255, 255, 36, 56), PalEntry(255, 255, 132, 0), PalEntry(255, 255, 232, 28), PalEntry(255, 40, 236, 72), PalEntry(255, 28, 150, 255), PalEntry(255, 196, 64, 255) };
PalEntry GyroLean_Hue(int i) { return hues[((i % 6) + 6) % 6]; }
// how many of them there are to play with: one for every arrow
static int Power()
{
	static const FName marine("DoomPlayer"), power("hopPower");
	AActor* mo = players[consoleplayer].mo;
	return mo && mo->IsKindOf(marine) ? std::clamp(mo->IntVar(power), 1, 6) : 1;
}
static PalEntry Lit(int i)
{
	const int n = Power();
	return hues[((i % n) + n) % n];
}
static PalEntry Mix(PalEntry a, PalEntry b, double t)
{
	t = std::clamp(t, 0., 1.);
	return PalEntry(255, uint8_t(a.r + (b.r - a.r) * t), uint8_t(a.g + (b.g - a.g) * t), uint8_t(a.b + (b.b - a.b) * t));
}
PalEntry GyroLean_HueMix(double at)
{
	const double f = floor(at);
	return Mix(GyroLean_Hue(int(f)), GyroLean_Hue(int(f) + 1), at - f);
}

// Bands of colour run up the gun: its own picture again, piece by piece in another colour, added on top.
// A flash of white runs along whenever an arrow locks in.
static void GunBands(double hot, bool spent)
{
	static const FName marine("DoomPlayer"), lock("hopLockTic");
	AActor* mo = players[consoleplayer].mo;
	const double cell = twod->GetHeight() / 200., now = primaryLevel->maptime + I_GetTimeFrac();
	const double since = mo && mo->IsKindOf(marine) && mo->IntVar(lock) > 0 ? now - mo->IntVar(lock) : 99;
	const double strong = hot * hot * 0.5 + (since >= 0 && since < 6 ? (1 - since / 6) * 0.3 : 0);
	if (strong < 0.03) return;
	const int tall = 7, step = int(floor(now * (0.35 + 0.5 * hot)));		// in Doom's pixels
	for (const FGunShape& shape : shapes)
	{
		const FVector2 down = shape.at[1] - shape.at[0];
		const int tw = shape.tex->GetTexelWidth(), th = shape.tex->GetTexelHeight();
		if (fabs(down.Y) < 1) continue;
		float u1 = (shape.u1 * (tw + 2) - 1) / tw, u2 = (shape.u2 * (tw + 2) - 1) / tw;
		const float v1 = (shape.v1 * (th + 2) - 1) / th, v2 = (shape.v2 * (th + 2) - 1) / th;
		if (fabs(v2 - v1) < 1e-4f || fabs(u2 - u1) < 1e-4f) continue;
		// not the empty rim around the picture: the texture would begin again there
		const float edge = 0.5f / th, g_top = std::clamp((edge - v1) / (v2 - v1), 0.f, 1.f), g_end = std::clamp((1 - edge - v1) / (v2 - v1), 0.f, 1.f);
		const float du = 0.5f / tw, lo = std::min(u1, u2) < 0 ? du : std::min(u1, u2), hi = std::max(u1, u2) > 1 ? 1 - du : std::max(u1, u2);
		const float s0 = ((u1 < u2 ? lo : hi) - u1) / (u2 - u1), s1 = ((u1 < u2 ? hi : lo) - u1) / (u2 - u1);
		const FVector2 across = shape.at[2] - shape.at[0];
		const float uu = u2 - u1;
		u2 = u1 + uu * s1; u1 = u1 + uu * s0;
		const int first = int(floor(shape.at[0].Y / cell)), last = int(ceil(shape.at[1].Y / cell));
		int y = first;
		while (y < last && y < 200)
		{
			const int band = int(floor((y + step) / double(tall)));
			const int end = std::min(band * tall + tall - step, last);
			const float g0 = std::clamp(float((y * cell - shape.at[0].Y) / down.Y), g_top, g_end), g1 = std::clamp(float((end * cell - shape.at[0].Y) / down.Y), g_top, g_end);
			if (g1 <= g0) { y = end; continue; }
			const FVector2 l0 = shape.at[0] + across * s0 + down * g0, l1 = shape.at[0] + across * s0 + down * g1, r0 = shape.at[0] + across * s1 + down * g0, r1 = shape.at[0] + across * s1 + down * g1;
			const float w0 = v1 + (v2 - v1) * g0, w1 = v1 + (v2 - v1) * g1;
			FVector4 v[] = { { l0.X, l0.Y, u1, w0 }, { l1.X, l1.Y, u1, w1 }, { r1.X, r1.Y, u2, w1 }, { l0.X, l0.Y, u1, w0 }, { r1.X, r1.Y, u2, w1 }, { r0.X, r0.Y, u2, w0 } };
			// the light that an arrow sends up the barrel
			const double wave = since >= 0 && since < 9 ? std::max(0., 1 - fabs((last - y) - since * 16) / 14) : 0;
			PalEntry c = Mix(Lit(band), PalEntry(255, 255, 255, 255), std::max(wave, spent ? 0.7 : 0.));
			// the picture in that colour keeps its light and dark, a little flat colour shows on black steel too
			c.a = uint8_t(255 * std::clamp(strong * 1.5 + wave * 0.5, 0., 1.));
			twod->AddPoly(shape.tex, v, 6, nullptr, 0, NO_TRANSLATION, c, LegacyRenderStyles[STYLE_Add], nullptr);
			c.a = uint8_t(255 * std::clamp(strong * 0.55 + wave * 0.35, 0., 1.));
			twod->AddPoly(shape.tex, v, 6, nullptr, 0, NO_TRANSLATION, c, LegacyRenderStyles[STYLE_Stencil], nullptr);
			y = end;
		}
	}
}

void GyroLean_GunFire()
{
	FlashBang();
	UltFlash();
	static const int HOT = 36;
	static TArray<uint8_t> heat;
	static int cols = 0, rows = 0, last = -1;
	static uint32_t seed = 1;
	static bool burning = false;
	const bool fresh = gun.fresh;
	bool spent;
	const double hot = fresh ? GyroLean_GunHeat(spent) : 0;
	if (hot > 0) GunBands(hot, spent);
	if (hot <= 0 && !burning) return;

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
			// white at the root, then once through the colours on the way up; the whole set drifts
			PalEntry c = v > HOT - 5 ? PalEntry(255, 255, 255, 255) : Lit((HOT - v) / 6 + now / 12);
			c.a = uint8_t(std::min(240, 90 + v * 9));
			const int l = int(x * cell), t = int(y * cell);
			twod->AddColorOnlyQuad(l, t, int(run * cell) - l, int((y + 1) * cell) - t, c);
		}
		x = run;
	}
}

//==========================================================================
// The arrows: lit pixels out of an arcade. A spent one is a tube without light.
// left, top, dx, dy: where on the screen and how big one of its pixels is. lit: up to 1 = white, down to -1 = dark.
// fill: how much of it is left, from the bottom up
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
	PARAM_FLOAT(hue); PARAM_FLOAT(lit); PARAM_FLOAT(seen); PARAM_BOOL(ghost); PARAM_FLOAT(time); PARAM_FLOAT(fill);
	if (seen <= 0) return 0;
	const PalEntry white(255, 255, 255, 255), black(255, 8, 4, 14), color = GyroLean_HueMix(hue);
	auto dot = [&](int x, int y, int w, PalEntry c, double alpha)
	{
		c.a = uint8_t(std::clamp(alpha * seen, 0., 1.) * 255);
		const int l = int(left + x * dx), t = int(top + y * dy);
		twod->AddColorOnlyQuad(l, t, int(left + (x + w) * dx) - l, int(top + (y + 1) * dy) - t, c);
	};
	auto rim = [](int x, int y) { return !Blade(x - 1, y) || !Blade(x + 1, y) || !Blade(x, y - 1) || !Blade(x, y + 1); };
	const int gone = int(BLADE_H * (1 - std::clamp(fill, 0., 1.)) + 0.5);
	for (int y = -1; y <= BLADE_H; y++) for (int x = -1; x <= BLADE_W; x++)
	{
		if (!Blade(x, y))
		{
			if (Blade(x - 1, y) || Blade(x + 1, y) || Blade(x, y - 1) || Blade(x, y + 1)) dot(x, y, 1, black, ghost ? 0.55 : 0.9);
			continue;
		}
		if (ghost || y < gone)
		{
			// glass, with a memory of its colour
			const double breath = 0.75 + 0.25 * sin(time * 0.09 + hue * 1.1);
			if (rim(x, y)) dot(x, y, 1, Mix(PalEntry(255, 96, 98, 118), color, 0.35), 0.8 * breath);
			else dot(x, y, 1, Mix(black, color, 0.12 + (y == 3 ? 0.18 : 0)), 0.6);
			if (y == gone - 1 && !ghost) dot(x, y, 1, white, 0.9);		// where it burns down
			continue;
		}
		PalEntry c = rim(x, y) ? (y < 7 ? Mix(color, white, 0.55) : Mix(color, black, 0.45)) : y < 5 ? Mix(color, white, 0.4) : y < 10 ? color : Mix(color, black, 0.2);
		dot(x, y, 1, lit >= 0 ? Mix(c, white, lit) : Mix(c, Mix(black, color, 0.15), -lit), 1);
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
		// 4 is white, the darker the further round
		PalEntry c = color == 4 ? PalEntry(255, 255, 255, 255) : color <= 193 ? Mix(Lit(tic / 3), PalEntry(255, 255, 255, 255), 0.5) : Lit(tic / 2 + (color - 192) / 2);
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
	const double grown = grow * (0.6 + 0.09 * Power());			// thinner as its arrows burn down
	const double nearW = fire ? 15 * grown : 0, tip = std::clamp(700 / std::max(reach, 60.), 1.2, 9.) * grown;
	const double glowA = fire ? 17 * grown : 3 + 8 * stage, glowB = fire ? tip * 2.2 + 3 : 0;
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
					if (e < 0.2) { color = 4; alpha = 1; }
					else if (e < 0.4) { color = 194; alpha = 1; }
					else if (e < 0.6) { color = 196; alpha = 0.95; }
					else if (e < 0.8) { color = 198; alpha = 0.9; }
					else if (e < 1) { color = 200; alpha = 0.8; }
					// strands wind around it
					for (int k = 0; k < 2; k++)
					{
						const double s = sin(deep * 2.2 - frame * 0.75 + k * M_PI) * wide * 1.45;
						if (fabs(side - s) < std::max(0.6, wide * 0.09)) { color = k ? 4 : 202; alpha = 0.9; }
					}
				}
				const double ra = sqrt(px * px + py * py) / glowA + (n - 0.5) * 0.5;
				if (ra < 1 && ra < (fire ? 1. : 0.95)) { const int c = ra < 0.3 ? 4 : ra < 0.55 ? 194 : ra < 0.78 ? 197 : 200; if (!color || c < color) { color = c; alpha = ra < 0.65 ? 0.9 : 0.55; } }
				if (glowB > 0)
				{
					const double qx = x + 0.5 - bx, qy = y + 0.5 - by, rb = sqrt(qx * qx + qy * qy) / glowB + (n - 0.5) * 0.6;
					if (rb < 1) { const int c = rb < 0.35 ? 4 : rb < 0.6 ? 195 : 199; if (!color || c < color) { color = c; alpha = rb < 0.75 ? 0.9 : 0.5; } }
				}
			}
			if (color == last && alpha == seen && x < w) continue;
			if (last) dot(from, y, x - from, last, seen);
			from = x; last = color; seen = alpha;
		}
	}
}
