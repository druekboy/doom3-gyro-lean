// Gyro Lean: Dracea speaks. It has no voice, only words, and it writes them on the inside of your own glass: the numbers
// down there fall apart into noughts and ones, those crawl along the edge of the bar, and where they lock into each other
// they are letters. It doesn't belong in here, and it shows: the letters break, and so does the picture around them.
//
// How a word is said is written before it:   size, how, weight, slowness, slash, the word.   "5sw7/STOP."  "2t3/slowly"
//   size 1 to 6; capitals are up to the word itself
//   how: nothing = letter by letter; s = all of it at once, hard; h = it hurts, it hangs; n = with a sneer, it sways
//   w0 to w9: how much it shakes. Without it the size and the how decide
//   t1 to t9: so many tics for every letter
// | = the next row, -9 = a breath of so many tics

class GleanSay
{
	const LEAD = 6;					// tics that a letter is still bits
	const TRIP = 12;				// ... after they have come all the way along the bar
	const BREATH = 14;				// and between one line and the next
	const GONE = 15;
	const PIXELS = 8.;					// GNT: pixels for a dot of a letter, and what is empty around it
	const PAD = 24.;
	const LEFT = 15.;				// where a row begins, and where the last one stands
	const BASE = 140.;
	Array<String> words;
	Array<int> size, how, at;		// at: the tic of its first letter
	Array<double> each, weight;		// tics for a letter; how much it shakes
	Array<double> x, y;				// its left edge from the first one's, its base from the last row's
	double high, wide;
	int tic, said, hold;			// hold: how long it stays, once it is said, for you to read it
	int leaves;			// leaves: since when it falls apart, -1 = it doesn't
	int laughs;						// instead of words, until it is stopped
	double back;					// it is sucked back in: how fast
	double cracks;					// how hard it has just hit the picture

	static double Scale(int size)		// a dot of it, on a page 200 high
	{
		static const double most[] = { 0.8, 0.85, 1.08, 1.34, 1.74, 2.3, 3.1 };
		return most[clamp(size, 0, 6)];
	}

	static clearscope TextureID Pic(int c, bool glow = false) { return TexMan.CheckForTexture(String.Format(glow ? "GNU%02X" : "GNT%02X", c), TexMan.Type_Any); }

	static clearscope double Dots(int c)		// how wide it is
	{
		let t = Pic(c);
		if (!t.IsValid()) return 4;
		int w, h;
		[w, h] = TexMan.GetSize(t);
		return (w - 2 * PAD) / PIXELS;
	}

	static GleanSay Make(String line)
	{
		let s = new("GleanSay");
		s.leaves = -1;
		if (line == "HA")
		{
			s.laughs = 1;
			s.said = 1 << 20;
			return s;
		}
		Array<String> parts;
		line.Split(parts, " ", TOK_SKIPEMPTY);
		int t = LEAD + TRIP, r = 0;
		double px = 0, tall = 0;
		Array<double> rowHigh;
		Array<int> rowOf;
		for (int i = 0; i <= parts.Size(); i++)
		{
			String w = i == parts.Size() ? "|" : parts[i];
			if (w == "|")
			{
				s.wide = max(s.wide, px);
				rowHigh.Push(tall);
				px = tall = 0;
				r++;
				continue;
			}
			if (w.Left(1) == "-")
			{
				t += w.Mid(1).ToInt();
				continue;
			}
			int cut = w.IndexOf("/"), z = w.Left(1).ToInt(), kind = 0;
			String word = w.Mid(cut + 1);
			double heavy = -1, slow = -1, k = Scale(z);
			for (int n = 1; n < cut; n++)
			{
				int c = w.ByteAt(n);
				if (c == 115) kind = 1;			// s
				if (c == 104) kind = 2;			// h
				if (c == 110) kind = 3;			// n
				if (c == 119) heavy = w.ByteAt(++n) - 48;
				if (c == 116) slow = w.ByteAt(++n) - 48;
			}
			if (heavy < 0) heavy = kind == 1 ? max(0, (z - 2) * 1.6) : kind == 2 ? 0.7 : kind == 3 ? 1.6 : 0;
			if (slow < 0) slow = kind == 1 ? 0 : kind == 2 ? 2.1 : kind == 3 ? 2.1 : 1.7;		// (about as fast as you would say it)
			if (px > 0) px += 1.5 + 2.6 * k;
			s.words.Push(word);
			s.size.Push(z);
			s.how.Push(kind);
			s.at.Push(t);
			s.each.Push(slow);
			s.weight.Push(heavy);
			s.x.Push(px);
			s.y.Push(0);
			rowOf.Push(r);
			for (int n = 0; n < int(word.Length()); n++) px += (Dots(word.ByteAt(n)) + 1) * k;
			tall = max(tall, k);
			t += int(ceil(slow * word.Length())) + (kind == 1 ? 8 + z + word.Length() / 2 : 5);
			int last = word.ByteAt(word.Length() - 1);
			t += last == 44 ? 9 : last == 46 || last == 33 ? 14 : last == 63 ? 16 : 0;
		}
		s.said = t;
		s.hold = 48 + 7 * s.words.Size();
		for (int i = 0; i < s.words.Size(); i++)
		{
			// up from the last row: small letters may hang down two dots
			double up = 0;
			for (int k = rowOf[i] + 1; k < rowHigh.Size(); k++) up += rowHigh[k] * 7 + 3.2 * rowHigh[k - 1] + 1;
			s.y[i] = -up;
			s.high = max(s.high, up + 7 * rowHigh[rowOf[i]]);
		}
		return s;
	}

