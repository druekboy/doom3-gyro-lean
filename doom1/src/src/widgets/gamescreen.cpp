// Doom Zoom's full screen game selection, drawn from the games' own art
#include <cmath>
#include <cstring>
#include <map>
#include <memory>
#include <vector>
#ifdef _WIN32
#ifndef NOMINMAX
#define NOMINMAX
#endif
#include <windows.h>
#include <mmsystem.h>
#include <zwidget/window/win32nativehandle.h>
#include "i_mainwindow.h"
#include "resource.h"
#endif

#include <zwidget/core/image.h>
#include <zwidget/core/canvas.h>
#include <zwidget/core/timer.h>
#include <zwidget/window/window.h>

#include "gamescreen.h"
#include "i_interface.h"
#include "i_time.h"
#include "fs_files.h"
#include "m_swap.h"
#include "version.h"
#include "c_cvars.h"

EXTERN_CVAR(Float, snd_mastervolume)
EXTERN_CVAR(Float, snd_sfxvolume)

TArray<FGameArt> GyroLean_Games;
bool GyroLean_PadButtons(unsigned& buttons, float& up);

namespace
{

using Bytes = std::vector<uint8_t>;

// just enough to take single things out of a wad
struct Wad
{
	FileSys::FileReader file;
	struct Lump { uint32_t pos, size; };
	std::map<std::string, Lump> lumps;

	bool Open(const char* name)
	{
		if (!file.OpenFile(name)) return false;
		uint8_t head[12];
		if (file.Read(head, 12) != 12 || memcmp(head + 1, "WAD", 3)) return false;
		const uint32_t count = Long(head + 4), dir = Long(head + 8);
		if (count > 65536) return false;
		Bytes d(count * 16);
		file.Seek(dir, FileSys::FileReader::SeekSet);
		if (file.Read(d.data(), d.size()) != (ptrdiff_t)d.size()) return false;
		for (uint32_t i = 0; i < count; i++)
		{
			char n[9] = {};
			memcpy(n, &d[i * 16 + 8], 8);
			for (char* c = n; *c; c++) *c = toupper((unsigned char)*c);
			lumps.insert({ n, { Long(&d[i * 16]), Long(&d[i * 16 + 4]) } });
		}
		return true;
	}
	Bytes Get(const char* name)
	{
		auto it = lumps.find(name);
		if (it == lumps.end() || it->second.size > 4 << 20) return {};
		Bytes b(it->second.size);
		file.Seek(it->second.pos, FileSys::FileReader::SeekSet);
		if (file.Read(b.data(), b.size()) != (ptrdiff_t)b.size()) return {};
		return b;
	}
	static uint32_t Long(const uint8_t* p) { return p[0] | p[1] << 8 | p[2] << 16 | (uint32_t)p[3] << 24; }
};

struct Pic
{
	int w = 0, h = 0;
	std::vector<uint32_t> px;		// 0 = nothing there
	std::shared_ptr<Image> img;

