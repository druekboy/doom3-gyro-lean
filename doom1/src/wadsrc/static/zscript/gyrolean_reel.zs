// Doom Zoom: he has been watching. While you play the first level, as you have always played it, somebody films you: small pictures, seven a second, with the
// gun and the bar that Doom has always had. In the warehouse there is an old computer, and what runs on it is you.
// The film is two big canvases full of small pictures, nobody has to fetch anything back from the graphics card for it. It isn't in a saved game: whoever comes
// from one sees the demo that runs by itself (gyrolean_desk.zs).
class GleanReel ui
{
	const PICW = 160;
	const PICH = 100;
	const VIEW = 84;				// so much of it is above the bar
	const ACROSS = 12;
	const DOWN = 20;
	const EACH = ACROSS * DOWN;		// on one of them
	const ALL = EACH * 2;
	const FIRST = 84;				// how it began: that stays. After that, when there is no more room, only what is worth it
	const PACE = 5;					// tics from one to the next

	private static TextureID Tex(String called) { return TexMan.CheckForTexture(called, TexMan.Type_Any); }
	private static Canvas, int, int Place(int i) { return TexMan.GetCanvas("GNREEL" .. (i / EACH)), i % EACH % ACROSS * PICW, i % EACH / ACROSS * PICH; }

	static void Film(DoomPlayer mo)
	{
		let h = GleanTearHandler(StaticEventHandler.Find("GleanTearHandler"));
		if (!h || mo.hopScene != DoomPlayer.SCENE_Plain || mo.health <= 0) return;
		int t = Level.maptime;
		if (t < h.reelTic) h.reelHas = h.reelNext = h.reelHot = h.reelDue = h.reelLooked = 0;		// (again from the start)
		if (t == h.reelTic) return;
		h.reelTic = t;
		if (mo.player.attackdown || mo.player.damagecount > 0 || Level.killed_monsters != h.reelDead) h.reelHot = t + 70;
		h.reelDead = Level.killed_monsters;
		if (t < 8 || t < h.reelDue) return;
		if (h.reelHas >= ALL && t > h.reelHot) return;
		Canvas c;
		int x, y;
		[c, x, y] = Place(h.reelNext);
		let eye = Tex("GNTAPE");
		if (!c || !eye.IsValid()) return;
		if (h.reelLooked == 0) { h.reelLooked = 1; c.DrawTexture(eye, false, x, y, DTA_TopLeft, true, DTA_DestWidth, 2, DTA_DestHeight, 2); return; }		// (whoever wants a new picture has to look at the old one first)
		c.Clear(x, y, x + PICW, y + PICH, 0xff000000);
		c.DrawTexture(eye, false, x, y, DTA_TopLeft, true, DTA_DestWidth, PICW, DTA_DestHeight, VIEW);
		Gun(c, mo, PSP_FLASH, x, y);
		Gun(c, mo, PSP_WEAPON, x, y);
		let st = Tex("STBAR");
		if (st.IsValid()) c.DrawTexture(st, false, x, y + VIEW, DTA_TopLeft, true, DTA_DestWidth, PICW, DTA_DestHeight, PICH - VIEW);
		let face = Tex(mo.player.damagecount > 0 ? "STFOUCH0" : mo.player.attackdown ? "STFKILL0" : t / 40 % 3 == 0 ? "STFST01" : t / 40 % 3 == 1 ? "STFST00" : "STFST02");
		if (face.IsValid()) { Vector2 z = TexMan.GetScaledSize(face); c.DrawTexture(face, false, x + 74, y + VIEW + 0.5, DTA_TopLeft, true, DTA_DestWidthF, z.x * 0.5, DTA_DestHeightF, z.y * 0.5); }
		let w = mo.player.ReadyWeapon;
		if (w && w.Ammo1) GleanDemo.Num(c, w.Ammo1.Amount, x, y + VIEW, 0.5, 44);
		GleanDemo.Num(c, mo.health, x, y + VIEW, 0.5, 90, true);
		let a = mo.FindInventory("BasicArmor");
		GleanDemo.Num(c, a ? a.Amount : 0, x, y + VIEW, 0.5, 221, true);
		h.reelLooked = 0;
		h.reelDue = t + PACE - 1;
		h.reelAt[h.reelNext] = t;
		h.reelHas = max(h.reelHas, h.reelNext + 1);
		h.reelNext = h.reelNext + 1 >= ALL ? FIRST : h.reelNext + 1;
	}
	private static void Gun(Canvas c, DoomPlayer mo, int which, int x, int y)
	{
		let p = mo.player.FindPSprite(which);
		if (!p || !p.CurState) return;
		let s = p.CurState.GetSpriteTexture(0);
		if (!s.IsValid()) return;
		Vector2 z = TexMan.GetScaledSize(s), o = TexMan.GetScaledOffset(s);
		c.DrawTexture(s, false, x + (p.x - o.x) * 0.5, y + (p.y - o.y) * 0.5, DTA_TopLeft, true, DTA_DestWidthF, z.x * 0.5, DTA_DestHeightF, z.y * 0.5, DTA_ClipLeft, x, DTA_ClipTop, y, DTA_ClipRight, x + PICW, DTA_ClipBottom, y + VIEW);
	}

	// is there anything worth showing?
	static bool Shows(Canvas c, int x0, int y0, int w, int high, double t)
	{
		let h = GleanTearHandler(StaticEventHandler.Find("GleanTearHandler"));
		if (!h || h.reelHas < 12 || t < GleanDemo.TITLE) return false;
		int n = int(t - GleanDemo.TITLE) / PACE, over = h.reelHas + 8;
		n %= over;
		if (n >= h.reelHas) { c.Clear(x0, y0, x0 + w, y0 + high, 0xff000000); return true; }
		// how it began, and then from the oldest on
		int i = n < FIRST || h.reelHas < ALL ? n : FIRST + (h.reelNext - FIRST + n - FIRST) % (ALL - FIRST), before = i == 0 ? 0 : i == FIRST && h.reelHas >= ALL ? ALL - 1 : i - 1;
		Canvas from;
		int x, y;
		[from, x, y] = Place(i);
		let s = Tex("GNREEL" .. (i / EACH));
		if (!s.IsValid()) return false;
		Vector2 one = TexMan.GetScaledSize(s);			// (it thinks it is another size than it is)
		one = (one.x / (ACROSS * PICW), one.y / (DOWN * PICH));
		c.DrawTexture(s, false, x0, y0, DTA_TopLeft, true, DTA_SrcX, x * one.x, DTA_SrcY, y * one.y, DTA_SrcWidth, PICW * one.x, DTA_SrcHeight, PICH * one.y, DTA_DestWidth, w, DTA_DestHeight, high);
		// where something has been cut out the tape jumps
		if (n > 0 && abs(h.reelAt[i] - h.reelAt[before]) > PACE * 3) for (int k = 0; k < 9; k++) c.Dim(0xffffff, 0.35, x0, y0 + random[PaneUi](0, high - 8), w, random[PaneUi](1, 7));
		return true;
	}
}
