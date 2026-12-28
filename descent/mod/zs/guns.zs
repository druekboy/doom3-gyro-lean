// The two guns, and what the altars make of them.
class HellPoint : Actor { Default { +NOBLOCKMAP +NOGRAVITY +NOINTERACTION +DONTSPLASH Height 1; Radius 1; } States { Spawn: TNT1 A 2; Stop; } }

class HellGun : Weapon
{
	Default
	{
		+WEAPON.AMMO_OPTIONAL
		+WEAPON.NOALERT
		+WEAPON.NOAUTOFIRE
		Inventory.PickupMessage "";
	}
	int depth;

	HellRun Run() { return HellRun.Of(owner); }

	// it doesn't sound like a gun for long
	static double Voice(HellRun r, int g)
	{
		int n = r.Stage(g);
		return r.way[g] == 1 ? 1. - 0.06 * n : r.way[g] == 2 ? 1. - 0.08 * n : 1. + 0.07 * n;
	}
	static Sound Under(int way) { return way == 1 ? "demon/melee" : way == 2 ? "weapons/rocklx" : "skull/melee"; }

	static void Trail(Vector3 a, Vector3 b, color c, double size = 2.5)
	{
		Vector3 way = Level.Vec3Diff(a, b);
		int n = min(int(way.Length() / 9), 90);
		if (n < 1) return;
		FSpawnParticleParams p;
		p.color1 = c;
		p.style = STYLE_Add;
		p.flags = SPF_FULLBRIGHT;
		p.startalpha = 0.9;
		p.fadestep = -1;
		p.size = size;
		for (int i = 0; i < n; i++)
		{
			p.lifetime = 6 + i * 6 / n;
			p.pos = Level.Vec3Offset(a, way * (double(i) / n));
			Level.SpawnParticle(p);
		}
	}

	static void Mark(Vector3 at, double ang, double pit)
	{
		let p = Spawn("BulletPuff", at - (cos(ang) * cos(pit), sin(ang) * cos(pit), -sin(pit)) * 3, ALLOW_REPLACE);
		if (p) p.A_SprayDecal("BulletChip", 24, (0, 0, 0), (cos(ang) * cos(pit), sin(ang) * cos(pit), -sin(pit)));
	}

	// true = that killed it
	bool Hurt(Actor m, double damage, Vector3 at, double ang, Name type = 'Bullet')
	{
		if (!m || m.health <= 0) return false;
		if (!m.bNoBlood && !m.bInvulnerable) m.SpawnBlood(at, ang, int(damage));
		else Spawn("BulletPuff", at, ALLOW_REPLACE);
		m.DamageMobj(owner, owner, max(1, int(damage)), type, DMG_THRUSTLESS, ang);
		return !m || m.health <= 0;
	}

	// too hot: it hangs there and smokes
	action State HG_Hot(int g)
	{
		let r = HellRun.Of(self);
		if (!r || !r.TooHot(g))
		{
			A_WeaponOffset(0, 32);
			return ResolveState("Ready");
		}
		double dip = min(min(90 - r.locked, 10), min(r.locked, 10));
		A_WeaponOffset(frandom[Hell](-1, 1), 32 + 3.4 * dip);
		player.WeaponState |= WF_WEAPONSWITCHOK;
		if (r.locked % 5 == 0) A_SpawnParticle(0x606060, 0, 24, 7, angle, 22, frandom[Hell](-5, 5), 30, 0, 0, 1.4, 0, 0, 0, 0.6);
		return ResolveState(null);
	}

	static bool Before(Actor me, Actor m, double reach, double wide)
	{
		return m != me && m.bIsMonster && m.bShootable && m.health > 0 && me.Distance2D(m) - m.radius < reach && abs(deltaangle(me.angle, me.AngleTo(m))) < wide && me.CheckSight(m, SF_IGNOREVISIBILITY);
	}

	// Alt fire: what the gun has saved up goes out
	void Spend(HellRun r, int g)
	{
		int w = r.way[g];
		double n = r.juice[g];
		if (!w)
		{
			r.Say("It is still only a gun", "Something at an altar could change that");
			return;
		}
		if (r.TooHot(g) || r.Gorging(g)) return;
		if (w == 3 ? n < 1 : n < 30)
		{
			r.deny = 12;
			owner.A_StartSound("hell/click", CHAN_AUTO, CHANF_DEFAULT, 0.8, ATTN_NORM, 0.7);
			return;
		}
		r.lastGun = g;
		bool done = w == 1 ? Hunger(r, g, n) : w == 2 ? Vent(r, g, n) : Echoes(r, g, int(n));
		if (!done) { r.deny = 12; return; }
		let p = owner.player.FindPSprite(PSP_WEAPON);
		if (p && p.y <= WEAPONTOP + 16) owner.player.SetPsprite(PSP_WEAPON, FindState("Spend"));
	}

