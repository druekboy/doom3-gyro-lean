// Gyro Lean: the melee button (+user2). In a slide it is a kick. On foot the light guns hit with their stock, with the
// heavy ones and the fists it is a kick too. A kick never stops the gun, and neither blow gives you a shot sooner: the
// reload goes on underneath.
class GleanLegs : Actor
{
	States(Actor, Overlay, Weapon)
	{
	Spawn:
		TNT1 A -1;
		Stop;
	Slide:
		GLSL A -1;
		GLSL B -1;
		GLSL C -1;
		GLSL D -1;
		GLSL E -1;
		GLSL F -1;
		GLSL G -1;
		Stop;
	Kick:
		GLKI A -1;
		GLKI B -1;
		GLKI C -1;
		GLKI D -1;
		GLKI E -1;
		Stop;
	}
}

extend class DoomPlayer
{
	bool hopMeleeOld;
	int hopMeleeAsk;				// pressed, waits for the last one to end
	int hopKicking;					// tics into a kick, 0 = none
	bool hopKickLow;				// from a slide
	int hopButt;					// tics into a blow with the gun
	int hopButtDebt;				// how far the reload underneath has got meanwhile
	int hopButtTics;				// what was left of the frame it stopped in
	State hopButtState;
	Weapon hopButtGun;
	Vector2 hopWas;					// how fast a slide was before something stopped it
	int hopWasTic;
	bool hopMeleeDoor;				// this one has opened its door
	transient Array<Actor> hopStruck;
	int hopLegIn, hopLegShown;
	const PSP_LEGS = -1;			// behind the gun
	const KICK_TICS = 13;
	const BUTT_TICS = 11;
	const SLIDE_HEIGHT = 32;

	// opens it if a hand could, and has it at a slide's height within so many tics. The engine says no to locked
	// ones, secret ones and those that belong to a switch
	native static bool KickDoor(Actor who, Line what, int side, double room, int within);

	static bool ButtGun(Weapon w)
	{
		return w is "Pistol" || w is "Shotgun" || w is "SuperShotgun" || w is "Chainsaw";
	}

	// How far into its fire or alt fire a gun is: past the shot, so that all it still does is reload?
	bool ShotOut(bool alt = false)
	{
		let w = player.ReadyWeapon;
		let psp = player.FindPSprite(PSP_WEAPON);
		if (!w || !psp || !psp.CurState || hopCharge > 0) return false;
		State now = hopButt > 0 && hopButtState ? hopButtState : psp.CurState;
		int left = hopButt > 0 ? hopButtTics : psp.Tics;
		int shot = -1;
		State from = w.FindState("Fire");
		if (w is "Shotgun" || w is "SuperShotgun" || w is "RocketLauncher" || w is "PlasmaRifle" || w is "Fist") shot = 1;
		else if (w is "BFG9000" || w is "Pistol") shot = 2;
		if (shot < 0 || !from || !now.InStateSequence(from))
		{
			from = w.FindState("Alt");
			if (!alt || !from || !now.InStateSequence(from)) return false;
			shot = w is "Shotgun" || w is "SuperShotgun" || w is "Fist" || w is "ID24CalamityBlade" ? 1 : w is "BFG9000" ? 2 : w is "Chainsaw" ? 36 : 0;
		}
		int at = from.DistanceTo(now);
		return at > shot || at == shot && left <= now.Tics - 3;
	}

	bool Reloading()
	{
		return !(player.ReadyWeapon is "Fist") && player.PendingWeapon == WP_NOCHANGE && ShotOut();
	}

	// Changing guns doesn't wait for the reload either. But the gun remembers: what was missing is still missing when
	// you come back too soon.
	const LEFT_MOST = 6;
	Weapon hopLeftGun[LEFT_MOST];
	State hopLeftState[LEFT_MOST];
	int hopLeftTics[LEFT_MOST], hopLeftAt[LEFT_MOST];
	int hopLeftNext;
	Weapon hopLeftLast;

	void SwapGun()
	{
		let w = player.ReadyWeapon;
		if (!w) return;
		let psp = player.FindPSprite(PSP_WEAPON);
		if (!psp || !psp.CurState) return;
		if (player.PendingWeapon != WP_NOCHANGE && player.PendingWeapon != w && hopSlam <= 0 && !(hopButt > 0 && hopButt < 6) && ShotOut(true))
		{
			if (!(w is "Fist") && !(w is "Chainsaw"))
			{
				int i = 0;
				while (i < LEFT_MOST && hopLeftGun[i] != w) i++;
				if (i == LEFT_MOST)
				{
					i = hopLeftNext;
					hopLeftNext = (i + 1) % LEFT_MOST;
				}
				hopLeftGun[i] = w;
				hopLeftState[i] = hopButt > 0 ? hopButtState : psp.CurState;
				hopLeftTics[i] = hopButt > 0 ? hopButtTics : psp.Tics;
				hopLeftAt[i] = Level.maptime - hopButt;
				// never the shot itself again
				State from = w.FindState("Fire");
				if (!hopLeftState[i].InStateSequence(from)) from = w.FindState("Alt");
				int shot = w is "BFG9000" || w is "Pistol" && from == w.FindState("Fire") ? 2 : w is "Shotgun" || w is "SuperShotgun" || w is "ID24CalamityBlade" || from == w.FindState("Fire") ? 1 : 0;
				if (from.DistanceTo(hopLeftState[i]) <= shot && hopLeftState[i].NextState)
				{
					hopLeftState[i] = hopLeftState[i].NextState;
					hopLeftTics[i] += hopLeftState[i].Tics;
				}
			}
			ButtEnd(false);
			player.refire = 0;
			player.SetPsprite(PSP_FLASH, null);
			player.extralight = 0;
			DropWeapon();
			return;
		}
		// up again: the rest of the reload, less the time you were away
		if (hopLeftLast != w)
		{
			State ready = w.FindState("Ready");
			if (!ready || !psp.CurState.InStateSequence(ready)) return;
			hopLeftLast = w;
			for (int i = 0; i < LEFT_MOST; i++)
			{
				if (hopLeftGun[i] != w) continue;
				int gone = Level.maptime - hopLeftAt[i];
				State at = hopLeftState[i];
				int rest = at ? hopLeftTics[i] : 0;
				hopLeftGun[i] = null;
				if (gone < 0 || !at) break;
				// a glance over what is still to come
				State s = at;
				while (gone > 0 && s)
				{
					int now = max(rest, 0);
					if (now > gone) { rest = now - gone; gone = 0; break; }
					gone -= now;
					State n = s.NextState;
					if (!n || n.InStateSequence(ready)) { s = null; break; }
					s = n;
					rest = s.Tics;
				}
				if (!s) break;
				player.SetPsprite(PSP_WEAPON, s);
				psp = player.FindPSprite(PSP_WEAPON);
				if (psp && psp.CurState == s) psp.Tics = max(rest, 1);
				break;
			}
		}
	}

	void MeleeButton()
	{
		bool now = !!(player.cmd.buttons & BT_USER2);
		if (now && !hopMeleeOld) hopMeleeAsk = 8;
		hopMeleeOld = now;
		if (hopMeleeAsk <= 0) return;
		hopMeleeAsk--;
		if (hopKicking > 0 || hopButt > 0 || hopMount != 0 || hopBeam > 0 || hopSlam > 0) return;
		let w = player.ReadyWeapon;
		let psp = player.FindPSprite(PSP_WEAPON);
		bool kick = hopSliding || !ButtGun(w);
		if (!kick && (!psp || !psp.CurState || psp.y > WEAPONTOP + 1 || player.PendingWeapon != WP_NOCHANGE)) return;
		hopMeleeAsk = 0;
		hopStruck.Clear();
		hopMeleeDoor = false;
		if (kick)
		{
			hopKicking = 1;
			hopKickLow = hopSliding;
		}
		else
		{
			hopButt = 1;
			hopButtGun = w;
			hopButtState = psp.CurState;
			hopButtTics = psp.Tics;
			hopButtDebt = 0;
		}
		A_StartSound("glean/whoosh", CHAN_AUTO, CHANF_DEFAULT, 0.7, ATTN_NORM, kick ? 0.9 : 1.15);
		MeleeDoor(true);
	}

	// Pressed at the last moment it is a perfect one.
	void MeleeDoor(bool first)
	{
		if (hopMeleeDoor) return;
		double speed = vel.xy.Length();
		// a blink too late, against the door already: you still get through
		bool late = speed < 2 && hopWasTic > 0 && Level.maptime - hopWasTic >= 0 && Level.maptime - hopWasTic <= 5;
		double reach = radius + (hopSliding ? min(44 + 6 * speed, 150) : 52);
		FLineTraceData d;
		for (int i = 0; i < 2; i++)
		{
			double way = i == 0 ? angle : speed > 1 ? VectorAngle(vel.x, vel.y) : angle;
			if (i == 1 && (speed <= 1 || abs(deltaangle(way, angle)) < 3)) break;
			if (!LineTrace(way, reach, 0, TRF_THRUACTORS, SLIDE_HEIGHT - 4, 0, 0, d) || d.HitType != TRACE_HitWall || !d.HitLine) continue;
			double far = max(d.Distance - radius, 0);
			int within = late ? 1 : speed > 1 ? int(far / speed) : 3;
			if (!KickDoor(self, d.HitLine, d.LineSide, SLIDE_HEIGHT, clamp(within, 0, 3))) continue;
			hopMeleeDoor = true;
			if (late)
			{
				vel.xy = hopWas * 0.9;
				hopBoost = 12;
				hopWasTic = 0;
			}
			bool perfect = first && hopSliding && speed > HOP_NOW * 0.9 && far <= speed * 5;
			A_StartSound("glean/bang", CHAN_AUTO, CHANF_DEFAULT, perfect ? 1. : 0.7, ATTN_NORM, perfect ? 0.85 : 1.1);
			A_QuakeEx(perfect ? 2 : 1, perfect ? 2 : 1, perfect ? 2 : 1, perfect ? 8 : 4, 0, 64, "", QF_SCALEDOWN);
			for (int n = perfect ? 7 : 3; n > 0; n--) Spawn("GleanDust", d.HitLocation - (AngleToVector(way, 6), 0) + (AngleToVector(way + 90, frandom[Kick](-40, 40)), frandom[Kick](-20, 12)), ALLOW_REPLACE);
			if (perfect)
			{
				ChainAdd();
				player.BonusCount = max(player.BonusCount, 8);
				DoorShove(way, far + radius);
			}
			return;
		}
	}

	// whoever stood right behind it
	void DoorShove(double way, double far)
	{
		Array<Actor> who;
		let it = BlockThingsIterator.Create(self, far + 200);
		while (it.Next())
		{
			let m = it.thing;
			if (!m.bIsMonster || !m.bShootable || m.health <= 0 || abs(m.pos.z - pos.z) > 64) continue;
			Vector2 to = Vec2To(m);
			double along = to dot AngleToVector(way), side = abs(to.x * sin(way) - to.y * cos(way));
			if (along > 0 && along < far + 150 && side < 64 + m.radius) who.Push(m);
		}
		for (int i = 0; i < who.Size(); i++) if (who[i]) Strike(who[i], way, 18);
	}

	void Strike(Actor m, double way, double force)
	{
		if (hopStruck.Find(m) != hopStruck.Size()) return;
		hopStruck.Push(m);
		A_StartSound("glean/thud", CHAN_AUTO, CHANF_DEFAULT, 0.9, ATTN_NORM, frandom[Kick](0.92, 1.08));
		if (!m.bIsMonster)
		{
			// a barrel goes where you send it, and doesn't mind
			double weight = clamp(sqrt(100. / max(m.Mass, 1)), 0.4, 1.);
			m.vel.xy = AngleToVector(way, (force + 6) * weight);
			m.vel.z = max(m.vel.z, 2);
			m.target = self;
			return;
		}
		m.DamageMobj(self, self, 5 * random[Kick](1, 2), 'Melee');
		if (!m || m.health <= 0) return;
		if (!m.bBoss && m.FindState("Pain")) m.SetStateLabel("Pain");
		Throw(m, way, force, 0.3, false, 14);
	}

	void MeleeHit(double reach, double wide, double force)
	{
		Array<Actor> who;
		let it = BlockThingsIterator.Create(self, reach + 80);
		while (it.Next())
		{
			let m = it.thing;
			if (m == self || !m.bShootable || m.health <= 0 || !(m.bIsMonster || m is "ExplosiveBarrel" || m.bPushable) || hopStruck.Find(m) != hopStruck.Size()) continue;
			double far = Distance2D(m) - m.radius - radius;
			if (far > reach || abs(deltaangle(angle, AngleTo(m))) > wide + atan2(m.radius, max(far + radius, 16))) continue;
			if (m.pos.z > pos.z + height + 24 || m.pos.z + m.height < pos.z - 16 || !CheckSight(m, SF_IGNOREVISIBILITY)) continue;
			who.Push(m);
		}
		for (int i = 0; i < who.Size(); i++) if (who[i]) Strike(who[i], AngleTo(who[i]), force);
	}

	void ButtEnd(bool resume)
	{
		if (hopButt <= 0) return;
		let psp = player.FindPSprite(PSP_WEAPON);
		if (psp)
		{
			psp.x = 0;
			psp.y = WEAPONTOP;
			psp.rotation = 0;
			psp.scale = (1, 1);
			if (resume && psp.CurState == hopButtState)
			{
				psp.Sprite = hopButtState.sprite;
				psp.Frame = hopButtState.Frame;
				psp.Tics = max(hopButtTics, 1);
				hopButtDebt = hopButt;
			}
			else hopButtDebt = 0;
		}
		hopButt = 0;
		hopButtState = null;
		hopButtGun = null;
	}

	// before the guns move
	void MeleeGun()
	{
		SwapGun();
		let psp = player.FindPSprite(PSP_WEAPON);
		if (hopButt > 0)
		{
			if (!psp || health <= 0 || player.ReadyWeapon != hopButtGun || psp.CurState != hopButtState)
			{
				ButtEnd(false);
				return;
			}
			if (hopButt > BUTT_TICS)
			{
				ButtEnd(true);
				return;
			}
			// it stands still in the hands that swing it
			State ready = hopButtGun.FindState("Ready");
			psp.Tics = 9;
			if (ready)
			{
				psp.Sprite = ready.sprite;
				psp.Frame = ready.Frame;
			}
			player.WeaponState &= ~(WF_WEAPONREADY | WF_WEAPONREADYALT | WF_WEAPONBOBBING);
			return;
		}
		// the time it took doesn't come on top of the reload
		if (hopButtDebt <= 0) return;
		if (!psp || !Reloading())
		{
			hopButtDebt = 0;
			return;
		}
		int off = min(hopButtDebt, psp.Tics - 1);
		if (off > 0)
		{
			psp.Tics -= off;
			hopButtDebt -= off;
		}
	}

	// ... and after
	void MeleeThink()
	{
		if (hopButt > 0)
		{
			static const double sx[] = { 10, 16, -22, -44, -48, -46, -36, -24, -12, -4, 0 };
			static const double sy[] = { 10, 16, 2, 0, 2, 4, 8, 8, 5, 2, 0 };
			static const double turn[] = { -5, -9, 12, 26, 28, 26, 19, 12, 6, 2, 0 };
			static const double big[] = { 0.97, 0.95, 1.18, 1.36, 1.38, 1.33, 1.22, 1.12, 1.05, 1.02, 1 };
			let psp = player.FindPSprite(PSP_WEAPON);
			int i = clamp(hopButt - 1, 0, 10);
			if (psp)
			{
				psp.x = sx[i];
				psp.y = WEAPONTOP + sy[i];
				psp.pivot = (0.5, 1);
				psp.rotation = turn[i];
				psp.scale = (big[i], big[i]);
				psp.InterpolateTic = true;
			}
			if (hopButt <= 4) MeleeDoor(false);
			if (hopButt >= 3 && hopButt <= 5) MeleeHit(48, 35, 10);
			hopButt++;
		}
		if (hopKicking > 0)
		{
			if (hopKicking <= 4) MeleeDoor(false);
			if (hopKicking >= 2 && hopKicking <= 7) MeleeHit(hopSliding ? 60 : 52, 32, hopSliding ? 18 : 14);
			if (++hopKicking > KICK_TICS || health <= 0) hopKicking = 0;
		}
		LegThink();
	}

	void LegThink()
	{
		bool slide = hopSliding && health > 0;
		hopLegIn = clamp(hopLegIn + (slide ? 1 : -1), 0, 5);
		int f = 0;
		if (hopKicking > 0 && health > 0)
		{
			static const int low[] = { 5, 6, 7, 7, 7, 7, 7, 7, 6, 6, 5, 3, 3 };
			static const int high[] = { 9, 10, 11, 12, 12, 12, 12, 12, 11, 10, 9, 8, 8 };
			f = hopKickLow ? low[hopKicking - 1] : high[hopKicking - 1];
		}
		else if (hopLegIn > 0) f = hopLegIn == 1 ? 1 : hopLegIn == 2 ? 2 : (Level.maptime / 3) % 2 ? 3 : 4;
		let leg = player.FindPSprite(PSP_LEGS);
		if (f == 0)
		{
			if (leg) player.SetPsprite(PSP_LEGS, null);
			hopLegShown = 0;
			return;
		}
		if (f != hopLegShown || !leg)
		{
			let d = GetDefaultByType("GleanLegs");
			State s = f <= 7 ? d.FindState("Slide") : d.FindState("Kick");
			player.SetPsprite(PSP_LEGS, s + (f <= 7 ? f - 1 : f - 8));
			hopLegShown = f;
			leg = player.FindPSprite(PSP_LEGS);
		}
		if (!leg) return;
		leg.bAddWeapon = leg.bAddBob = false;
		bool rough = f == 3 || f == 4;
		double speed = min(vel.xy.Length(), 18);
		leg.x = rough ? sin(Level.maptime * 47) * speed * 0.05 : 0;
		leg.y = rough ? abs(sin(Level.maptime * 63)) * speed * 0.09 : 0;
	}
}
