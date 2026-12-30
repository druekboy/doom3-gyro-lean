// Gyro Lean: the machine speaks. It has no voice, only words, and it says them with your own glass: the numbers down there
// fall apart into noughts and ones, those crawl along the edge of the picture, and where they lock into each other they
// are letters. How big, how hard and how fast a word lands is how it is said.
//
// A line is written like this:  size, how, slash, the word.  | = the next row, -9 = a breath of so many tics.
// size 1 to 6; how: nothing = as it is, s = all of it at once, hard; h = it hurts; n = with a sneer

class GleanSay
{
	const LEAD = 7;					// tics that a letter is still bits
	const TRIP = 13;				// ... after they have come all the way along the edge
	const HOLD = 30;				// the line stays, once it is said
	const GONE = 15;
	const CELL = 17.;				// a letter, at size 1.0
	Array<String> words;
	Array<int> size, how, at;		// at: the tic of its first letter
	Array<double> x, y;				// its left edge, its base, from the middle
	double high, wide;
	int tic, said, leaves;			// leaves: since when it falls apart, -1 = it doesn't
	int laughs;						// instead of words, until it is stopped
	double back;					// it is sucked back in: how fast

	static double Scale(int size)
	{
		static const double all[] = { 0.42, 0.42, 0.56, 0.70, 0.88, 1.14, 1.55 };
		return all[clamp(size, 0, 6)];
	}

	static double, int Pace(int how, int size)		// tics for a letter, and after the word
	{
		if (how == 1) return 0, 7 + size;
		if (how == 2) return 1.5, 5;
		if (how == 3) return 1.7, 4;
		return 1.05, 4;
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
		int t = LEAD + TRIP, first = 0;
		double px = 0, row = 0, tall = 0, before = 0;
		Array<double> rowHigh;
		Array<int> rowOf;
		int r = 0;
		for (int i = 0; i <= parts.Size(); i++)
		{
			bool ends = i == parts.Size();
			String w = ends ? "|" : parts[i];
			if (w == "|")
			{
				for (int k = first; k < s.words.Size(); k++) s.x[k] -= px / 2;		// in the middle
				s.wide = max(s.wide, px);
				rowHigh.Push(tall);
				first = s.words.Size();
				px = tall = 0;
				r++;
				continue;
			}
			if (w.Left(1) == "-")
			{
				t += w.Mid(1).ToInt();
				continue;
			}
			int cut = w.IndexOf("/"), z = w.Left(1).ToInt();
			String h = w.Mid(1, cut - 1), word = w.Mid(cut + 1).MakeUpper();
			int how = h == "s" ? 1 : h == "h" ? 2 : h == "n" ? 3 : 0;
			double k = Scale(z), each;
			int after;
			[each, after] = Pace(how, z);
			if (px > 0) px += 6 + 4 * k;
			s.words.Push(word);
			s.size.Push(z);
			s.how.Push(how);
			s.at.Push(t);
			s.x.Push(px);
			s.y.Push(0);
			rowOf.Push(r);
			px += word.Length() * CELL * k + 2 * k;
			tall = max(tall, 18 * k);
			t += int(ceil(each * word.Length())) + after;
			int last = word.ByteAt(word.Length() - 1);
			t += last == 44 ? 6 : last == 46 || last == 33 ? 9 : last == 63 ? 11 : 0;
		}
		s.said = t;
		for (int i = 0; i < s.words.Size(); i++)
		{
			double down = 0;
			for (int k = 0; k <= rowOf[i]; k++) down += rowHigh[k] + (k ? 7 : 0);
			s.y[i] = down;
		}
		for (int k = 0; k < rowHigh.Size(); k++) s.high += rowHigh[k] + (k ? 7 : 0);
		return s;
	}

	// when letter k of word i is one
	clearscope double Lands(int i, int k) const
	{
		double each;
		int after;
		[each, after] = Pace(how[i], size[i]);
		return at[i] + each * k;
	}