	bool Hunger(HellRun r, int g, double n)
	{
		if (n >= 96)
		{
			r.frenzy = HellRun.GORGE_LONG;
			r.frenzyGun = g;
			owner.A_StartSound("demon/sight", CHAN_AUTO, CHANF_DEFAULT, 1., ATTN_NORM, 0.7);
			owner.A_StartSound("hell/heart", CHAN_AUTO, CHANF_DEFAULT, 1., ATTN_NORM, 1.4);
			owner.A_SetBlend(0xa00000, 0.6, 40);
			owner.A_QuakeEx(2, 2, 2, 16, 0, 200, "", 0);
			return true;
		}
		// the nearest one in front: the pistol reaches far, the shotgun takes up to three
		int most = g ? 3 : 1;
		Array<Actor> who;
		let it = BlockThingsIterator.Create(owner, 420);
		while (it.Next())
		{
			let m = it.thing;
			if (!Before(owner, m, g ? 230 : 380, g ? 45 : 26)) continue;
			int i = 0;
			while (i < who.Size() && owner.Distance2D(who[i]) < owner.Distance2D(m)) i++;
			who.Insert(i, m);
		}
		if (!who.Size()) return false;
		r.Feed(g, -30);
		owner.A_StartSound("demon/melee", CHAN_AUTO, CHANF_DEFAULT, 1., ATTN_NORM, 0.8);
		for (int i = 0; i < min(most, who.Size()); i++)
		{
			let m = who[i];
			Vector3 at = m.pos + (0, 0, m.height * 0.6);
			Trail(owner.pos + (AngleToVector(owner.angle, 12), 30), at, 0xd01018, 7);
			Trail(owner.pos + (AngleToVector(owner.angle, 12), 27), at, 0x701010, 5);
			double pull = clamp(300. / max(m.mass, 1), 0.1, 1.) * 13;
			if (!m.bBoss) { m.vel.xy += AngleToVector(m.AngleTo(owner), pull); m.vel.z += pull * 0.25; }
			Hurt(m, g ? 45 : 65, at, owner.AngleTo(m), 'Melee');
			r.Heal(g ? 6 : 12);
		}
		owner.A_SetBlend(0x900000, 0.25, 12);
		return true;
	}

	bool Vent(HellRun r, int g, double n)
	{
		bool white = n >= 80;
		double reach = (g ? 250 : 330) * (white ? 1.45 : 1.), wide = (g ? 48 : 30) * (white ? 1.3 : 1.), dmg = n * (g ? 1.35 : 1.1) * (white ? 1.7 : 1.);
		r.juice[g] = 0;
		r.calm[g] = 0;
		owner.A_StartSound("weapons/rocklf", CHAN_AUTO, CHANF_DEFAULT, 1., ATTN_NORM, white ? 0.6 : 0.9);
		owner.A_StartSound("hell/hiss", CHAN_AUTO, CHANF_DEFAULT, 0.8);
		if (white) owner.A_StartSound("hell/cannon", CHAN_AUTO, CHANF_DEFAULT, 1., ATTN_NORM, 0.8);
		owner.A_SetBlend(white ? 0xffd080 : 0xff7010, white ? 0.6 : 0.35, 18);
		owner.A_QuakeEx(white ? 4 : 2, white ? 4 : 2, white ? 4 : 2, 14, 0, 300, "", 0);
		int flames = white ? 46 : 24;
		for (int i = 0; i < flames; i++)
		{
			double a = owner.angle + frandom[Hell](-wide, wide) * 0.9, v = frandom[Hell](0.35, 1.) * reach / 13;
			let f = Spawn("HellBlast", owner.pos + (AngleToVector(a, 20), 18 + frandom[Hell](0, 12)));
			if (f) f.vel = (AngleToVector(a, v), frandom[Hell](-0.6, 1.4));
		}
		Array<Actor> who;
		let it = BlockThingsIterator.Create(owner, reach + 80);
		while (it.Next()) if (Before(owner, it.thing, reach, wide)) who.Push(it.thing);
		for (int i = 0; i < who.Size(); i++)
		{
			let m = who[i];
			if (!m) continue;
			double ang = owner.AngleTo(m), near = 1.2 - 0.5 * owner.Distance2D(m) / reach;
			HellBurn.Light(m, owner, 1);
			bool dead = Hurt(m, dmg * near, m.pos + (0, 0, m.height / 2), ang, 'Fire');
			if (white && m && !m.bBoss) HellThrown.Start(m, owner, ang, 30, dead);
		}
		return true;
	}