	// when letter k of word i is one
	clearscope double Lands(int i, int k) const { return at[i] + each[i] * k; }

	clearscope bool Over() const { return laughs ? leaves >= 0 : tic >= said; }
	clearscope bool HasRead() const { return laughs ? leaves >= 0 : tic >= said + hold + BREATH || leaves >= 0 && tic >= leaves + BREATH; }
	clearscope static int HaEvery(int n) { return n % 7 == 6 ? 15 : 6; }
	// laugh number n begins
	clearscope static int HaAt(int n)
	{
		int t = 2;
		for (int i = 0; i < n; i++) t += HaEvery(i);
		return t;
	}

	void Leave()
	{
		if (leaves < 0) leaves = tic;
	}

	// true = there is nothing left of it
	bool Think(Actor who)
	{
		cracks = 0;
		if (back > 0)
		{
			int was = tic;
			tic = max(0, tic - int(back));
			back = min(5, back + 0.12);
			if (!laughs) for (int i = 0; i < words.Size(); i++) if (at[i] <= was && at[i] > tic) who.A_StartSound("glean/talk", CHAN_AUTO, CHANF_UI, 0.6, ATTN_NONE, 1.9);
			return tic <= 0;
		}
		tic++;
		if (leaves >= 0)
		{
			if (tic == leaves + 1) cracks = 0.22;
			return tic > leaves + GONE;
		}
		if (laughs)
		{
			for (int n = max(0, laughs - 1); n < laughs + 2; n++) if (HaAt(n) == tic)
			{
				laughs = n + 1;
				cracks = 0.16 + 0.05 * (n % 7);
				who.A_StartSound(String.Format("glean/talkha%d", 1 + min(3, (n % 7) / 2)), CHAN_AUTO, CHANF_UI, 0.12 + 0.02 * min(n, 10), ATTN_NONE, 1.12 - 0.04 * (n % 7));
			}
			return false;
		}
		if (tic == TRIP) cracks = 0.42;		// it has got in
		for (int i = 0; i < words.Size(); i++)
		{
			if (tic == at[i] - LEAD) who.A_StartSound("glean/talkbit", CHAN_AUTO, CHANF_UI, 0.4, ATTN_NONE, frandom[Say](0.8, 1.3));
			if (tic == at[i]) cracks = max(cracks, 0.045 * weight[i] + (how[i] == 1 ? 0.06 * size[i] : random[Say](0, 3) == 0 ? 0.18 : 0));
			if (how[i] == 1)
			{
				if (tic != at[i]) continue;
				who.A_StartSound("glean/talkhit", CHAN_AUTO, CHANF_UI, 0.42 + 0.09 * size[i], ATTN_NONE, 1.5 - 0.13 * size[i]);
				continue;
			}
			for (int k = 0; k < int(words[i].Length()); k++) if (int(Lands(i, k)) == tic)
			{
				if (k % 2 == 0 || each[i] >= 2) who.A_StartSound("glean/talk", CHAN_AUTO, CHANF_UI, how[i] == 2 ? 0.45 : 0.65, ATTN_NONE, how[i] == 2 ? 0.92 - 0.02 * k : how[i] == 3 ? 1.15 + 0.12 * sin(k * 80) : 1.45 - 0.12 * size[i]);
				break;
			}
		}
		if (tic >= said + hold) Leave();
		return false;
	}

	// the glass is bent: down to the middle
	private ui static double Sag(double x, double wide)
	{
		double u = x / wide * 2 - 1;
		return 9.4 * (1 - u * u) - 5.5;
	}

