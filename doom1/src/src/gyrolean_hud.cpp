// Gyro Lean: the carved status bar. gleancarve.dat holds only the shape of the carving, as light and shadow (made
// with doom1/tools/carve_hud.py); the stone it is cut from is the game's own marble, put under it here at startup.
#include <algorithm>
#include "gyrolean.h"
#include "filesystem.h"
#include "textures.h"
#include "texturemanager.h"
#include "image.h"
#include "bitmap.h"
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
#include "v_font.h"
#include "c_dispatch.h"
#include "s_sound.h"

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

// The same eyes asleep: stone lids over them. slit: 0 = shut, 1 = something is looking through
class FLidsImage : public FImageSource
{
	int grip, slit;
public:
	FLidsImage(int grip, int slit) : grip(grip), slit(slit)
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
		static const uint8_t lid[] = { 153, 155, 156, 158, 9 };			// lit from above, like the rest
		for (int x = 0; x < Width; x++)
		{
			int top = Height, low = -1;
			for (int y = 0; y < Height; y++) if (eye(x, y) > 12) { top = std::min(top, y); low = std::max(low, y); }
			if (low < 0) continue;
			const int seam = low - (low - top) / 4;
			for (int y = top - 1; y <= low + 1; y++)
			{
				if (y < 0 || y >= Height || shape[(y * CARVE_W + x) * 4 + 3] < 128) continue;
				uint8_t c = y > seam ? 156 : lid[std::clamp((y - top + 1) * 4 / std::max(1, seam - top + 1), 0, 4)];
				if (y == seam) c = slit && low > top ? (eye(x, y) > 40 ? 216 : 176) : 11;
				out[x * Height + y] = c;
			}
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
		for (int slit = 0; slit < 2; slit++)
		{
			name.Format("GLNC%c%d", slit ? 'P' : 'S', grip);
			add(new FLidsImage(grip, slit), name.GetChars());
		}
	}
	add(new FLetterImage(false), "GLNAMMO");
	add(new FLetterImage(true), "GLNTABLE");
}

//==========================================================================
// Where the gun is on the screen, whatever gun it is: hw_weapon.cpp says so while it draws it.
//==========================================================================
// a filled piece of the screen that respects the clip rectangle
static void Piece(int l, int t, int w, int h, PalEntry c)
{
	int cx, cy, cw, ch;
	twod->GetClipRect(&cx, &cy, &cw, &ch);
	if (cw >= 0)
	{
		const int r = std::min(l + w, cx + cw);
		l = std::max(l, cx);
		w = r - l;
	}
	if (ch >= 0)
	{
		const int b = std::min(t + h, cy + ch);
		t = std::max(t, cy);
		h = b - t;
	}
	if (w > 0 && h > 0) twod->AddColorOnlyQuad(l, t, w, h, c);
}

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

static FGunShape legs;
void GyroLean_LegShape(FGameTexture* tex, const FVector2* corners, float u1, float v1, float u2, float v2)
{
	legs.tex = tex;
	std::copy_n(corners, 4, legs.at);
	legs.u1 = u1; legs.v1 = v1; legs.u2 = u2; legs.v2 = v2;
	legs.fresh = tex != nullptr;
}

