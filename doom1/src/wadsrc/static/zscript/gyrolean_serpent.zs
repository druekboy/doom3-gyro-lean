// Doom Zoom: Dracea with a body, for the first time. A black serpent, built out of pieces like the dragons of the old machines (its pictures:
// sculpt/serpent.py). Its scales turn away whatever you shoot at it, until you let out all that you have: then they go soft, for a while,
// and each time it loses a third of itself. THE NUMBERS TO PLAY WITH are at the top.

class GleanSerpentPart : Actor
{
	GleanSerpent head;
	int which, burstAt;
	Default
	{
		Radius 25;
		Height 46;
		Health 1000000;
		Mass 100000;
		Scale 1.68;
		+SHOOTABLE
		+ISMONSTER
		+NOGRAVITY
		+NOBLOOD
		+DONTTHRUST
		+NOTELEPORT
		+NOTONAUTOMAP
		+NOTARGETSWITCH
		+BRIGHT
	}
	States
	{
	Spawn:
		DRKB AB -1;
		Stop;
	Wing:
		DRKW AB -1;
		Stop;
	Tail:
		DRKT A -1;
		Stop;
	}
	override int DamageMobj(Actor inflictor, Actor source, int damage, Name mod, int flags, double angle)
	{
		if (head) head.Hurt(self, source, damage);
		return 0;
	}
	override void Tick() {}
}

class GleanSerpent : Actor
{
	// ---- the numbers
	const PARTS = 14;				// pieces behind the head
	const APART = 33.;				// how far one is from the next
	const THIRD = 620;				// what a third of it can take, once it is soft
	const HARD = 0.05;				// how much of a shot gets through as long as it isn't
	const SOFT_BASE = 70;			// how long it stays soft: so many tics ...
	const SOFT_EACH = 34;			// ... and so many more for each arrow that you spent
	const FLIES = 11.;				// how fast it flies about
	const DIVES = 27.;				// ... and when it comes for you
	const BITE = 26;
	const BRUSH = 7;				// the damage when you only touch its side
	const SPIT = 9;

	enum EMode { MODE_Comes, MODE_Rounds, MODE_Rises, MODE_Dives, MODE_Hurt, MODE_Dies }
	int mode, modeTic, life, lost, softTic, pinged, pings, touchTic, wingTic, flashTic;
	double turned, up, fast, lap;
	bool isMouthOpen;
	Vector2 aim;
	Array<GleanSerpentPart> body;
	Array<double> wayX, wayY, wayZ;

	Default
	{
		Radius 34;
		Height 56;
		Health 1000000;
		Mass 100000;
		Scale 1.68;
		+SHOOTABLE
		+ISMONSTER
		+NOGRAVITY
		+NOBLOOD
		+DONTTHRUST
		+BOSS
		+NOTELEPORT
		+NOTONAUTOMAP
		+NOTARGETSWITCH
		+BRIGHT
	}
	States
	{
	Spawn:
		DRKH AB -1;
		Stop;
	}

	static GleanSerpent Begin(Vector3 at, double way)
	{
		let s = GleanSerpent(Spawn("GleanSerpent", at, NO_REPLACE));
		s.scale.y /= 1.2;
		s.angle = s.turned = way;
		s.up = at.z;
		s.life = THIRD * 3;
		s.mode = MODE_Comes;
		s.fast = 16;
		for (int i = 0; i < PARTS; i++)
		{
			let p = GleanSerpentPart(Spawn("GleanSerpentPart", at, NO_REPLACE));
			p.head = s;
			p.which = i;
			double size = 1.68 * (i < 3 ? 0.86 + 0.06 * i : 1.0 - 0.035 * max(0, i - 6));
			p.scale = (size, size / 1.2);
			p.angle = way;
			p.bSolid = false;
			if (i == PARTS - 1) p.SetState(p.FindState("Tail"));
			else if (i == 3) p.SetState(p.FindState("Wing"));
			else p.frame = i > 8;
			s.body.Push(p);
		}
		return s;
	}

