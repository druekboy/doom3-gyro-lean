// Doom Zoom: what stands before the way behind the rows. Somebody has piled up all the broken ones there, three and four on top of each other, so
// that nobody sees that there is a way at all, and least of all what is at the end of it. She throws them out of there, a few with each push.

class WhHeap : Thinker
{
	WhCab c;
	int turn;						// which push it goes with, -1: it stays
	Vector3 on, off;				// where it stood; where it ends up
	double onWay, onLean, offWay, offTip, offLean, spin;
	int flies, late, long_;
	int slides;						// it goes down the hall, after you
	double fast, turns;
	static WhHeap Loose(WhCab c)
	{
		let h = new("WhHeap");
		h.c = c;
		h.turn = -1;
		h.on = h.off = c.pos;
		return h;
	}
	void Slide(int wait)
	{
		if (!c) return;
		slides = 1;
		late = wait;
		flies = 0;
		fast = 0.6;
		turns = frandom[HallFx](-1, 1);
		c.bSolid = false;
	}
	// first it only creeps. Then it turns over, and then there is no holding it
	private void GoesDown()
	{
		if (late > 0)
		{
			if (--late == 0 && random[HallFx](0, 2) == 0) c.A_StartSound("glean/drag", CHAN_AUTO, CHANF_DEFAULT, 0.7, 0.4, frandom[HallFx](0.8, 1.1));
			return;
		}
		slides++;
		fast = min(38, fast * 1.045 + 0.10);
		Vector2 to = c.pos.x > 2290 ? (2160., on.y * 0.12) - c.pos.xy : (-100., (on.y * 0.12 - c.pos.y) * 0.3);
		double over = clamp((slides - 24) / 30., 0, 1);
		Vector2 at = c.pos.xy + to.Unit() * fast;
		// (close past you, never through you)
		let mo = players[consoleplayer].mo;
		if (mo)
		{
			Vector2 away = at - mo.pos.xy;
			double far = away.Length();
			if (far < 92 && far > 1) at += away / far * min(92 - far, fast + 14);
		}
		c.SetOrigin((at, 17 * over + abs(sin(slides * 13 + on.x)) * 16 * over), true);
		c.A_SetAngle(c.angle + turns * 0.35 * fast, SPF_INTERPOLATE);
		c.A_SetRoll(c.roll + (1.2 + turns) * 0.42 * fast * over, SPF_INTERPOLATE);
		c.A_SetPitch(c.pitch + turns * 0.25 * fast * over, SPF_INTERPOLATE);
		if (over >= 1 && random[HallFx](0, 50) == 0) c.A_StartSound("glean/topple", CHAN_AUTO, CHANF_DEFAULT, 0.5, 0.6, frandom[HallFx](0.8, 1.2));
		if (c.pos.x < -1300) slides = 0;
	}

	private void Pose(double way, double tip, double lean, bool smooth)
	{
		if (smooth)
		{
			c.A_SetAngle(way, SPF_INTERPOLATE);
			c.A_SetPitch(tip, SPF_INTERPOLATE);
			c.A_SetRoll(lean, SPF_INTERPOLATE);
			return;
		}
		c.angle = way;
		c.pitch = tip;
		c.roll = lean;
	}
	void Stand()
	{
		flies = 0;
		c.SetOrigin(on, false);
		Pose(onWay, 0, onLean, false);
		c.bSolid = on.z < 1;
		c.A_SetSize(17, 68);
	}
	void Lie()
	{
		if (turn < 0) { Stand(); return; }
		flies = 0;
		c.SetOrigin(off, false);
		Pose(offWay, offTip, offLean, false);
		c.A_SetSize(17, 34);
		c.bSolid = off.z < 30;
	}
	void Throw(int wait)
	{
		flies = 1;
		late = wait;
		long_ = 20 + int((off.xy - on.xy).Length() / 15);
		c.bSolid = false;
	}

	override void Tick()
	{
		if (flies <= 0 && slides <= 0 || Level.isFrozen()) return;
		if (!c) { Destroy(); return; }
		if (slides > 0) { GoesDown(); return; }
		if (late > 0) { late--; return; }
		int t = flies++;
		double k = clamp(t / double(long_), 0, 1), up = 4 * k * (1 - k) * (24 + (off.xy - on.xy).Length() * 0.24);
		if (t <= long_)
		{
			c.SetOrigin((on + (off - on) * k) + (0, 0, up), true);
			Pose(onWay + Actor.deltaangle(onWay, offWay) * k, offTip * k + spin * (1 - k) * k * 4 * 45, onLean + (offLean - onLean) * k + spin * sin(180 * k) * 60, true);
			// what threw it still hangs on it
			if (t < 16 && t % 2) GleanArcade.Bits(c.pos + (0, 0, 30), 1, 2, 2, 14, 16, 4);
			if (t < long_) return;
			c.A_StartSound("glean/topple", CHAN_AUTO, CHANF_DEFAULT, 0.62, 0.6, frandom[HallFx](0.8, 1.25));
			if (random[HallFx](0, 2) == 0) c.A_StartSound("glean/glassbreak", CHAN_AUTO, CHANF_DEFAULT, 0.4, 0.8, frandom[HallFx](0.8, 1.1));
			c.A_QuakeEx(2, 2, 2, 7, 0, 700, "", QF_SCALEDOWN);
			for (int i = 0; i < 9; i++)
			{
				FSpawnParticleParams p;
				p.color1 = i % 3 ? 0x5a5048 : 0x7a6c5c;
				p.startalpha = 0.7;
				p.lifetime = random[HallFx](16, 30);
				p.fadestep = 0.7 / p.lifetime;
				p.size = frandom[HallFx](3, 7);
				p.pos = off + (Actor.AngleToVector(i * 40, 14), 2);
				p.vel = (Actor.AngleToVector(i * 40 + frandom[HallFx](-15, 15), frandom[HallFx](1.2, 3)), frandom[HallFx](0.2, 1));
				Level.SpawnParticle(p);
			}
			// whoever stands there doesn't any more
			let it = BlockThingsIterator.Create(c, 60);
			let mo = DoomPlayer(players[consoleplayer].mo);
			while (it.Next()) if (it.thing && it.thing.bIsMonster && it.thing.health > 0 && it.thing.Distance2D(c) < it.thing.radius + 26 && it.thing.pos.z < off.z + 50) it.thing.DamageMobj(c, mo, 400, 'Draco');
			return;
		}
		// it comes down once more, and lies
		double b = clamp((t - long_) / 11., 0, 1);
		c.SetOrigin(off + (0, 0, 9 * sin(180 * b)), true);
		Pose(offWay, offTip, offLean + 5 * (1 - b) * sin(t * 80), true);
		if (b < 1) return;
		let mo = DoomPlayer(players[consoleplayer].mo);
		if (mo && mo.Distance2D(c) < mo.radius + 20 && mo.pos.z < off.z + 34) return;		// not while you are in there
		Lie();
	}
}

