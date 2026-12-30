// Gyro Lean: he gets up again. Then all of it runs backwards: the way that you came, faster and faster, to where you
// stood when the level began. The arcade goes out of the world and into you.

extend class DoomPlayer
{
	const BACK_RISE = 58;			// he stands up, and time stands still
	const BACK_LONG = 176;			// the way back
	const BACK_WAIT = 12;
	const PATH_EVERY = 4;
	Array<double> hopWayX, hopWayY, hopWayZ, hopWayA;	// where you have been
	int hopWayTics;					// for how long
	Array<double> hopRoofWas;
	double hopRoofFrom;

	// the first run is written down
	private void WayMark()
	{
		if (hopScene < SCENE_Plain || hopScene > SCENE_Swarm || health <= 0) return;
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

	// 0 = you are at the end of it, 1 = at the beginning
	clearscope double BackDone(double frac) const
	{
		double k = clamp((hopSceneTic + frac - BACK_RISE) / BACK_LONG, 0, 1);
		return k * k * k * (k * (6 * k - 15) + 10);
	}

	// how hard it pulls
	clearscope double BackForce(double frac) const
	{
		if (hopScene != SCENE_Rewind) return 0;
		double t = hopSceneTic + frac - BACK_RISE;
		if (t < -14) return 0;
		if (t < 0) return 0.12 * (t + 14) / 14;
		double k = clamp(t / BACK_LONG, 0, 1);
		return 0.12 * (1 - k) + 0.88 * sin(180 * k) ** 1.1;
	}

	clearscope double BackLight(double frac) const
	{
		double t = hopSceneTic + frac;
		if (hopScene == SCENE_Rewind) return t < 14 ? 1 - t / 14 : t > BACK_RISE + BACK_LONG - 8 ? min(1, (t - BACK_RISE - BACK_LONG + 8) / 10) : 0;
		if (hopScene == SCENE_Second) return t < 46 ? (1 - max(0, t - 4) / 42) ** 1.6 : 0;
		return 0;
	}

	private void RewindStart()
	{
		// time stands still, and nobody sees you get up
		player.Resurrect();
		player.PendingWeapon = WP_NOCHANGE;
		SceneSet(SCENE_Rewind);
		TapeClear();
		hopTaped = hopTapeChips = true;
		hopTapeGain = 0.3;
		hopTapeRate = 0.0;
		hopTapeSpeed = 1.2;
		hopHeavy = 1;
		hopTube = 0;
		hopPower = 6;
		hopArcadeLeft = 1 << 20;
		hopLeak = 5000;
		hopLeakGo = 0;
		player.damagecount = player.bonuscount = 0;
		player.viewheight = 10;
		vel = (0, 0, 0);
		Level.SetFrozen(false);
		RewindHold();
		hopArcade = true;
		hopArcadeTic = Level.maptime - 100;
		A_SetBlend(0xffffff, 0, 1);
		if (hopWayX.Size() < 2) WayMark();
		A_StartSound("glean/ult6", CHAN_AUTO, CHANF_DEFAULT, 0.55, ATTN_NONE);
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
		for (int i = 0; i < hopRoof.Size() && i < hopRoofWas.Size(); i++)
		{
			let s = hopRoof[i];
			if (s.ceilingplane.ZAtPoint(s.centerspot) > hopRoofWas[i] + 1) s.MoveCeiling(2000, s.ceilingplane.PointToDist(s.centerspot, hopRoofWas[i]), -1, -1, false);
		}
	}

	// time stands still for everybody but you
	private void RewindHold()
	{
		let it = ThinkerIterator.Create("Actor", STAT_DEFAULT);
		Actor a;
		while (a = Actor(it.Next())) if (a != self && (a.bIsMonster || a.bMissile || a is "GleanDoor"))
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
		while (a = Actor(it.Next())) if (a != self && (a.bIsMonster && a.health > 0 || a.bMissile || a is "GleanDoor") && (all || random[Swarm](0, 6) == 0)) gone.Push(a);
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
		if (t <= BACK_RISE)
		{
			// life goes up in him, and he goes up with it
			double k = clamp((t - 6) / 38., 0, 1), e = k * k * (3 - 2 * k);
			player.viewheight = 10 + (player.mo.ViewHeight - 10) * e;
			player.deltaviewheight = 0;
			health = player.health = int(1 + 99 * e);
			if (t == 2 || t == 12 || t == 22 || t == 32)
			{
				GleanArcade.Show("ArcadeWave", (pos.xy, floorz + 1), 0.8 + t * 0.03);
				GleanArcade.Flare(pos + (0, 0, 30), t / 10, 150 + 4 * t, 10);
			}
			if (t > 26 && t % 3 == 0) RewindFolk(t > 48);
			if (t == BACK_RISE - 16) A_StartSound("glean/backwards", CHAN_AUTO, CHANF_UI, 1, ATTN_NONE);
			if (t == BACK_RISE)
			{
				RewindFolk(true);
				RewindDoors();
			}
			return;
		}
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
		// it drains into you
		double left = 1 - clamp((t - BACK_RISE) / double(BACK_LONG) * 1.12, 0, 1);
		hopLeak = left > 0 ? 40 + 2600 * left ** 3 : 0;
		if (hopLeak <= 0 && hopArcade) hopArcadeLeft = 0;
		hopTapeRate = 1 + 1.6 * sin(180 * clamp((t - BACK_RISE) / double(BACK_LONG), 0, 1));
		hopTapeUp = 10 * sin(180 * clamp((t - BACK_RISE) / double(BACK_LONG), 0, 1));
		if (t == BACK_RISE + BACK_LONG + BACK_WAIT) SecondRun();
	}

	// what the clock says: the time you spent in there, running back
	clearscope int BackClock(double frac) const
	{
		return int((1 - BackDone(frac)) * hopWayTics);
	}
}