	bool Echoes(HellRun r, int g, int n)
	{
		Array<Actor> who;
		let it = BlockThingsIterator.Create(owner, 1300);
		while (it.Next()) if (Before(owner, it.thing, 1300, 100)) who.Push(it.thing);
		if (!who.Size()) return false;
		r.juice[g] = 0;
		bool full = n >= 6;
		if (full)
		{
			for (int i = 0; i < who.Size(); i++) GleanStun.Give(who[i], who[i].bBoss ? 40 : 140);
			owner.A_SetBlend(0x5090ff, 0.65, 50);
			owner.A_StartSound("hell/bell", CHAN_AUTO, CHANF_DEFAULT, 1., ATTN_NORM, 1.6);
		}
		else owner.A_SetBlend(0x5090ff, 0.25, 15);
		owner.A_StartSound("skull/melee", CHAN_AUTO, CHANF_DEFAULT, 1., ATTN_NORM, 1.4);
		for (int i = 0; i < n; i++)
		{
			let e = HellEcho(Spawn("HellEcho", owner.pos + (AngleToVector(owner.angle, 16), 32)));
			if (!e) continue;
			e.to = who[(i + random[Hell](0, who.Size() - 1)) % who.Size()];
			if (i < who.Size()) e.to = who[i];
			e.gun = self;
			e.kind = g;
			e.damage_ = (g ? 48 : 40) * (full ? 1.4 : 1.);
			double a = owner.angle + (i - (n - 1) / 2.) * 34;
			e.vel = (AngleToVector(a, 11), 3 + (i % 2) * 2);
		}
		return true;
	}

	Actor Nearest(Vector3 from, double reach, Actor but, Actor eye)
	{
		Actor best;
		double least = reach;
		let it = BlockThingsIterator.CreateFromPos(from.x, from.y, from.z, 128, reach, false);
		while (it.Next())
		{
			let m = it.thing;
			if (m == but || !m.bIsMonster || !m.bShootable || m.health <= 0 || m.bDormant) continue;
			double d = Level.Vec3Diff(from, m.pos + (0, 0, m.height / 2)).Length();
			if (d >= least || !eye.CheckSight(m, SF_IGNOREVISIBILITY)) continue;
			least = d;
			best = m;
		}
		return best;
	}
}

class HellPistol : HellGun
{
	int shots;
	Default
	{
		Weapon.SlotNumber 2;
		Weapon.SelectionOrder 1900;
		Weapon.AmmoType "HellRounds";
		Weapon.AmmoGive 12;
		Weapon.AmmoUse 0;
		Tag "Pistol";
	}

	action State HP_Ready()
	{
		let r = invoker.Run();
		if (r && r.TooHot(0)) return ResolveState("Hot");
		if (CountInv("HellRounds") <= 0) return ResolveState("Reload");
		// quiet for a while: a full one goes in
		if (++invoker.depth > 70 && CountInv("HellRounds") < (r && r.Has(0, 4) ? 24 : 12)) { invoker.depth = 0; return ResolveState("Reload"); }
		if (r && r.Has(0, 4) && !player.FindPSprite(30)) player.SetPsprite(30, invoker.FindState("Left"));
		A_WeaponReady();
		return ResolveState(null);
	}

	action void HP_Hand()
	{
		let p = player.FindPSprite(30);
		if (!p) return;
		p.bFlip = p.bMirror = true;
		let m = player.FindPSprite(PSP_WEAPON);
		if (m) { p.x = -46; p.y = m.y - WEAPONTOP; }
	}

