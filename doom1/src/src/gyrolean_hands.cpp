// Gyro Lean: Doom's fists, with arms that go on below the edge of the screen, so that a tilt doesn't show where they end.
// Everything comes from the pictures of the game that is running.
#include "textures.h"
#include "texturemanager.h"
#include "image.h"
#include "gametexture.h"
#include "gyrolean.h"
#include <algorithm>
#include <cmath>
#include <vector>

static constexpr int ARM = 64;		// how far they go on

struct FHandPart
{
	FImageSource* from;
	int x, y;				// where it goes
	struct { float left, right; } lean[3];	// for each piece that is cut off at the bottom: how its edges go on, per row
	int leans;
};

class FHandImage : public FImageSource
{
	FHandPart parts[2];
	int count;

public:
	FHandImage(const FHandPart* p, int n, int w, int h, int left, int top) : count(n)
	{
		for (int i = 0; i < n; i++) parts[i] = p[i];
		SourceLump = -1;
		Width = w;
		Height = h;
		LeftOffset = left;
		TopOffset = top;
		bUseGamePalette = true;
	}

	PalettedPixels CreatePalettedPixels(int conversion, int) override
	{
		PalettedPixels out(Width * Height);
		std::fill_n(out.Data(), Width * Height, uint8_t(0));
		auto put = [&](int x, int y, uint8_t c) { if (c && x >= 0 && y >= 0 && x < Width && y < Height) out[x * Height + y] = c; };
		for (int n = 0; n < count; n++)
		{
			const FHandPart& p = parts[n];
			const int w = p.from->GetWidth(), h = p.from->GetHeight();
			const TArray<uint8_t> pix = p.from->GetPalettedPixels(conversion);
			auto at = [&](int x, int y) -> uint8_t { return x < 0 || y < 0 || x >= w || y >= h ? 0 : pix[x * h + y]; };
			// the arm first, the picture over it
			std::vector<std::pair<int, int>> runs;
			for (int x = 0; x < w; x++) if (at(x, h - 1))
			{
				if (runs.empty() || runs.back().second < x - 3) runs.push_back({ x, x });
				else runs.back().second = x;
			}
			for (size_t r = 0; r < runs.size(); r++)
			{
				if (runs[r].second - runs[r].first < 4) continue;
				const auto lean = p.lean[std::min<int>((int)r, p.leans - 1)];
				for (int k = 1; k <= ARM; k++)
				{
					// back and forth over the last rows, stretched to the arm's width
					const int turn = (k - 1) % 28, row = h - 1 - (turn < 14 ? turn : 27 - turn), mid = (runs[r].first + runs[r].second) / 2;
					int a = mid, b = mid;
					if (!at(mid, row)) continue;
					while (at(a - 1, row)) a--;
					while (at(b + 1, row)) b++;
					const float x0 = runs[r].first + lean.left * k, x1 = runs[r].second + lean.right * k;
					for (int x = (int)lroundf(x0); x <= (int)lroundf(x1); x++)
						put(p.x + x, p.y + h - 1 + k, at(a + (int)lroundf((x - x0) / std::max(x1 - x0, 1.f) * (b - a)), row));
				}
			}
			for (int x = 0; x < w; x++) for (int y = 0; y < h; y++) put(p.x + x, p.y + y, at(x, y));
		}
		return out;
	}
};

static FGameTexture* Hand(const char* name)
{
	const FTextureID id = TexMan.CheckForTexture(name, ETextureType::Sprite, FTextureManager::TEXMAN_TryAny);
	FGameTexture* tex = id.isValid() ? TexMan.GetGameTexture(id) : nullptr;
	return tex && tex->GetTexture() && tex->GetTexture()->GetImage() ? tex : nullptr;
}

static void Add(const char* name, const FHandPart* p, int n, int w, int h, int left, int top, FGameTexture* like)
{
	FImageSource* img = new FHandImage(p, n, w, h, left, top);
	FGameTexture* tex = MakeGameTexture(new FImageTexture(img), name, ETextureType::Sprite);
	tex->SetOffsets(left, top);
	tex->SetScale((float)like->GetScaleX(), (float)like->GetScaleY());
	TexMan.AddGameTexture(tex);
}

void GyroLean_MakeHands()
{
	static const struct { const char *from, *name; FHandPart part; } frames[] =
	{
		{ "PUNGA0", "GHNDA0", { nullptr, 0, 0, { { 0.2f, 1.4f }, { -1.1f, 1.1f } }, 2 } },
		{ "PUNGB0", "GHNDB0", { nullptr, 0, 0, { { -1.2f, -0.7f } }, 1 } },
		{ "PUNGC0", "GHNDC0", { nullptr, 0, 0, { { -1.1f, -0.5f } }, 1 } },
		{ "PUNGD0", "GHNDD0", { nullptr, 0, 0, { { -0.9f, -0.5f } }, 1 } },
	};
	FGameTexture* open = Hand("PUNGA0"), * fist = Hand("PUNGC0");
	for (auto& f : frames)
	{
		FGameTexture* tex = Hand(f.from);
		if (!tex) return;
		FHandPart p = f.part;
		p.from = tex->GetTexture()->GetImage();
		const int w = p.from->GetWidth(), h = p.from->GetHeight(), side = ARM * 3 / 2;
		const int left = tex->GetTexelLeftOffset(0), top = tex->GetTexelTopOffset(0);
		// Doom's own pictures: the open right hand, and the left one that waits as a fist
		if (tex == open && w == 113 && h == 42 && fist && fist->GetTexelWidth() == 107 && fist->GetTexelHeight() == 52)
		{
			FHandPart both[2] = { p, frames[2].part };
			const int over = 200;
			both[0].x = over;
			both[1].from = fist->GetTexture()->GetImage();
			both[1].x = over - 124;
			both[1].y = 6;
			Add(f.name, both, 2, over + w + side, h + ARM, left + over, top, tex);
			continue;
		}
		p.x = side;
		Add(f.name, &p, 1, w + side * 2, h + ARM, left + side, top, tex);
	}
}