	bool IsSoft() const { return softTic > 0; }
	// you have let it out
	void Ulted(int arrows)
	{
		if (mode == MODE_Comes || mode == MODE_Dies || mode == MODE_Hurt) return;
		bool was = IsSoft();
		softTic = max(softTic, SOFT_BASE + SOFT_EACH * arrows);
		if (was) return;
		A_StartSound("glean/scalecrack1", CHAN_AUTO, CHANF_DEFAULT, 1, 0.3, 0.7);
		A_StartSound("glean/serphurt", CHAN_VOICE, CHANF_DEFAULT, 0.8, 0.3);
		for (int i = 0; i < body.Size(); i++) GleanArcade.Bits(body[i].pos + (0, 0, 20), 3, 4, 3, 16, 26, 4, 2);
	}

	void Hurt(Actor where, Actor source, int damage)
	{
		let mo = DoomPlayer(source);
		if (!mo || mode == MODE_Comes || mode == MODE_Hurt || mode == MODE_Dies) return;
		if (!IsSoft() && !mo.UltOn())
		{
			life -= int(ceil(damage * HARD));
			if (life < THIRD * (2 - lost) + 60) life = max(life, THIRD * (2 - lost) + 60);		// (that alone never gets you anywhere)
			if (Level.maptime > pinged + 3)
			{
				pinged = Level.maptime;
				pings++;
				where.A_StartSound(String.Format("glean/scaleping%d", random[Serpent](1, 3)), CHAN_AUTO, CHANF_DEFAULT, 0.8, 0.5, frandom[Serpent](0.9, 1.1));
				Sparks(where, 5);
			}
			return;
		}
		life -= damage;
		flashTic = 3;
		if (Level.maptime > pinged + 3)
		{
			pinged = Level.maptime;
			where.A_StartSound(String.Format("glean/scalecrack%d", random[Serpent](1, 2)), CHAN_AUTO, CHANF_DEFAULT, 1, 0.4, frandom[Serpent](0.9, 1.15));
			GleanArcade.Bits(where.pos + (0, 0, 22), 5 + min(10, damage / 12), 6, 5, 14, 24, 5);
		}
		// a third of it, and no more than that at once
		if (life > THIRD * (2 - lost)) return;
		life = THIRD * (2 - lost);
		lost++;
		softTic = 0;
		mode = lost >= 3 ? MODE_Dies : MODE_Hurt;
		modeTic = 0;
		isMouthOpen = true;
		A_StartSound(lost >= 3 ? "glean/serpdies" : "glean/serproar", CHAN_VOICE, CHANF_DEFAULT, 1, ATTN_NONE, lost >= 3 ? 1 : 1.12);
		mo.A_QuakeEx(5, 5, 5, 30, 0, 64, "", QF_SCALEDOWN);
		mo.BackBroken(lost);
	}

	// you have been given another go: so has it
	void Again()
	{
		if (mode == MODE_Dies || mode == MODE_Comes) return;
		life = THIRD * (3 - lost);
		softTic = 0;
		touchTic = Level.maptime + 70;
		Mode_(MODE_Rounds);
	}

	private void Sparks(Actor where, int many)
	{
		FSpawnParticleParams p;
		p.style = STYLE_Add;
		p.flags = SPF_FULLBRIGHT;
		p.startalpha = 1;
		p.accel = (0, 0, -0.5);
		Vector2 to = target ? AngleToVector(where.AngleTo(target)) : (0, 0);
		for (int i = 0; i < many; i++)
		{
			p.color1 = random[Serpent](0, 1) ? 0xc8c0d8 : 0xffffff;
			p.pos = where.pos + (to * 22 + (frandom[Serpent](-8, 8), frandom[Serpent](-8, 8)), frandom[Serpent](8, 36));
			p.vel = (to * frandom[Serpent](1, 6) + (frandom[Serpent](-3, 3), frandom[Serpent](-3, 3)), frandom[Serpent](0, 5));
			p.lifetime = random[Serpent](8, 16);
			p.fadestep = 0.06;
			p.size = frandom[Serpent](1.2, 2.6);
			Level.SpawnParticle(p);
		}
	}