	private ui static void Put(GleanPage p, TextureID t, double x, double y, double big, double alpha, Color tint, double turn, bool add)
	{
		int w, h;
		[w, h] = TexMan.GetSize(t);
		double s = big / PIXELS * p.k;
		// x, y: the middle of the letter
		Screen.DrawTexture(t, true, p.ox + x * p.k, p.oy + y * p.k, DTA_DestWidthF, w * s, DTA_DestHeightF, h * s, DTA_CenterOffset, true, DTA_Rotate, turn, DTA_Alpha, alpha, DTA_Color, tint | 0xff000000, DTA_LegacyRenderStyle, add ? STYLE_Add : STYLE_Translucent);
	}

	// One letter. x: its left edge, base: what it stands on, k: a dot of it
	private ui static void Letter(GleanPage p, int c, double x, double base, double k, int how, double weight, double since, double gone, int seed, double bad, double seen_ = 1)
	{
		double w = Dots(c) * k, cx = x + w / 2, u = cx / p.wide * 2 - 1, turn = atan(9.4 * 4 * u / p.wide);
		base += Sag(cx, p.wide);
		if (since < 0 || gone > 0)
		{
			// eight of them, the real ones: they come one after the other, flicker, and pull together
			double come = gone > 0 ? 1 : clamp((since + LEAD) / LEAD, 0, 1), pull = gone > 0 ? 0 : clamp((since + 2.2) / 2.2, 0, 1), h = 7 * k;
			for (int i = 0; i < 8; i++)
			{
				if (gone <= 0 && come * 11 < i + 1) break;
				int bit = c >> (7 - i) & 1, now = int(p.time / 2);
				if (gone <= 0 && come < 0.6 && GleanPage.Dice(now + i * 3, seed) > 0.6) bit = 1 - bit;
				double bs = clamp(0.36 * k, 0.42, 0.9), bx = cx + (i % 2 ? 0.25 : -0.25) * w * (1 - pull) - 2.5 * bs, by = base - h + (i / 2 + 0.5) * h / 4 * (1 - pull) + h / 2 * pull - 3.5 * bs, seen = 1;
				if (gone > 0)
				{
					double d = max(0, gone - GleanPage.Dice(seed, i) * 4);
					bx += (GleanPage.Dice(seed, i + 9) - 0.5) * 3 * d;
					by += 0.32 * d * d - GleanPage.Dice(seed, i + 19) * 2 * d;
					seen = clamp(1 - d / 11, 0, 1);
				}
				p.Plain(bit ? "GNBIT1" : "GNBIT0", bx, by, bs, seen_ * seen * (0.45 + 0.55 * come), bit ? Color(120, 255, 130) : Color(46, 170, 74));
			}
			return;
		}
		int beat = int(p.time / 2);
		double s = k, dx = 0, dy = 0, heat = clamp(1 - since / 5, 0, 1);
		// how it lands
		if (how == 1) s *= since < 2 ? 1 + 0.9 * (1 - since / 2) ** 2 : 1 + 0.14 * exp(-(since - 2) * 0.35) * cos((since - 2) * 75);
		else if (how == 2) s *= since < 3 ? 0.8 + 0.2 * since / 3 : 1;
		else s *= since < 2.5 ? 1.4 - 0.4 * since / 2.5 : 1;
		// how much it weighs: most of it at first, and it never stops
		double shake = weight * k * (0.10 + 0.28 * exp(-since * 0.09));
		if (how == 3) dy = sin(p.time * 11 - seed * 47) * shake * 1.5;
		else if (how == 2)
		{
			dx = (GleanPage.Dice(beat, seed) - 0.5) * shake;
			dy = (GleanPage.Dice(beat, seed + 7) - 0.5) * shake + min(1.5 * k, since * 0.02);		// it sinks
		}
		else
		{
			dx = (GleanPage.Dice(beat, seed) - 0.5) * 2 * shake;
			dy = (GleanPage.Dice(beat, seed + 7) - 0.5) * 2 * shake;
			turn += (GleanPage.Dice(beat, seed + 13) - 0.5) * weight * 2.6;
		}
		// now and then it is not the letter that it was
		if (GleanPage.Dice(beat, seed + 31) < 0.012 + 0.10 * bad || since < 1.5 && GleanPage.Dice(beat, seed) < 0.4)
		{
			static const int wrong[] = { 48, 49, 63, 88, 72, 35, 37, 45 };
			c = wrong[int(GleanPage.Dice(beat, seed + 3) * 7.99)];
		}
		let pic = Pic(c), glow = Pic(c, true);
		if (!pic.IsValid() || !glow.IsValid()) return;
		double y = base + dy - 2.5 * k;			// nine dots high, two of them below the line
		x = cx + dx;
		bool loud = how == 1 || weight >= 3;
		Color ink = Color(int(120 + 135 * heat + (loud ? 60 * (1 - heat) : 0)), 255, int(150 + 105 * heat + (loud ? 40 * (1 - heat) : 0)));
		Put(p, glow, x, y, s * 1.12, 0.62 * seen_, 0, turn, false);
		Put(p, glow, x, y, s, (0.55 + 0.45 * heat) * seen_, Color(30, 200, 80), turn, true);
		Put(p, pic, x + 3.4, y + 2.4, s, 0.15 * seen_, Color(90, 255, 140), turn, true);			// once more, on the back of the glass
		if (bad > 0.06)
		{
			double apart = 0.6 + 3 * bad;
			Put(p, pic, x - apart, y, s, min(0.8, 0.3 + bad) * seen_, Color(255, 40, 60), turn, true);
			Put(p, pic, x + apart, y, s, min(0.8, 0.3 + bad) * seen_, Color(40, 120, 255), turn, true);
		}
		Put(p, pic, x, y, s, seen_, ink, turn, false);
	}

