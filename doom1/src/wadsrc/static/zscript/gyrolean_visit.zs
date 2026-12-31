// Doom Zoom: what they do when you are dead. You were the only thing in here they had to do. So they walk about, stand, look at nothing, and now
// and then at you. Those who have been people once remember something: after a while one of them stops at a machine, and plays. The others who
// have been people stand in line. Nobody says a word. As soon as you want to go on they stop, all of them, and turn round.

class GleanVisitor : Thinker
{
	Actor who;
	WhCab cab;
	int place;						// 0 plays, 1 is next
	int since, tired, looks, pressed;
	int bored;						// so long until it notices the machines. -1: never
	int walks, rests;
	double fast, aside, way, gaze;
	bool there, isBig;

	static GleanVisitor Begin(Actor a)
	{
		let v = new("GleanVisitor");
		v.who = a;
		v.isBig = a.height > 90;
		v.fast = v.isBig ? 2.2 : frandom[Visit](1.1, 1.9);
		v.aside = frandom[Visit](-7, 7);
		v.bored = a is "Zombieman" || a is "ShotgunGuy" || a is "ChaingunGuy" || a is "WolfensteinSS" ? random[Visit](170, 400) : -1;
		// first it only stops. Where did you go?
		v.rests = random[Visit](20, 90);
		v.gaze = random[Visit](0, 2) ? a.angle + frandom[Visit](-50, 50) : -1;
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

	// A few steps, that way, for no reason. Then it stands there, for no reason
	private void Wander(DoomPlayer mo, double to)
	{
		if (who.bFloat || who.bNoGravity) who.SetZ(who.pos.z + clamp(who.floorz + 30 + 9 * sin(since * 4 + aside * 40) - who.pos.z, -1.5, 1.5));
		if (rests > 0)
		{
			rests--;
			// (it looks at something else in between, and sometimes at you)
			if (random[Visit](0, 80) == 0) gaze = random[Visit](0, 2) ? who.angle + frandom[Visit](-100, 100) : -1;
			Turn(gaze == -1 ? to : gaze, 4);
			if (rests > 0) return;
			walks = random[Visit](50, 190);
			way = who.angle + frandom[Visit](-130, 130);
			// not out of the hall, and not over you
			if (who.pos.x < 2330 || who.pos.x > 3300 || abs(who.pos.y) > 400) way = who.AngleTo(mo.hopHall.desk) + frandom[Visit](-60, 60);
			else if (who.Distance2D(mo) > 480 && random[Visit](0, 1)) way = to + frandom[Visit](-45, 45);		// (they don't get lost, either)
			if (who.Distance2D(mo) < 150 && abs(Actor.deltaangle(way, to)) < 70) way = to + 180 + frandom[Visit](-60, 60);
			return;
		}
		way += 0.9 * sin(since * 2.3 + aside * 60);
		Turn(way, 5);
		if (--walks < 0 || who.Distance2D(mo) < 90 && abs(Actor.deltaangle(way, to)) < 60 || !who.TryMove(who.pos.xy + Actor.AngleToVector(who.angle, fast), 0))
		{
			rests = random[Visit](40, 170);
			gaze = random[Visit](0, 9) < 4 ? -1 : who.angle + frandom[Visit](-90, 90);
			return;
		}
		if (isBig && since % 26 == 0) who.A_StartSound("cyber/hoof", CHAN_BODY, CHANF_DEFAULT, 0.35, 0.8);
	}

	override void Tick()
	{
		if (Level.isFrozen()) return;
		let mo = DoomPlayer(players[consoleplayer].mo);
		if (!who || who.health <= 0 || !mo || !mo.hopHall) { Destroy(); return; }
		since++;
		double to = who.AngleTo(mo);
		let skin = ArcadeSkin.Get(who, false);
		if (skin) skin.turned = abs(Actor.deltaangle(who.angle, to)) > 96;
		if (skin) skin.stands = cab ? there : rests > 0;
		// you are back
		if (mo.hopTurnTic > 0)
		{
			Turn(to, 26);
			who.vel.xy = (0, 0);
			return;
		}
		if (!cab)
		{
			Wander(mo, to);
			// oh
			if (bored > 0 && --bored == 0 && !mo.VisitGo(self)) bored = 60;
			return;
		}
		double step = 50;
		Vector2 goal = cab.pos.xy + Actor.AngleToVector(cab.angle, 24 + who.radius + step * place) + Actor.AngleToVector(cab.angle + 90, aside * (place ? 1 : 0.3)), off = goal - who.pos.xy;
		double d = off.Length();
		if (d > fast + 1)
		{
			there = false;
			who.SetOrigin((who.pos.xy + off / d * min(fast, d * 0.2 + 0.4), who.pos.z), true);
			Turn(atan2(off.y, off.x), 9);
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
		if (place > 0) return;
		if (--pressed <= 0)
		{
			pressed = random[Visit](6, 34);
			static const Sound does[] = { "glean/cabbutton", "glean/cabbutton", "glean/cabstick", "glean/gshot", "glean/gshot", "glean/starlight" };
			int n = random[Visit](0, 40) == 0 ? 5 : random[Visit](0, 4);
			who.A_StartSound(does[n], CHAN_AUTO, CHANF_DEFAULT, n > 2 ? 0.30 : 0.4, 0.7, frandom[Visit](0.9, 1.15));
			if ((n == 5 || random[Visit](0, 5) == 0)) who.vel.z = n == 5 ? 3.6 : 1.8;			// yes!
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

	clearscope bool Visited() const { return hopVisited.Size() > 0; }

	private int VisitLine(WhCab c, GleanVisitor but = null)
	{
		int n = 0;
		for (int i = 0; i < hopVisits.Size(); i++) if (hopVisits[i] && hopVisits[i] != but && hopVisits[i].cab == c) n++;
		return n;
	}

	// where you can see them from where you lie
	private void VisitRooms(int many)
	{
		for (int k = 0; k < many; k++)
		{
			WhCab best;
			double least = 1e9;
			for (int i = 0; i < hopHall.front.Size(); i++)
			{
				let c = hopHall.front[i];
				if (!c || c.broken || c.pitch != 0 || c.pos.z > 1 || hopVisited.Find(c) != hopVisited.Size()) continue;
				bool tooNear = false;
				for (int j = 0; j < hopVisited.Size(); j++) if (hopVisited[j].Distance2D(c) < 74) tooNear = true;
				if (tooNear) continue;
				double d = Distance2D(c), off = abs(deltaangle(angle, AngleTo(c))), faces = abs(deltaangle(c.angle, c.AngleTo(self)));
				if (d < 100 || d > 1100 || faces > 70) continue;
				// (on your screen, if there is one, and not behind the desk)
				double score = abs(d - 330) + faces + (off > player.FOV * 0.42 ? 900 + off * 5 : off * 2);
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

	bool VisitGo(GleanVisitor v)
	{
		int people = 1;
		for (int i = 0; i < hopVisits.Size(); i++) if (hopVisits[i] && hopVisits[i].cab) people++;
		if (hopVisited.Size() < (people + 2) / 2) VisitRooms(1);
		WhCab best;
		double least = 1e9;
		for (int i = 0; i < hopVisited.Size(); i++)
		{
			double score = v.who.Distance2D(hopVisited[i]) + VisitLine(hopVisited[i]) * 400;
			if (score >= least) continue;
			least = score;
			best = hopVisited[i];
		}
		if (best) v.To(best, VisitLine(best));
		return best != null;
	}

	// it goes to the end of the shortest line there is
	void VisitNext(GleanVisitor v)
	{
		WhCab was = v.cab, best = v.cab;
		int least = VisitLine(v.cab, v);
		for (int i = 0; i < hopVisited.Size(); i++)
		{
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
			player.attacker = null;			// (you lie still, and you see what you see)
		}
		if (!hopHall || hopScene != SCENE_Swarm && hopScene != SCENE_Again || t < VISIT_FROM) return;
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
		if ((t - VISIT_FROM) % 7) return;
		// one after the other they give up
		let it = ThinkerIterator.Create("GleanSwarmed", STAT_INVENTORY);
		Inventory m;
		while (m = Inventory(it.Next())) if (m.owner && m.owner.health > 0)
		{
			bool has = false;
			for (int i = 0; i < hopVisits.Size(); i++) if (hopVisits[i] && hopVisits[i].who == m.owner) has = true;
			if (has) continue;
			hopVisits.Push(GleanVisitor.Begin(m.owner));
			break;
		}
		if (Visited() && hopHall.litAt < 168) hopHall.Bright(hopHall.litAt + 1);			// it gets brighter in here
	}

	// "use" brings you back. But first they have to see it. true = not yet
	private bool VisitHolds()
	{
		if (hopVisits.Size() == 0 || !InHall()) return false;
		if (hopTurnTic == 0 && player.cmd.buttons & BT_USE) hopTurnTic = 1;
		return hopTurnTic < TURN_LONG;
	}
}