	private void Mode_(int which)
	{
		mode = which;
		modeTic = 0;
	}

	override void Tick()
	{
		if (isFrozen()) return;
		let mo = DoomPlayer(target);
		if (!mo) return;
		modeTic++;
		if (softTic > 0 && --softTic == 0) A_StartSound("glean/stonecrack", CHAN_AUTO, CHANF_DEFAULT, 0.8, 0.3, 0.6);
		if (flashTic > 0) flashTic--;
		double want = turned, speed = FLIES + 1.5 * lost, high = 70 + 34 * sin(Level.maptime * 1.9), bend = 4.5 + lost * 0.6;
		Vector2 mid = (2770, 0);
		switch (mode)
		{
		case MODE_Comes:
			// out of the glass, straight over your head, and up
			speed = 17;
			want = 180;
			high = modeTic < 24 ? 92 : 120;
			isMouthOpen = modeTic < 40;
			if (modeTic > 44) Mode_(MODE_Rounds);
			break;
		case MODE_Rounds:
			{
				// along the walls, one way round, a little different each time
				double a = VectorAngle(pos.x - mid.x, (pos.y - mid.y) * 1.25) + 34;
				Vector2 to = mid + (cos(a) * 400, sin(a) * 320);
				want = VectorAngle(to.x - pos.x, to.y - pos.y);
				int every = lost == 0 ? 74 : lost == 1 ? 58 : 44, k = modeTic % every;
				isMouthOpen = modeTic > 40 && k < 22;
				if (modeTic > 40 && k == 10) SpitsAt(mo, 1 + lost + (lost > 0));
				if (modeTic > (lost == 0 ? 250 : 190) && mo.health > 0)
				{
					Mode_(MODE_Rises);
					A_StartSound("glean/serproar", CHAN_VOICE, CHANF_DEFAULT, 0.9, 0.2);
				}
			}
			break;
		case MODE_Rises:
			// It turns to you, higher and higher, and slower. Whoever sees that should be somewhere else in a moment
			speed = 5;
			bend = 9;
			high = 128;
			want = AngleTo(mo);
			isMouthOpen = true;
			if (modeTic > 34 - 5 * lost && abs(deltaangle(turned, want)) < 14)
			{
				aim = mo.pos.xy + mo.vel.xy * 8;
				Mode_(MODE_Dives);
				A_StartSound("glean/wingbeat", CHAN_AUTO, CHANF_DEFAULT, 1, 0.2);
			}
			break;
		case MODE_Dives:
			{
				speed = DIVES + 2 * lost;
				bend = 2.2;
				double far = (aim - pos.xy).Length();
				bool past = (aim - pos.xy) dot AngleToVector(turned) < 0;
				want = past ? turned : VectorAngle(aim.x - pos.x, aim.y - pos.y);
				high = past ? 60 : 14;
				isMouthOpen = !past;
				if (past && modeTic > 12 || modeTic > 46) Mode_(MODE_Rounds);
			}
			break;
		case MODE_Hurt:
			// what it has lost comes off, from the tail on; it flees, up under the roof
			speed = 15;
			high = 150;
			isMouthOpen = modeTic < 30;
			{
				double a = VectorAngle(pos.x - mid.x, pos.y - mid.y) + 40;
				Vector2 to = mid + AngleToVector(a, 350);
				want = VectorAngle(to.x - pos.x, to.y - pos.y);
			}
			if (modeTic % 9 == 0 && body.Size() > PARTS - 4 * lost) Loses();
			if (modeTic > 150) Mode_(MODE_Rounds);
			break;
		case MODE_Dies:
			speed = max(0, 12 - modeTic * 0.11);
			high = max(4, 90 - modeTic * 0.8);
			bend = 3;
			want = turned + 40;
			if (modeTic % 8 == 0 && body.Size() > 0) Loses();
			if (modeTic % 5 == 0) GleanArcade.Bits(pos + (frandom[Serpent](-20, 20), frandom[Serpent](-20, 20), 20), 5, 6, 6, 20, 30, 6);
			if (body.Size() > 0 || modeTic < 90) break;
			GleanArcade.Blast(pos + (0, 0, 24), 3.2, 90, 5);
			for (int i = 0; i < 6; i++) GleanArcade.Flare(pos + (0, 0, 24), i, 240 + 60 * i, 26);
			mo.A_QuakeEx(8, 8, 8, 46, 0, 64, "", QF_SCALEDOWN);
			mo.A_SetBlend(0xffffff, 0.8, 30);
			mo.A_StartSound("glean/blast", CHAN_AUTO, CHANF_UI, 0.9, ATTN_NONE, 1.1);
			mo.BackDragonGone();
			Destroy();
			return;
		}
		turned += clamp(deltaangle(turned, want), -bend, bend);
		fast += clamp(speed - fast, -1.4, 1.9);
		up += clamp(high - up, -7, 5);
		Vector2 to = pos.xy + AngleToVector(turned, fast);
		to.x = clamp(to.x, 2290, 3300);
		to.y = clamp(to.y, -455, 455);
		SetOrigin((to, up), true);
		A_SetAngle(turned, SPF_INTERPOLATE);
		frame = isMouthOpen ? 1 : 0;
		Follow();
		Looks();
		Touches(mo);
	}