	// two bits on their way: out of the number they were, up to the edge of the bar, along it, and up to where they belong
	private ui static void Crawl(GleanPage p, int c, double f, Vector2 to, int seed)
	{
		double from = (seed / 23 + seed) % 3 ? p.wide - 72 : 62;
		for (int i = 0; i < 2; i++) for (int k = 0; k < 3; k++)
		{
			double g = clamp(f * 1.12 - i * 0.12 - k * 0.022, 0, 1);
			if (g <= 0) continue;
			double along = abs(to.x - from), up = max(1, 165 - to.y), way = g * (18 + along + up), x = from, y = 183;
			if (way < 18) y = 183 - way;
			else if ((way -= 18) < along)
			{
				x = from + (to.x > from ? way : -way);
				y = 165;
			}
			else
			{
				x = to.x;
				y = 165 - (way - along);
			}
			p.Plain(c >> (seed + i * 3) % 8 & 1 ? "GNBIT1" : "GNBIT0", x - 2, y - 3, 0.62, k ? 0.5 - 0.18 * k : 1, k ? Color(46, 170, 74) : Color(150, 255, 160));
		}
	}

	// It has turned you down. Arrows in its own hand, all over what you look through, that sink: a handful when it happens, some close and some
	// hardly there, and afterwards one or two now and then, for as long as you push against it
	const SLOW_SHOWS = 150;
	ui static void Sinks(DoomPlayer mo, double frac)
	{
		GleanPage p;
		p.Screen_(Level.isFrozen() ? gametic + frac : Level.maptime + frac);
		double now = Level.maptime + frac - mo.hopSlowTic;
		// (a net of five by three, and each somewhere in its own mesh: that way no two are on top of each other, and nothing lies on the crosshair)
		if (now >= 0 && now < SLOW_SHOWS + 60) for (int i = 0; i < 15; i++)
		{
			if (i == 7) continue;
			double x = p.wide * (i % 5 + 0.22 + 0.56 * GleanPage.Dice(i, 141)) / 5, y = 14 + 44 * (i / 5 + 0.75 * GleanPage.Dice(i, 142));
			One(p, now - 62 * GleanPage.Dice(i, 143), x, y, y + 34, i, 58);
		}
		double since = Level.maptime + frac - mo.hopSlowOne;
		if (since >= 0 && since < 110) for (int i = 0; i < 2; i++)
		{
			int d = mo.hopSlowOne % 997 + i * 31;
			double side = GleanPage.Dice(d, 144) * 0.32 + 0.05, y = 24 + 70 * GleanPage.Dice(d, 145);
			One(p, since - i * 17, p.wide * (i ? 1 - side : side), y, y + 34, d, 52, 0.75);
		}
	}
	// one of them, from the bits that it is made of to those that it falls apart into
	private ui static void One(GleanPage p, double since, double x, double from, double to, int seed, double lasts, double much = 1)
	{
		if (since < -LEAD || since > lasts + GONE) return;
		double k = 1.55 + 1.0 * GleanPage.Dice(seed, 146), seen = (0.30 + 0.62 * GleanPage.Dice(seed, 147)) * much;
		// it doesn't glide: it goes down in steps
		double f = clamp(since / lasts, 0, 1) * 4, s = f - int(f), step = (int(f) + s * s * s * (s * (s * 6 - 15) + 10)) / 4;
		Letter(p, 25, x - 3.5 * k, from + (to - from) * step, k, 0, 1.2, since, max(0, since - lasts), seed * 23, since < 5 ? 0.3 : 0.04, seen);
	}

