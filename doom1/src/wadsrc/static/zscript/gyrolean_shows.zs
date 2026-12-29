// Gyro Lean: what you only get to see when you have earned it. Doom itself never says a word about the arcade: an ult
// starts in silence and ends in a hangover, a secret in the middle of one is a jackpot, dying in one pulls the plug, and
// the end of a level remembers.

extend class DoomPlayer
{
	native static clearscope int ShowNote(int slot, int value = -1);
	native static clearscope void DrawNight(double time);
	native static clearscope void DrawRays(double x, double y, double cell, double radius, double time, double seen);

	int hopHang, hopHangOf;			// the hangover: tics left of it, and of how many
	int hopTube;					// died in the arcade: tics since the plug was pulled
	int hopJackTic;					// a secret in the middle of an ult
	int hopFeastTic;				// the dragon has just eaten a coin
	int hopLevelUlts, hopLevelCombo, hopLevelScore;		// for the end of the level
	const JACK_LONG = 100;
	const JACK_WORTH = 5000;
	const JACK_COINS = 14;
	const TUBE_LOSE = 34;			// until the picture falls together
	const TUBE_LINE = 6;
	const TUBE_DOT = 6;
	const TUBE_OUT = 16;
	const TUBE_DARK = 12;
	const TUBE_BACK = 60;

	// 0 to 1: the breath that everything holds before the blast
	clearscope double Hush(double frac) const
	{
		if (hopWind <= 0) return 0;
		int from = LockAt(hopWindOf, hopWindOf - 1) + 2;
		return clamp((hopWind - 1 + frac - from) / 3, 0, 1);
	}

	// coin number i reaches the dragon's mouth
	clearscope static int CoinAt(int i) { return 24 + i * 4; }

	void HangStart(int arrows)
	{
		hopHang = hopHangOf = 22 + 9 * clamp(arrows, 1, 6);
		if (arrows >= 2) A_StartSound(arrows >= 5 ? "glean/breath2" : "glean/breath1", CHAN_AUTO, CHANF_DEFAULT, 0.45 + 0.08 * arrows, ATTN_NONE);
	}

	void ShowsThink()
	{
		if (hopHang > 0 && (--hopHang == 0 || hopArcade || hopWind > 0)) hopHang = 0;
		if (hopArcade)
		{
			hopLevelCombo = max(hopLevelCombo, hopTopCombo);
			NotesOut();
		}
		if (hopJackTic > 0)
		{
			int t = Level.maptime - hopJackTic;
			if (t < 0 || t > JACK_LONG + 40) hopJackTic = 0;
			for (int i = 0; i < JACK_COINS; i++) if (t == CoinAt(i))
			{
				hopFeastTic = Level.maptime;
				A_StartSound("glean/coin", CHAN_AUTO, CHANF_DEFAULT, 0.4, ATTN_NONE, 1 + 0.03 * i);
			}
		}
	}

	void NotesOut()
	{
		ShowNote(0, hopLevelUlts);
		ShowNote(1, hopLevelCombo);
		ShowNote(2, hopLevelScore);
		ShowNote(3, hopArcade && health > 0);
	}

	// a new level: Doom again, whatever was going on
	void NotesNew()
	{
		hopLevelUlts = hopLevelCombo = hopLevelScore = 0;
		hopUlt = hopArcadeLeft = hopHang = hopTube = hopJackTic = hopFeastTic = hopScore = hopTallyTic = 0;
		hopArcade = false;
		hopArcadeTic = 0;
		NotesOut();
	}

	// --- somebody pulls the plug
	void TubeStart()
	{
		hopTube = 1;
		hopWind = hopUlt = hopArcadeLeft = hopHang = 0;
		hopJackTic = 0;
		A_StartSound("glean/unplug", CHAN_AUTO, CHANF_DEFAULT, 1, ATTN_NONE);
		NotesOut();
	}

	void TubeThink()
	{
		hopTube++;
		player.damagecount = player.bonuscount = 0;		// its colours are to go down with it, not under red
		if (hopTuneLoud > 0)
		{
			double k = hopTube / 44.;
			A_SoundPitch(HOP_TUNE, max(0.25, 1 - 0.75 * k));
			A_SoundVolume(HOP_TUNE, max(0, 0.7 * (1 - k * k)));
			if (k >= 1)
			{
				A_StopSound(HOP_TUNE);
				hopTuneLoud = 0;
			}
		}
		if (hopTube == TUBE_LOSE) A_StartSound("glean/tube", CHAN_AUTO, CHANF_DEFAULT, 1, ATTN_NONE);
		if (hopTube == TUBE_LOSE + TUBE_LINE + TUBE_DOT + 4)
		{
			// behind the black screen Doom takes everything back
			hopArcade = false;
			hopArcadeTic = 0;
			hopGlow = 0;
			ShineThink();
		}
		hopTube = min(hopTube, 9999);
	}

	// for the picture: see tube.fp
	clearscope double TubeStage(double frac) const
	{
		double t = hopTube - 1 + frac;
		if (hopTube <= 0) return -1;
		if (t < TUBE_LOSE) return t / TUBE_LOSE;
		t -= TUBE_LOSE;
		if (t < TUBE_LINE) return 1 + t / TUBE_LINE;
		t -= TUBE_LINE;
		if (t < TUBE_DOT) return 2 + t / TUBE_DOT;
		t -= TUBE_DOT;
		if (t < TUBE_OUT) return 3 + t / TUBE_OUT;
		t -= TUBE_OUT;
		if (t < TUBE_DARK) return 4 + t / TUBE_DARK;
		t -= TUBE_DARK;
		return t < TUBE_BACK ? 5 + t / TUBE_BACK : 99;
	}

	// --- a secret, and in the middle of an ult
	override bool OnGiveSecret(bool printmsg, bool playsound)
	{
		if (!hopArcade || health <= 0 || hopTube > 0) return Super.OnGiveSecret(printmsg, playsound);
		hopJackTic = Level.maptime;
		hopScore += JACK_WORTH;
		hopLevelScore += JACK_WORTH;
		if (hopUlt > 0)
		{
			// two seconds, and the fire calms down
			hopUltAge = max(0, hopUltAge - 105);
			UltAdd(70);
		}
		else hopArcadeLeft += 70;
		A_StartSound("glean/jackpot", CHAN_AUTO, CHANF_DEFAULT, 1, ATTN_NONE);
		A_QuakeEx(1.4, 1.4, 1.4, 12, 0, 64, "", QF_SCALEDOWN);
		Vector2 way = AngleToVector(angle);
		Vector3 at = (Level.Vec2Offset(pos.xy, way * 96), floorz + 24);
		if (!Level.IsPointInLevel(at) || !CheckSight(self)) at = pos + (0, 0, 24);
		GleanArcade.Show("ArcadeWave", (at.xy, floorz + 1), 1.4);
		for (int i = 0; i < 3; i++) GleanArcade.Flare(at + (0, 0, 20 + 14 * i), i * 2, 190, 26 + 10 * i);
		int many = GleanArcade.Loud() ? 34 : 14;
		for (int i = 0; i < many; i++)
		{
			let c = Spawn("GleanCoin", at + (frandom[Arcade](-10, 10), frandom[Arcade](-10, 10), frandom[Arcade](0, 16)), NO_REPLACE);
			if (c) c.vel = (AngleToVector(frandom[Arcade](0, 360), frandom[Arcade](1.2, 5.5)), frandom[Arcade](7, 14));
		}
		GleanArcade.Bits(at, 26, 8, 12, 12, 40, 6);
		return false;
	}
}