EXTERN_CVAR(Bool, glean_slimbar)
EXTERN_CVAR(Bool, glean_arcade_world)
EXTERN_CVAR(Int, glean_arcade)
EXTERN_CVAR(Int, glean_arrow)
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
int GyroLean_Note(int slot);
static int Power()
{
	if (GyroLean_Note(6) || GyroLean_Note(8)) return 6;
	static const FName marine("DoomPlayer"), power("hopPower");
	AActor* mo = players[consoleplayer].mo;
	static const FName scene("hopScene"), tic("hopSceneTic");
	if (!mo || !mo->IsKindOf(marine)) return 1;
	const int at = mo->IntVar(scene);
	if (at == 6 || at == 7 || at >= 9 || at == 8 && mo->IntVar(tic) < 90) return 6;		// what the machine does has all of its colours
	return std::clamp(mo->IntVar(power), 1, 6);
}
static int one = -1;		// only this colour, for a moment
// Options: how lively the arcade is (the same sum as GleanArcade.Clock)
double GyroLean_Lively()
{
	FBaseCVar* c = FindCVar("glean_arcade_life", nullptr);
	return c ? std::clamp(double(c->GetGenericRep(CVAR_Float).Float), 0., 1.) : 0.5;
}
double GyroLean_Pace() { const double l = GyroLean_Lively(); return 0.05 + 0.95 * l * l * l; }
static PalEntry Lit(int i)
{
	if (one >= 0) return i & 1 ? hues[one % 6] : PalEntry(255, uint8_t(hues[one % 6].r * 0.8), uint8_t(hues[one % 6].g * 0.8), uint8_t(hues[one % 6].b * 0.8));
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

//==========================================================================
// The gun and the arrows' power. While you hold arrows it can't keep its shape: slices of it jump aside, its colours come
// apart, blocks break off and snap back, lightning crosses it; more of everything with every arrow.
// An ult: it is quiet, then each arrow that locks in turns more of it into its double from the arcade, and brings a
// colour and something new with it. So it stays as long as the ult runs.
// All of it is drawn in Doom's pixels over the gun, from whatever picture the gun has right now.
//==========================================================================
int GyroLean_UltLeft();

static uint32_t Hash(uint32_t a, uint32_t b = 0, uint32_t c = 0)
{
	uint32_t h = a * 374761393u + b * 668265263u + c * 2147483647u + 1013904223u;
	h = (h ^ (h >> 13)) * 1274126177u;
	return h ^ (h >> 16);
}
static double Chance(uint32_t a, uint32_t b = 0, uint32_t c = 0) { return (Hash(a, b, c) & 0xffff) / 65536.; }

// a picture's pixels, column by column
static const TArray<uint8_t>& Pixels(FGameTexture* tex)
{
	static std::map<FGameTexture*, TArray<uint8_t>> known;
	auto found = known.find(tex);
	if (found != known.end()) return found->second;
	TArray<uint8_t>& p = known[tex];
	auto image = tex->GetTexture() ? tex->GetTexture()->GetImage() : nullptr;
	if (!image || image->GetWidth() != tex->GetTexelWidth() || image->GetHeight() != tex->GetTexelHeight()) return p;
	auto pixels = image->GetPalettedPixels(FImageSource::normal);
	const unsigned size = image->GetWidth() * image->GetHeight();
	if (pixels.Size() < size) return p;
	p.Resize(size);
	std::copy_n(pixels.Data(), size, p.Data());
	return p;
}

// ... and in full colour, row by row, for our own pictures
static const TArray<PalEntry>& TruePixels(FGameTexture* tex)
{
	static std::map<FGameTexture*, TArray<PalEntry>> known;
	auto found = known.find(tex);
	if (found != known.end()) return found->second;
	TArray<PalEntry>& p = known[tex];
	if (!tex || !tex->GetTexture()) return p;
	FBitmap bmp = tex->GetTexture()->GetBgraBitmap(nullptr);
	const int w = tex->GetTexelWidth(), h = tex->GetTexelHeight();
	if (bmp.GetWidth() != w || bmp.GetHeight() != h) return p;
	for (int y = 0; y < h; y++) for (int x = 0; x < w; x++)
	{
		const uint8_t* at = bmp.GetPixels() + y * bmp.GetPitch() + x * 4;
		p.Push(PalEntry(at[3], at[2], at[1], at[0]));
	}
	return p;
}

static struct FGunPower
{
	static const int H = 200;
	int w = 0, x0 = 0, x1 = 0, y0 = 0;		// what of the screen it covers
	double cell = 1, now = 0;
	int tic = 0;
	TArray<uint8_t> is, will;				// 0 = nothing here, else the palette's colour
	TArray<uint8_t> ring;					// how far from the gun, 9 = further than it matters
	TArray<int> top;

	void Quad(double x, double y, double wide, double high, PalEntry c, double alpha = 1)
	{
		c.a = uint8_t(std::clamp(alpha, 0., 1.) * 255);
		if (!c.a) return;
		const int l = int(x * cell), t = int(y * cell);
		twod->AddColorOnlyQuad(l, t, int((x + wide) * cell) - l, int((y + high) * cell) - t, c);
	}

	int At(const TArray<uint8_t>& from, int x, int y) const { return x < 0 || x >= w || y < 0 || y >= H ? 0 : from[y * w + x]; }

	static double Light(int color)
	{
		const PalEntry c = GPalette.BaseColors[color];
		return std::max({ c.r, c.g, c.b }) / 255.;
	}

	// The legs as the arcade shows them: every stuff has its own bright colour in a few hard steps, with ink between
	// and around them. It is made from what is there, so what is torn or bloody is so in here, too.
	TArray<uint8_t> leg;
	void Legs(double cover, bool behind)
	{
		enum { SKY, LIME, PEACH, PINK };
		static const PalEntry ramp[4][5] = {
			{ PalEntry(255, 22, 22, 92), PalEntry(255, 26, 62, 178), PalEntry(255, 24, 126, 248), PalEntry(255, 92, 212, 255), PalEntry(255, 236, 254, 255) },
			{ PalEntry(255, 8, 58, 62), PalEntry(255, 12, 122, 78), PalEntry(255, 40, 206, 72), PalEntry(255, 164, 246, 60), PalEntry(255, 246, 255, 176) },
			{ PalEntry(255, 116, 34, 44), PalEntry(255, 206, 84, 44), PalEntry(255, 255, 152, 72), PalEntry(255, 255, 208, 132), PalEntry(255, 255, 246, 214) },
			{ PalEntry(255, 96, 8, 78), PalEntry(255, 186, 18, 116), PalEntry(255, 255, 60, 150), PalEntry(255, 255, 144, 198), PalEntry(255, 255, 232, 244) } };
		static uint8_t stuff[256], step16[256];
		static bool known = false;
		if (!known)
		{
			known = true;
			for (int i = 0; i < 256; i++)
			{
				const PalEntry c = GPalette.BaseColors[i];
				const int most = std::max({ c.r, c.g, c.b });
				stuff[i] = c.g > c.r * 1.04 && c.g > c.b * 1.15 ? LIME : c.r > 60 && c.r > c.g * 2.2 ? PINK : c.r > c.g * 1.12 && c.r > c.b * 1.28 && most > 30 ? PEACH : SKY;
				const double l = most / 255., top = stuff[i] == LIME ? 0.62 : stuff[i] == SKY ? 0.62 : 0.85;
				step16[i] = uint8_t(std::clamp(pow(std::min(1., l / top), 0.85) * 64, 0., 64.));
			}
		}
		static const uint8_t order[4][4] = { { 0, 8, 2, 10 }, { 12, 4, 14, 6 }, { 3, 11, 1, 9 }, { 15, 7, 13, 5 } };
		const TArray<uint8_t>& pix = Pixels(legs.tex);
		const int tw = legs.tex->GetTexelWidth(), th = legs.tex->GetTexelHeight();
		const double wide = legs.at[2].X - legs.at[0].X, high = legs.at[1].Y - legs.at[0].Y;
		if (!pix.Size() || fabs(wide) < 1 || fabs(high) < 1) return;
		cell = twod->GetHeight() / double(H);
		const int all = int(twod->GetWidth() / cell) + 1;
		if (!behind || w != all) behind = false, w = all;
		leg.Resize(w * H);
		std::fill_n(leg.Data(), leg.Size(), 0);
		const int l = std::max(1, int(std::min(legs.at[0].X, legs.at[2].X) / cell)), r = std::min(w - 2, int(std::max(legs.at[0].X, legs.at[2].X) / cell));
		const int t = std::max(1, int(legs.at[0].Y / cell)), b = std::min(H - 1, int(legs.at[1].Y / cell));
		for (int y = t; y <= b; y++) for (int x = l; x <= r; x++)
		{
			const double f = ((x + 0.5) * cell - legs.at[0].X) / wide, g = ((y + 0.5) * cell - legs.at[0].Y) / high;
			if (f < 0 || f >= 1 || g < 0 || g >= 1) continue;
			const int tx = int(floor((legs.u1 + (legs.u2 - legs.u1) * f) * (tw + 2) - 1)), ty = int(floor((legs.v1 + (legs.v2 - legs.v1) * g) * (th + 2) - 1));
			if (tx >= 0 && ty >= 0 && tx < tw && ty < th) leg[y * w + x] = pix[tx * th + ty];
		}
		const double gleam = fmod(now * 5, 260) - 30;
		const PalEntry ink(255, 12, 6, 26), white(255, 255, 255, 255);
		auto look = [&](int x, int y) -> PalEntry
		{
			if (cover < 1 && Chance(x / 3, y / 3, 23) > cover || behind && is[y * w + x]) return 0;
			const int c = leg[y * w + x];
			if (!c)
			{
				// ink around it, then a line of light that runs along
				if (At(leg, x - 1, y) || At(leg, x + 1, y) || At(leg, x, y - 1) || At(leg, x, y + 1)) return ink;
				for (int v = -2; v <= 2; v++) for (int u = abs(v) - 2; u <= 2 - abs(v); u++) if (At(leg, x + u, y + v)) return Lit(int(floor((x * 0.7 + y - now * 1.1) / 11 + 600)));
				return 0;
			}
			const int s = stuff[c];
			// a seam of ink where one stuff meets the next
			for (int k = 0; k < 2; k++)
			{
				const int n = At(leg, x + (k == 0), y + (k == 1));
				if (n && stuff[n] != s && At(leg, x + 2 * (k == 0), y + 2 * (k == 1)) && stuff[At(leg, x + 2 * (k == 0), y + 2 * (k == 1))] != s) return ink;
			}
			const int at = std::min(4, (step16[c] + order[y & 3][x & 3] / 2) / 14);
			PalEntry p = ramp[s][at];
			return fabs(x - y * 0.6 - gleam) < 2 ? Mix(p, white, 0.65) : p;
		};
		for (int y = std::max(0, t - 3); y < H; y++)
		{
			const int from = std::max(0, l - 3), to = std::min(w - 1, r + 3);
			PalEntry next = look(from, y);
			for (int x = from; x <= to;)
			{
				const PalEntry c = next;
				int run = x + 1;
				while (run <= to && (next = look(run, y)) == c) run++;
				if (c.a) Quad(x, y, run - x, 1, c, 1);
				x = run;
			}
		}
	}

	// the gun as it stands on the screen
	bool Look()
	{
		cell = twod->GetHeight() / double(H);
		w = int(twod->GetWidth() / cell) + 1;
		is.Resize(w * H);
		std::fill_n(is.Data(), is.Size(), 0);
		x0 = w; x1 = -1; y0 = H;
		for (const FGunShape& shape : shapes)
		{
			const TArray<uint8_t>& pix = Pixels(shape.tex);
			const int tw = shape.tex->GetTexelWidth(), th = shape.tex->GetTexelHeight();
			const double wide = shape.at[2].X - shape.at[0].X, high = shape.at[1].Y - shape.at[0].Y;
			if (!pix.Size() || fabs(wide) < 1 || fabs(high) < 1) continue;
			const int l = std::max(0, int(std::min(shape.at[0].X, shape.at[2].X) / cell)), r = std::min(w - 1, int(std::max(shape.at[0].X, shape.at[2].X) / cell));
			const int t = std::max(0, int(shape.at[0].Y / cell)), b = std::min(H - 1, int(shape.at[1].Y / cell));
			for (int y = t; y <= b; y++) for (int x = l; x <= r; x++)
			{
				const double f = ((x + 0.5) * cell - shape.at[0].X) / wide, g = ((y + 0.5) * cell - shape.at[0].Y) / high;
				if (f < 0 || f >= 1 || g < 0 || g >= 1) continue;
				const int tx = int(floor((shape.u1 + (shape.u2 - shape.u1) * f) * (tw + 2) - 1)), ty = int(floor((shape.v1 + (shape.v2 - shape.v1) * g) * (th + 2) - 1));
				if (tx < 0 || ty < 0 || tx >= tw || ty >= th) continue;
				const uint8_t c = pix[tx * th + ty];
				if (!c) continue;
				is[y * w + x] = c;
				x0 = std::min(x0, x); x1 = std::max(x1, x); y0 = std::min(y0, y);
			}
		}
		if (x1 < x0) return false;
		top.Resize(w);
		for (int x = 0; x < w; x++)
		{
			top[x] = -1;
			if (x < x0 || x > x1) continue;
			for (int y = y0; y < H && top[x] < 0; y++) if (is[y * w + x]) top[x] = y;
		}
		return true;
	}

	// a place on its upper edge, 0 = left, 1 = right
	bool Edge(double f, double& x, double& y) const
	{
		int c = x0 + int(f * (x1 - x0));
		for (int i = 0; i < 8 && top[c] < 0; i++) c = std::min(c + 1, x1);
		if (top[c] < 0) return false;
		x = c;
		y = top[c];
		return true;
	}

	void Bolt(double ax, double ay, double bx, double by, uint32_t seed, PalEntry c, double alpha)
	{
		static const int N = 9;
		const double far = std::max(1., hypot(bx - ax, by - ay)), nx = (by - ay) / far, ny = -(bx - ax) / far, side = ny > 0 ? -1 : 1, bow = 3 + Chance(seed, 77) * 9;
		double px = ax, py = ay;
		for (int i = 1; i <= N; i++)
		{
			const double f = i / double(N), out = sin(f * M_PI) * bow * side;
			double x = ax + (bx - ax) * f + nx * out, y = ay + (by - ay) * f + ny * out;
			if (i < N) { x += Chance(seed, i) * 7 - 3.5; y += Chance(seed, i, 1) * 7 - 3.5; }
			const int steps = std::max(1, int(std::max(fabs(x - px), fabs(y - py))));
			for (int k = 0; k < steps; k++)
			{
				const int lx = int(px + (x - px) * k / steps), ly = int(py + (y - py) * k / steps);
				Quad(lx - 1, ly, 3, 1, c, alpha * 0.55);
				Quad(lx, ly - 1, 1, 3, c, alpha * 0.55);
				Quad(lx, ly, 1, 1, PalEntry(255, 255, 255, 255), alpha);
			}
			px = x; py = y;
		}
		Quad(int(ax) - 1, int(ay) - 1, 3, 3, PalEntry(255, 255, 255, 255), alpha);
		Quad(int(bx) - 1, int(by) - 1, 3, 3, PalEntry(255, 255, 255, 255), alpha);
	}

	// what jumps over the gun is what lights the room: its colours together, and how much of it there is
	double lit[3] = {}, bolts = 0;
	int litTic = -99;

	void Lightning(int many, double often)
	{
		for (int i = 0; i < many; i++)
		{
			// each stands for three tics, then jumps
			const uint32_t slot = (tic + i * 2) / 3, seed = Hash(slot, i, 5);
			if (Chance(seed, 1) > often) continue;
			const double a = Chance(seed, 2), reach = 0.18 + 0.32 * Chance(seed, 3), b = a + reach < 1 ? a + reach : a - reach;
			double ax, ay, bx, by;
			if (!Edge(a, ax, ay) || !Edge(b, bx, by)) continue;
			if (Chance(seed, 4) < 0.4) by = std::min(by + 8 + 26 * Chance(seed, 6), H - 4.);		// some strike the gun itself
			const PalEntry c = Lit(i + slot);
			const double k = (tic + i * 2) % 3 == 2 ? 0.6 : 1;
			Bolt(ax, ay, bx, by, seed, c, k);
			if (litTic != tic) { lit[0] = lit[1] = lit[2] = bolts = 0; litTic = tic; }
			const double part = bolts > 0 ? k * 0.12 : k;		// the first one gives the colour: all together are only white
			lit[0] += c.r * part; lit[1] += c.g * part; lit[2] += c.b * part; bolts += k;
		}
	}

	// blocks break off and snap back. far: how far they get
	void Loose(int many, double far)
	{
		for (int i = 0; i < many; i++)
		{
			const double life = now / (26 + i % 5 * 4) + Chance(i, 9);
			const uint32_t turn = uint32_t(floor(life));
			const double f = life - floor(life);
			if (f > 0.8) continue;
			double x, y;
			if (!Edge(Chance(i, turn, 3), x, y)) continue;
			// slowly out, and back like on a string
			const double out = f < 0.6 ? sin(f / 0.6 * M_PI / 2) : 1 - pow((f - 0.6) / 0.2, 2), go = out * far * (0.4 + 0.6 * Chance(i, turn, 4));
			const double way = (Chance(i, turn, 5) - 0.5) * 2 + (x < (x0 + x1) / 2. ? -0.5 : 0.5);
			const int size = 1 + Hash(i, turn, 6) % 3;
			const int lx = int(x + way * go), ly = int(y - go * 0.8);
			const PalEntry c = Lit(Hash(i, turn, 7) % 6);
			Quad(lx, ly, size, size, c);
			if (size > 1) Quad(lx, ly, size, 1, Mix(c, PalEntry(255, 255, 255, 255), 0.6));
		}
	}

	void Unstable(int n, bool dying)
	{
		static const int every[] = { 0, 84, 62, 46, 36, 28, 21 }, lasts[] = { 0, 3, 4, 6, 7, 8, 9 }, blocks[] = { 0, 2, 5, 9, 14, 20, 28 }, bolts[] = { 0, 0, 0, 1, 2, 3, 5 };
		const bool calm = glean_arcade != 1;
		const uint32_t turn = tic / every[n];
		// bursts that never come quite in time
		const int at = tic % every[n] - int(Chance(turn, 21) * (every[n] - lasts[n]));
		const double lively = GyroLean_Lively();
		const bool burst = !calm && (at >= 0 && at < lasts[n] && Chance(turn, 22) < 0.3 + lively || dying && tic % 5 < 2);
		const uint32_t slot = tic / 2;
		// the colours come apart
		const int split = burst ? 1 + (n + 1) / 2 : n >= 3 ? 1 : 0;
		if (split) for (int s = -1; s <= 1; s += 2)
		{
			const PalEntry c = Lit(turn + (s > 0 ? n / 2 + 1 : 0));
			const int off = s * split;
			for (int y = y0; y < H; y++) for (int x = std::max(0, x0 + off); x <= std::min(w - 1, x1 + off);)
			{
				const int from = At(is, x - off, y);
				if (!from || is[y * w + x]) { x++; continue; }
				int run = x + 1;
				while (run < w && !is[y * w + run] && At(is, run - off, y)) run++;
				Quad(x, y, run - x, 1, c, burst ? 0.75 : 0.35 + 0.05 * n);
				x = run;
			}
		}
		// slices jump aside
		const int slices = burst ? 1 + n * 2 / 3 : n >= 5 && !calm && Chance(slot, 31) < 0.3 ? 1 : 0;
		for (int i = 0; i < slices; i++)
		{
			const uint32_t seed = Hash(slot, i, 41);
			const int high = 2 + Hash(seed, 1) % 7, from = y0 + int(Chance(seed, 2) * std::max(1, H - y0 - high)), off = (2 + int(Hash(seed, 3) % (2 + n))) * (Hash(seed, 4) & 1 ? 1 : -1);
			const PalEntry c = Lit(Hash(seed, 5) % 6);
			for (int y = from; y < std::min(from + high, H); y++) for (int x = std::max(0, x0 + std::min(off, 0)); x <= std::min(w - 1, x1 + std::max(off, 0));)
			{
				const int here = At(is, x - off, y);
				int run = x + 1;
				if (!here)
				{
					const bool was = is[y * w + x] != 0;
					while (run <= x1 && !At(is, run - off, y) && (is[y * w + run] != 0) == was) run++;
					if (was) Quad(x, y, run - x, 1, PalEntry(255, 6, 4, 14), 0.7);		// a hole where it was
				}
				else
				{
					while (run <= std::min(w - 1, x1 + std::max(off, 0)) && At(is, run - off, y) == here) run++;
					const PalEntry p = GPalette.BaseColors[here];
					const double l = 0.16 + Light(here) * 0.85;
					auto mix = [&](int a, int b) { return uint8_t(std::min(255., a * 0.7 + b * l)); };
					Quad(x, y, run - x, 1, PalEntry(255, mix(p.r, c.r), mix(p.g, c.g), mix(p.b, c.b)));
				}
				x = run;
			}
		}
		Loose(int((calm ? blocks[n] / 2 : blocks[n]) * (0.2 + 0.8 * lively)), 7 + 3 * n);
		Lightning(calm ? n / 5 : int(ceil(bolts[n] * lively)), burst ? 0.95 : 0.25 + 0.07 * n);
	}

	void Leak(double left, int color, double hit)
	{
		one = color;
		Double(0.12 + 0.3 * left, 2, false, hit * 0.5);
		Loose(int(3 + 8 * left), 16);
		if (left > 0.45) Lightning(1, 0.8);
		one = -1;
	}

	// its double. cover: how much of it, from the muzzle down; k: what the arrows have brought so far; melts: it goes
	// out in blocks instead; hit: a blow just now, 1 to 0
	void Double(double cover, int k, bool melts, double hit)
	{
		static const uint8_t order[4][4] = { { 0, 8, 2, 10 }, { 12, 4, 14, 6 }, { 3, 11, 1, 9 }, { 15, 7, 13, 5 } };
		const PalEntry white(255, 255, 255, 255);
		const double middle = (x0 + x1) / 2., size = 1 + hit * (0.05 + 0.016 * k) + (k >= 6 ? 0.012 * GyroLean_Lively() * sin(now * 0.6) : 0);
		const int l = std::max(0, int(middle - (middle - x0) * size) - 4), r = std::min(w - 1, int(middle + (x1 - middle) * size) + 4), t = std::max(0, int(H - (H - y0) * size) - 4);
		will.Resize(w * H);
		std::fill_n(will.Data(), will.Size(), 0);
		const double tall = H - t;
		auto front = [&](int x, int y)
		{
			const double block = Chance(x / 3, y / 3, 11);
			return melts ? cover - block : cover * 1.24 - 0.12 - ((y - t) / tall + (block - 0.5) * 0.2);
		};
		for (int y = t; y < H; y++) for (int x = l; x <= r; x++)
		{
			const int c = At(is, int(floor(middle + (x - middle) / size + 0.5)), int(floor(H - (H - y - 0.5) / size)));
			if (c && front(x, y) > 0) will[y * w + x] = uint8_t(c);
		}
		ring.Resize(w * H);
		std::fill_n(ring.Data(), ring.Size(), 9);
		for (int y = t; y < H; y++) for (int x = l; x <= r; x++)
		{
			if (!will[y * w + x] || At(will, x - 1, y) && At(will, x + 1, y) && At(will, x, y - 1) && (y == H - 1 || At(will, x, y + 1))) continue;
			for (int v = -3; v <= 3; v++) for (int u = abs(v) - 3; u <= 3 - abs(v); u++)
			{
				if (x + u < 0 || x + u >= w || y + v < 0 || y + v >= H) continue;
				uint8_t& at = ring[(y + v) * w + x + u];
				at = std::min<uint8_t>(at, uint8_t(abs(u) + abs(v)));
			}
		}
		const double pace = GyroLean_Pace(), fast = (0.45 + 0.13 * k) * pace, gleam = fmod(now * (3 + 0.4 * k) * (0.3 + 0.7 * pace), 190 - 14 * k);
		auto look = [&](int x, int y) -> PalEntry
		{
			const int c = will[y * w + x];
			const PalEntry hue = Lit(int(floor(((y - t) * 0.8 + fabs(x - middle) * 0.55 - now * fast) / 9 + 600)));
			if (!c)
			{
				// around it: ink, then light that runs up to the muzzle
				const int near_ = ring[y * w + x];
				if (near_ > 3) return 0;
				if (At(is, int(floor(middle + (x - middle) / size + 0.5)), int(floor(H - (H - y - 0.5) / size)))) return 0;		// still steel
				if (near_ == 1) return PalEntry(255, 12, 6, 26);
				if (k >= 2 && near_ == 2)
				{
					const double at = fmod((y - t) * 0.9 + now * (1.1 + 0.2 * k) + 0.0, 16);
					return at < 2.5 ? white : hue;
				}
				if (k >= 6 && near_ == 3) return PalEntry(150, hue.r, hue.g, hue.b);
				return 0;
			}
			const double edge = front(x, y);
			if (!melts && cover < 1 && edge < 0.05) return edge < 0.025 ? white : hue;
			if (k >= 3 && fabs(x - x0 - (y - t) * 0.5 + 60 - gleam) < 1 + k * 0.4) return Mix(hue, white, 0.75);
			const double light = std::min(1., pow(Light(c), 0.62) * 1.25), s = floor(light * 4 + order[y & 3][x & 3] / 16. * 0.8) / 4;
			PalEntry p = s < 0.55 ? Mix(PalEntry(255, 0, 0, 0), hue, 0.22 + 1.35 * s) : Mix(hue, white, (s - 0.55) * 1.5);
			return hit > 0 ? Mix(p, white, hit * 0.7) : p;
		};
		for (int y = t; y < H; y++)
		{
			PalEntry next = look(l, y);
			for (int x = l; x <= r;)
			{
				const PalEntry c = next;
				int run = x + 1;
				while (run <= r && (next = look(run, y)) == c) run++;
				if (c.a) Quad(x, y, run - x, 1, c, c.a / 255.);
				x = run;
			}
		}
		const bool calm = glean_arcade != 1;
		if (k >= 4) Loose((k - 3) * (calm ? 4 : 9), 14 + 3 * k);
		if (k >= 5) Lightning(calm ? 1 : (k - 4) * 2, 0.55);
	}
} power;

// the sparks on the gun: their colour, and 0 to 1 how bright they are
double GyroLean_Sparks(PalEntry& c)
{
	const int now = primaryLevel->maptime;
	if (power.bolts <= 0 || now < power.litTic || now - power.litTic > 1) return 0;
	const double most = std::max({ power.lit[0], power.lit[1], power.lit[2], 1. });
	c = PalEntry(255, uint8_t(power.lit[0] * 255 / most), uint8_t(power.lit[1] * 255 / most), uint8_t(power.lit[2] * 255 / most));
	return std::min(1., 0.6 + 0.2 * power.bolts);
}

DEFINE_ACTION_FUNCTION(_DoomPlayer, GunSparks)
{
	PARAM_PROLOGUE;
	PalEntry c = 0;
	const double k = GyroLean_Sparks(c);
	if (numret > 0) ret[0].SetInt(int(c.d & 0xffffff));
	if (numret > 1) ret[1].SetFloat(k);
	return std::min(numret, 2);
}

// Any of Doom's pictures the way the arcade would show it, pixel for pixel in the same place.
// style 0: in the arrows' colours, 1: the stone of the bar, 2: a face, 3: letters. cover: how much has turned already
DEFINE_ACTION_FUNCTION(_DoomPlayer, DrawArcade)
{
	PARAM_PROLOGUE;
	PARAM_INT(id); PARAM_FLOAT(left); PARAM_FLOAT(top); PARAM_FLOAT(dx); PARAM_FLOAT(dy);
	PARAM_INT(style); PARAM_FLOAT(cover); PARAM_FLOAT(time);
	auto tex = TexMan.GameByIndex(id);
	if (!tex || !tex->isValid() || cover <= 0) return 0;
	const int w = tex->GetTexelWidth(), h = tex->GetTexelHeight();
	static const TArray<uint8_t> none;
	const TArray<uint8_t>& pix = style == 4 ? none : Pixels(tex);
	const TArray<PalEntry>& full = style == 4 ? TruePixels(tex) : TruePixels(nullptr);
	if (!pix.Size() && !full.Size()) return 0;
	static const uint8_t order[4][4] = { { 0, 8, 2, 10 }, { 12, 4, 14, 6 }, { 3, 11, 1, 9 }, { 15, 7, 13, 5 } };
	static const PalEntry night[] = { PalEntry(255, 16, 9, 46), PalEntry(255, 38, 17, 98), PalEntry(255, 84, 34, 168), PalEntry(255, 44, 116, 220), PalEntry(255, 120, 226, 255), PalEntry(255, 255, 255, 255) };
	const PalEntry white(255, 255, 255, 255), black(255, 10, 4, 22);
	const int n = Power();
	// It spreads from the marine's picture, and on the other side from the ammo, over everything at once: a place on the
	// screen turns when cover gets to when(). What it is turning right now glows
	const double cells = twod->GetHeight() / 200., ox = left / cells, oy = top / cells, px = dx / cells, py = dy / cells, wide = twod->GetWidth() / cells;
	const bool whole = !glean_slimbar;	// Doom's own bar: one piece, the face in the middle
	auto when = [&](int x, int y)
	{
		const double sx = ox + x * px, sy = oy + y * py, mid = whole ? wide / 2 : sx < wide / 2 ? 39.5 : wide - 86;
		const int bx = int(sx / 2), by = int(sy / 2);
		return 0.05 + std::min(0.62, hypot(sx - mid, (sy - 184) * 0.8) / (whole ? 250 : 98)) + Chance(bx, by, 17) * 0.1;
	};
	auto front = [&](int x, int y, PalEntry c) -> PalEntry
	{
		const double since = cover - when(x, y);
		if (since < 0) return 0;
		if (cover >= 1 || since > 0.13) return c;
		return since < 0.03 ? PalEntry(255, 255, 255, 255) : Mix(GyroLean_Hue(int(when(x, y) * 14 + time * 0.3)), c, (since - 0.04) / 0.09 * 0.6);
	};
	auto at = [&](int x, int y) { return x < 0 || y < 0 || x >= w || y >= h ? 0 : pix[x * h + y]; };
	auto look = [&](int x, int y) -> PalEntry
	{
		if (style == 4)
		{
			// a picture of our own. Where its alpha is 253 it is light: red says which, green how bright
			PalEntry c = full[y * w + x];
			if (c.a < 128) return 0;
			if (c.a == 253)
			{
				const PalEntry hue = Lit(int(floor(c.r / 40 - time * 0.16 + 6000)));
				return front(x, y, c.g == 1 ? Mix(hue, white, 0.55) : c.g == 2 ? Mix(hue, black, 0.3) : hue);
			}
			c.a = 255;
			return front(x, y, c);
		}
		const int c = at(x, y);
		if (style == 5) return !c || when(x, y) <= cover ? PalEntry(0) : PalEntry(255, GPalette.BaseColors[c].r, GPalette.BaseColors[c].g, GPalette.BaseColors[c].b);		// as it is, but going
		if (!c || cover < 1 && when(x, y) > cover) return 0;
		const double light = FGunPower::Light(c), grain = order[y & 3][x & 3] / 16.;
		if (style == 3) return Mix(Lit(int(floor((x + y) / 7. - time * 0.22 + 600))), white, light > 0.7 ? 0.45 : 0);
		if (style == 1)
		{
			// the edge of the stone is a tube: light runs along it
			if (!at(x - 1, y) || !at(x + 1, y) || !at(x, y - 1))
			{
				const double way = fmod((x - y) * 0.7 - time * 0.9 + 4000, 26);
				return way < 3 ? white : Lit(int(floor((x - y) / 9. - time * 0.14 + 600)));
			}
			// no blood in here, only colour. The eyes are of it too
			if (c >= 176 && c <= 191) return Mix(Lit(int(floor(y / 5. + x / 11. - time * 0.25 + 600))), black, std::clamp((c - 178) / 16., 0., 0.55));
			const int s = std::clamp(int(light * 7.2 + grain * 0.9), 0, 5);
			return night[s];
		}
		if (style == 2)
		{
			// it is him, only that he can't be stopped: every other moment his colours are other ones
			const PalEntry own = GPalette.BaseColors[c];
			const int beat = int(floor(time / 3)), k = beat % 4;
			const double glow = std::min(1., light * 1.35 + 0.05);
			PalEntry star = own;
			if (k != 0)
			{
				const PalEntry hue = Lit(beat - beat / 4 + (light < 0.42 ? n / 2 : 0));		// hair and shadows in a second one
				star = glow < 0.62 ? Mix(black, hue, 0.12 + glow * 1.42) : Mix(hue, white, (glow - 0.62) * 1.5);
				star = Mix(star, own, 0.18);
			}
			else star = Mix(own, white, 0.18);
			// a gleam runs over him
			const double gleam = fmod(time * 2.2, 70);
			return fabs(x + (h - y) * 0.6 - gleam) < 1.6 ? Mix(star, white, 0.65) : star;
		}
		const double s = floor(std::min(1., pow(light, 0.62) * 1.25) * 4 + grain * 0.8) / 4;
		const PalEntry hue = Lit(int(floor((y * 0.9 + x * 0.5 - time * 0.7) / 6 + 600)));
		return s < 0.55 ? Mix(black, hue, 0.22 + 1.35 * s) : Mix(hue, white, (s - 0.55) * 1.5);
	};
	for (int y = 0; y < h; y++)
	{
		PalEntry next = look(0, y);
		for (int x = 0; x < w;)
		{
			const PalEntry c = next;
			int run = x + 1;
			while (run < w && (next = look(run, y)) == c) run++;
			if (c.a)
			{
				const int l = int(left + x * dx), t = int(top + y * dy);
				Piece(l, t, int(left + run * dx) - l, int(top + (y + 1) * dy) - t, c);
			}
			x = run;
		}
	}
	return 0;
}

// A coin, a real one: thick, with a ribbed edge, an arrow on its head and a star on its tail. n is the way its head looks
// (x right, y up, z towards you), roll how far it has turned about that. Seen from a little above
DEFINE_ACTION_FUNCTION(_DoomPlayer, DrawCoin)
{
	PARAM_PROLOGUE;
	PARAM_FLOAT(cx); PARAM_FLOAT(cy); PARAM_FLOAT(cell); PARAM_FLOAT(radius); PARAM_FLOAT(nx); PARAM_FLOAT(ny); PARAM_FLOAT(nz); PARAM_FLOAT(roll); PARAM_FLOAT(time); PARAM_BOOL(dragon);
	static const PalEntry gold[] = { PalEntry(255, 46, 22, 10), PalEntry(255, 104, 56, 12), PalEntry(255, 164, 98, 14), PalEntry(255, 218, 150, 26), PalEntry(255, 250, 204, 58), PalEntry(255, 255, 238, 138), PalEntry(255, 255, 255, 232) };
	static const uint8_t order[4][4] = { { 0, 8, 2, 10 }, { 12, 4, 14, 6 }, { 3, 11, 1, 9 }, { 15, 7, 13, 5 } };
	const double tip = 20 * 3.14159265358979 / 180, thick = 0.15;
	DVector3 n(nx, ny * cos(tip) - nz * sin(tip), ny * sin(tip) + nz * cos(tip));
	if (n.Length() < 0.01) return 0;
	n.MakeUnit();
	DVector3 u = DVector3(0, 1, 0) ^ n;
	if (u.Length() < 0.05) u = DVector3(1, 0, 0);
	u.MakeUnit();
	const DVector3 v0 = n ^ u, u0 = u;
	const DVector3 a = u0 * cos(roll) + v0 * sin(roll), b = v0 * cos(roll) - u0 * sin(roll), light = DVector3(-0.48, 0.66, 0.58);
	// what is stamped on it: 1 = higher than the ground
	static const char* const beast[] = { "##...........##", "###.........###", ".###.......###.", "..###.###.###..", "...#########...", "..###########..", "..#...###...#..", "..###..#..###..", "...#########...", "...###.#.###...", "....#######....", "....#.#.#.#....", ".....#####....." };
	auto stamp = [&](double p, double q, bool head) -> double
	{
		const double r = sqrt(p * p + q * q);
		if (r > 0.84) return 1;
		if (r > 0.76) return 0;
		if (head && dragon)
		{
			const int c = int(floor(p / 1.24 * 15 + 7.5)), l = int(floor(6.5 - q / 1.16 * 13));
			return c >= 0 && c < 15 && l >= 0 && l < 13 && beast[l][c] == '#' ? 1 : 0;
		}
		if (head)
		{
			if (p > -0.52 && p <= 0.06 && fabs(q) < 0.19) return 1;
			return p > 0.02 && p < 0.60 && fabs(q) < (0.60 - p) * 0.98 ? 1 : 0;
		}
		double w = atan2(q, p) / (2 * 3.14159265358979) * 5;
		w = fabs(w - floor(w + 0.5)) * 2;
		return r < 0.58 - 0.34 * w ? 1 : 0;
	};
	const int R = int(ceil(radius)) + 2, S = R * 2 + 1;
	static TArray<int> tone;
	tone.Resize(S * S);
	for (int y = 0; y < S; y++) for (int x = 0; x < S; x++)
	{
		const double X = (x - R) / radius, Y = (R - y) / radius, An = X * n.X + Y * n.Y;
		int& t = tone[y * S + x];
		t = -1;
		double best = -9, l = 0;
		if (fabs(n.Z) > 0.02)
		{
			const double h = n.Z > 0 ? thick : -thick, Z = (h - An) / n.Z;
			const DVector3 P(X, Y, Z), q = P - n * h;
			if (q.LengthSquared() <= 1)
			{
				const bool head = n.Z > 0;
				const double p = q | a, s = (q | b) * (head ? 1 : -1), e = 1.15 / radius;
				const DVector3 face = head ? n : -n;
				const double here = stamp(p, s, head);
				// light and shadow at the edges of what stands out
				const double dx = stamp(p + e, s, head) - stamp(p - e, s, head), dy = stamp(p, s + e, head) - stamp(p, s - e, head);
				const DVector3 slope = (a * -dx + b * -dy * (head ? 1 : -1)) * 0.75;
				l = 0.30 + 0.52 * std::max(0., face | light) + (slope | light) * 0.62 + here * 0.10;
				const double run = fmod((p + s * 0.6) + n.X * 3.1 + n.Y * 2.3 + 40, 2.6);		// a gleam that wanders as it turns
				if (run < 0.24) l += 0.34;
				best = Z;
			}
		}
		if (const double A = 1 - n.Z * n.Z; best < -8 && A > 0.0004)
		{
			const double B = -An * n.Z, C = X * X + Y * Y - An * An - 1, D = B * B - A * C;
			if (D >= 0)
			{
				const double Z = (-B + sqrt(D)) / A;
				const DVector3 P(X, Y, Z);
				const double along = P | n;
				if (fabs(along) <= thick)
				{
					const DVector3 out = P - n * along;
					const double w = atan2(out | b, out | a) / (2 * 3.14159265358979) * 44;
					l = 0.16 + 0.62 * std::max(0., out | light) + (int(floor(w)) & 1 ? 0.10 : -0.14);
					if (fabs(along) > thick * 0.72) l += 0.16;		// its rims
					best = Z;
				}
			}
		}
		if (best < -8) continue;
		t = std::clamp(int(l * 6.4 + order[y & 3][x & 3] / 16. * 0.7), 0, 6);
	}
	for (int y = 0; y < S; y++) for (int x = 0; x < S;)
	{
		auto look = [&](int X) -> int
		{
			const int t = tone[y * S + X];
			if (t >= 0) return t;
			for (int d = 0; d < 4; d++)
			{
				const int xx = X + (d == 0) - (d == 1), yy = y + (d == 2) - (d == 3);
				if (xx >= 0 && yy >= 0 && xx < S && yy < S && tone[yy * S + xx] >= 0) return 9;
			}
			return -1;
		};
		const int c = look(x);
		int run = x + 1;
		while (run < S && look(run) == c) run++;
		if (c >= 0)
		{
			const int l = int(cx + (x - R - 0.5) * cell), t = int(cy + (y - R - 0.5) * cell);
			Piece(l, t, int(cx + (run - R - 0.5) * cell) - l, int(cy + (y - R + 0.5) * cell) - t, c == 9 ? PalEntry(255, 22, 9, 8) : gold[c]);
		}
		x = run;
	}
	return 0;
}

// The sign for "as much as you like": two sparks chase each other through it
DEFINE_ACTION_FUNCTION(_DoomPlayer, DrawEndless)
{
	PARAM_PROLOGUE;
	PARAM_FLOAT(left); PARAM_FLOAT(top); PARAM_FLOAT(dx); PARAM_FLOAT(dy); PARAM_FLOAT(cover); PARAM_FLOAT(time);
	static const int W = 40, H = 19;
	static float way[H][W], off[H][W];
	static bool made = false;
	if (!made)
	{
		made = true;
		for (int y = 0; y < H; y++) for (int x = 0; x < W; x++)
		{
			off[y][x] = 99;
			for (int i = 0; i < 720; i++)
			{
				const double a = i / 720. * 2 * M_PI, d = 1 + sin(a) * sin(a), px = W / 2. + 17 * cos(a) / d, py = H / 2. + 20 * sin(a) * cos(a) / d;
				const double far = hypot(x + 0.5 - px, y + 0.5 - py);
				if (far < off[y][x]) { off[y][x] = float(far); way[y][x] = i / 720.f; }
			}
		}
	}
	const PalEntry white(255, 255, 255, 255);
	for (int y = 0; y < H; y++) for (int x = 0; x < W; x++)
	{
		const float o = off[y][x];
		if (o > 3.6 || cover < 0.55 + Chance(x / 2, y / 2, 17) * 0.3) continue;
		PalEntry c(255, 10, 4, 22);
		if (o < 2.6)
		{
			const double w = way[y][x], run = fmod(w * 2 - time / 24 + 1000, 1);		// 0 = right behind a spark
			c = Lit(int(floor(w * 12 + time * 0.1)));
			if (o < 1) c = Mix(c, white, 0.35);
			else if (y > H / 2 && o > 1.7) c = Mix(c, PalEntry(255, 0, 0, 0), 0.3);
			c = Mix(c, white, run > 0.9 ? 1 : run > 0.72 ? (run - 0.72) * 4 : 0);
		}
		const int l = int(left + x * dx), t = int(top + y * dy);
		twod->AddColorOnlyQuad(l, t, int(left + (x + 1) * dx) - l, int(top + (y + 1) * dy) - t, c);
	}
	return 0;
}

CVAR(Int, glean_hiscore, 0, CVAR_ARCHIVE | CVAR_GLOBALCONFIG)

// the best so far; a better one is kept
DEFINE_ACTION_FUNCTION(_DoomPlayer, HiScore)
{
	PARAM_PROLOGUE;
	PARAM_INT(score);
	if (score > glean_hiscore) glean_hiscore = score;
	ACTION_RETURN_INT(glean_hiscore);
}

void GyroLean_GunFire()
{
	UltFlash();
	if (!gun.fresh) return;
	static const FName marine("DoomPlayer"), wind("hopWind"), of("hopWindOf"), locked("hopLocked"), lock("hopLockTic"), ult("hopUlt"), glow("hopGlow"),
		tic("hopSpentTic"), many("hopSpent"), charge("hopCharge"), chain("hopChain"), fade("hopFadeOf");
	AActor* mo = players[consoleplayer].mo;
	if (!mo || mo->health <= 0 || players[consoleplayer].camera != mo || !mo->IsKindOf(marine)) return;
	power.tic = primaryLevel->maptime;
	power.now = power.tic + I_GetTimeFrac();
	auto since = [&](FName what) { return mo->IntVar(what) > 0 ? power.now - mo->IntVar(what) : 999.; };
	auto blow = [](double t, double lasts) { return t < 0 || t > lasts ? 0. : (1 - t / lasts) * (1 - t / lasts); };
	if (legs.fresh)
	{
		// they turn with the world around them, and are drawn behind the gun
		legs.fresh = false;
		static const FName on("hopArcade"), when("hopArcadeTic");
		const double t = since(when) / 7, cover = mo->BoolVar(on) ? std::min(1., t) : 1 - t;
		if (cover > 0) { const bool behind = power.Look(); power.Legs(cover, behind); }
	}

	if (mo->IntVar(wind) > 0)
	{
		const int in = mo->IntVar(locked);
		if (in < 1 || !power.Look()) return;			// quiet, before the first one hits
		const double t = std::clamp(since(lock) / 3 + 0.35, 0., 1.), n = std::max(1, mo->IntVar(of));
		power.Double((in - 1 + t) / n, in, false, blow(since(lock), 5));
		return;
	}
	const double shot = blow(since(tic), 7);
	if (const int left = GyroLean_UltLeft())
	{
		if (power.Look()) power.Double(left < 30 ? 0.25 + left / 40. : 1.2, std::clamp(mo->IntVar(chain), 1, 6), left < 30, shot);
		return;
	}
	const int g = mo->IntVar(glow);
	if (mo->IntVar(ult) <= 0 && g > 0 && mo->IntVar(tic) > 0)
	{
		// a big shot: it stands for a moment, then falls apart
		if (power.Look()) power.Double(mo->IntVar(charge) > 0 || g > 235 ? 1.2 : g / 215., std::clamp(mo->IntVar(many), 1, 6), g <= 235, shot);
		return;
	}
	const int n = mo->IntVar(ult) > 0 ? 1 : std::clamp(mo->IntVar(chain), 0, 6);
	static const FName alt("hopAltTic"), altOf("hopAltOf");
	const double leak = since(alt);
	if ((n > 0 || leak < 18) && power.Look())
	{
		if (n > 0) power.Unstable(n, mo->IntVar(fade) > 0);
		// an alt fire takes one arrow: the muzzle turns for a moment, in that arrow's colour, and it seeps out of the seams
		if (leak >= 0 && leak < 18) power.Leak(1 - leak / 18, mo->IntVar(altOf), blow(leak, 5));
	}
}

// Gyro Lean's step arrow: a fat one of steel, glass in the middle, and a bolt of plasma that runs from its tail into its
// tip. In a row the tail of each lies over the one before. Everything is measured in half pixels of a 200 lines screen:
// x 0 to 35 is its place in the row, the tail sticks out to the left; y 0 is its middle.
struct FStepArrow
{
	static constexpr int FINE = 2, L = -22, W = 68, T = -28, H = 56;		// what is measured, and how finely
	float deep[H * FINE][W * FINE], nx[H * FINE][W * FINE], ny[H * FINE][W * FINE];		// how far inside, and which way is out

	std::vector<std::pair<double, double>> p;

	double Far(double x, double y) const
	{
		double d = 1e9;
		bool in = false;
		for (size_t i = 0, j = p.size() - 1; i < p.size(); j = i++)
		{
			const double ex = p[j].first - p[i].first, ey = p[j].second - p[i].second, wx = x - p[i].first, wy = y - p[i].second;
			const double t = std::clamp((wx * ex + wy * ey) / std::max(ex * ex + ey * ey, 1e-6), 0., 1.), qx = wx - ex * t, qy = wy - ey * t;
			d = std::min(d, qx * qx + qy * qy);
			if ((p[i].second > y) != (p[j].second > y) && x < ex * (y - p[i].second) / ey + p[i].first) in = !in;
		}
		return in ? sqrt(d) : -sqrt(d);
	}

	// How deep inside the three bars. Straight planes all of it, so that what lies inside is three slimmer bars, with the
	// same sharp corners
	double Bars(double x, double y) const
	{
		const double out_ = Far(x, y);
		if (out_ <= 0) return out_;
		const double q = 0.70710678, fore = (34.6 - x - fabs(y)) * q;
		double deep_ = std::min({ fore, 6.5 - fabs(y), x + 11.6, (x + 11.6 + 6.5 - fabs(y) - 4) * q });		// the tail
		for (int side = -1; side <= 1; side += 2)
		{
			const double u = side * y, front = (34.6 - x - u) * q, along = 30 - (34.6 - x + u) * q;		// along: from its end
			const double back = 13 - front;
			deep_ = std::max(deep_, std::min({ front, back, along, (34.6 - x + u) * q, (along + front - 4) * q, (along + back - 4) * q }));
		}
		return std::max(deep_, 0.01);
	}
	bool bars = false;
	double Deep(double x, double y) const { return bars ? Bars(x, y) : Far(x, y); }

	// the upper half, from the tip to the tail
	FStepArrow(std::initializer_list<std::pair<double, double>> half, bool three = false)
	{
		bars = three;
		p = half;
		for (size_t i = p.size(); i-- > 0;) p.push_back({ p[i].first, -p[i].second });
		for (int y = 0; y < H * FINE; y++) for (int x = 0; x < W * FINE; x++)
		{
			const double px = L + (x + 0.5) / FINE, py = T + (y + 0.5) / FINE;
			deep[y][x] = float(Deep(px, py));
			const double gx = Deep(px - 0.7, py) - Deep(px + 0.7, py), gy = Deep(px, py - 0.7) - Deep(px, py + 0.7), len = std::max(0.01, sqrt(gx * gx + gy * gy));
			nx[y][x] = float(gx / len);
			ny[y][x] = float(gy / len);
		}
	}
};

DEFINE_ACTION_FUNCTION(_DoomPlayer, DrawBlade)
{
	PARAM_PROLOGUE;
	PARAM_FLOAT(left); PARAM_FLOAT(top); PARAM_FLOAT(dx); PARAM_FLOAT(dy);
	PARAM_FLOAT(hue); PARAM_FLOAT(lit); PARAM_FLOAT(seen); PARAM_BOOL(ghost); PARAM_FLOAT(time); PARAM_FLOAT(fill); PARAM_FLOAT(wild);	// wild: 0 = calm, 1 = it wants out
	PARAM_FLOAT(turn);		// degrees, clockwise. 0 points to the right
	if (seen <= 0) return 0;
	static const FStepArrow shapes[] = {
		{ { { 34.6, 0 }, { 16.2, -18.4 }, { 10.6, -18.4 }, { 7, -14.8 }, { 7, -9.2 }, { 9.7, -6.5 }, { -7.6, -6.5 }, { -11.6, -2.5 } }, true },		// chunky, Drue's: three times the same bar, 13 wide, its ends trimmed by 4
		{ { 34.6, -1.2 }, { 27, -6.5 }, { 20.5, -12.6 }, { 13, -16.6 }, { 1.5, -17.6 }, { 8, -13.4 }, { 11, -8.2 }, { -5, -7.4 }, { -12.4, -10.6 }, { -8.4, -3.4 } },					// horns
		{ { 34.6, -2.6 }, { 20.4, -16.8 }, { 18.6, -17.6 }, { 13.4, -17.6 }, { 11.2, -15.4 }, { 11.2, -8.2 }, { -9.6, -8.2 }, { -11.2, -6.6 }, { -11.2, -3.2 }, { -7.6, -3.2 } },		// steel
		{ { 34.6, -0.8 }, { 3, -17.6 }, { 9.4, -7.6 }, { -11.6, -9.4 }, { -5.4, 0 } } };																					// dart
	const int kind = std::clamp(int(glean_arrow), 0, 3);
	const FStepArrow& step = shapes[kind];
	const PalEntry white(255, 255, 255, 255), black(255, 0, 0, 0), color = GyroLean_HueMix(hue), next = GyroLean_HueMix(hue + 0.55);
	const double on = ghost ? 0 : lit < 0 ? 1 + lit : 1, gone = -18 + 36 * (1 - std::clamp(fill, 0., 1.)), flash = std::max(lit, 0.);
	const uint32_t tic = uint32_t(time), who = uint32_t(int(floor(hue * 8)) & 63);
	const double glow = (0.85 + 0.15 * sin(time * 0.5 + hue * 2) + wild * (Chance(tic, who, 71) - 0.35) * 0.8) * on + flash * 0.6 * on;
	auto add = [](PalEntry c, PalEntry l, double t) { return PalEntry(255, uint8_t(std::min(255., c.r + l.r * t)), uint8_t(std::min(255., c.g + l.g * t)), uint8_t(std::min(255., c.b + l.b * t))); };
	const double beat = time * (0.045 + 0.11 * wild) + hue * 0.37, ca = cos(turn * M_PI / 180), sa = sin(turn * M_PI / 180), mid = 13;		// it turns about this
	static const uint8_t order[4][4] = { { 0, 8, 2, 10 }, { 12, 4, 14, 6 }, { 3, 11, 1, 9 }, { 15, 7, 13, 5 } };
	auto look = [&](int X, int Y) -> PalEntry
	{
		// back into its own measure
		const double sx = X + 0.5 - mid, sy = Y + 0.5, x = sx * ca + sy * sa + mid, y = -sx * sa + sy * ca;
		const int u = int(floor((x - step.L) * step.FINE)), v = int(floor((y - step.T) * step.FINE));
		if (u < 0 || v < 0 || u >= step.W * step.FINE || v >= step.H * step.FINE) return 0;
		const bool clean = !kind;
		const double d = step.deep[v][u], g = order[Y & 3][X & 3] / 16. * (clean ? 0.35 : 1);
		const bool gas = on > 0 && Y >= gone;
		if (d <= -1.15)
		{
			// its light in the air, in steps
			if (d < -4.8) return 0;
			const double a = floor(std::max(0., (4.8 + d) / 4.8 * glow) * 4 + g) / 4 * (gas ? 0.42 + 0.3 * wild : 0.1);
			return a <= 0.02 ? PalEntry(0) : PalEntry(uint8_t(std::min(a, 1.) * 255), color.r, color.g, color.b);
		}
		if (d <= 0) return PalEntry(245, 8, 4, 14);
		// the light comes from the upper left, whichever way it points
		const double ox = step.nx[v][u] * ca - step.ny[v][u] * sa, oy = step.nx[v][u] * sa + step.ny[v][u] * ca, face = -(ox * 0.5 + oy * 0.85);
		const double rim = clean ? 2.6 : 3.1;
		if (d < rim)
		{
			const double l = floor(std::clamp(0.46 + face * (d < 1.6 ? 0.50 : 0.22), 0., 1.) * 6 + g) / 6;
			auto tone = [&](double c) { return uint8_t(std::clamp(c * (0.30 + 1.75 * l), 0., 255.)); };
			PalEntry c(255, tone(86), tone(90), tone(106));
			// bolts in the wings and in the two ends of the tail
			static const double bolts[][2] = { { 15.6, 14.9 }, { 15.6, -14.9 }, { -9.2, 5.6 }, { -9.2, -5.6 }, { 32.2, 0 } };
			if (kind == 2) for (auto& b : bolts) if (const double r = hypot(x - b[0], y - b[1]); r < 1.5) return add(PalEntry(255, r < 0.7 ? 232 : 60, r < 0.7 ? 234 : 58, r < 0.7 ? 242 : 74), color, 0.2 * glow);
			return add(c, color, (d > rim - 1 ? 0.62 : 0.30) * glow * (gas ? 1 : 0.3));
		}
		if (d < rim + 1) return gas ? add(PalEntry(255, 18, 14, 28), color, 0.5 * glow) : PalEntry(255, 18, 14, 28);
		// glass
		const double in = d - rim - 1;
		const bool gleam = in > 0.7 && in < 1.7 && face > 0.45 && (clean || fmod(x + y * 0.4 + 60, 11) > 1.6);
		PalEntry off(255, uint8_t(color.r * 0.2 + 30), uint8_t(color.g * 0.2 + 28), uint8_t(color.b * 0.2 + 42));
		if (in < 0.8) off = Mix(off, black, 0.4);
		// the wire inside, zigzag
		const double bar = (x + fabs(y) - 25.4) * 0.70710678;
		const bool side = clean && fabs(bar) < fabs(y);
		const double saw = fabs(fmod((side ? x - fabs(y) : x) + 60, 6) - 3) - 1.5;
		if (fabs((side ? bar : y) - saw * (clean ? 0.6 : 0.9)) < 0.6 && x < 27) off = Mix(off, white, 0.28);
		if (gleam) off = Mix(off, white, 0.45);
		if (!gas) return off;
		if (gone > -18 && Y < gone + 2) return white;			// where it burns down
		// fuller towards the tip, and a pulse that runs there. In the chunky one all three bars carry it
		const double arm = (x + fabs(y) - 25.4) * 0.70710678;
		const bool wing = clean && fabs(arm) < fabs(y);
		const double off_ = wing ? arm : y, at = wing ? (x - fabs(y) + 7.8) * 0.70710678 * 1.55 : x + 8;		// beside its middle, and how far along
		const double along = std::clamp(at / 40, 0., 1.);
		double p = along * 0.9 - beat;
		p -= floor(p);
		const double pulse = p < 0.26 ? sin(p / 0.26 * M_PI) : 0;
		// the bolt: from its tail to its tip, never twice the same, and the wilder the more it strikes out
		const uint32_t knot = uint32_t(std::max(0., at + 4) / 5), which = who + 90 + (wing ? y < 0 ? 300 : 600 : 0);
		const double f = (at + 4) / 5 - knot, kick = clean ? 1.2 + 4 * wild + flash : 1.6 + 5.5 * wild + 2 * flash;
		const double path = ((Chance(tic / 2, knot, which) - 0.5) * (1 - f) + (Chance(tic / 2, knot + 1, which) - 0.5) * f) * kick * (at > 34 ? std::max(0., (40 - at) / 6) : 1);
		const double bolt = std::max(0., 1 - fabs(off_ - path) / (1.5 + 0.9 * pulse + 0.6 * wild));
		const double heat = 0.24 + 0.22 * along + 0.10 * std::min(in, 4.) / 4 + 0.30 * pulse + 0.62 * bolt + flash * 0.55 + 0.05 * sin(time * 0.4 + y * 0.7 + hue);
		const double step_ = floor(std::clamp(heat, 0., 1.4) * 5 + g * 0.9) / 5;
		const PalEntry body = Mix(color, next, std::clamp(along - 0.55, 0., 1.) * 0.9);
		PalEntry c2 = step_ >= 1 ? white : step_ >= 0.8 ? Mix(body, white, 0.62) : step_ >= 0.6 ? Mix(body, white, 0.24) : step_ >= 0.2 ? body : Mix(body, black, 0.32);
		if (in < 0.8) c2 = Mix(c2, black, 0.28);
		if (gleam) c2 = Mix(c2, white, 0.7);
		return on < 1 ? Mix(off, c2, on) : c2;
	};
	const int from = turn == 0 ? -17 : -26, to = turn == 0 ? 41 : 52, high = turn == 0 ? 23 : 34;
	for (int y = -high; y < high; y++)
	{
		PalEntry then = look(from, y);
		for (int x = from; x < to;)
		{
			PalEntry c = then;
			int run = x + 1;
			while (run < to && (then = look(run, y)) == c) run++;
			if (c.a)
			{
				c.a = uint8_t(c.a * std::min(seen, 1.) * (ghost ? 0.85 : 1));
				const int l = int(left + x * dx / 2), t = int(top + (y + 18) * dy / 2);
				twod->AddColorOnlyQuad(l, t, int(left + run * dx / 2) - l, int(top + (y + 19) * dy / 2) - t, c);
			}
			x = run;
		}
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

//==========================================================================
// What the arcade shows when you have earned it
//==========================================================================
CVAR(Bool, glean_ulted, false, CVAR_ARCHIVE | CVAR_GLOBALCONFIG)		// the first ult ever is over: the title knows
CVAR(Int, glean_hilevel, 0, CVAR_ARCHIVE | CVAR_GLOBALCONFIG)

// What the end of a level is told about it: 0 ults, 1 best combo, 2 score, 3 the arcade still runs, 4 highest score of a
// level, 5 there was an ult, 6 the arcade has the whole screen right now, 7 the music steps back for so many ms
static int notes[9];			// 8: all colours, for a moment
static uint64_t noteTime[9];
int GyroLean_Note(int slot) { return slot >= 6 && I_msTime() > noteTime[slot] ? 0 : notes[slot]; }

DEFINE_ACTION_FUNCTION(_DoomPlayer, ShowNote)
{
	PARAM_PROLOGUE;
	PARAM_INT(slot); PARAM_INT(value);
	slot = std::clamp(slot, 0, 8);
	if (value >= 0)
	{
		notes[slot] = value;
		noteTime[slot] = I_msTime() + (slot == 7 ? value : 200);
		if (slot == 4 && value > glean_hilevel) glean_hilevel = value;
		if (slot == 5 && value) glean_ulted = true;
	}
	ACTION_RETURN_INT(slot == 4 ? glean_hilevel : slot == 5 ? int(glean_ulted) : GyroLean_Note(slot));
}

// runs of one colour, a row at a time, in Doom's own pixels
template<class F> static void Raster(double left, double top, double cell, int w, int h, F look)
{
	const int H = twod->GetHeight(), W = twod->GetWidth();
	for (int y = 0; y < h; y++)
	{
		const int t = int(top + y * cell), b = int(top + (y + 1) * cell);
		if (b <= 0 || t >= H) continue;
		PalEntry next = look(0, y);
		for (int x = 0; x < w;)
		{
			const PalEntry c = next;
			int run = x + 1;
			while (run < w && (next = look(run, y)) == c) run++;
			const int l = int(left + x * cell), r = int(left + run * cell);
			if (c.a && r > 0 && l < W) Piece(l, t, r - l, b - t, c);
			x = run;
		}
	}
}
static const uint8_t bayer[4][4] = { { 0, 8, 2, 10 }, { 12, 4, 14, 6 }, { 3, 11, 1, 9 }, { 15, 7, 13, 5 } };

// light that turns behind something precious
DEFINE_ACTION_FUNCTION(_DoomPlayer, DrawRays)
{
	PARAM_PROLOGUE;
	PARAM_FLOAT(x); PARAM_FLOAT(y); PARAM_FLOAT(cell); PARAM_FLOAT(radius); PARAM_FLOAT(time); PARAM_FLOAT(seen);
	const int r = int(radius);
	if (r < 2 || seen <= 0) return 0;
	Raster(x - r * cell, y - r * cell, cell, r * 2, r * 2, [&](int px, int py) -> PalEntry
	{
		const double u = px + 0.5 - r, v = py + 0.5 - r, d = sqrt(u * u + v * v) / r;
		if (d >= 1) return 0;
		const double a = atan2(v, u) / (2 * M_PI) + time * 0.004, arm = a * 12, in = arm - floor(arm), a2 = atan2(v, u) / (2 * M_PI) - time * 0.0025, arm2 = a2 * 7, in2 = arm2 - floor(arm2);
		const double k = (in < 0.5 ? 0.62 * (1 - fabs(in - 0.25) * 2.4) : 0) + (in2 < 0.4 ? 0.3 : 0), g = bayer[py & 3][px & 3] / 16.;
		const double l = k * (1 - d) * 1.9 * seen + std::max(0., 0.42 - d) * 1.6 * seen;
		const int step = int(l * 4 + g * 0.95);
		if (step <= 0) return 0;
		PalEntry c = Mix(GyroLean_Hue(int(floor(arm)) + 600), PalEntry(255, 255, 255, 255), step >= 4 ? 0.7 : step >= 3 ? 0.3 : 0);
		c.a = uint8_t(std::min(230, 55 * step));
		return c;
	});
	return 0;
}

// One of Doom's pictures as the arcade's own thing: ink around it, colours running over it, few hard steps of light.
static void ArcadeThing(FGameTexture* tex, double cx, double cy, double cell, double hue, double time, bool dead, bool loud)
{
	if (!tex) return;
	const TArray<uint8_t>& pix = Pixels(tex);
	const int w = tex->GetTexelWidth(), h = tex->GetTexelHeight();
	if (!pix.Size()) return;
	auto at = [&](int x, int y) { return x < 0 || y < 0 || x >= w || y >= h ? 0 : int(pix[x * h + y]); };
	const double gleam = fmod(time * 2.2, 130) - 10;
	Raster(cx - (w / 2. + 2) * cell, cy - (h / 2. + 2) * cell, cell, w + 4, h + 4, [&](int px, int py) -> PalEntry
	{
		const int x = px - 2, y = py - 2, c = at(x, y);
		if (!c)
		{
			if (at(x - 1, y) || at(x + 1, y) || at(x, y - 1) || at(x, y + 1)) return PalEntry(255, 12, 5, 26);
			if (loud && (at(x - 2, y) || at(x + 2, y) || at(x, y - 2) || at(x, y + 2) || at(x - 1, y - 1) || at(x + 1, y + 1) || at(x + 1, y - 1) || at(x - 1, y + 1))) return PalEntry(255, 255, 255, 255);
			return 0;
		}
		const PalEntry p = GPalette.BaseColors[c], white(255, 255, 255, 255);
		const double l = std::min(1., pow(std::max({ p.r, p.g, p.b }) / 255., 0.62) * 1.3), s = floor(l * 4 + bayer[y & 3][x & 3] / 16. * 0.8) / 4;
		PalEntry k = GyroLean_Hue(int(floor((x * 0.5 + y * 0.9 - time * (loud ? 0.5 : 0.15)) / 9 + hue + 600)));
		if (dead) k = PalEntry(255, 120, 60, 80);
		k = s < 0.55 ? Mix(PalEntry(255, 0, 0, 0), k, 0.25 + 1.3 * s) : Mix(k, white, (s - 0.55) * 1.5);
		return !dead && fabs(x - y * 0.6 - gleam) < 1.6 ? Mix(k, white, 0.7) : k;
	});
}

// The weapon wheel while an ult runs: a dragon's hoard. Gold with bulbs in it around panes of coloured glass, a neon
// arrow in the middle that turns to where you point.
void GyroLean_ArcadeWheel(double cx, double cy, double radius, int count, int pointed, int held, FGameTexture* const* icons, const bool* empty, const char* name, int ammo, double open, double wait)
{
	static double turned = 0, out[16] = {}, last = 0;
	const double cell = twod->GetHeight() / 200., time = I_msTimeF() * 35 / 1000, dt = std::clamp(time - last, 0., 4.);
	last = time;
	const double R = radius / cell, r = R * 0.43, step = 360. / count, spin = (open - 1) * 70;
	for (int i = 0; i < count && i < 16; i++) out[i] += ((i == pointed ? 1 : 0) - out[i]) * (1 - pow(0.55, dt));
	if (pointed >= 0) turned += remainder(pointed * step - turned, 360.) * (1 - pow(0.5, dt));
	const PalEntry white(255, 255, 255, 255), ink(255, 12, 5, 26), black(255, 0, 0, 0);
	static const PalEntry gold[] = { PalEntry(255, 87, 40, 12), PalEntry(255, 158, 96, 20), PalEntry(255, 255, 196, 36), PalEntry(255, 255, 222, 110), PalEntry(255, 255, 246, 200) };
	const int n = int(R + 16);
	auto brass = [&](double u, double v, double d, double e, int x, int y)		// a round gold bar: e from -1 to 1 across it
	{
		const double l = 0.5 + 0.42 * (-(u * 0.55 + v * 0.8) / std::max(d, 1.)) * (e < 0 ? -1 : 1) * fabs(e) + 0.3 * (1 - fabs(e));
		return gold[std::clamp(int(l * 4.6 + bayer[y & 3][x & 3] / 16. * 0.8 - 0.3), 0, 4)];
	};
	Raster(cx - n * cell, cy - n * cell, cell, n * 2, n * 2, [&](int px, int py) -> PalEntry
	{
		const double u = px + 0.5 - n, v = py + 0.5 - n, d = sqrt(u * u + v * v);
		if (d > R + 14 || open <= 0.02) return 0;
		const double a = atan2(u, -v) * 180 / M_PI;
		// the arrow sits on the ring and looks out
		if (pointed >= 0 && d > r - 12 && d < r + 5)
		{
			const double b = turned * M_PI / 180, along = u * sin(b) - v * cos(b), side = fabs(u * cos(b) + v * sin(b)), tip = r + 4 - along;
			if (tip > -1 && tip < 12 && side < tip + 1.4 && side > tip - 7) { const double m = fabs(side - (tip - 2.8)) * 0.72; return m > 2.2 ? ink : m < 0.8 ? white : GyroLean_Hue(pointed); }
		}
		// the middle: a screen in a gold ring
		if (d < r - 3)
		{
			const double e = (d - (r - 5.5)) / 2.2;
			if (d > r - 4) return ink;
			if (d > r - 8) return brass(u, v, d, e, px, py);
			if (d > r - 9) return ink;
			const double roll = fmod(time * 0.7, 2 * r) - r;
			PalEntry c = (py & 1) ? PalEntry(255, 16, 7, 40) : PalEntry(255, 26, 12, 62);
			return fabs(v - roll) < 3 ? Mix(c, PalEntry(255, 120, 90, 220), 0.25) : c;
		}
		if (d < r - 2) return 0;
		double rel = a - spin + step / 2;
		rel -= floor(rel / 360) * 360;
		const int i = std::min(int(rel / step), count - 1);
		const double mid = (rel - (i + 0.5) * step), wide = step / 2 * std::min(1., open * 1.15);
		const double gap = (wide - fabs(mid)) * M_PI / 180 * d;		// how far to the next one, in pixels
		const double pop = i < 16 ? out[i] : 0, far = R + 5 * pop;
		const bool on = i == pointed;
		const PalEntry hue = GyroLean_Hue(i);
		if (gap < 1.2) return 0;
		if (gap < 2.4 || (d > far + 6.2 && d <= far + 7.4) || d < r - 0.8) return d <= far + 7.4 ? ink : PalEntry(0);
		if (d > far + 7.4)
		{
			// its light in the air
			if (pop < 0.1) return 0;
			const double g = pop * (1 - (d - far - 7.4) / 5) * (0.75 + 0.25 * sin(time * 0.5));
			const int s = int(g * 4 + bayer[py & 3][px & 3] / 16. * 0.95);
			return s <= 0 ? PalEntry(0) : PalEntry(uint8_t(std::min(s, 4) * 50), hue.r, hue.g, hue.b);
		}
		if (d > far)
		{
			// gold, with bulbs that chase each other
			const double seg = fabs(remainder(a - spin, 9.)) * M_PI / 180 * d, e = (d - far - 3.1) / 3.1;
			if (seg < 1.7 && fabs(e) < 0.55)
			{
				const int k = int(floor((a - spin) / 9 + 0.5)) + 400;
				const bool lit = (k + int(time / (on ? 2 : 5))) % 3 == 0;
				return lit ? (seg < 0.9 && fabs(e) < 0.3 ? white : Mix(GyroLean_Hue(k), white, 0.35)) : Mix(GyroLean_Hue(k), black, 0.55);
			}
			return brass(u, v, d, e, px, py);
		}
		if (d > far - 1) return ink;
		// a neon line along the inside
		if (d < r + 3.2)
		{
			const double m = fabs(d - r - 1.2);
			const double run = 0.5 + 0.5 * sin(a * 0.2 - time * 0.35);
			return m > 1.5 ? ink : m < 0.6 ? Mix(hue, white, 0.45 + 0.5 * run) : hue;
		}
		// the pane: scales under glass
		const int row = int(floor(d / 5)), col = int(floor(mid * M_PI / 180 * (row * 5 + 2.5) / 5 + (row & 1 ? 0.5 : 0) + 100));
		const double cu = mid * M_PI / 180 * (row * 5 + 2.5) / 5 + (row & 1 ? 0.5 : 0) + 100 - col - 0.5, cv = d / 5 - row;
		const bool arch = fabs(cv - (0.95 - cu * cu * 2.6)) < 0.13;
		const double deep = (d - r) / (R - r), g = bayer[py & 3][px & 3] / 16. - 0.47;
		const double l = (on ? 0.5 + 0.22 * sin(time * 0.35) : 0.24) + 0.3 * deep + g * 0.12;
		const double k = floor(std::clamp(l, 0., 1.) * 7) / 7;
		PalEntry c = Mix(PalEntry(255, 18, 6, 44), hue, k);
		if (arch) c = Mix(c, on ? white : hue, on ? 0.3 : 0.22);
		// a gleam lies on the glass, upper left on every one of them
		const double shine = (u - v * 0.4) / R + 0.25;
		if (deep > 0.72 && deep < 0.84 && gap > 6) c = Mix(c, white, 0.35);
		if (on && fabs(shine - fmod(time * 0.03, 2.4) + 1) < 0.07) c = Mix(c, white, 0.5);
		// the one in your hands has a white seam
		if (i == held && (gap < 3.6 || d > far - 2.2)) return white;
		return c;
	});
	const double items = std::clamp((wait - 0.4) / 0.6, 0., 1.);
	if (items <= 0) return;
	for (int i = 0; i < count; i++)
	{
		if (!icons[i]) continue;
		const double b = (i * step + spin) * M_PI / 180, m = (R + r) / 2 + 2 + 5 * (i < 16 ? out[i] : 0), most = (R - r) * 1.02;
		const double size = std::min({ 1.35, most / icons[i]->GetTexelWidth(), (R - r) * 0.72 / icons[i]->GetTexelHeight() }) * (0.86 + 0.24 * (i < 16 ? out[i] : 0)) * items;
		ArcadeThing(icons[i], cx + sin(b) * m * cell, cy - cos(b) * m * cell + (i == pointed ? sin(time * 0.35) * cell : 0), cell * size, i, time, empty[i], i == pointed);
	}
	if (FFont* font = V_GetFont("arcadefont"))
	{
		const double s = cell * 1.0;
		auto text = [&](const char* t, double y, EColorRange c, double z) { DrawText(twod, font, c, cx - font->StringWidth(t) * s * z / 2, cy + y * cell, t, DTA_ScaleX, s * z, DTA_ScaleY, s * z, TAG_DONE); };
		static const EColorRange chase[] = { CR_RED, CR_ORANGE, CR_YELLOW, CR_GREEN, CR_CYAN, CR_PURPLE };
		text(name, ammo >= 0 ? -9 : -4, CR_WHITE, 1);
		if (ammo >= 0) { FString a; a.Format("%d", ammo); text(a.GetChars(), 1, ammo ? chase[int(time / 4) % 6] : CR_DARKGRAY, 1.5); }
	}
}

// Now and then, once you know about the arcade, the title is not quite sure what it is: torn for a moment, then a
// breath of night and neon, torn again, and it was never there.
static double titleNext = 0;
CCMD(glean_test_title) { titleNext = I_msTimeF(); }
void GyroLean_TitleGlitch(FGameTexture* tex)
{
	static double from = 0;
	double& next = titleNext;
	const double now = I_msTimeF();
	if (!glean_ulted || !tex || glean_arcade_world == false) return;
	static double shown = 0;
	if (now - shown > 600) next = now + (Chance(uint32_t(now), 1) < 0.65 ? 1900 : 9000) + 2300 * Chance(uint32_t(now), 4);		// the page has just come up
	shown = now;
	if (now < next) return;
	if (from < next) { from = next; S_Sound(CHAN_AUTO, CHANF_UI, "glean/glitch", 0.45f, ATTN_NONE); }
	const double t = (now - next) / 330;
	if (t >= 1) { next = now + 9000 + 14000 * Chance(uint32_t(now), 2); return; }
	const TArray<PalEntry>& pix = TruePixels(tex);
	const int w = tex->GetTexelWidth(), h = tex->GetTexelHeight();
	if (!pix.Size()) return;
	DoubleRect box;
	GetFullscreenRect(tex->GetDisplayWidth(), tex->GetDisplayHeight(), twod->fullscreenautoaspect, &box);
	const double cell = twod->GetHeight() / 200.;
	const int W = int(twod->GetWidth() / cell) + 1, slot = int(t * 9), H = 200;
	const bool calm = glean_arcade != 1, whole = calm || (t > 0.22 && t < 0.8);
	auto at = [&](double x, double y) -> PalEntry
	{
		const int u = int(((x + 0.5) * cell - box.left) / box.width * w), v = int(((y + 0.5) * cell - box.top) / box.height * h);
		return u < 0 || v < 0 || u >= w || v >= h ? PalEntry(255, 0, 0, 0) : pix[v * w + u];
	};
	auto light = [](PalEntry c) { return (c.r * 0.35 + c.g * 0.45 + c.b * 0.2) / 255; };
	TArray<int> shift(H, true);
	TArray<uint8_t> torn(H, true);
	for (int y = 0; y < H; y++)
	{
		const uint32_t band = Hash(y / (5 + slot % 4 * 3), slot, 5);
		torn[y] = whole || Chance(band, 1) < (t < 0.22 ? 0.25 + 1.6 * t : 0.7 - 2 * (t - 0.8));
		shift[y] = !calm && Chance(band, 2) < (whole ? 0.12 : 0.6) ? int((Chance(band, 3) - 0.5) * (whole ? 14 : 46)) : 0;
	}
	Raster(0, 0, cell, W, H, [&](int x, int y) -> PalEntry
	{
		if (!torn[y]) return 0;
		const int s = shift[y];
		if (!whole)
		{
			// only the colours come apart
			PalEntry a = at(x - s, y), b = at(x - s - 3, y), c = at(x - s + 3, y);
			return PalEntry(255, uint8_t(b.r & 0xf0), uint8_t(a.g & 0xf0), uint8_t(c.b & 0xf0));
		}
		const PalEntry c = at(x - s, y);
		const double l = light(c), e = std::max(fabs(l - light(at(x - s + 1, y))), fabs(l - light(at(x - s, y + 1))));
		const int most = std::max({ c.r, c.g, c.b }), least = std::min({ c.r, c.g, c.b });
		if (e > 0.17) return Mix(GyroLean_Hue(int(y / 24. + t * 8) + 60), PalEntry(255, 255, 255, 255), e > 0.4 ? 0.55 : 0);
		if (most > 170 && (most - least) > most * 0.72) return GyroLean_Hue(int((x + y) / 14. + t * 12));
		static const PalEntry night[] = { PalEntry(255, 13, 8, 41), PalEntry(255, 28, 13, 79), PalEntry(255, 79, 31, 158), PalEntry(255, 41, 117, 219), PalEntry(255, 158, 242, 255) };
		PalEntry k = night[std::clamp(int(pow(std::min(1., l * 1.35), 0.6) * 5 + (bayer[(y / 2) & 3][(x / 2) & 3] / 16. - 0.5) * 0.7), 0, 4)];
		return y & 1 ? Mix(k, PalEntry(255, 0, 0, 0), 0.12) : k;
	});
}

//==========================================================================
// Any of Doom's full pictures the way the arcade sees it: night blue and violet in hard dithered steps, and its edges
// as a second picture, so that colours can run along them. Made once, from the picture itself.
//==========================================================================
class FNightImage : public FImageSource
{
	FGameTexture* from;
	bool edges;
public:
	FNightImage(FGameTexture* from, bool edges) : from(from), edges(edges)
	{
		Width = from->GetTexelWidth();
		Height = from->GetTexelHeight();
		bMasked = edges;
		bTranslucent = edges;
	}

	int CopyPixels(FBitmap* bmp, int, int) override
	{
		const TArray<PalEntry>& pix = TruePixels(from);
		if (!pix.Size()) return 0;
		TArray<double> l(Width * Height, true);
		for (int i = 0; i < Width * Height; i++) l[i] = (pix[i].r * 0.35 + pix[i].g * 0.45 + pix[i].b * 0.2) / 255;
		static const PalEntry night[] = { PalEntry(255, 9, 5, 30), PalEntry(255, 22, 10, 66), PalEntry(255, 48, 18, 112), PalEntry(255, 88, 34, 168), PalEntry(255, 48, 108, 214), PalEntry(255, 110, 206, 250), PalEntry(255, 214, 248, 255) };
		for (int y = 0; y < Height; y++) for (int x = 0; x < Width; x++)
		{
			const int i = y * Width + x;
			uint8_t* at = bmp->GetPixels() + y * bmp->GetPitch() + x * 4;
			const double here = l[i], e = std::max(fabs(here - l[y * Width + std::min(x + 1, Width - 1)]), fabs(here - l[std::min(y + 1, Height - 1) * Width + x]));
			if (edges)
			{
				const double a = std::clamp((e - 0.075) * 7, 0., 1.);
				at[0] = at[1] = at[2] = 255;
				at[3] = uint8_t(floor(a * 4 + bayer[y & 3][x & 3] / 16. * 0.9) / 4 * 255);
				continue;
			}
			const PalEntry c = night[std::clamp(int(pow(std::min(1., here * 1.25), 0.7) * 6.4 + (bayer[y & 3][x & 3] / 16. - 0.5) * 0.9), 0, 6)];
			const double line = y & 1 ? 0.88 : 1;
			at[0] = uint8_t(c.b * line); at[1] = uint8_t(c.g * line); at[2] = uint8_t(c.r * line); at[3] = 255;
		}
		return edges;
	}
};

static FGameTexture* page = nullptr;
void GyroLean_Page(FGameTexture* tex) { page = tex; }

// the whole screen: the end of a level, seen from the arcade
DEFINE_ACTION_FUNCTION(_DoomPlayer, DrawNight)
{
	PARAM_PROLOGUE;
	PARAM_FLOAT(time);
	struct Two { FGameTexture* night; FGameTexture* edge; };
	static std::map<FGameTexture*, Two> made;
	const int W = twod->GetWidth(), H = twod->GetHeight();
	int cx, cy, cw, ch;
	twod->GetClipRect(&cx, &cy, &cw, &ch);
	const int up = ch >= 0 ? std::max(cy, 0) : 0, low = ch >= 0 ? std::min(cy + ch, H) : H;
	Piece(0, 0, W, H, PalEntry(255, 9, 5, 30));
	if (!page) return 0;
	auto found = made.find(page);
	if (found == made.end())
	{
		auto make = [](bool e) { return MakeGameTexture(new FImageTexture(new FNightImage(page, e)), nullptr, ETextureType::Special); };
		Two two = { make(false), make(true) };
		for (auto t : { two.night, two.edge }) t->SetDisplaySize(page->GetDisplayWidth(), page->GetDisplayHeight());
		found = made.emplace(page, two).first;
	}
	DrawTexture(twod, found->second.night, 0, 0, DTA_FullscreenEx, FSMode_ScaleToFit43, TAG_DONE);
	// a band of every colour climbs over the edges
	const int bands = 14;
	const double high = H / double(bands - 2), move = fmod(time * 0.35 * H / 200., high);
	const int first = int(floor(time * 0.35 * H / 200. / high));
	for (int i = 0; i < bands; i++)
	{
		const int t = int(i * high - move), b = int((i + 1) * high - move);
		if (b <= up || t >= low) continue;
		const PalEntry c = GyroLean_Hue(i + first);
		const double k = 0.62 + 0.3 * sin(time * 0.12 + i);
		DrawTexture(twod, found->second.edge, 0, 0, DTA_FullscreenEx, FSMode_ScaleToFit43, DTA_ClipTop, std::max(t, up), DTA_ClipBottom, std::min(b, low), DTA_Color, MAKEARGB(255, c.r, c.g, c.b), DTA_Alpha, k, TAG_DONE);
	}
	return 0;
}