	void Size(int ww, int hh) { w = ww; h = hh; px.assign(w * h, 0); }
	void Put(const Pic& o, int x, int y)
	{
		for (int j = 0; j < o.h; j++) for (int i = 0; i < o.w; i++)
			if (o.px[j * o.w + i] && x + i >= 0 && x + i < w && y + j >= 0 && y + j < h) px[(y + j) * w + x + i] = o.px[j * o.w + i];
	}
	Pic Dim(double f) const
	{
		Pic r = *this;
		r.img = nullptr;
		for (auto& p : r.px) if (p) p = 0xff000000 | uint32_t((p >> 16 & 255) * f) << 16 | uint32_t((p >> 8 & 255) * f) << 8 | uint32_t((p & 255) * f);
		return r;
	}
	const std::shared_ptr<Image>& Get()
	{
		if (!img && w > 0 && h > 0) img = Image::Create(w, h, ImageFormat::B8G8R8A8, px.data());
		return img;
	}
};

struct Palette
{
	uint32_t c[256] = {};
	bool Set(const Bytes& b)
	{
		if (b.size() < 768) return false;
		for (int i = 0; i < 256; i++) c[i] = 0xff000000 | b[i * 3] << 16 | b[i * 3 + 1] << 8 | b[i * 3 + 2];
		return true;
	}
};

Pic Patch(const Bytes& b, const Palette& pal)
{
	Pic p;
	if (b.size() < 8) return p;
	const int w = b[0] | b[1] << 8, h = b[2] | b[3] << 8;
	if (w < 1 || h < 1 || w > 2048 || h > 1024 || b.size() < size_t(8 + 4 * w)) return p;
	p.Size(w, h);
	for (int x = 0; x < w; x++)
	{
		size_t q = Wad::Long(&b[8 + 4 * x]);
		int top = -1;
		while (q + 3 < b.size() && b[q] != 255)
		{
			top = b[q] <= top ? top + b[q] : b[q];		// tall pictures
			const int len = b[q + 1];
			for (int k = 0; k < len && q + 3 + k < b.size(); k++) if (top + k < h) p.px[(top + k) * w + x] = pal.c[b[q + 3 + k]];
			q += len + 4;
		}
	}
	return p;
}

struct About { const char* name; const char* when; const char* who; };
const About about[] =
{
	{ "Doom", "1993 - 4 EPISODES, 36 LEVELS", "ID SOFTWARE" },
	{ "Doom II", "1994 - 32 LEVELS", "ID SOFTWARE" },
	{ "Master Levels for Doom II", "1995 - 21 LEVELS", "VARIOUS AUTHORS" },
	{ "TNT: Evilution", "1996 - 32 LEVELS", "TEAM TNT" },
	{ "The Plutonia Experiment", "1996 - 32 LEVELS", "DARIO AND MILO CASALI" },
	{ "No Rest for the Living", "2010 - 9 LEVELS", "NERVE SOFTWARE" },
	{ "SIGIL", "2019 - 9 LEVELS", "JOHN ROMERO" },
	{ "SIGIL II", "2023 - 9 LEVELS", "JOHN ROMERO" },
	{ "Legacy of Rust", "2024 - 16 LEVELS", "ID SOFTWARE, NIGHTDIVE STUDIOS, MACHINEGAMES" },
};

// everything is placed on a screen of 640 x 360, where Doom's pixels are 1 wide and 1.2 tall
const double SCREEN_W = 640, SCREEN_H = 360, TALL = 1.2;
const double LIST_X = 112, STEP = 84;
const double PIC_X = 220, PIC_Y = 34, PIC_W = 408, PIC_H = 240;

class GameScreen : public Widget
{
public:
	GameScreen(int count, int start) : Widget(nullptr, WidgetType::Window, RenderAPI::Unspecified, Whole()), Count(count), Chosen(start), At(start), Tick(this)
	{
		SetWindowTitle(GAMENAME);
		SetWindowBackground(Colorf(0.f, 0.f, 0.f));
	}

	static WindowParams Whole()
	{
		WindowParams p;
		p.resizable = false;
		const Size s = GetScreenSize();
		p.size.width = (unsigned)s.width;
		p.size.height = (unsigned)s.height;
		return p;
	}