// out of the floor, hops, rings, and is gone
class GleanCoin : Actor
{
	Default
	{
		Radius 4;
		Height 8;
		Gravity 0.62;
		BounceType "Doom";
		BounceFactor 0.55;
		WallBounceFactor 0.6;
		BounceCount 5;
		BounceSound "glean/coin";
		+MISSILE
		+THRUACTORS
		+NOTELEPORT
		+FORCEXYBILLBOARD
		+NOBLOCKMAP
		+CANBOUNCEWATER
		Scale 0.42;
	}

	override void PostBeginPlay()
	{
		Super.PostBeginPlay();
		special1 = random[Arcade](50, 95);
		frame = random[Arcade](0, 7);
	}

	override void Tick()
	{
		Super.Tick();
		if (bDestroyed || isFrozen()) return;
		let mo = DoomPlayer(players[consoleplayer].mo);
		if (GetAge() < special1 && mo && mo.hopArcade) return;
		GleanArcade.Show("ArcadeStar", pos + (0, 0, 4), 0.35);
		GleanArcade.Bits(pos + (0, 0, 4), 2, 2, 4, 2, 14, 3, 2);
		Destroy();
	}

	States
	{
	Spawn:
		GNOC ABCDEFGH 2 Bright;
		Loop;
	Death:
		GNOC A 0 A_ChangeFlag("NOGRAVITY", false);
		GNOC ABCDEFGH 3 Bright;
		Goto Death+1;
	}
}