	action void HP_Shot()
	{
		let g = HellPistol(invoker);
		let r = g.Run();
		if (!r) return;
		g.depth = 0;
		int left = CountInv("HellRounds");
		if (left <= 0) return;
		bool any = false;
		TakeInventory("HellRounds", 1, true);
		r.lastGun = 0;
		bool last = left == 1 && r.Has(0, 2);
		double dmg = 20 * (last ? 6 : 1) * (r.Has(0, 5) && r.still >= 35 ? 2 : 1);
		player.mo.PlayAttacking2();
		SoundAlert(self);
		A_StartSound(last ? "hell/cannon" : "weapons/pistol", CHAN_WEAPON, CHANF_DEFAULT, 1., ATTN_NORM, HellGun.Voice(r, 0));
		if (r.Stage(0) >= 3) A_StartSound(HellGun.Under(r.way[0]), CHAN_AUTO, CHANF_DEFAULT, 0.4, ATTN_NORM, 1.5);
		bool twin = r.Has(0, 4) && g.shots % 2;
		g.shots++;
		if (twin) player.SetPsprite(31, g.FindState("LeftFlash"));
		else A_GunFlash();
		if (last) A_QuakeEx(2, 2, 2, 8, 0, 200, "", 0);
		double pit = BulletSlope(), ang = angle, off = player.mo.AttackZOffset * player.crouchfactor + height / 2 - floorclip;
		Vector3 from = pos + (0, 0, off);
		Actor skip = self;
		HellPoint pt;
		for (int i = 0; i < (last ? 8 : 1); i++)
		{
			FLineTraceData h;
			bool hit = i == 0 ? LineTrace(ang, 4096, pit, 0, off, 0, 0, h) : pt.LineTrace(ang, 4096, pit, 0, 0, 0, 0, h);
			if (!hit) break;
			if (last) HellGun.Trail(from, h.HitLocation, 0xffc040, 4);
			if (h.HitType != FLineTraceData.TRACE_HitActor)
			{
				if (h.HitType != FLineTraceData.TRACE_HasHitSky) HellGun.Mark(h.HitLocation, ang, pit);
				break;
			}
			let m = h.HitActor;
			any |= m && m.bIsMonster;
			g.Bite(m, dmg, h.HitLocation, ang, 0);
			if (!last || !m) break;
			// go on behind it
			Vector3 way = (cos(ang) * cos(pit), sin(ang) * cos(pit), -sin(pit));
			from = h.HitLocation + way * (m.radius * 2.2);
			pt = HellPoint(Spawn("HellPoint", from));
		}
		r.Fired(0, any);
	}

	// one bullet in one demon, and everything that comes from it
	void Bite(Actor m, double dmg, Vector3 at, double ang, int step)
	{
		let r = Run();
		if (!m || !r) return;
		if (!m.bIsMonster) { Hurt(m, dmg, at, ang); return; }
		if (r.Has(0, 0) && m.health > 0)
		{
			let k = HellMark(m.FindInventory("HellMark"));
			if (!k) { m.GiveInventory("HellMark", 1); k = HellMark(m.FindInventory("HellMark")); }
			if (k && ++k.hits >= 3)
			{
				k.hits = 0;
				dmg *= 3;
				m.A_StartSound("hell/mark", CHAN_AUTO);
				for (int i = 0; i < 24; i++) m.A_SpawnParticle(0xff2010, SPF_FULLBRIGHT | SPF_RELATIVE, 14, 4, i * 15, m.radius, 0, m.height * 0.6, 3);
			}
		}
		Vector3 mid = m.pos + (0, 0, m.height / 2);
		double away = m.Distance2D(owner);
		bool dead = Hurt(m, dmg, at, ang);
		if (step == 0) r.Landed(0, m, dmg, dead, away);
		if (!dead) return;
		if (r.Has(0, 6)) owner.GiveBody(r.who == HellRun.WHO_Convict ? min(3, max(0, 50 - owner.health)) : 3, r.who == HellRun.WHO_Convict ? 50 : 100);
		if (step >= 6) return;
		if (r.Has(0, 3)) Burst(m, mid, step);
		if (r.Has(0, 1))
		{
			let pt = Spawn("HellPoint", mid);
			let n = pt ? Nearest(mid, 700, m, pt) : null;
			if (n)
			{
				Vector3 to = n.pos + (0, 0, n.height * 0.6);
				Trail(mid, to, 0xffe080);
				n.A_StartSound("hell/ping", CHAN_AUTO, CHANF_DEFAULT, 0.8, ATTN_NORM, 1. + step * 0.12);
				Bite(n, max(dmg * 0.8, 16), to, atan2(to.y - mid.y, to.x - mid.x), step + 1);
			}
		}
	}