	// bad: how broken everything is right now, 0 to 1
	ui void Draw(double frac, double bad)
	{
		GleanPage p;
		p.Screen_(Level.isFrozen() ? gametic + frac : Level.maptime + frac);
		int beat = int(p.time / 2), W = Screen.GetWidth(), H = Screen.GetHeight();
		// a strip of it slips to the side
		if (GleanPage.Dice(beat, 77) < 0.05 + 0.8 * bad)
		{
			int cut = int((BASE - high * GleanPage.Dice(beat, 5) - 4) * p.k), end = cut + int((3 + 9 * GleanPage.Dice(beat, 6)) * p.k);
			double by = (GleanPage.Dice(beat, 8) - 0.5) * (8 + 34 * bad) * p.k;
			Screen.SetClipRect(0, 0, W, cut);
			All(p, frac, bad);
			Screen.SetClipRect(0, cut, W, end - cut);
			p.ox = by;
			All(p, frac, bad + 0.2);
			p.ox = 0;
			Screen.SetClipRect(0, end, W, H - end);
			All(p, frac, bad);
			Screen.ClearClipRect();
		}
		else All(p, frac, bad);
	}

	private ui void All(GleanPage p, double frac, double bad)
	{
		double now = back > 0 ? max(0, tic - frac * back) : tic - 1 + frac, gone = leaves >= 0 ? max(0.01, now - leaves) : 0;
		if (laughs)
		{
			DrawHa(p, now, gone, bad);
			return;
		}
		double k = min(1, (p.wide - LEFT * 2) / max(1, wide));
		// whatever lands hard shakes all of it
		double hit = 0;
		for (int i = 0; i < words.Size(); i++) if (now >= at[i] && now < at[i] + 7) hit = max(hit, (1 - (now - at[i]) / 7) * (how[i] == 1 ? size[i] * 0.45 : weight[i] * 0.15));
		double left = LEFT + frandom[SayUi](-hit, hit), base = BASE + frandom[SayUi](-hit, hit);
		for (int i = 0; i < words.Size(); i++)
		{
			double z = Scale(size[i]) * k, lx = left + x[i] * k;
			for (int n = 0; n < int(words[i].Length()); n++)
			{
				int c = words[i].ByteAt(n);
				double since = now - Lands(i, n);
				if (since < -LEAD - TRIP) break;
				if (since < -LEAD)
				{
					if (gone <= 0) Crawl(p, c, (since + LEAD + TRIP) / TRIP, (lx + 2 * z, base + y[i] * k - 3 * z), i * 23 + n);
				}
				else Letter(p, c, lx, base + y[i] * k, z, how[i], weight[i], since, gone, i * 23 + n, bad);
				lx += (Dots(c) + 1) * z;
			}
		}
	}

	private ui void DrawHa(GleanPage p, double now, double gone, double bad)
	{
		for (int n = max(0, laughs - 6); n < laughs + 1; n++)
		{
			double since = now - HaAt(n), left = clamp((since - 20) / 8, 0, 1);
			if (since < -3 || left >= 1) continue;
			int beat = n % 7;
			double z = 1.5 + 0.22 * beat + (beat == 6 ? 1.0 : 0), at = LEFT + 4 + beat * 27 + GleanPage.Dice(n, 3) * 12, up = BASE - 8 - GleanPage.Dice(n, 4) * 34;
			for (int i = 0; i < 2; i++)
			{
				double hop = since > 0 ? abs(sin(since * 40)) * 4 * exp(-since * 0.12) : 0;
				Letter(p, i ? 65 : 72, at + i * 6 * z, up - hop, z, 1, 3 + beat * 0.6, since < 0 ? since * 2 : since, gone > 0 ? gone : left * 9, n * 5 + i, bad);
			}
		}
	}
}