// Draws the arcade's own pictures on a page 200 pixels high, wherever that page lies on the screen.
struct GleanPage
{
	double ox, oy, k, time;
	double wide;		// how many pixels there are from the left edge to the right one

	ui void Screen_(double at)
	{
		k = Screen.GetHeight() / 200.;
		wide = Screen.GetWidth() / k;
		ox = oy = 0;
		time = at;
	}

	ui void Box(double x, double y, double w, double h, Color c)
	{
		int l = int(ox + x * k), t = int(oy + y * k), r = int(ox + (x + w) * k), b = int(oy + (y + h) * k);
		int cx, cy, cw, ch;
		[cx, cy, cw, ch] = Screen.GetClipRect();
		if (cw >= 0)
		{
			l = max(l, cx);
			r = min(r, cx + cw);
		}
		if (ch >= 0)
		{
			t = max(t, cy);
			b = min(b, cy + ch);
		}
		if (r > l && b > t) Screen.Dim(c, c.a / 255., l, t, r - l, b - t);
	}

	// lit by the engine: every colour in it moves
	ui void Lit(String name, double x, double y, double size = 1, double cover = 1)
	{
		let tex = TexMan.CheckForTexture(name, TexMan.Type_Any);
		if (tex.IsValid()) DoomPlayer.DrawArcade(tex, ox + x * k, oy + y * k, k * size, k * size, 4, cover, time);
	}

	// as it is
	ui void Plain(String name, double x, double y, double size = 1, double alpha = 1, Color tint = 0xffffff, bool add = false, double high = 1)
	{
		let tex = TexMan.CheckForTexture(name, TexMan.Type_Any);
		if (!tex.IsValid()) return;
		int w, h;
		[w, h] = TexMan.GetSize(tex);
		Screen.DrawTexture(tex, false, ox + x * k, oy + y * k, DTA_DestWidthF, w * size * k, DTA_DestHeightF, h * size * high * k, DTA_TopLeft, true, DTA_Alpha, alpha,
			DTA_Color, tint | 0xff000000, DTA_LegacyRenderStyle, add ? STYLE_Add : STYLE_Translucent);
	}

	// a strip that goes on for ever
	ui void Strip(String name, double y, double scroll, int length, double alpha = 1)
	{
		double x = -(scroll % length);
		if (x > 0) x -= length;
		for (; x < wide; x += length) Plain(name, x, y, 1, alpha);
	}

	// big letters. shown: how many of them have landed; each one drops in and settles
	ui void Big(String text, double x, double y, double size = 1, double shown = 99, double wave = 0)
	{
		for (int i = 0; i < int(text.Length()); i++)
		{
			double come = shown - i;
			if (come <= 0) break;
			String c = text.Mid(i, 1);
			if (c == " ") continue;
			double s = come < 1 ? 1 + 0.9 * (1 - come) ** 2 : come < 2.5 ? 1 + 0.10 * sin((come - 1) * 240) * (2.5 - come) : 1, dy = wave * sin(time * 9 - i * 38);
			Lit(String.Format("GNW%02X", c.ByteAt(0)), x + i * 17 * size - 11 * size * (s - 1), y + dy - 12 * size * (s - 1) - (come < 1 ? 16 * (1 - come) : 0), size * s);
		}
	}