	bool Load()
	{
		Wad base;
		Palette pal;
		if (!base.Open(GyroLean_Games[0].Base.GetChars()) || !pal.Set(base.Get("PLAYPAL"))) return false;
		for (int c = 33; c < 96; c++)
		{
			char n[16];
			snprintf(n, sizeof n, "STCFN%03d", c);
			Font[c] = Patch(base.Get(n), pal);
		}
		Skull[0] = Patch(base.Get("M_SKULL1"), pal);
		Skull[1] = Patch(base.Get("M_SKULL2"), pal);
		if (!Font['A'].w || !Skull[0].w || !Skull[1].w) return false;
		MoveSound = base.Get("DSPSTOP");
		PickSound = base.Get("DSPISTOL");

		// the marble that frames Doom's own small screen
		Bytes flat = base.Get("FLOOR7_2");
		if (flat.size() < 4096) return false;
		Back.Size(640, 300);
		for (int y = 0; y < Back.h; y++) for (int x = 0; x < Back.w; x++) Back.px[y * Back.w + x] = pal.c[flat[(y & 63) * 64 + (x & 63)]];
		Back = Back.Dim(0.62);
		const char* const sides[] = { "BRDR_TL", "BRDR_T", "BRDR_TR", "BRDR_L", "BRDR_R", "BRDR_BL", "BRDR_B", "BRDR_BR" };
		for (int i = 0; i < 8; i++) Edge[i] = Patch(base.Get(sides[i]), pal);
		Frame(4, 9, 204, 282);
		Frame((int)PIC_X, int(PIC_Y / TALL + .5), (int)PIC_W, 200);

		for (auto& game : GyroLean_Games)
		{
			Entry e;
			for (auto& name : game.Files)
			{
				Wad wad;
				if (!wad.Open(name.GetChars())) continue;
				Palette own = pal;
				own.Set(wad.Get("PLAYPAL"));
				Pic title = Patch(wad.Get("TITLEPIC"), own);
				if (title.w <= e.title.w) continue;		// the widest one there is
				e.title = title;
				Pic logo = Patch(wad.Get("M_DOOM"), own);
				if (logo.w) e.logo = logo;
			}
			const About* text = nullptr;
			for (auto& a : about) if (!game.Name.Compare(a.name)) text = &a;
			FString upper = game.Name;
			upper.ToUpper();
			e.name = Write(upper.GetChars(), false);
			if (!e.logo.w) e.logo = e.name;
			if (text)
			{
				e.when = Write(text->when, true);
				e.who = Write(text->who, true);
			}
			Crop(e.logo);
			// from the middle, over black
			Pic shown;
			shown.Size((int)PIC_W, 200);
			std::fill(shown.px.begin(), shown.px.end(), 0xff000000);
			shown.Put(e.title, (shown.w - e.title.w) / 2, 0);
			e.whole = e.title;
			if (e.title.w) e.title = shown;
			e.dim = e.logo.Dim(0.34);
			Entries.push_back(std::move(e));
		}
		Title = Write("DOOM ZOOM", false);
		Loading = Write("LOADING", true);
		Disk = Patch(base.Get("STDISK"), pal);
		Keys = Write("ENTER / A: PLAY    UP / DOWN: CHOOSE    ESC / B: QUIT", true);
		return true;
	}

	// The game's own window comes up long after this one was left, and is black at first. Stay over it until it has
	// something to show.
	void StayOnTop()
	{
#ifdef _WIN32
		DisableProcessWindowsGhosting();		// nobody answers Windows while the game loads
		if (auto handle = (Win32NativeHandle*)GetNativeHandle())
			SetWindowPos(handle->hwnd, HWND_TOPMOST, 0, 0, 0, 0, SWP_NOMOVE | SWP_NOSIZE | SWP_NOACTIVATE);
#endif
	}

	void Go()
	{
		Tick.FuncExpired = [this]() { OnTick(); };
		Tick.Start(16);
#ifdef _WIN32
		if (auto handle = (Win32NativeHandle*)GetNativeHandle())
		{
			SendMessage(handle->hwnd, WM_SETICON, ICON_BIG, (LPARAM)LoadIcon(GetModuleHandle(nullptr), MAKEINTRESOURCE(IDI_ICON1)));
		}
#endif
		ShowFullscreen();
		ActivateWindow();
		SetFocus();
	}

