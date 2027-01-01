// Gyro Lean: the melee button (+user2) is a kick, on foot and in a slide, whatever is in your hands. You are in it until
// the leg is back: no shot, no other gun. Only an ult gets you out. You move on as before, and so does a reload.
// And what guns do once the shot is out: other buttons and a change of weapon don't wait for the reload.
class GleanLegs : Actor
{
	States(Actor, Overlay, Weapon)
	{
	Spawn:
		TNT1 A -1;
		Stop;
	Leg:
		TNT1 A -1;
		Stop;
	Load:			// so that the engine knows them
		GLS0 A 0; GLS1 A 0; GLS2 A 0; GLS3 A 0; GLS4 A 0; GLS5 A 0; GLS6 A 0;
		GLK0 A 0; GLK1 A 0; GLK2 A 0; GLK3 A 0; GLK4 A 0; GLK5 A 0; GLK6 A 0;
		GLT0 A 0; GLT1 A 0; GLT2 A 0; GLT3 A 0; GLT4 A 0; GLT5 A 0; GLT6 A 0;
		GLU0 A 0; GLU1 A 0; GLU2 A 0; GLU3 A 0; GLU4 A 0; GLU5 A 0; GLU6 A 0;
		Stop;
	}
}

extend class DoomPlayer
{
	bool hopMeleeOld;
	int hopMeleeAsk;				// pressed, waits for the last one to end
	int hopKicking;					// tics into a kick, 0 = none
	bool hopKickLow;				// from a slide
	Vector2 hopWas;					// how fast a slide was before something stopped it
	int hopWasTic;
	bool hopMeleeDoor;				// this one has opened its door
	transient Array<Actor> hopStruck;
	int hopLegIn, hopLegShown;
	const PSP_LEGS = -1;			// behind the gun
	const KICK_TICS = 13;
	const SLIDE_HEIGHT = 32;

	// opens it if a hand could, and has it at a slide's height within so many tics. The engine says no to locked
	// ones, secret ones and those that belong to a switch
	native static bool KickDoor(Actor who, Line what, int side, double room, int within);

	// How far into its fire or alt fire a gun is: past the shot, so that all it still does is reload?
	bool ShotOut(bool alt = false)
	{
		let w = player.ReadyWeapon;
		let psp = player.FindPSprite(PSP_WEAPON);
		if (!w || !psp || !psp.CurState || hopCharge > 0) return false;
		if (SwordUp()) return hopCutOut && hopPull <= 0 && hopFinal <= 0 && hopSlam <= 0;
		State now = psp.CurState;
		int left = psp.Tics;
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

	// the trigger is pulled, but nothing has come out yet
	bool WindingUp()
	{
		let w = player.ReadyWeapon;
		let psp = player.FindPSprite(PSP_WEAPON);
		if (!w || !psp || !psp.CurState) return false;
		State from = w.FindState("Fire");
		int shot = w is "Shotgun" || w is "SuperShotgun" || w is "RocketLauncher" || w is "PlasmaRifle" || w is "Fist" ? 1 : w is "BFG9000" || w is "Pistol" ? 2 : 0;
		if (!from || !psp.CurState.InStateSequence(from))
		{
			from = w.FindState("Alt");
			if (!from || !psp.CurState.InStateSequence(from)) return false;
			shot = w is "Shotgun" || w is "SuperShotgun" || w is "Fist" || w is "ID24CalamityBlade" ? 1 : w is "BFG9000" ? 2 : 0;
		}
		return from.DistanceTo(psp.CurState) < shot;
	}

	// on its way down or up
	bool Swapping()
	{
		if (player.PendingWeapon != WP_NOCHANGE) return true;
		let w = player.ReadyWeapon;
		let psp = player.FindPSprite(PSP_WEAPON);
		State up = w ? w.FindState("Select") : null;
		return psp && psp.CurState && up && psp.CurState.InStateSequence(up);
	}

	// A press that comes a little early counts as soon as it can. Its time stands still while it only waits for another
	// gun or for a shot to leave, and the newest press is the one that counts.
	const PRESS_KEEP = 8;
	int hopFireAsk;
	bool PressWaits()
	{
		return hopWind > 0 || Swapping() || !(player.ReadyWeapon is "BFG9000") && WindingUp();
	}

	void FireBuffer(bool fresh)
	{
		if (Plain())
		{
			hopFireAsk = 0;		// (nobody waits for you there)
			return;
		}
		if (fresh)
		{
			hopFireAsk = PRESS_KEEP;
			hopAltAsk = 0;
			hopAltLate = false;
		}
		if (hopFireAsk <= 0) return;
		if (hopKicking <= 0 && hopWind <= 0) player.cmd.buttons |= BT_ATTACK;
		if (!PressWaits()) hopFireAsk--;
	}

	// after the guns have moved: did it go off?
	void FireBufferDone()
	{
		if (hopFireAsk <= 0 || hopWind > 0 || Swapping()) return;
		let w = player.ReadyWeapon;
		let psp = player.FindPSprite(PSP_WEAPON);
		State from = w ? w.FindState("Fire") : null;
		if (!psp || !psp.CurState || !from) return;
		State big = w.FindState("Big");
		if (big && psp.CurState.InStateSequence(big)) hopFireAsk = 0;
		if (!psp.CurState.InStateSequence(from)) return;
		if (WindingUp() || !(w is "Shotgun" || w is "SuperShotgun" || w is "RocketLauncher" || w is "PlasmaRifle" || w is "Fist" || w is "BFG9000" || w is "Pistol")) hopFireAsk = 0;
	}

	// while you kick, another gun waits its turn
	Weapon hopKickNext;
	void KickLock()
	{
		hopKickNext = null;
		if (hopKicking <= 0 && hopWind <= 0) return;
		player.cmd.buttons &= ~BT_ATTACK;
		if (player.PendingWeapon == WP_NOCHANGE) return;
		hopKickNext = player.PendingWeapon;
		player.PendingWeapon = WP_NOCHANGE;
	}
	void KickUnlock()
	{
		if (hopKickNext && player.PendingWeapon == WP_NOCHANGE) player.PendingWeapon = hopKickNext;
		hopKickNext = null;
	}

	void KickEnd()
	{
		if (hopKicking <= 0) return;
		hopKicking = 0;
		KickDip(0);
	}

	// the gun goes down a little for it
	private void KickDip(double low)
	{
		let w = player.ReadyWeapon;
		let psp = player.FindPSprite(PSP_WEAPON);
		State down = w ? w.FindState("Deselect") : null, up = w ? w.FindState("Select") : null;
		if (!psp || !psp.CurState || !up || !down || psp.CurState.InStateSequence(up) || psp.CurState.InStateSequence(down)) return;
		psp.y = WEAPONTOP + low;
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
		if (!w || Plain()) return;		// (Doom's marine finishes what he does with one gun before he takes the next)
		let psp = player.FindPSprite(PSP_WEAPON);
		if (!psp || !psp.CurState) return;
		if (player.PendingWeapon != WP_NOCHANGE && player.PendingWeapon != w && hopSlam <= 0 && hopKicking <= 0 && ShotOut(true))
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
				hopLeftState[i] = psp.CurState;
				hopLeftTics[i] = psp.Tics;
				hopLeftAt[i] = Level.maptime;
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
		if (now && !hopMeleeOld)
		{
			hopMeleeAsk = PRESS_KEEP;
			hopFireAsk = hopAltAsk = 0;
		}
		hopMeleeOld = now;
		if (hopMeleeAsk <= 0 || hopWind > 0) return;
		if (WindingUp())		// that one is still yours
		{
			if (player.ReadyWeapon is "BFG9000") hopMeleeAsk--;
			return;
		}
		hopMeleeAsk--;
		if (hopKicking > 0 || hopMount != 0 || hopBeam > 0 || hopSlam > 0) return;
		hopMeleeAsk = 0;
		hopStruck.Clear();
		hopMeleeDoor = false;
		hopKicking = 1;
		let gun = player.FindPSprite(PSP_WEAPON);
		State run = player.ReadyWeapon ? player.ReadyWeapon.FindState("Alt") : null;
		if (player.ReadyWeapon is "Chainsaw" && gun && gun.CurState && run && gun.CurState.InStateSequence(run)) player.SetPsprite(PSP_WEAPON, player.ReadyWeapon.FindState("Ready"));
		hopKickLow = hopSliding;
		A_StartSound("glean/whoosh", CHAN_AUTO, CHANF_DEFAULT, 0.7, ATTN_NORM, 0.9);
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
		if (StillStrike(m, way, force)) return;
		if (hopStruck.Find(m) != hopStruck.Size()) return;
		hopStruck.Push(m);
		A_StartSound("glean/thud", CHAN_AUTO, CHANF_DEFAULT, 0.9, ATTN_NORM, frandom[Kick](0.92, 1.08));
		if (!m.bIsMonster)
		{
			// a barrel goes where you send it, and doesn't mind
			double weight = clamp(sqrt(100. / max(m.Mass, 1)), 0.4, 1.);
			m.vel.xy = AngleToVector(way, (force + 6) * weight);
			m.vel.z = max(m.vel.z, 8);
			GleanFlying.On(m, self);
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
		StillKick(reach);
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

	void MeleeThink()
	{
		if (hopKicking > 0)
		{
			if (hopKicking <= 4) MeleeDoor(false);
			if (hopKicking >= 2 && hopKicking <= 7) MeleeHit(hopSliding ? 60 : 52, 32, hopSliding ? 18 : 14);
			static const double low[] = { 8, 16, 22, 24, 24, 24, 24, 22, 19, 15, 10, 5, 2 };
			KickDip(low[clamp(hopKicking - 1, 0, 12)]);
			if (++hopKicking > KICK_TICS || health <= 0) KickEnd();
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
		if (!leg)
		{
			player.SetPsprite(PSP_LEGS, GetDefaultByType("GleanLegs").FindState("Leg"));
			leg = player.FindPSprite(PSP_LEGS);
			hopLegShown = 0;
		}
		// the arrows widen the view, and your legs are part of it: there is a set of them for every arrow
		int wide = glean_speed_fov > 0 ? clamp(hopHeld, 0, 6) : 0;
		// badly hurt your trousers are in shreds
		bool torn = health <= 35;
		int look = f + wide * 20 + (torn ? 200 : 0);
		if (leg && hopLegShown != look)
		{
			static const Name slides[] = { 'GLS0', 'GLS1', 'GLS2', 'GLS3', 'GLS4', 'GLS5', 'GLS6' };
			static const Name kicks[] = { 'GLK0', 'GLK1', 'GLK2', 'GLK3', 'GLK4', 'GLK5', 'GLK6' };
			static const Name slidesTorn[] = { 'GLT0', 'GLT1', 'GLT2', 'GLT3', 'GLT4', 'GLT5', 'GLT6' };
			static const Name kicksTorn[] = { 'GLU0', 'GLU1', 'GLU2', 'GLU3', 'GLU4', 'GLU5', 'GLU6' };
			leg.Sprite = GetSpriteIndex(f <= 7 ? (torn ? slidesTorn[wide] : slides[wide]) : torn ? kicksTorn[wide] : kicks[wide]);
			leg.Frame = f <= 7 ? f - 1 : f - 8;
			hopLegShown = look;
		}
		if (!leg) return;
		leg.bAddWeapon = leg.bAddBob = false;
		bool rough = f == 3 || f == 4;
		double speed = min(vel.xy.Length(), 18);
		leg.x = rough ? sin(Level.maptime * 47) * speed * 0.05 : 0;
		leg.y = rough ? abs(sin(Level.maptime * 63)) * speed * 0.09 : 0;
	}
}