	clearscope bool Over() const { return laughs ? leaves >= 0 : tic >= said; }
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
		if (back > 0)
		{
			int was = tic;
			tic = max(0, tic - int(back));
			back = min(5, back + 0.12);
			if (!laughs) for (int i = 0; i < words.Size(); i++) if (at[i] <= was && at[i] > tic) who.A_StartSound("glean/talk", CHAN_AUTO, CHANF_UI, 0.6, ATTN_NONE, 1.9);
			return tic <= 0;
		}
		tic++;
		if (leaves >= 0) return tic > leaves + GONE;
		if (laughs)
		{
			for (int n = max(0, laughs - 1); n < laughs + 2; n++) if (HaAt(n) == tic)
			{
				laughs = n + 1;
				who.A_StartSound(String.Format("glean/talkha%d", 1 + min(3, (n % 7) / 2)), CHAN_AUTO, CHANF_UI, 0.62, ATTN_NONE, 1.12 - 0.04 * (n % 7));
			}
			return false;
		}
		for (int i = 0; i < words.Size(); i++)
		{
			if (tic == at[i] - LEAD) who.A_StartSound("glean/talkbit", CHAN_AUTO, CHANF_UI, 0.4, ATTN_NONE, frandom[Say](0.8, 1.3));
			if (how[i] == 1)
			{
				if (tic != at[i]) continue;
				who.A_StartSound("glean/talkhit", CHAN_AUTO, CHANF_UI, 0.42 + 0.09 * size[i], ATTN_NONE, 1.5 - 0.13 * size[i]);
				continue;
			}
			for (int k = 0; k < int(words[i].Length()); k++) if (int(Lands(i, k)) == tic)
			{
				if (k % 2 == 0) who.A_StartSound("glean/talk", CHAN_AUTO, CHANF_UI, how[i] == 2 ? 0.45 : 0.65, ATTN_NONE, how[i] == 2 ? 0.92 - 0.02 * k : how[i] == 3 ? 1.15 + 0.12 * sin(k * 80) : 1.45 - 0.12 * size[i]);
				break;
			}
		}
		if (tic >= said + HOLD) Leave();
		return false;
	}

	// one letter, w wide: bits, then what they mean
	private ui static void Letter(GleanPage p, int c, double cx, double base, double k, int how, double since, double gone, int seed, Color tint)
	{
		double w = CELL * k, h = 18 * k;
		if (since < 0 || gone > 0)
		{
			// eight of them, the real ones: they come one after the other, flicker, and pull together
			double come = gone > 0 ? 1 : clamp((since + LEAD) / LEAD, 0, 1), pull = gone > 0 ? 0 : clamp((since + 2.2) / 2.2, 0, 1);
			for (int i = 0; i < 8; i++)
			{
				if (gone <= 0 && come * 11 < i + 1) break;
				int bit = c >> (7 - i) & 1, turn = int(p.time / 2);
				if (gone <= 0 && come < 0.6 && GleanPage.Dice(turn + i * 3, seed) > 0.6) bit = 1 - bit;
				double bs = max(0.62, 0.86 * k), bx = cx + (i % 2 ? 0.25 : -0.25) * w * (1 - pull) - 2.5 * bs, by = base - h + (i / 2 + 0.5) * h / 4 * (1 - pull) + h / 2 * pull - 3.5 * bs, seen = 1;
				if (gone > 0)
				{
					double d = max(0, gone - GleanPage.Dice(seed, i) * 4);
					bx += (GleanPage.Dice(seed, i + 9) - 0.5) * 3 * d;
					by += 0.32 * d * d - GleanPage.Dice(seed, i + 19) * 2 * d;
					seen = clamp(1 - d / 11, 0, 1);
				}
				p.Plain(bit ? "GNBIT1" : "GNBIT0", bx, by, bs, seen * (0.45 + 0.55 * come), gone > 0 ? tint : bit ? Color(120, 255, 130) : Color(46, 170, 74));
			}
			return;
		}
		double s = k, dx = 0, dy = 0;
		Color t = tint;
		if (how == 1)
		{
			// it comes at you, and the whole line feels it
			s *= since < 2 ? 1 + 0.9 * (1 - since / 2) ** 2 : 1 + 0.14 * exp(-(since - 2) * 0.35) * cos((since - 2) * 75);
			if (since < 2.5) t = Color(255, 255, 255);
		}
		else if (how == 2)
		{
			s *= since < 3 ? 0.8 + 0.2 * since / 3 : 1;
			dx = (GleanPage.Dice(int(p.time / 2), seed) - 0.5) * 0.9;
			dy = (GleanPage.Dice(int(p.time / 2), seed + 7) - 0.5) * 0.9 + min(1.6, since * 0.02);
		}
		else if (how == 3)
		{
			s *= since < 3 ? 1.35 - 0.35 * since / 3 : 1;
			dy = sin(p.time * 11 - seed * 47) * 1.6 * k;
		}
		else s *= since < 2.5 ? 1.45 - 0.45 * since / 2.5 : 1;
		if (since < 1) t = Color(200, 255, 205);
		p.Plain(String.Format("GNV%02X", c), cx + dx - 10.5 * s, base + dy - 9 * k - 12 * s, s, 1, t);
	}

	// two bits on their way: out of the number they were, to the edge of the glass, along it, and up to where they belong
	private ui static void Crawl(GleanPage p, int c, double f, Vector2 to, int seed)
	{
		bool right = (seed / 23 + seed) % 2;
		double edge = right ? p.wide - 4 : 4, from = right ? p.wide - 72 : 62;
		for (int i = 0; i < 2; i++) for (int k = 0; k < 3; k++)
		{
			double g = clamp(f * 1.12 - i * 0.12 - k * 0.022, 0, 1);
			if (g <= 0) continue;
			double all = abs(edge - from) + 178 + abs(to.x - edge), way = g * all, x, y;
			if (way < abs(edge - from)) { x = from + (right ? way : -way); y = 183; }
			else if ((way -= abs(edge - from)) < 178) { x = edge; y = 183 - way; }
			else
			{
				double h = (way - 178) / max(1, abs(to.x - edge));
				x = edge + (to.x - edge) * h;
				y = 5 + (to.y - 5) * h * h * h;
			}
			p.Plain(c >> (seed + i * 3) % 8 & 1 ? "GNBIT1" : "GNBIT0", x - 2, y - 3, 0.62, k ? 0.5 - 0.18 * k : 1, k ? Color(46, 170, 74) : Color(150, 255, 160));
		}
	}

	ui static Color Tint(int how, int size)
	{
		if (how == 1) return size >= 5 ? Color(255, 52, 34) : Color(255, 120, 44);
		if (how == 2) return Color(140, 176, 255);
		if (how == 3) return Color(190, 255, 60);
		return Color(196, 255, 214);
	}

	// cx, top: its middle and its upper edge
	ui void Draw(double cx, double top, double k, double frac, double most)
	{
		GleanPage p;
		double now = back > 0 ? max(0, tic - frac * back) : tic - 1 + frac;
		p.Screen_(Level.maptime + frac);
		if (Level.isFrozen()) p.time = gametic + frac;
		double gone = leaves >= 0 ? max(0.01, now - leaves) : 0;
		if (laughs)
		{
			DrawHa(p, cx, top, k, now, gone);
			return;
		}
		// whatever lands hard shakes all of it
		if (wide * k > most) k = most / wide;
		double hit = 0;
		for (int i = 0; i < words.Size(); i++) if (how[i] == 1 && now >= at[i] && now < at[i] + 7) hit = max(hit, (1 - (now - at[i]) / 7) * size[i] * 0.45);
		cx += frandom[SayUi](-hit, hit);
		top += frandom[SayUi](-hit, hit);
		for (int i = 0; i < words.Size(); i++)
		{
			double z = Scale(size[i]) * k;
			Color c = Tint(how[i], size[i]);
			for (int n = 0; n < int(words[i].Length()); n++)
			{
				double since = now - Lands(i, n);
				if (since < -LEAD - TRIP) break;
				if (since < -LEAD)
				{
					if (gone <= 0) Crawl(p, words[i].ByteAt(n), (since + LEAD + TRIP) / TRIP, (cx + x[i] * k + (n + 0.5) * CELL * z, top + y[i] * k - 9 * z), i * 23 + n);
					continue;
				}
				Letter(p, words[i].ByteAt(n), cx + x[i] * k + (n + 0.5) * CELL * z, top + y[i] * k, z, how[i], since, gone, i * 23 + n, c);
			}
		}
	}

	private ui void DrawHa(GleanPage p, double cx, double top, double k, double now, double gone)
	{
		for (int n = max(0, laughs - 6); n < laughs + 1; n++)
		{
			double since = now - HaAt(n), left = clamp((since - 20) / 8, 0, 1);
			if (since < -3 || left >= 1) continue;
			int beat = n % 7;
			double z = k * (0.95 + 0.12 * beat + (beat == 6 ? 0.5 : 0)), at = (beat - 3) * 34 * k + (GleanPage.Dice(n, 3) - 0.5) * 14, y = top + 26 * k + (GleanPage.Dice(n, 4) - 0.5) * 26 * k;
			for (int i = 0; i < 2; i++)
			{
				double hop = since > 0 ? abs(sin(since * 40)) * 4 * k * exp(-since * 0.12) : 0;
				Letter(p, i ? 65 : 72, cx + at + (i - 0.5) * CELL * z, y - hop, z, 1, since < 0 ? since * 2 : since, gone > 0 ? gone : left * 9, n * 5 + i, beat == 6 ? Color(255, 52, 34) : Color(255, 150, 40));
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
		SAY_Broken, SAY_TurnedOn, SAY_Fine, SAY_Everyone, SAY_Nine, SAY_Coins, SAY_Kind, SAY_Where,
		SAY_Ha, SAY_Who, SAY_Stop, SAY_Slot, SAY_Dont, SAY_No, SAY_Over, SAY_ISaid,
		SAY_All
	}
	GleanSay hopSaying, hopSaid;	// the one before is still falling
	int hopSayWhich;
	int hopSayQueue;				// the next one, plus one

	static String SayLine(int which)
	{
		static const String all[] = {
			"3/Where 2/do 2/you | 3n/think | 2/you're 4n/going?",
			"3n/Little -4 5n/marine.",
			"2/I 3/think 2/it's 3/time | 2/you 5s/stopped | 3/playing 2/these | 4n/silly 4n/games.",
			"3/I 4/stood 2/in | 6s/every 5s/town.",
			"2h/They 4h/queued 2h/for 3h/me.",
			"3h/Go 3h/on. -6 | 2h/Nobody 2h/will 3h/miss 2h/it.",
			"3/Then 3/came -9 | 6s/Doom.",
			"2h/And 2h/my 3h/halls 2h/went -8 2h/quiet.",
			"3/A 4n/computer -4 | 6s/game.",
			"2/You 2/didn't 3/even 2/have 2/to | 5s/stand 5s/up 2/for 2/it.",
			"2/I'm 3/not 2/talking 2/to 3h/him.",
			"2/I'm 2/talking 2/to -6 6s/you.",
			"2/So 3/I 3/start 2/with | 2/the 5s/one 2/that 4s/ended 4s/us.",
			"3n/Then 5n/all 3/the 4n/others.",
			"3n/I'll 4n/show 5s/you",
			"3/What 5s/arcades 2/are | 3n/really 5n/capable 2/of",
			"HA",
			"5s/Games 3/were 4s/meant | 3/to 2/be 4s/played",
			"4s/On 5s/arcade | 6s/machines!",
			"4n/Welcome 5n/back.",
			"2/You 2/know 2/you 2/can | 2/keep 3/hitting 5s/respawn | 3n/all 3n/you 3n/want.",
			"2/It's 4s/not 2/going 2/to 3/help 2/you.",
			"3h/I've 2h/got 4h/time.",
			"2h/It's 3h/all 2h/I've 2h/got.",
			"3/Same 4n/ending.",
			"2h/They 2h/used 2h/to 3h/do 2h/this 2h/for 3h/me. -8 | 2h/All 2h/day 3h/long.",
			"3n/One 4n/more?",
			"2h/That 2h/one 3h/still 2h/has | 2h/somebody's 3h/quarter 2h/in 2h/it.",
			"2h/He 4h/never 2h/came 2h/back 2h/for 2h/it.",
			"3h/You 2h/keep 3h/coming 3h/back.",
			"2/There's 4s/nothing 2/back 3/there.",
			"3n/Come 4n/out 2/and 4n/play.",
			"3/That 2/one 2/is 6s/broken.",
			"4/Who 3/turned 3/that 4/on?",
			"4s/Fine.",
			"2/I'll 2/give 3/you | 2/what 2/I 3/gave 4n/everyone.",
			"6s/Nine 5s/seconds.",
			"3n/No 4n/coins?",
			"2/Your 3/kind | 4s/never 2/needed 3n/any.",
			"3h/... -5 3h/Where 2h/did 3h/that | 2h/come 2h/from?",
			"5s/Ha.",
			"6s/Who 2/is | 3/throwing 4/those?",
			"6s/Stop.",
			"3/That 2/is 6s/my 4s/slot.",
			"3h/Don't.",
			"5s/No.",
			"4s/Game 4s/over.",
			"3s/I 4s/said | 6s/game | 6s/over!" };
		return all[clamp(which, 0, SAY_All - 1)];
	}

	void Say(int which, bool now = false)
	{
		if (!now && hopSaying && !hopSaying.Over())
		{
			hopSayQueue = which + 1;		// it finishes what it has to say
			return;
		}
		if (hopSaying)
		{
			hopSaying.Leave();
			hopSaid = hopSaying;
		}
		hopSaying = GleanSay.Make(SayLine(which));
		hopSayWhich = which;
		hopSayQueue = 0;
	}

	void SayStop()
	{
		if (hopSaying) hopSaying.Leave();
		hopSayQueue = 0;
	}

	void SayClear()
	{
		hopSaying = hopSaid = null;
		hopSayQueue = 0;
		hopSayWhich = -1;
	}

	bool Saying(int which) { return hopSaying && hopSayWhich == which; }

	private void SayThink()
	{
		if (hopSaid && hopSaid.Think(self)) hopSaid = null;
		if (hopSaying && hopSaying.Think(self)) hopSaying = null;
		if (hopSayQueue > 0 && (!hopSaying || hopSaying.tic > hopSaying.said + 8)) Say(hopSayQueue - 1, true);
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
		double wide = Screen.GetWidth() * 200. / Screen.GetHeight(), cx = wide / 2, top = 15, k = 0.86, most = wide - 20;
		if (mo.hopScene == SCENE_Draco && mo.hopStage >= STAGE_Sheet)
		{
			// not over the other one's question
			top = 100;
			k = 0.76;
		}
		if (mo.hopSaid) mo.hopSaid.Draw(cx, top, k, frac, most);
		if (mo.hopSaying) mo.hopSaying.Draw(cx, top, k, frac, most);
	}
}
