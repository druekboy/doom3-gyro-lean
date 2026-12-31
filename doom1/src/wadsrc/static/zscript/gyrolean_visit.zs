// Doom Zoom: what they do when you are dead. You were the only thing in here they had to do. So they stand about for a moment, and then one of
// them notices the machines. They walk over, they play, and whoever has no machine stands in line behind somebody who has. Nobody says a word.
// It is the way it must have been in here once. As soon as you want to go on they stop, all of them, and turn round.

class GleanVisitor : Thinker
{
	Actor who;
	WhCab cab;
	int place;						// 0 plays, 1 is next
	int since, tired, looks, pressed;
	double fast, aside, tall, wide;
	bool there, isBig;

	static GleanVisitor Begin(Actor a, WhCab c, int n)
	{
		let v = new("GleanVisitor");
		v.who = a;
		v.fast = a.height > 90 ? 3.4 : frandom[Visit](1.9, 2.9);
		v.isBig = a.height > 90;
		v.aside = frandom[Visit](-7, 7);
		v.tall = a.scale.y;
		v.wide = a.scale.x;
		v.To(c, n);
		a.target = null;
		a.bFrightened = a.bSkullFly = false;
		a.bThruActors = true;
		a.SetState(a.SpawnState);
		a.tics = -1;				// (nothing in it decides any more)
		a.vel.xy = (0, 0);
		return v;
	}
	void To(WhCab c, int n)
	{
		cab = c;
		place = n;
		since = 0;
		there = false;
		tired = random[Visit](300, 620);
		looks = random[Visit](50, 200);
		pressed = random[Visit](10, 40);
	}

	private void Turn(double want, double most)
	{
		who.A_SetAngle(who.angle + clamp(Actor.deltaangle(who.angle, want), -most, most), SPF_INTERPOLATE);
	}

	override void Tick()
	{
		if (Level.isFrozen()) return;
		let mo = DoomPlayer(players[consoleplayer].mo);
		if (!who || who.health <= 0 || !cab || !mo) { Destroy(); return; }
		since++;
		double to = who.AngleTo(mo);
		let skin = ArcadeSkin.Get(who, false);
		if (skin) skin.turned = abs(Actor.deltaangle(who.angle, to)) > 96;
		// you are back
		if (mo.hopTurnTic > 0)
		{
			Turn(to, 26);
			who.vel.xy = (0, 0);
			return;
		}
		double step = isBig ? 96 : 50;
		Vector2 goal = cab.pos.xy + Actor.AngleToVector(cab.angle, 24 + who.radius + step * place) + Actor.AngleToVector(cab.angle + 90, aside * (place ? 1 : 0.3)), off = goal - who.pos.xy;
		double d = off.Length();
		if (who.bFloat || who.bNoGravity) who.SetZ(who.pos.z + clamp(cab.pos.z + 26 + 5 * sin(since * 6 + aside * 40) - who.pos.z, -2, 2));
		if (d > fast + 1)
		{
			there = false;
			who.SetOrigin((who.pos.xy + off / d * min(fast, d * 0.2 + 0.4), who.pos.z), true);
			Turn(atan2(off.y, off.x), 9);
			if (!who.bFloat && since % 9 == 0 && who.pos.z <= who.floorz + 0.1) who.vel.z = isBig ? 0.8 : 1.4;			// (they have short legs)
			if (isBig && since % 22 == 0) who.A_StartSound("cyber/hoof", CHAN_BODY, CHANF_DEFAULT, 0.4, 0.8);
			return;
		}
		if (!there)
		{
			there = true;
			since = 0;
			if (place == 0 && cab.glass != WhCab.GLASS_Play)
			{
				cab.Show(WhCab.GLASS_Play);
				cab.pressed = 0;
				cab.A_StartSound("glean/coinin", CHAN_AUTO, CHANF_DEFAULT, 0.35, 0.6, 1.1);
				cab.A_StartSound("glean/gstart", CHAN_AUTO, CHANF_DEFAULT, 0.45, 0.6, frandom[Visit](0.9, 1.1));
			}
		}
		// now and then one of them looks round. There you lie. Then it goes on
		if (--looks < 0)
		{
			Turn(to, 7);
			if (looks < -44) looks = random[Visit](140, 420);
		}
		else Turn(cab.angle + 180 + (place ? 14 * sin(since * 3 + aside * 50) : 0), 8);		// (whoever waits looks past the one before him)
		// he is too tall for it, and he wants to see, too
		if (isBig)
		{
			double low = place == 0 ? 0.76 : 1;
			who.scale = (who.scale.x + (wide * (place == 0 ? 1.05 : 1) - who.scale.x) * 0.06, who.scale.y + (tall * low - who.scale.y) * 0.06);
		}
		if (place > 0) return;
		if (--pressed <= 0)
		{
			pressed = random[Visit](6, 34);
			static const Sound does[] = { "glean/cabbutton", "glean/cabbutton", "glean/cabstick", "glean/gshot", "glean/gshot", "glean/starlight" };
			int n = random[Visit](0, 40) == 0 ? 5 : random[Visit](0, 4);
			who.A_StartSound(does[n], CHAN_AUTO, CHANF_DEFAULT, n > 2 ? 0.30 : 0.4, 0.7, frandom[Visit](0.9, 1.15));
			if (!isBig && !who.bFloat && (n == 5 || random[Visit](0, 5) == 0)) who.vel.z = n == 5 ? 3.6 : 1.8;			// yes!
		}
		if (since < tired) return;
		// lost. The next one, please
		cab.A_StartSound("glean/gover", CHAN_AUTO, CHANF_DEFAULT, 0.4, 0.6);
		mo.VisitNext(self);
	}
}

