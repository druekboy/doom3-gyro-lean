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
			const int here = eye(x, y), near = std::max({ eye(x - 1, y), eye(x + 1, y), eye(x, y - 1), eye(x, y + 1) });
			out[x * Height + y] = here > 100 ? 4 : here > 50 ? 231 : here > 15 ? 216 : near > 50 ? 176 : 0;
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
		auto letters = [&](int fromx, int fromy, int w, int h, int tox, int toy, int color)
		{
			for (int x = 0; x < w; x++) for (int y = 0; y < h; y++)
			{
				const uint8_t i = pixels[(fromx + x) * bar->GetHeight() + fromy + y];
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