	ui static double BigWidth(String text, double size = 1) { return (text.Length() * 17 + 4) * size; }

	ui void Small(String text, double x, double y, int color, double size = 1, double alpha = 1, int align = 0)
	{
		Font f = Font.GetFont("arcadefont");
		if (!f) return;
		double w = f.StringWidth(text) * size;
		Screen.DrawText(f, color, ox + (x - (align == 1 ? w / 2 : align == 2 ? w : 0)) * k, oy + y * k, text, DTA_ScaleX, size * k, DTA_ScaleY, size * k, DTA_Alpha, alpha);
	}

	ui static double Dice(int a, int b)
	{
		double v = sin(a * 743.31 + b * 4481.7) * 43758.5453;
		return v - floor(v);
	}

	// Letters of bent glass, half of them on their last legs. t: tics since the current came back
	ui void Tubes(String text, double x, double y, double size, double t, Color c1, Color c2, int seed)
	{
		double step = 37 * size;
		// the wires they hang on, and brass clips
		for (int i = 0; i + 3 < int(text.Length()); i += 5)
		{
			double wx = x + (i + 0.72) * step;
			Box(wx, y - 9 * size - 5, 0.6, 5 + 14 * size, Color(210, 12, 10, 14));
			Box(wx + 2.6 * step, y - 9 * size - 5, 0.6, 5 + 14 * size, Color(210, 12, 10, 14));
			Box(wx - 0.6, y + 4 * size, 1.8, 1.4, Color(255, 176, 140, 60));
			Box(wx + 2.6 * step - 0.6, y + 4 * size, 1.8, 1.4, Color(255, 176, 140, 60));
		}
		for (int i = 0; i < int(text.Length()); i++)
		{
			String c = text.Mid(i, 1);
			if (c == " ") continue;
			String hex = String.Format("%02X", c.ByteAt(0));
			double px = x + i * step;
			Plain("GNT" .. hex, px, y, size);
			// each strikes in its own time, stutters, and then burns; one or two never quite make it
			double from = 4 + 26 * Dice(i, seed), age = t - from;
			bool weak = Dice(i, seed + 5) < 0.16;
			double on = age < 0 ? 0 : age < 9 ? (Dice(int(age), i + seed) < 0.45 ? 0.9 : 0.05) : 1;
			if (weak && age > 9) on = Dice(int(t / 2), i + 40) < 0.3 ? 0.8 * Dice(int(t), i) : 0.10;
			else if (age > 9)
			{
				on = 0.9 + 0.1 * sin(t * 50 + i * 90);
				if (Dice(int(t / 5), i + 70) < 0.03) on *= 0.35;
			}
			if (on <= 0.02) continue;
			Color c0 = (i / 5 + seed) % 2 ? c2 : c1;
			Plain("GNL" .. hex, px, y, size, on, c0, true);
			Plain("GNL" .. hex, px, y, size, on * 0.8, c0, true);
			Plain("GNH" .. hex, px, y, size, on * 0.5, 0xffffff, true);
			// and it spits when it strikes
			double hot = weak ? (t * 0.7 + i * 13) % 40 : age;
			if (hot >= 0 && hot < 12) for (int n = 0; n < 5; n++)
			{
				double way = Dice(i, n + 100) * 360;
				Color s = hot < 4 ? Color(255, 255, 255, 230) : Color(int(255 * (1 - hot / 12)), 255, 190, 90);
				Box(px + 24 * size + cos(way) * hot * 1.1, y + 30 * size + sin(way) * hot * 0.5 + 0.10 * hot * hot, 0.7, 0.7, s);
			}
		}
	}
}