	void Burst(Actor who, Vector3 at, int step)
	{
		if (who)
		{
			let x = who.FindState("XDeath");
			if (x && who.health <= 0) who.SetState(x);
			who.A_StartSound("misc/gibbed", CHAN_AUTO);
			for (int i = 0; i < 14; i++)
			{
				let b = Spawn("Blood", at, ALLOW_REPLACE);
				if (b) b.vel = (frandom[Hell](-7, 7), frandom[Hell](-7, 7), frandom[Hell](1, 7));
			}
		}
		Array<Actor> near;
		let it = BlockThingsIterator.CreateFromPos(at.x, at.y, at.z, 96, 130, false);
		while (it.Next())
		{
			let m = it.thing;
			if (m != who && m.bIsMonster && m.bShootable && m.health > 0 && Level.Vec3Diff(at, m.pos + (0, 0, m.height / 2)).Length() - m.radius < 110) near.Push(m);
		}
		for (int i = 0; i < near.Size(); i++)
		{
			let m = near[i];
			if (!m || m.health <= 0) continue;
			Vector3 mid = m.pos + (0, 0, m.height / 2);
			if (Hurt(m, 45, mid, atan2(mid.y - at.y, mid.x - at.x)) && step < 6) Burst(m, mid, step + 1);
		}
	}

	States
	{
	Ready:
		PISG A 1 HP_Ready;
		Loop;
	Deselect:
		TNT1 A 0 { player.SetPsprite(30, null); player.SetPsprite(31, null); }
	Lower:
		PISG A 1 A_Lower;
		Loop;
	Select:
		PISG A 1 A_Raise;
		Loop;
	Fire:
		PISG A 0 A_JumpIf(invoker.Run() && invoker.Run().TooHot(0), "Hot");
		PISG A 0 A_JumpIf(CountInv("HellRounds") <= 0, "Reload");
		PISG A 0 { if (HellRun.Of(self) && HellRun.Of(self).Has(0, 4)) return ResolveState("Pair"); return ResolveState(null); }
		PISG A 1;
		PISG B 4 HP_Shot;
		PISG C 3;
		PISG B 3;
		PISG A 0 A_ReFire;
		Goto Ready;
	Hot:
		PISG A 1 HG_Hot(0);
		Loop;
	Spend:
		PISG B 3 A_WeaponOffset(0, 12, WOF_ADD);
		PISG C 4 A_WeaponOffset(0, -8, WOF_ADD);
		PISG B 4 A_WeaponOffset(0, 32);
		Goto Ready;
	Pair:
		PISG A 0 A_JumpIf(invoker.shots % 2, "PairLeft");
		PISG B 3 HP_Shot;
		PISG C 2;
		PISG B 2;
		PISG A 0 A_ReFire;
		Goto Ready;
	PairLeft:
		PISG A 7 { player.SetPsprite(30, invoker.FindState("LeftFire")); HP_Shot(); }
		PISG A 0 A_ReFire;
		Goto Ready;
	Left:
		PISG A 1 HP_Hand;
		Loop;
	LeftFire:
		PISG B 1 HP_Hand; PISG B 1 HP_Hand; PISG B 1 HP_Hand; PISG C 1 HP_Hand; PISG C 1 HP_Hand; PISG B 1 HP_Hand;
		Goto Left;
	LeftFlash:
		PISF A 1 Bright { let p = player.FindPSprite(31); if (p) { p.bFlip = p.bMirror = true; p.x = -46; } A_Light1(); }
		PISF A 4 Bright;
		TNT1 A 1 A_Light0;
		Stop;
	Reload:
		PISG A 0 { player.SetPsprite(30, null); invoker.depth = 0; }
		PISG AAAAA 2 A_WeaponOffset(0, 9, WOF_ADD);
		PISG A 10 A_StartSound("hell/click", CHAN_AUTO);
		PISG A 6 { A_StartSound("weapons/shotgr", CHAN_AUTO, CHANF_DEFAULT, 0.6, ATTN_NORM, 1.7); GiveInventory("HellRounds", 24); }
		PISG AAAAA 2 A_WeaponOffset(0, -9, WOF_ADD);
		PISG A 0 A_WeaponOffset(0, 32);
		Goto Ready;
	Flash:
		PISF A 5 Bright A_Light1;
		Goto LightDone;
	Spawn:
		CLIP A -1;
		Stop;
	}
}

class HellMark : Inventory { int hits; Default { +INVENTORY.UNDROPPABLE } }