	bool Picked = false;
	int Chosen;

protected:
	void OnPaint(Canvas* canvas) override
	{
		const double sw = GetWidth(), sh = GetHeight();
		Unit = std::min(sw / SCREEN_W, sh / SCREEN_H);
		Left = (sw - SCREEN_W * Unit) / 2;
		Top = (sh - SCREEN_H * Unit) / 2;
		canvas->fillRect(Rect::xywh(0, 0, sw, sh), Colorf(0.f, 0.f, 0.f));
		if (Waiting)
		{
			// the picture the game opens with, over the whole screen, and Doom's own disk
			Pic& p = Entries[Chosen].whole;
			Draw(canvas, p, SCREEN_W / 2 - p.w * 0.75, 0, 1.5);
			Draw(canvas, Disk, SCREEN_W - 12 - Disk.w * 2, SCREEN_H - 8 - Disk.h * 2 * TALL, 2);
			Draw(canvas, Loading, SCREEN_W - 20 - Disk.w * 2 - Loading.w * 2, SCREEN_H - 8 - Disk.h * TALL - 8, 2);
			WaitShown = true;
			return;
		}
		Draw(canvas, Back, 0, 0);

		// the list: the chosen one stays in the middle
		const double lx = 4, ly = 9 * TALL, lw = 204, lh = 282 * TALL;
		canvas->pushClip(Place(lx, ly, lw, lh));
		canvas->fillRect(Place(lx, ly, lw, lh), Colorf(0.f, 0.f, 0.f, 0.72f));
		for (int i = 0; i < Count; i++)
		{
			const double y = SCREEN_H / 2 + (i - At) * STEP;
			if (y < -STEP || y > SCREEN_H + STEP) continue;
			Pic& p = i == Chosen ? Entries[i].logo : Entries[i].dim;
			Draw(canvas, p, LIST_X - p.w / 2., y - p.h * TALL / 2);
		}
		if (!Picked || (I_msTime() / 60) & 1)
		{
			Pic& s = Skull[I_msTime() / 230 & 1];
			const double x = std::max(6., LIST_X - Entries[Chosen].logo.w / 2. - 25);
			Draw(canvas, s, x, SCREEN_H / 2 - s.h * TALL / 2 + (Chosen - At) * STEP);
		}
		canvas->popClip();

		Entry& e = Entries[Chosen];
		if (e.title.w) Draw(canvas, e.title, PIC_X, PIC_Y);
		else canvas->fillRect(Place(PIC_X, PIC_Y, PIC_W, PIC_H), Colorf(0.f, 0.f, 0.f));
		const double mid = PIC_X + PIC_W / 2;
		Draw(canvas, e.name, mid - e.name.w, 287, 2);
		Draw(canvas, e.when, mid - e.when.w / 2., 310);
		Draw(canvas, e.who, mid - e.who.w / 2., 322);
		Draw(canvas, Title, mid - Title.w, 9, 2);
		Draw(canvas, Keys, mid - Keys.w / 2., 343);
	}

	void OnKeyDown(InputKey key) override
	{
		switch (key)
		{
		case InputKey::Up: case InputKey::W: Move(-1); break;
		case InputKey::Down: case InputKey::S: Move(1); break;
		case InputKey::Home: case InputKey::PageUp: Move(-Chosen); break;
		case InputKey::End: case InputKey::PageDown: Move(Count - 1 - Chosen); break;
		case InputKey::Enter: case InputKey::Space: Pick(); break;
		case InputKey::Escape: case InputKey::Backspace: Leave(); break;
		default: break;
		}
	}
	bool OnMouseWheel(const Point&, InputKey key) override
	{
		Move(key == InputKey::MouseWheelUp ? -1 : 1);
		return true;
	}
	// moving the mouse does nothing here, so a gyro can't fight the buttons
	bool OnMouseDown(const Point& pos, InputKey key) override
	{
		if (key != InputKey::LeftMouse || Unit <= 0) return true;
		const double x = (pos.x - Left) / Unit, y = (pos.y - Top) / Unit;
		if (x < PIC_X - 6)
		{
			const int i = (int)lround((y - SCREEN_H / 2) / STEP + At);
			if (i == Chosen) Pick();
			else if (i >= 0 && i < Count) Move(i - Chosen);
		}
		else if (y < PIC_Y + PIC_H) Pick();
		return true;
	}
	void OnClose() override { Leave(); }

private:
	struct Entry { Pic logo, dim, title, whole, name, when, who; };