extend class DoomPlayer
{
	const VISIT_FROM = 64;			// so long after you have fallen
	const TURN_LONG = 17;			// and so long do you see their faces before you are back
	Array<GleanVisitor> hopVisits;
	Array<WhCab> hopVisited;
	int hopTurnTic;
	double hopEyes;					// how much of what you see is left, 1 = all of it

	clearscope bool Visited() const { return hopVisited.Size() > 0; }

	private int VisitLine(WhCab c, GleanVisitor but = null)
	{
		int n = 0;
		for (int i = 0; i < hopVisits.Size(); i++) if (hopVisits[i] && hopVisits[i] != but && hopVisits[i].cab == c) n++;
		return n;
	}

	// the biggest of them has one to himself. Nobody stands behind that
	private bool VisitHis(WhCab c)
	{
		for (int i = 0; i < hopVisits.Size(); i++) if (hopVisits[i] && hopVisits[i].isBig && hopVisits[i].cab == c) return true;
		return false;
	}

	// where you can see them from where you lie
	private void VisitRooms(int many)
	{
		double look = player.attacker && player.attacker != self ? AngleTo(player.attacker) : angle;
		for (int k = 0; k < many; k++)
		{
			if (hopVisited.Size()) look = AngleTo(hopVisited[0]);
			WhCab best;
			double least = 1e9;
			for (int i = 0; i < hopHall.front.Size(); i++)
			{
				let c = hopHall.front[i];
				if (!c || c.broken || c.pitch != 0 || c.pos.z > 1 || hopVisited.Find(c) != hopVisited.Size()) continue;
				bool tooNear = false;
				for (int j = 0; j < hopVisited.Size(); j++) if (hopVisited[j].Distance2D(c) < 74) tooNear = true;
				if (tooNear) continue;
				double d = Distance2D(c), off = abs(deltaangle(look, AngleTo(c))), faces = abs(deltaangle(c.angle, c.AngleTo(self)));
				if (d < 100 || d > 1100 || faces > 70) continue;
				// (the first one may be anywhere, the rest are where he is. And nobody hides behind the desk)
				double score = abs(d - 270) + off * (hopVisited.Size() ? 7 : 2.5) + faces;
				if (hopHall.desk && Distance2D(hopHall.desk) < d + 60 && abs(deltaangle(AngleTo(c), AngleTo(hopHall.desk))) < atan2(120, max(1, Distance2D(hopHall.desk)))) score += 900;
				if (score < least)
				{
					least = score;
					best = c;
				}
			}
			if (!best) return;
			hopVisited.Push(best);
		}
	}

	private void VisitGo(Actor a)
	{
		WhCab best;
		double least = 1e9;
		bool big = a.height > 90;
		for (int i = 0; i < hopVisited.Size(); i++)
		{
			int line = VisitLine(hopVisited[i]);
			double score = a.Distance2D(hopVisited[i]) + line * (big ? 1200 : 190) + (big && i ? 5000 : 0) + (VisitHis(hopVisited[i]) ? 9000 : 0);
			if (score >= least) continue;
			least = score;
			best = hopVisited[i];
		}
		if (best) hopVisits.Push(GleanVisitor.Begin(a, best, VisitLine(best)));
	}

	// it goes to the end of the shortest line there is
	void VisitNext(GleanVisitor v)
	{
		WhCab was = v.cab, best = v.cab;
		int least = VisitLine(v.cab, v);
		for (int i = 0; i < hopVisited.Size(); i++)
		{
			if (v.isBig || VisitHis(hopVisited[i])) continue;			// (he stays. Who would tell him?)
			int n = VisitLine(hopVisited[i], v);
			if (n >= least && !(n == least && random[Visit](0, 1))) continue;
			least = n;
			best = hopVisited[i];
		}
		for (int i = 0; i < hopVisits.Size(); i++) if (hopVisits[i] && hopVisits[i] != v && hopVisits[i].cab == was) hopVisits[i].place = max(0, hopVisits[i].place - 1);
		v.To(best, VisitLine(best, v));
	}

	private void VisitThink(int t)
	{
		if (t == 0)
		{
			hopVisits.Clear();
			hopVisited.Clear();
			hopTurnTic = 0;
			hopEyes = 1;
		}
		if (!hopHall || hopScene != SCENE_Swarm && hopScene != SCENE_Again || t < VISIT_FROM) return;
		VisitEyes();
		if (hopTurnTic > 0)
		{
			if (++hopTurnTic == 3)
			{
				for (int i = 0; i < hopVisited.Size(); i++) if (hopVisited[i]) hopVisited[i].Show(WhCab.GLASS_Hall);
				hopHall.Bright(64);
				A_StartSound("glean/screensoff", CHAN_AUTO, CHANF_DEFAULT, 0.8, ATTN_NONE);
			}
			return;
		}
		for (int i = 0; i < 8; i++)
		{
			if (!hopShows[i]) hopShows[i] = GleanGame.Show(i);
			hopShows[i].Alone();
		}
		if ((t - VISIT_FROM) % 12) return;
		// one after the other: somebody has to be the first
		Array<Actor> free;
		let it = ThinkerIterator.Create("GleanSwarmed", STAT_INVENTORY);
		Inventory m;
		int all = 0;
		while (m = Inventory(it.Next())) if (m.owner && m.owner.health > 0)
		{
			all++;
			bool has = false;
			for (int i = 0; i < hopVisits.Size(); i++) if (hopVisits[i] && hopVisits[i].who == m.owner) has = true;
			if (!has) free.Push(m.owner);
		}
		int rooms = clamp((all + 2) / 2, 1, 9);
		if (hopVisited.Size() < rooms) VisitRooms(rooms - hopVisited.Size());
		if (hopVisited.Size() == 0) return;
		if (hopBig && free.Find(hopBig) != free.Size()) VisitGo(hopBig);
		else if (free.Size()) VisitGo(free[random[Visit](0, free.Size() - 1)]);
		else if (hopHall.litAt < 168) hopHall.Bright(hopHall.litAt + 2);			// it gets brighter in here
	}

	// your head has fallen to the side, and what you see gets narrower: it is the last thing you still care to look at
	private void VisitEyes()
	{
		Vector2 mid = (0, 0);
		int n = 0;
		for (int i = 0; i < hopVisits.Size(); i++) if (hopVisits[i] && hopVisits[i].who)
		{
			mid += hopVisits[i].who.pos.xy * 0.5 + hopVisits[i].cab.pos.xy * 0.5 - pos.xy;
			n++;
		}
		if (n == 0) return;
		mid /= n;
		player.attacker = null;
		double far = max(60, mid.Length()), wide = 0;
		double way = VectorAngle(mid.x, mid.y);
		for (int i = 0; i < hopVisits.Size(); i++) if (hopVisits[i] && hopVisits[i].who) wide = max(wide, min(38, abs(deltaangle(way, AngleTo(hopVisits[i].who))) + 7));
		A_SetAngle(angle + clamp(deltaangle(angle, way) * 0.03, -1.2, 1.2), SPF_INTERPOLATE);
		double want = clamp(tan(wide) / tan(player.DesiredFOV / 2), 0.22, 1);
		hopEyes += clamp((want - hopEyes) * 0.012, -0.0045, 0.01);
		player.FOV = 2 * atan(tan(player.DesiredFOV / 2) * hopEyes);
	}

	// "use" brings you back. But first they have to see it. true = not yet
	private bool VisitHolds()
	{
		if (!Visited() || !InHall()) return false;
		if (hopTurnTic == 0 && player.cmd.buttons & BT_USE) hopTurnTic = 1;
		return hopTurnTic < TURN_LONG;
	}
}