class HellShotgun : HellGun
{
	bool quick;				// Glutton: the next one is in already
	Default
	{
		Weapon.SlotNumber 3;
		Weapon.SelectionOrder 1300;
		Weapon.AmmoType "HellShells";
		Weapon.AmmoGive 0;
		Weapon.AmmoUse 1;
		Tag "Shotgun";
	}

	action void HS_Blast(bool again = false)
	{
		let g = HellShotgun(invoker);
		let r = g.Run();
		if (!r) return;
		if (!again)
		{
			TakeInventory("HellShells", 1, true);
			g.quick = false;
		}
		r.lastGun = 1;
		player.mo.PlayAttacking2();
		SoundAlert(self);
		A_StartSound("weapons/shotgf", CHAN_WEAPON, CHANF_DEFAULT, 1., ATTN_NORM, HellGun.Voice(r, 1) * (again ? 0.88 : 1.));
		if (r.Stage(1) >= 3) A_StartSound(HellGun.Under(r.way[1]), CHAN_AUTO, CHANF_DEFAULT, 0.45, ATTN_NORM, 1.1);
		A_GunFlash();
		A_WeaponOffset(0, 8, WOF_ADD);
		double slope = BulletSlope(), off = player.mo.AttackZOffset * player.crouchfactor + height / 2 - floorclip, wide = r.Has(1, 6) ? 1.9 : 5.6;
		int n = 7 + (r.Has(1, 5) ? r.marrow : 0);
		// first see where they all go, then hurt everyone once
		Array<Actor> who;
		Array<double> much;
		Array<double> ats;
		for (int i = 0; i < n; i++)
		{
			double ang = angle + frandom[Hell](-wide, wide), pit = slope + frandom[Hell](-wide, wide) * 0.25, dmg = 10 + frandom[Hell](-2, 2);
			FLineTraceData h;
			bool hit = LineTrace(ang, 3000, pit, 0, off, 0, 0, h);
			Vector3 from = pos + (0, 0, off);
			for (int b = 0; hit; b++)
			{
				if (r.Has(1, 0) && i % 2 == 0) HellGun.Trail(from, h.HitLocation, 0xff6010, 3);
				else if (b > 0) HellGun.Trail(from, h.HitLocation, 0xe8e0c0, 2);
				if (h.HitType == FLineTraceData.TRACE_HitActor)
				{
					let m = h.HitActor;
					if (m == self) break;
					int k = who.Find(m);
					if (k == who.Size()) { who.Push(m); much.Push(0); ats.Push(h.HitLocation.x); ats.Push(h.HitLocation.y); ats.Push(h.HitLocation.z); }
					much[k] += dmg;
					break;
				}
				if (h.HitType == FLineTraceData.TRACE_HasHitSky) break;
				HellGun.Mark(h.HitLocation, ang, pit);
				if (!r.Has(1, 1) || b >= 2) break;
				// off the wall: towards flesh if there is any, else like light from a mirror
				Vector3 way = (cos(ang) * cos(pit), sin(ang) * cos(pit), -sin(pit));
				from = h.HitLocation - way * 4;
				let pt = Spawn("HellPoint", from);
				if (!pt) break;
				let m = g.Nearest(from, 900, null, pt);
				if (m)
				{
					Vector3 to = m.pos + (frandom[Hell](-8, 8), frandom[Hell](-8, 8), m.height * 0.55) - from;
					ang = atan2(to.y, to.x);
					pit = -atan2(to.z, to.xy.Length());
				}
				else if (h.HitType == FLineTraceData.TRACE_HitWall && h.HitLine) ang = 2 * atan2(h.HitLine.delta.y, h.HitLine.delta.x) - ang;
				else pit = -pit;
				hit = pt.LineTrace(ang, 1500, pit, 0, 0, 0, 0, h);
			}
		}
		bool gulp = false, any = false;
		for (int k = 0; k < who.Size(); k++)
		{
			let m = who[k];
			if (!m) continue;
			Vector3 at = (ats[k * 3], ats[k * 3 + 1], ats[k * 3 + 2]);
			double ang = AngleTo(m), away = Distance2D(m);
			bool mon = m.bIsMonster;
			if (r.Has(1, 0) && mon) HellBurn.Light(m, self, 1);
			bool dead = g.Hurt(m, much[k], at, ang);
			if (mon) { any = true; r.Landed(1, m, much[k], dead, away); }
			if (r.Has(1, 3) && m && mon && !m.bBoss) HellThrown.Start(m, self, ang, much[k], dead);
			if (dead && mon)
			{
				if (r.Has(1, 2) && away < 220) gulp = true;
				if (r.Has(1, 5)) r.marrow = min(r.marrow + 1, 10);
			}
		}
		if (!again) r.Fired(1, any);
		if (gulp && !g.quick)
		{
			g.quick = true;
			GiveInventory("HellShells", 1);
			A_StartSound("misc/w_pkup", CHAN_AUTO, CHANF_DEFAULT, 0.7, ATTN_NORM, 1.3);
		}
	}