	// each piece goes where the head has been
	private void Follow()
	{
		wayX.Insert(0, pos.x);
		wayY.Insert(0, pos.y);
		wayZ.Insert(0, pos.z);
		if (wayX.Size() > 160)
		{
			wayX.Pop();
			wayY.Pop();
			wayZ.Pop();
		}
		double gone = 0;
		int n = 0;
		Vector3 last = pos;
		for (int i = 1; i < wayX.Size() && n < body.Size(); i++)
		{
			Vector3 p = (wayX[i], wayY[i], wayZ[i]);
			double d = (p - last).Length();
			while (n < body.Size() && gone + d >= APART * (n + 1) + 10 && d > 0.01)
			{
				double k = (APART * (n + 1) + 10 - gone) / d;
				Vector3 at = last + (p - last) * k;
				let b = body[n];
				double way = VectorAngle(last.x - p.x, last.y - p.y), wave = sin(Level.maptime * 11 - n * 38) * min(1, n / 3.) * 5;
				b.SetOrigin(at + (AngleToVector(way + 90, wave), 0), true);
				b.A_SetAngle(way, SPF_INTERPOLATE);
				n++;
			}
			gone += d;
			last = p;
		}
		// (the way isn't long enough yet: the rest of it is still in the glass)
		for (; n < body.Size(); n++) body[n].SetOrigin(last, false);
		if (body.Size() > 3)
		{
			let w = body[3];
			int beat = mode == MODE_Dives ? 99 : 13;
			if (++wingTic >= beat)
			{
				wingTic = 0;
				w.frame = 1 - w.frame;
				if (w.frame == 1) w.A_StartSound("glean/wingbeat", CHAN_AUTO, CHANF_DEFAULT, 0.45, 0.5, frandom[Serpent](0.92, 1.08));
			}
		}
	}