extend class GleanHall
{
	Array<WhHeap> heap;

	private void HeapAdd(int kind, Vector3 on, double way, double lean, int turn = -1, Vector3 off = (0, 0, 0), double offWay = 0, double tip = 0, double lies = 0, double spin = 0)
	{
		let c = new("WhHeap");
		let m = WhCab(Actor.Spawn("WhCab", on, NO_REPLACE));
		m.frame = kind;
		m.scale = (1.05, 1.05);
		m.isPlug = m.wasDark = true;
		m.Show(WhCab.GLASS_Dark);
		c.c = m;
		c.on = on;
		c.onWay = way;
		c.onLean = lean;
		c.turn = turn;
		c.off = off;
		c.offWay = offWay;
		c.offTip = tip;
		c.offLean = lies;
		c.spin = spin;
		heap.Push(c);
	}

	// four columns in the gap, a heap before them. on its back: tip -88, 18 up; on its side: 90, 17 up
	private void HeapMake()
	{
		if (heap.Size()) return;
		double g = GAP_Y;
		// on top of the three
		HeapAdd(1, (2167, g - 36, 53), 8, 2, 1, (2290, 285, 17), 60, 0, 90, 1);
		HeapAdd(6, (2166, g + 1, 55), 183, -3, 2, (2560, 250, 18), 200, -88, 0, -1);
		HeapAdd(3, (2168, g + 36, 54), -9, 2, 2, (2470, 420, 17), 20, 0, 90, 1);
		HeapAdd(5, (2165, g - 34, 111), 171, -4, 0, (2420, 190, 18), 130, -88, 0, 1);
		HeapAdd(0, (2168, g + 2, 104), -6, 5, 1, (2640, 405, 17), 250, 0, -90, -1);
		HeapAdd(2, (2166, g + 37, 116), 12, -3, 1, (2300, 512, 47), 330, -80, 12, 1);
		// a fourth column at the wall. That one stays
		HeapAdd(4, (2168, g + 72, 0), 4, 0);
		HeapAdd(7, (2167, g + 72, 55), 176, 3);
		HeapAdd(1, (2168, g + 70, 111), -8, -4);
		// and before all that
		HeapAdd(7, (2212, g - 27, 0), -14, 0, 1, (2292, 180, 18), 20, -88, 0, 1);
		HeapAdd(2, (2214, g + 10, 0), 168, 0, 2, (2360, 330, 17), 100, 0, 90, 1);
		HeapAdd(5, (2211, g + 47, 0), 16, 0, 1, (2272, 528, 18), 300, -88, 0, -1);
		HeapAdd(0, (2212, g + 85, 0), 190, 0);
		HeapAdd(3, (2210, g - 9, 55), 9, 4, 0, (2520, 100, 17), 170, 0, 90, -1);
		HeapAdd(6, (2212, g + 29, 56), 187, -5, 0, (2300, 470, 17), 75, 0, -90, 1);
		HeapAdd(4, (2211, g + 67, 56), -20, 6, 0, (2740, 330, 18), 280, -88, 0, 1);
		HeapAdd(1, (2209, g + 12, 104), 150, 13, 0, (2400, 382, 17), 10, 0, 90, -1);
	}
	private void HeapAt(bool shut)
	{
		HeapMake();
		for (int i = 0; i < heap.Size(); i++) if (heap[i] && heap[i].c)
		{
			if (shut) heap[i].Stand();
			else heap[i].Lie();
		}
	}
	private void HeapThrow(int n)
	{
		int k = 0;
		for (int i = 0; i < heap.Size(); i++) if (heap[i] && heap[i].c && heap[i].turn == n && !heap[i].flies) heap[i].Throw(k++);
	}
	// before she pushes, it trembles
	private void HeapShakes(double much)
	{
		for (int i = 0; i < heap.Size(); i++) if (heap[i] && heap[i].c && !heap[i].flies && heap[i].c.pos == heap[i].on) heap[i].c.A_SetRoll(heap[i].onLean + much * sin(age * 53 + i * 77), SPF_INTERPOLATE);
	}
}