	action State HS_Second()
	{
		let r = invoker.Run();
		if (r && r.Has(1, 4)) return ResolveState("Second");
		return ResolveState("After");
	}

	States
	{
	Ready:
		SHTG A 1 { if (invoker.Run() && invoker.Run().TooHot(1)) return ResolveState("Hot"); A_WeaponReady(); return ResolveState(null); }
		Loop;
	Deselect:
		SHTG A 1 A_Lower;
		Loop;
	Select:
		SHTG A 1 A_Raise;
		Loop;
	Fire:
		SHTG A 0 A_JumpIf(invoker.Run() && invoker.Run().TooHot(1), "Hot");
		SHTG A 0 A_JumpIf(CountInv("HellShells") <= 0, "Empty");
		SHTG A 3;
		SHTG A 4 HS_Blast;
		SHTG A 0 HS_Second;
	Second:
		SHTG A 5 HS_Blast(true);
	After:
		SHTG A 0 A_WeaponOffset(0, 32);
		SHTG A 0 A_JumpIf(invoker.quick, "Gulp");
		SHTG A 3;
		SHTG BC 5;
		SHTG D 4;
		SHTG CB 5;
		SHTG A 3;
		SHTG A 4 A_ReFire;
		Goto Ready;
	Hot:
		SHTG A 1 HG_Hot(1);
		Loop;
	Spend:
		SHTG A 3 A_WeaponOffset(0, 14, WOF_ADD);
		SHTG A 4 A_WeaponOffset(0, -9, WOF_ADD);
		SHTG A 4 A_WeaponOffset(0, 32);
		Goto Ready;
	Gulp:
		SHTG A 5;
		SHTG A 0 A_ReFire;
		Goto Ready;
	Empty:
		SHTG A 18 A_StartSound("hell/click", CHAN_WEAPON);
		SHTG A 0 A_SelectWeapon("HellPistol");
		Goto Ready;
	Flash:
		SHTF A 4 Bright A_Light1;
		SHTF B 3 Bright A_Light2;
		Goto LightDone;
	Spawn:
		SHOT A -1;
		Stop;
	}
}

// Dragon's breath
class HellBurn : Inventory
{
	int left, gen;
	Actor by;
	Default { +INVENTORY.UNDROPPABLE }
	static void Light(Actor m, Actor who, int gen)
	{
		if (!m || m.health <= 0) return;
		let b = HellBurn(m.FindInventory("HellBurn"));
		if (!b)
		{
			m.GiveInventory("HellBurn", 1);
			b = HellBurn(m.FindInventory("HellBurn"));
			if (!b) return;
			b.gen = gen;
		}
		b.by = who;
		b.left = 105;
	}
	override void DoEffect()
	{
		if (!owner) return;
		if (left <= 0 || owner.waterlevel > 1) { Destroy(); return; }
		left--;
		if (left % 5 == 0)
		{
			let f = Spawn("HellFlame", owner.pos + (frandom[Hell](-1, 1) * owner.radius * 0.7, frandom[Hell](-1, 1) * owner.radius * 0.7, frandom[Hell](0, 0.5) * owner.height), ALLOW_REPLACE);
			if (f) f.vel = owner.vel + (0, 0, 1.2);
		}
		if (left % 12 == 0 && owner.health > 0)
		{
			let r = HellRun.Of(by);
			if (r) r.lastGun = 1;
			owner.DamageMobj(null, by, 6, 'Fire', DMG_THRUSTLESS | DMG_NO_PAIN);
		}
		if (left % 20 == 0 && gen < 3 && owner)
		{
			let it = BlockThingsIterator.Create(owner, 80);
			while (it.Next())
			{
				let m = it.thing;
				if (m != owner && m.bIsMonster && m.health > 0 && m.Distance3D(owner) < owner.radius + m.radius + 28 && !m.FindInventory("HellBurn")) { Light(m, by, gen + 1); break; }
			}
		}
	}
	override void OwnerDied() { left = min(left, 60); }
}
class HellFlame : Actor
{
	Default { +NOBLOCKMAP +NOGRAVITY +NOINTERACTION +BRIGHT RenderStyle "Add"; Alpha 0.85; Scale 0.45; }
	States { Spawn: FIRE ABCDEFGH 2 Bright A_FadeOut(0.09); Stop; }
}

