// Gyro Lean: it bursts out of you, and time stands still. Then all of it runs backwards: the way that you came, through the
// warehouse, out of the hole and through the level, faster and faster, to where you stood when it all began. The arcade
// goes out of the world and into you. Two levels, so there are two parts of it.

extend class DoomPlayer
{
	const BACK_RISE = 58;			// time stands still
	const BACK_LONG = 150;			// the way back through the warehouse
	const BACK_OUT = 120;			// ... and through the level
	const BACK_WAIT = 12;
	const PATH_EVERY = 4;
	Array<double> hopWayX, hopWayY, hopWayZ, hopWayA;	// where you have been
	int hopWayTics;					// for how long
	Array<double> hopFirstX, hopFirstY, hopFirstZ, hopFirstA;	// ... and in the level before this one
	int hopFirstTics;
	bool hopBackOut;				// this is the second part

	private void WayKeep()
	{
		hopFirstX.Copy(hopWayX);
		hopFirstY.Copy(hopWayY);
		hopFirstZ.Copy(hopWayZ);
		hopFirstA.Copy(hopWayA);
		hopFirstTics = hopWayTics;
	}

	// the first run is written down
	private void WayMark()
	{
		if (!Plain() || hopScene == SCENE_Rewind || health <= 0) return;
		if (hopWayTics++ % PATH_EVERY) return;
		int n = hopWayX.Size();
		if (n > 0 && hopWayTics > 8 && abs(hopWayX[n - 1] - pos.x) < 0.5 && abs(hopWayY[n - 1] - pos.y) < 0.5 && abs(deltaangle(hopWayA[n - 1], angle)) < 1) return;		// standing around is not worth it
		hopWayX.Push(pos.x);
		hopWayY.Push(pos.y);
		hopWayZ.Push(pos.z);
		hopWayA.Push(angle);
	}

	void WayClear()
	{
		hopWayX.Clear();
		hopWayY.Clear();
		hopWayZ.Clear();
		hopWayA.Clear();
		hopWayTics = 0;
	}

	// 0 = you are at the end of it, 1 = at the beginning. It begins slowly, and it ends slowly, but not where they meet
	clearscope double BackDone(double frac) const
	{
		double k = clamp((hopSceneTic + frac - BACK_RISE) / (hopBackOut ? BACK_OUT : BACK_LONG), 0, 1);
		return hopBackOut ? 1 - (1 - k) ** 2.4 : k ** 2.6;
	}

	// how hard it pulls
	clearscope double BackForce(double frac) const
	{
		if (hopScene != SCENE_Rewind) return 0;
		double t = hopSceneTic + frac - BACK_RISE;
		if (hopBackOut) return 0.06 + 0.94 * (1 - clamp(t / BACK_OUT, 0, 1)) ** 0.8;
		if (t < -14) return 0;
		if (t < 0) return 0.12 * (t + 14) / 14;
		return 0.12 + 0.88 * clamp(t / BACK_LONG, 0, 1) ** 1.2;
	}

	clearscope double BackLight(double frac) const
	{
		double t = hopSceneTic + frac;
		if (hopScene == SCENE_Draco) return hopFlash * hopFlash;
		if (hopScene == SCENE_Rewind)
		{
			if (hopBackOut) return t < BACK_RISE + 14 ? 1 - (t - BACK_RISE) / 14 : t > BACK_RISE + BACK_OUT - 8 ? min(1, (t - BACK_RISE - BACK_OUT + 8) / 10) : 0;
			return t < 26 ? (1 - max(0, t - 4) / 22) ** 1.4 : t > BACK_RISE + BACK_LONG - 14 ? min(1, (t - BACK_RISE - BACK_LONG + 14) / 13) : 0;
		}
		if (hopScene == SCENE_Second) return t < 46 ? (1 - max(0, t - 4) / 42) ** 1.6 : 0;
		return 0;
	}

	private void RewindBegin(bool out_)
	{
		SceneSet(SCENE_Rewind);
		hopBackOut = out_;
		TapeClear();
		hopTaped = hopTapeChips = true;
		hopTapeGain = 0.3;
		hopTapeRate = 0;
		hopTapeSpeed = 1.2;
		hopHeavy = 1;
		hopPower = 6;
		hopArcadeLeft = 1 << 20;
		hopLeakGo = 0;
		hopArcade = true;
		hopArcadeTic = Level.maptime - 100;
		player.damagecount = player.bonuscount = 0;
		vel = (0, 0, 0);
		A_SetBlend(0xffffff, 0, 1);
	}

	private void RewindStart()
	{
		hopLeak = 60;
		hopFlash = 0;
		A_StopSound(CHAN_6);
		RewindBegin(false);
		RewindHold();
		hopDoomed = false;
		A_StopSound(CHAN_7);
		if (hopWayX.Size() < 2) WayMark();
		A_QuakeEx(9, 9, 9, 30, 0, 64, "", QF_SCALEDOWN);
		A_StartSound("glean/ult6", CHAN_AUTO, CHANF_DEFAULT, 0.9, ATTN_NONE);
		A_StartSound("glean/blast", CHAN_AUTO, CHANF_DEFAULT, 0.6, ATTN_NONE, 1.3);
	}

	// out of the hole, and through the level
	void RewindOut(GleanTearHandler from)
	{
		hopWayX.Move(from.wayX);
		hopWayY.Move(from.wayY);
		hopWayZ.Move(from.wayZ);
		hopWayA.Move(from.wayA);
		hopWayTics = from.wayTics;
		hopLeak = 2600;
		RewindBegin(true);
		hopSceneTic = BACK_RISE;
		hopTapeRate = 2.4;
		RewindDoors();
		int last = hopWayX.Size() - 1;
		SetOrigin((hopWayX[last], hopWayY[last], hopWayZ[last]), false);
		angle = hopWayA[last];
		ClearInterpolation();
	}

	// what was shut on the way opens before you come, and the roof is where it belongs
	private void RewindDoors()
	{
		for (int i = 0; i < hopWayX.Size(); i++)
		{
			for (int k = 0; k < 2; k++)
			{
				Vector2 at = (hopWayX[i], hopWayY[i]);
				if (k > 0 && i > 0) at = (at + (hopWayX[i - 1], hopWayY[i - 1])) * 0.5;
				let s = Level.PointInSector(at);
				double low = s.floorplane.ZAtPoint(at), high = s.ceilingplane.ZAtPoint(at);
				if (high - low >= 58) continue;
				double top;
				Vertex v;
				[top, v] = s.FindLowestCeilingSurrounding();
				s.MoveCeiling(2000, s.ceilingplane.PointToDist(s.centerspot, max(top - 4, low + 60)), -1, 1, false);
			}
		}
	}

	// time stands still for everybody but you
	private void RewindHold()
	{
		let it = ThinkerIterator.Create("Actor", STAT_DEFAULT);
		Actor a;
		while (a = Actor(it.Next())) if (a != self && (a.bIsMonster || a.bMissile || a is "GleanCrawler"))
		{
			a.vel = (0, 0, 0);
			a.bNoGravity = true;
			a.bNoInteraction = !a.bCorpse;
			if (!a.bCorpse) a.tics = -1;
		}
	}

	// they go the way they came
	private void RewindFolk(bool all)
	{
		let it = ThinkerIterator.Create("Actor", STAT_DEFAULT);
		Actor a;
		Array<Actor> gone;
		while (a = Actor(it.Next())) if (a != self && (a.bIsMonster && a.health > 0 || a.bMissile || a is "GleanCrawler") && (all || random[Swarm](0, 6) == 0)) gone.Push(a);
		for (int i = 0; i < gone.Size(); i++) if (gone[i])
		{
			let m = gone[i];
			if (m.bIsMonster)
			{
				GleanArcade.Bits(m.pos + (0, 0, m.height * 0.5), 5, 4, 9, m.radius * 0.7, 22, 5);
				if (i < 2) m.A_StartSound("glean/door", CHAN_AUTO, CHANF_DEFAULT, 0.35, ATTN_NONE, 1.6);
			}
			m.ClearCounters();
			m.Destroy();
		}
	}

	private void RewindThink()
	{
		int t = hopSceneTic;
		vel = (0, 0, 0);
		player.vel = (0, 0);
		player.damagecount = player.poisoncount = 0;
		hopHeavy = 1;
		player.health = health = 100;
		if (t <= BACK_RISE)
		{
			// a wall of colour goes out from you, and whatever it reaches stops
			hopLeak = min(5000, hopLeak * 1.16 + 12);
			if (t < 40 && t % 6 == 2)
			{
				GleanArcade.Show("ArcadeWave", (pos.xy, floorz + 1), 1.6 + t * 0.05);
				GleanArcade.Flare(pos + (0, 0, 30), t / 6, 260 + 5 * t, 12);
			}
			if (t == 20 && hopHall)
			{
				// every glass there is comes back on, and what has fallen stands again
				hopHall.All(WhCab.GLASS_Play);
				hopHall.Bright(150);
				for (int i = 0; i < hopHall.front.Size(); i++) hopHall.front[i].pitch = hopHall.front[i].roll = hopHall.front[i].tipBy = 0;
				DeskSet(DESK_Demo);
			}
			if (t > 40 && t % 3 == 0) RewindFolk(t > 48);
			if (t == BACK_RISE - 16) A_StartSound("glean/backwards", CHAN_AUTO, CHANF_UI, 1, ATTN_NONE);
			if (t == BACK_RISE) RewindFolk(true);
			if (t % 10 == 0) Console.PrintfEx(PRINT_LOG, "  rewind %d", t);
			return;
		}
		if (t % 20 == 0) Console.PrintfEx(PRINT_LOG, "  rewind %d of %d, at %d %d", t, hopWayX.Size(), int(pos.x), int(pos.y));
		double was = BackDone(-1), now = BackDone(0), step = (now - was) * hopWayX.Size();
		int last = hopWayX.Size() - 1;
		double at = (1 - now) * last;
		int i = clamp(int(at), 0, last), j = min(i + 1, last);
		double f = at - i;
		Vector3 to = (hopWayX[i] + (hopWayX[j] - hopWayX[i]) * f, hopWayY[i] + (hopWayY[j] - hopWayY[i]) * f, hopWayZ[i] + (hopWayZ[j] - hopWayZ[i]) * f);
		// the faster it goes the calmer you look: over a stretch of the way, not one moment of it
		int wide = clamp(int(step * 5), 1, 60);
		Vector2 look = (0, 0);
		for (int k = max(0, i - wide); k <= min(last, i + wide); k++) look += AngleToVector(hopWayA[k], 1. - abs(k - i) / double(wide + 1));
		if (now >= 1) look = AngleToVector(hopWayA[0]);
		SetOrigin(to, true);
		if (look.Length() > 0.001)
		{
			double turn = deltaangle(angle, VectorAngle(look.x, look.y));
			A_SetAngle(angle + (now >= 1 ? turn : clamp(turn * 0.35, -24, 24)), SPF_INTERPOLATE);
		}
		player.viewheight = player.mo.ViewHeight;
		player.viewz = pos.z + player.viewheight;
		player.bob = 0;
		// the dead get up again as you go by
		let it = BlockThingsIterator.Create(self, 420);
		while (it.Next())
		{
			let m = it.thing;
			if (!m || !m.bIsMonster || m.health > 0 || !m.bCorpse || !m.FindState("Raise") || m.InStateSequence(m.CurState, m.FindState("Raise"))) continue;
			m.SetStateLabel("Raise");
			m.A_StartSound(m.DeathSound, CHAN_VOICE, CHANF_DEFAULT, 0.35, ATTN_NORM, 0.6);
		}
		double k = clamp((t - BACK_RISE) / double(hopBackOut ? BACK_OUT : BACK_LONG), 0, 1), fast = hopBackOut ? 1 - k : k;
		hopTapeRate = 1 + 1.6 * fast;
		hopTapeUp = 10 * fast;
		if (!hopBackOut)
		{
			if (t < BACK_RISE + BACK_LONG) return;
			// what the hole took it gives back
			let h = GleanTearHandler(StaticEventHandler.Find("GleanTearHandler"));
			if (h)
			{
				h.wayX.Copy(hopFirstX);
				h.wayY.Copy(hopFirstY);
				h.wayZ.Copy(hopFirstZ);
				h.wayA.Copy(hopFirstA);
				h.wayTics = hopFirstTics;
			}
			if (t == BACK_RISE + BACK_LONG) SecondRun(3);
			return;
		}
		// it drains into you
		double left = 1 - clamp(k * 1.12, 0, 1);
		hopLeak = left > 0 ? 40 + 2600 * left ** 3 : 0;
		if (hopLeak <= 0 && hopArcade) hopArcadeLeft = 0;
		if (t == BACK_RISE + BACK_OUT + BACK_WAIT) SecondRun(2);
	}

	// what the clock says: the time you spent in there, running back
	clearscope int BackClock(double frac) const
	{
		return int((1 - BackDone(frac)) * hopWayTics) + (hopBackOut ? 0 : hopFirstTics);
	}

	ui static void Clock(DoomPlayer mo, double frac)
	{
		double t = mo.hopSceneTic + frac, seen = mo.hopBackOut ? clamp((BACK_RISE + BACK_OUT + 2 - t) / 6, 0, 1) : clamp((t - 34) / 10, 0, 1);
		if (seen <= 0) return;
		GleanPage p;
		p.Screen_(t);
		int tics = mo.BackClock(frac), s = tics / 35;
		ShowNote(8, 1);
		String say = String.Format("%d:%02d.%02d", s / 60, s % 60, (tics % 35) * 100 / 35);
		double x = p.wide / 2 - GleanPage.BigWidth(say, 1.2) / 2, y = 16 - 40 * (1 - seen);
		p.Big(say, x, y, 1.2);
		// two arrows to the left: back
		for (int i = 0; i < 2; i++) for (int k = 0; k < 7; k++)
		{
			Color c = GleanArcade.Hue(k + int(t / 3));
			p.Box(x - 26 + i * 9 + k, y + 13 - k, 1.01, 2 * k + 1, c);
		}
		ShowNote(8, 0);
	}
}