	Rect Place(double x, double y, double w, double h)
	{
		// whole pixels, so that nothing gaps or shimmers
		const double s = GetDpiScale();
		auto snap = [s](double v) { return std::floor(v * s + 0.5) / s; };
		const double x0 = snap(Left + x * Unit), y0 = snap(Top + y * Unit);
		return Rect::xywh(x0, y0, snap(Left + (x + w) * Unit) - x0, snap(Top + (y + h) * Unit) - y0);
	}
	void Draw(Canvas* canvas, Pic& p, double x, double y, double size = 1)
	{
		if (p.Get()) canvas->drawImage(p.Get(), Place(x, y, p.w * size, p.h * size * TALL));
	}
	static void Crop(Pic& p)
	{
		int l = p.w, t = p.h, r = -1, b = -1;
		for (int y = 0; y < p.h; y++) for (int x = 0; x < p.w; x++) if (p.px[y * p.w + x]) { l = std::min(l, x); r = std::max(r, x); t = std::min(t, y); b = std::max(b, y); }
		if (r < 0) return;
		Pic n;
		n.Size(std::min(r - l + 1, 196), std::min(b - t + 1, 66));		// a tall one must not touch its neighbors
		const int from = b - t + 1 > n.h ? b - t + 1 : n.h;
		for (int y = 0; y < n.h; y++) for (int x = 0; x < n.w; x++) n.px[y * n.w + x] = p.px[(t + y * from / n.h) * p.w + l + x];
		p = std::move(n);
	}
	void Frame(int x, int y, int w, int h)
	{
		for (int i = 0; i < w; i += 8) { Back.Put(Edge[1], x + std::min(i, w - 8), y - 3); Back.Put(Edge[6], x + std::min(i, w - 8), y + h); }
		for (int i = 0; i < h; i += 8) { Back.Put(Edge[3], x - 3, y + std::min(i, h - 8)); Back.Put(Edge[4], x + w, y + std::min(i, h - 8)); }
		Back.Put(Edge[0], x - 3, y - 3); Back.Put(Edge[2], x + w, y - 3); Back.Put(Edge[5], x - 3, y + h); Back.Put(Edge[7], x + w, y + h);
	}
	Pic Write(const char* text, bool pale)
	{
		int w = 0;
		for (const char* c = text; *c; c++) w += *c > 32 && *c < 96 ? Font[(int)*c].w : 4;
		Pic p;
		p.Size(std::max(w, 1), 9);
		w = 0;
		for (const char* c = text; *c; c++)
		{
			if (*c <= 32 || *c >= 96) { w += 4; continue; }
			p.Put(Font[(int)*c], w, *c == ',' ? 5 : *c == '-' ? 2 : 0);
			w += Font[(int)*c].w;
		}
		if (pale) for (auto& v : p.px) if (v)
		{
			const int l = std::min(255, int((v >> 16 & 255) * 0.95));
			v = 0xff000000 | l << 16 | (l * 88 / 100) << 8 | (l * 72 / 100);
		}
		return p;
	}

	void Move(int by)
	{
		if (Picked) return;
		const int to = std::clamp(Chosen + by, 0, Count - 1);
		if (to == Chosen) return;
		Chosen = to;
		Sound(MoveSound);
		Update();
	}
	void Pick()
	{
		if (Picked) return;
		Picked = true;
		PickedAt = I_msTime();
		Sound(PickSound);
	}
	void Leave()
	{
		if (Picked) return;		// also while the game loads
		DisplayWindow::ExitLoop();
	}

	void OnTick()
	{
		const uint64_t now = I_msTime();
		if (Picked && now - PickedAt > 450)
		{
			if (!Waiting)
			{
				Waiting = true;
				Update();
			}
			else if (WaitShown || now - PickedAt > 1000)
			{
				Tick.Stop();
				DisplayWindow::ExitLoop();
			}
			return;
		}
		unsigned b = 0;
		float up = 0;
		if (GyroLean_PadButtons(b, up))
		{
			if (up > 0.5f) b |= 1;
			if (up < -0.5f) b |= 2;
			const unsigned fresh = b & ~Held;		// what is down when the screen opens doesn't count
			if (fresh & 3) { Move(fresh & 1 ? -1 : 1); Repeat = now + 400; }
			else if ((b & 3) && now > Repeat) { Move(b & 1 ? -1 : 1); Repeat = now + 130; }
			if (fresh & 0x1010) Pick();				// A, Start
			if (fresh & 0x2000) Leave();			// B
			Held = b;
		}
		bool draw = now / 230 != Blink || Picked;
		Blink = now / 230;
		const double dt = std::min<uint64_t>(now - Last, 50) / 1000.;
		Last = now;
		if (At != Chosen)
		{
			At += (Chosen - At) * (1 - exp(-dt * 16));
			if (fabs(Chosen - At) < 0.004) At = Chosen;
			draw = true;
		}
		if (draw) Update();
	}