// Nailed: on its way to a wall
class HellThrown : Thinker
{
	Actor who, by;
	double much;
	Vector2 last;
	int age;
	static void Start(Actor m, Actor by, double ang, double much, bool dead)
	{
		let t = new("HellThrown");
		t.who = m;
		t.by = by;
		t.much = much;
		double weight = clamp(sqrt(200. / max(m.mass, 1)), 0.35, 1.2);
		t.last = Actor.AngleToVector(ang, clamp(9 + much * 0.2, 9, 24) * weight);
		m.vel.xy = t.last;
		m.vel.z = max(m.vel.z, 3.5 * weight);
	}
	override void Tick()
	{
		if (!who || ++age > 26) { Destroy(); return; }
		double now = who.vel.xy.Length(), was = last.Length();
		if (age > 1 && was > 5 && now < was * 0.4)
		{
			who.A_StartSound("misc/gibbed", CHAN_AUTO, CHANF_DEFAULT, 0.7);
			for (int i = 0; i < 8; i++)
			{
				let b = Actor.Spawn("Blood", who.pos + (0, 0, who.height / 2), ALLOW_REPLACE);
				if (b) b.vel = (frandom[Hell](-4, 4), frandom[Hell](-4, 4), frandom[Hell](1, 5));
			}
			let r = HellRun.Of(by);
			if (r) r.lastGun = 1;
			if (who.health > 0) who.DamageMobj(null, by, int(much), 'Melee', DMG_THRUSTLESS);
			else if (who.FindState("XDeath")) who.SetStateLabel("XDeath");
			Destroy();
			return;
		}
		last = who.vel.xy;
	}
}

class HellBlast : Actor
{
	Default { +NOGRAVITY +NOBLOCKMAP +BRIGHT +DONTSPLASH Radius 4; Height 6; RenderStyle "Add"; Alpha 0.95; Scale 0.4; }
	override void Tick()
	{
		Super.Tick();
		vel *= 0.93;
		scale *= 1.05;
	}
	States { Spawn: FIRE ABCDEFGH 2 Bright A_FadeOut(0.08); Stop; }
}

class HellEcho : Actor
{
	Actor to;
	HellGun gun;
	int age, kind;
	double damage_;
	Default { +NOGRAVITY +NOBLOCKMAP +NOINTERACTION +BRIGHT RenderStyle "Add"; Scale 0.3; Alpha 0.9; }
	override void Tick()
	{
		Super.Tick();
		if (++age > 140 || !gun || !gun.owner) { Destroy(); return; }
		if (age > 9)
		{
			if (!to || to.health <= 0)
			{
				to = gun.Nearest(pos, 900, null, self);
				if (!to) { Destroy(); return; }
			}
			Vector3 way = to.pos + (0, 0, to.height * 0.6) - pos;
			double d = way.Length(), v = min(8 + age * 0.9, 34);
			if (d < v + to.radius)
			{
				let r = HellRun.Of(gun.owner);
				if (r) r.lastGun = kind;
				to.A_StartSound("hell/ping", CHAN_AUTO, CHANF_DEFAULT, 1., ATTN_NORM, 1.6);
				for (int i = 0; i < 16; i++) A_SpawnParticle(0x70b8ff, SPF_FULLBRIGHT, 18, 4, i * 22, 0, 0, 0, 4, 0, frandom[Hell](-2, 3));
				gun.Hurt(to, damage_, pos, atan2(way.y, way.x), 'Bullet');
				Destroy();
				return;
			}
			vel = vel * 0.6 + way / d * v * 0.4;
		}
		SetOrigin(pos + vel, true);
		A_SpawnParticle(0x60a8ff, SPF_FULLBRIGHT, 16, 5);
		A_SpawnParticle(0xd0e8ff, SPF_FULLBRIGHT, 8, 3);
	}
	States { Spawn: SOUL ABCD 3 Bright; Loop; }
}