extend class DoomPlayer
{
	// the script, in the order in which it is said
	enum ESay
	{
		SAY_Going, SAY_Little, SAY_Silly, SAY_Stood, SAY_Queued, SAY_GoOn, SAY_Doom, SAY_Halls,
		SAY_Game, SAY_StandUp, SAY_NotHim, SAY_You, SAY_First, SAY_Others, SAY_Show, SAY_Capable,
		SAY_Laugh, SAY_Played, SAY_Machines, SAY_Welcome, SAY_Respawn, SAY_NoHelp, SAY_Time, SAY_AllIGot,
		SAY_Ending, SAY_AllDay, SAY_OneMore, SAY_Quarter, SAY_Never, SAY_Coming, SAY_Nothing, SAY_ComeOut,
		SAY_Broken, SAY_TurnedOn, SAY_Coins, SAY_Collector, SAY_Dots, SAY_Playing, SAY_Where,
		SAY_Ha, SAY_Who, SAY_Stop, SAY_Slot, SAY_Dont, SAY_No, SAY_Over, SAY_ISaid,
		SAY_Wrong, SAY_Feel, SAY_Lost,
		// at each of the eight games, when you are good company: the order of the games
		SAY_Long,
		// ... and for every so many of the machines that you break
		SAY_Broke = SAY_Long + 8,
		SAY_BrokeAll = SAY_Broke + 11, SAY_Hello,
		// ... and when you come back
		SAY_YouHere, SAY_YouAgain, SAY_Cheating, SAY_Helping, SAY_Wait,
		SAY_All
	}
	GleanSay hopSaying, hopSaid;	// the one before is still falling
	int hopSayWhich;
	Array<int> hopSayNext;			// what it still wants to say, one after the other. Nobody hurries

	static String SayLine(int which)
	{
		static const String all[] = {
			"3/Where 2/do 2/you | 4nw3/think 3/you're 4nw4/going?",
			"3n/Little -4 5nw4/marine.",
			"2/I 3/think 2/it's 3/time | 2/you 5sw6/STOPPED | 3/playing 2/these | 4nw3/silly 4nw4/games.",
			"3/I 4/stood 2/in | 6sw5/EVERY -3 5sw3/TOWN.",
			"2h/They 4ht3/queued 2h/for 3ht3/me.",
			"5sw5/BAH, -4 2h/nobody | 2h/will 3h/miss 2h/it 3ht3/anyway...",
			"3/Then 3/came -11 | 6sw9/DOOM.",
			"2h/And 2h/my 3h/halls 2h/went -8 2ht4/quiet.",
			"3/A 4n/computer -4 | 6sw6/GAME.",
			"2/You 2/didn't 3/even 2/have 2/to | 5sw4/STAND 5sw5/UP 2/for 2/it.",
			"2/I'm 3/not 2/talking 2/to -4 3ht3/him.",
			"2/I'm 2/talking 2/to -9 6sw7/YOU.",
			"2/So 3/I 3/start 2/with | 2/the 5sw4/one 2/that 4sw4/ended 4sw5/us.",
			"3n/Then 5nw5/ALL 3/the 4nw4/others.",
			"3n/I'll 4nw3/show -3 5sw5/YOU",
			"3/what 5sw4/arcades 2/are | 3nt3/really 5nw6/CAPABLE 2/of",
			"HA",
			"5sw5/Games 3/were 4sw4/MEANT | 3/to 2/be 5sw6/PLAYED",
			"4sw4/ON 5sw7/ARCADE | 6sw9/MACHINES!",
			"4nt2/Welcome -3 5nw4/back.",
			"2/You 2/know 2/you 2/can | 2/keep 3/hitting 5sw5/RESPAWN | 3nw3/all 3nw3/you 3nw3/want.",
			"2/It's 4sw4/NOT 2/going 2/to 3/help 2/you.",
			"3h/I've 2h/got -3 4ht5/time.",
			"2h/It's 3ht3/all 2h/I've 2ht3/got.",
			"3/Same -3 4nw4/ending.",
			"2h/They 2h/used 2h/to 3h/do 2h/this 2h/for 3ht3/me. -8 | 2h/All 2h/day 3ht5/long.",
			"3n/One -3 4nw5/more?",
			"2h/That 2h/one 3h/still 2h/has | 2h/somebody's 3h/quarter 2h/in 2h/it.",
			"2h/He 4ht3/never 2h/came 2h/back 2h/for 2h/it.",
			"3h/You 2h/keep 3ht3/coming 3ht3/back.",
			"2/There's 4sw5/NOTHING 2/back 3/there.",
			"3n/Come 4nw3/out -3 2/and 4nw5/play.",
			"2/Don't 3/bother 3n/snooping 2/around. -8 | 2/There 2/is 5sw4/NOTHING 2/for 2/you 2/here. -12 | 3ht4/I'm 3ht4/sure.",
			"4/Who 3/turned 3/that 4w3/on?",
			"2/You 2/don't 3/have 3/any 4nw3/coins, | 3nt3/do 4nw4/you?",
			"5sw6/HEY, -3 3/that's 3/a | 3nw3/Collector's 5sw5/ITEM!",
			"3ht9/...",
			"2h/You're -3 3ht4/playing?",
			"3ht5/... -5 3h/Where 2h/did 3h/that | 2h/come 2ht3/from?",
			"5sw4/Ha.",
			"6sw8/WHO 2/is | 3w3/throwing 4sw5/those?",
			"6sw9/STOP.",
			"3w2/That 2w2/is 6sw9/MY 5sw7/SLOT.",
			"3ht4/Don't.",
			"5sw6/No.",
			"4sw5/Game 4sw6/over.",
			"3sw5/I 4sw6/SAID | 6sw9/GAME | 6sw9/OVER!",
			"3n/What's 5nw4/wrong?",
			"2/Don't 3/feel 2/like | 5nw5/respawning?",
			"3n/Already 4nw3/lost | 3n/your 5sw5/fight?",
			"2/They 2/always 2/ask 2/to 2/go 4nw3/HOME. -10 | 2h/I 2h/always 3h/drive 2h/them 4ht3/here.",
			"2/He 2/cleans 2/the 3/moon. -8 4ht4/Alone. -10 | 2h/Nobody 2h/ever 2h/says 3ht3/thank 3ht3/you.",
			"2/Don't 3/touch 2/the 4sw4/FENCE. -14 | 3h/... 2h/Everybody 3n/touches 2/the 3/fence.",
			"2/Full 3/every 4nw3/NIGHT, 2/back 2/then. -10 | 2h/Now 2h/it's 2h/just 3h/me 2h/and 2h/the 3ht3/grubs.",
			"2/You 3/missed 2/it. -8 2/You 4sw4/ALWAYS 2/miss 2/it. -10 | 2h/There 3h/is 2h/no 4ht3/exit.",
			"2/It 2/comes 3/back 2/every | 3/seventy-six 3/years. -10 | 3h/I 4ht3/counted. -8 2h/Nobody 2h/else 2h/did.",
			"3/Stubborn. -6 2/Walks 2/and 2/walks 2/and 2/gets 3nw3/nowhere. -10 | 3/I 5sw4/LIKE 2/him. -8 2n/He's 2n/a 2n/lot 2n/like 4nw3/you.",
			"2/Do 2/not 4sw4/FEED 2/him. -12 | 2h/They 2h/said 3h/that 2h/about 4ht3/me, 2h/too.",
			"2/That 2/one 2/was 3/somebody's | 5nw4/FAVORITE.",
			"2n/Do 2n/you 2n/do 2n/this 2n/in 2n/other 3nw3/people's | 5sw5/HOUSES?",
			"2/They 2/can't 3/shoot 4nw4/BACK, 2/you 2/know. -16 | 3ht4/Yet.",
			"4nt2/Twenty-five. -8 | 2h/I 3h/count 2h/them. -6 2h/It's 3h/all 2h/I 2h/do 2h/in 2h/here.",
			"2/You 2/are 2/running 3/out 2/of 3/bullets. -8 | 2/I'm 3/not 2/running 2/out 2/of 5sw5/MACHINES.",
			"3/Fine. -8 5sw5/FINE. -10 | 2n/Get 2n/it 2n/out 2n/of 2n/your 3nw3/system.",
			"2/Is 2/this 2/about 2/your | 4nw4/high 5nw5/SCORE?",
			"4sw5/ONE 5sw6/HUNDRED. -10 | 2h/I 2h/used 2h/to 2h/give 2h/a 3ht3/prize 2h/for 2h/that.",
			"2/I'm 2/starting 2/to 3/think -6 | 5sw5/YOU'RE 2/the 4nw4/glitch.",
			"2/Nobody 2/is 3/making 2/you 2/do 2/this. -10 | 2/I 2/would 4nw4/know.",
			"2h/It's 2h/getting 4ht3/dark 2h/in 2h/here.",
			"2/That 2/was 2/the 4sw4/LAST 2/one. -20 | 2h/I 3h/wrote 2h/a 3h/line 2h/for 2h/this. -14 | 2h/I 2h/never 2h/thought 2h/anybody 2h/would 3ht3/hear 2h/it.",
			"3ht6/So... -26 4ht5/hello.",
			"4sw8/You.",
			"5sw9/Again.",
			"3/You're 5sw7/CHEATING.",
			"3/Somebody 3/is | 5sw7/HELPING 3/you.",
			"3ht6/Wait." };
		return all[clamp(which, 0, SAY_All - 1)];
	}

	// He has one throat: he laughs, or he speaks. While he laughs no line begins (only the HA HA that belongs to it), and a laugh waits until
	// what he is saying is said
	Sound hopLaugh;
	double hopLaughLoud, hopLaughHigh;
	int hopLaughLong, hopLaughEnd;
	clearscope bool Laughing() const { return Level.maptime < hopLaughEnd; }
	void Laugh(Sound what, int tics, double loud = 1, double high = 1, bool ha = false)
	{
		hopLaugh = what;
		hopLaughLong = tics;
		hopLaughLoud = loud;
		hopLaughHigh = high;
		hopLaughHa = ha;
		LaughThink();
	}
	bool hopLaughHa;
	private void LaughThink()
	{
		if (!hopLaugh || Laughing()) return;
		if (hopSaying && !hopSaying.laughs)
		{
			if (hopSaying.leaves < 0 && hopSaying.tic < hopSaying.said + 34) return;
			hopSaying.Leave();
		}
		A_StartSound(hopLaugh, CHAN_AUTO, CHANF_UI, hopLaughLoud, ATTN_NONE, hopLaughHigh);
		hopLaughEnd = Level.maptime + hopLaughLong;
		hopLaugh = "";
		if (hopLaughHa) Say(SAY_Laugh, true);
	}
	void LaughClear()
	{
		hopLaugh = "";
		hopLaughEnd = 0;
	}

	void Say(int which, bool now = false)
	{
		if (which != SAY_Laugh && (Laughing() || hopLaugh))
		{
			hopSayNext.Push(which);			// not with his mouth full
			return;
		}
		if (!now && (hopSaying && !hopSaying.HasRead() || hopSayNext.Size()))
		{
			hopSayNext.Push(which);			// it finishes what it has to say
			return;
		}
		if (hopSaying)
		{
			hopSaying.Leave();
			hopSaid = hopSaying;
		}
		hopSaying = GleanSay.Make(SayLine(which));
		hopSayWhich = which;
	}

	void SayStop()
	{
		if (hopSaying) hopSaying.Leave();
		hopSayNext.Clear();
	}

	void SayClear()
	{
		hopSaying = hopSaid = null;
		hopSayNext.Clear();
		LaughClear();
		hopSayWhich = -1;
	}

	bool Saying(int which) { return hopSaying && hopSayWhich == which; }

	// It pushes its way in from outside, and what you look through gives a little: 0 to 1, for a moment (see SceneSick)
	double hopCrack;
	private void Crack(double hard)
	{
		if (hard <= 0) return;
		if (hard > 0.2 && hopCrack < 0.12) A_StartSound("glean/tearzap", CHAN_AUTO, CHANF_UI, 0.12 + hard * 0.4, ATTN_NONE, frandom[Say](1.5, 2.3));
		hopCrack = max(hopCrack, min(hard, 0.72));
	}

	private void SayThink()
	{
		if (hopSaid && hopSaid.Think(self)) hopSaid = null;
		if (hopSaying)
		{
			if (hopSaying.Think(self)) hopSaying = null;
			else Crack(hopSaying.cracks);
			if (random[Say](0, 44) == 0) Crack(frandom[Say](0.15, 0.42));
		}
		// it is always somewhere close in there, except where another light falls
		else if (InHall() && hopScene != SCENE_Draco && random[Say](0, 260) == 0) Crack(frandom[Say](0.06, 0.2));
		hopCrack *= 0.78;
		if (hopCrack < 0.02) hopCrack = 0;
		// it was so upset about its glass, and then it remembers
		if (hopBah && Saying(SAY_Collector) && hopSaying.HasRead())
		{
			hopBah = false;
			Say(SAY_GoOn, true);
		}
		LaughThink();
		if (hopSayNext.Size() && !Laughing() && !hopLaugh && (!hopSaying || hopSaying.HasRead()))
		{
			int next = hopSayNext[0];
			hopSayNext.Delete(0);
			Say(next, true);
		}
		switch (hopScene)
		{
		case SCENE_Rewind:
			// time takes back what it said, too
			if (hopSaying && hopSceneTic >= BACK_RISE - 16) hopSaying.leaves = -1;
			if (hopSaying && hopSceneTic >= BACK_RISE - 6 && hopSaying.back <= 0) hopSaying.back = 1;
			break;
		case SCENE_Second:
			if (hopSceneTic == 1) SayClear();
			break;
		}
	}

	// your own numbers, while it is using them
	clearscope bool SayTakes() const { return hopSaying && !hopSaying.laughs && hopSaying.leaves < 0 && hopSaying.back <= 0 && hopSaying.tic < hopSaying.said - 6; }

	ui static void SayDraw(DoomPlayer mo, double frac)
	{
		if (mo.hopSaid) mo.hopSaid.Draw(frac, mo.hopCrack);
		if (mo.hopSaying) mo.hopSaying.Draw(frac, mo.hopCrack);
	}
}