	// hard it is black. Soft, light breaks out between its scales
	private void Looks()
	{
		bool lit = IsSoft() && (Level.maptime / 3 % 3 == 0 || softTic < 40 && Level.maptime / 2 % 2) || flashTic > 1;
		Dress(self, lit);
		for (int i = 0; i < body.Size(); i++)
		{
			Dress(body[i], lit && (flashTic > 1 || (Level.maptime / 3 + i) % 2));
			if (IsSoft() && random[Serpent](0, 9) == 0) GleanArcade.Bits(body[i].pos + (0, 0, 20), 1, 1.5, 1, 18, 20, 3, 1);
		}
	}
	private void Dress(Actor a, bool lit)
	{
		if (lit)
		{
			a.A_SetRenderStyle(1, STYLE_AddShaded);
			a.SetShade(flashTic > 1 ? 0xffffff : 0xffb030);
		}
		else a.A_SetRenderStyle(1, STYLE_Normal);
	}

	private void Loses()
	{
		let b = body[body.Size() - 1];
		body.Pop();
		GleanArcade.Blast(b.pos + (0, 0, 22), 1.3, 26, random[Serpent](0, 5));
		b.A_StartSound(String.Format("glean/burst%d", random[Serpent](1, 4)), CHAN_AUTO, CHANF_DEFAULT, 1, 0.4);
		b.A_StartSound("glean/scalecrack2", CHAN_AUTO, CHANF_DEFAULT, 0.7, 0.4);
		b.Destroy();
		// the last one is always its tail
		if (body.Size() > 4 && mode != MODE_Dies) body[body.Size() - 1].SetState(body[body.Size() - 1].FindState("Tail"));
	}

	private void SpitsAt(DoomPlayer mo, int many)
	{
		A_StartSound("glean/spit", CHAN_WEAPON, CHANF_DEFAULT, 1, 0.3, frandom[Serpent](0.92, 1.08));
		Vector3 from = pos + (AngleToVector(turned, 40), 10);
		for (int i = 0; i < many; i++)
		{
			let o = Spawn("GleanVenom", from, NO_REPLACE);
			if (!o) continue;
			o.target = self;
			double way = VectorAngle(mo.pos.x - from.x, mo.pos.y - from.y) + (i - (many - 1) * 0.5) * 13, flat = (mo.pos.xy - from.xy).Length();
			o.angle = way;
			o.vel = (AngleToVector(way, 11), (mo.pos.z + 26 - from.z) / max(1, flat / 11));
			mo.ArcadeTurn(o, false);
		}
	}

	private void Touches(DoomPlayer mo)
	{
		if (Level.maptime < touchTic || mo.health <= 0 || mode == MODE_Comes || mode == MODE_Dies || mode == MODE_Hurt) return;
		bool bites = Meets(self, mo, 16);
		bool brushes = false;
		for (int i = 0; i < body.Size() && !bites && !brushes; i++) brushes = Meets(body[i], mo, 0);
		if (!bites && !brushes) return;
		touchTic = Level.maptime + (bites ? 34 : 17);
		mo.DamageMobj(self, self, bites ? BITE : BRUSH, 'Melee');
		mo.vel.xy += AngleToVector(bites ? turned : VectorAngle(mo.vel.x, mo.vel.y) + 180, bites ? 14 : 4);
		if (bites) mo.vel.z += 5;
	}
	private static bool Meets(Actor a, Actor b, double more) { return a.Distance2D(b) < a.radius + b.radius + more && a.pos.z < b.pos.z + b.height && b.pos.z < a.pos.z + a.height; }

	override int DamageMobj(Actor inflictor, Actor source, int damage, Name mod, int flags, double angle)
	{
		Hurt(self, source, damage);
		return 0;
	}
	override void OnDestroy()
	{
		for (int i = 0; i < body.Size(); i++) if (body[i]) body[i].Destroy();
		Super.OnDestroy();
	}
}

class GleanVenom : Actor
{
	Default
	{
		Radius 7;
		Height 9;
		Speed 11;
		DamageFunction 9;
		Projectile;
		+BRIGHT
		RenderStyle "Add";
		DeathSound "baron/shotx";
	}
	States
	{
	Spawn:
		BAL7 AB 4;
		Loop;
	Death:
		BAL7 CDE 5;
		Stop;
	}
}