	void Sound(const Bytes& lump)
	{
#ifdef _WIN32
		if (lump.size() < 48) return;
		const uint32_t rate = lump[2] | lump[3] << 8, count = std::min<uint32_t>(Wad::Long(&lump[4]), (uint32_t)lump.size() - 8);
		const double loud = std::clamp<double>(snd_mastervolume * snd_sfxvolume, 0., 1.);
		PlaySoundA(nullptr, nullptr, 0);
		auto put = [this](size_t at, uint32_t v, int n) { for (int i = 0; i < n; i++) Playing[at + i] = uint8_t(v >> (8 * i)); };
		Playing.assign(44 + count, 0);
		memcpy(&Playing[0], "RIFF", 4); put(4, 36 + count, 4);
		memcpy(&Playing[8], "WAVEfmt ", 8); put(16, 16, 4); put(20, 1, 2); put(22, 1, 2); put(24, rate, 4); put(28, rate, 4); put(32, 1, 2); put(34, 8, 2);
		memcpy(&Playing[36], "data", 4); put(40, count, 4);
		for (uint32_t i = 0; i < count; i++) Playing[44 + i] = uint8_t(128 + (lump[8 + i] - 128) * loud);
		PlaySoundA((const char*)Playing.data(), nullptr, SND_MEMORY | SND_ASYNC | SND_NODEFAULT);
#endif
	}

public:
	~GameScreen()
	{
#ifdef _WIN32
		PlaySoundA(nullptr, nullptr, 0);		// it plays from our memory
#endif
	}

private:
	int Count;
	double At;
	Timer Tick;
	Pic Font[96], Skull[2], Back, Edge[8], Keys, Title, Loading, Disk;
	std::vector<Entry> Entries;
	Bytes MoveSound, PickSound, Playing;
	double Unit = 0, Left = 0, Top = 0;
	bool Waiting = false, WaitShown = false;
	unsigned Held = ~0u;
	uint64_t Repeat = 0, Blink = 0, Last = 0, PickedAt = 0;
};

}

// not freed by itself at the end: the toolkit may be gone by then
static GameScreen* waiting = nullptr;

void GameScreen_Raise()
{
	if (waiting) waiting->StayOnTop();
}

void GameScreen_Done()
{
	if (!waiting) return;
#ifdef _WIN32
	// hand over first, or Windows picks some other program
	HWND game = mainwindow.GetHandle();
	if (game && IsWindowVisible(game) && GetForegroundWindow() != game)
	{
		DWORD process = 0;
		GetWindowThreadProcessId(GetForegroundWindow(), &process);
		if (process == GetCurrentProcessId()) SetForegroundWindow(game);
	}
#endif
	delete waiting;
	waiting = nullptr;
}

bool GameScreen_Pick(FStartupSelectionInfo& info, bool& picked)
{
	GameScreen_Done();
	const int count = info.Wads ? (int)info.Wads->Size() : 0;
	if (count < 1 || GyroLean_Games.Size() != (unsigned)count) return false;
	auto screen = std::make_unique<GameScreen>(count, std::clamp(info.DefaultIWAD, 0, count - 1));
	if (!screen->Load()) return false;
	screen->Go();
	DisplayWindow::RunLoop();
	picked = screen->Picked;
	if (picked)
	{
		info.DefaultIWAD = screen->Chosen;
		info.DefaultArgs = "";
		info.bSaveArgs = false;
		info.bNetStart = false;
		screen->StayOnTop();
		waiting = screen.release();
	}
	return true;
}
