// Gyro Lean: Christmas mode, the flat version of the one in Doom 3.
// Monsters bleed snow and decorations; their wounds and remains are snow too. You still bleed red.

class GleanXmasBlood : Blood
{
	Default
	{
		+PUFFGETSOWNER		// tells who is bleeding
		+DONTTRANSLATE
		Translation "168:191=[252,254,255]:[140,160,200]";
	}
	States
	{
	Spawn:
		BLUD CBA 8;
		Stop;
	}
	override void PostBeginPlay()
	{
		Super.PostBeginPlay();
		if (target && target.player)
		{
			Translation = 0;
			return;
		}
		for (int i = 0; i < 3; i++)
		{
			GleanXmasFlake.Throw(pos, (frandom[glean](-1.5, 1.5), frandom[glean](-1.5, 1.5), frandom[glean](0.5, 3)));
		}
		if (frandom[glean](0, 1) < CVar.FindCVar('glean_xmas_deco').GetFloat())
		{
			// out of the wound, away from the monster and a little up
			Vector2 away = target ? Level.Vec2Diff(target.pos.xy, pos.xy) : (0, 0);
			away = away.Length() > 0.1 ? away.Unit() : (0, 0);
			away = away * frandom[glean](2, 4) + (frandom[glean](-1.2, 1.2), frandom[glean](-1.2, 1.2));
			GleanXmasDeco.Throw(pos, (away, frandom[glean](3, 6)));
		}
	}
}

class GleanXmasFlake : Actor
{
	Default
	{
		Radius 1;
		Height 1;
		Gravity 0.12;
		Scale 0.6;
		+NOBLOCKMAP
		+NOTELEPORT
		+THRUACTORS
		+DONTSPLASH
		Translation "168:191=[255,255,255]:[205,218,245]";
	}
	States
	{
	Spawn:
		BLUD A 1
		{
			vel.xy *= 0.93;
			if (vel.z < -1.2) vel.z = -1.2;		// snow floats down
			if (pos.z <= floorz || GetAge() > 90) return ResolveState("Lie");
			return ResolveState(null);
		}
		Loop;
	Lie:
		BLUD A 70;
		BLUD A 1 A_FadeOut(0.05);
		Wait;
	}
	static void Throw(Vector3 at, Vector3 speed)
	{
		let flake = Actor.Spawn("GleanXmasFlake", at, NO_REPLACE);
		if (flake)
		{
			flake.vel = speed;
			flake.A_SetTics(random[glean](1, 3));
		}
	}
}

// tumbles, bounces a few times and stays for a while
class GleanXmasDeco : Actor abstract
{
	Default
	{
		Radius 4;
		Height 8;
		Gravity 0.7;
		BounceType "Doom";
		BounceFactor 0.45;
		WallBounceFactor 0.5;
		+NOBLOCKMAP
		+MISSILE
		+DROPOFF
		+NOTELEPORT
		+THRUACTORS
		+DONTSPLASH
		+CANBOUNCEWATER
		+BOUNCEONACTORS
		-ACTIVATEIMPACT
		-ACTIVATEPCROSS
	}
	States
	{
	Death:			// the engine sends it here when it stops bouncing
		#### A 875 { bMissile = false; bNoGravity = false; }
		#### A 1 A_FadeOut(0.05);
		Wait;
	}
	override void Tick()
	{
		Super.Tick();
		if (bDestroyed || isFrozen() || InStateSequence(CurState, FindState("Death"))) return;
		if (GetAge() % 4 == 0) frame = (frame + 1) % 4;
		// rolled out, stuck on something or fallen forever
		if ((vel.z == 0 && vel.xy.Length() < 0.5) || GetAge() > 35 * 8) SetStateLabel("Death");
	}

	static void Throw(Vector3 at, Vector3 speed)
	{
		static const class<Actor> kinds[] = { "GleanXmasOrnamentRed", "GleanXmasOrnamentGold", "GleanXmasOrnamentGreen", "GleanXmasCane",
			"GleanXmasStar", "GleanXmasGiftRed", "GleanXmasGiftGreen", "GleanXmasGiftBlue" };
		let deco = Actor.Spawn(kinds[random[glean](0, 7)], at, NO_REPLACE);
		if (!deco) return;
		deco.vel = speed;
		deco.frame = random[glean](0, 3);
		let handler = GleanXmasHandler(StaticEventHandler.Find("GleanXmasHandler"));
		if (handler) handler.Keep(deco);
	}
}

class GleanXmasOrnamentRed : GleanXmasDeco { States { Spawn: GXOR A -1; Stop; } }
class GleanXmasOrnamentGold : GleanXmasDeco { States { Spawn: GXOG A -1; Stop; } }
class GleanXmasOrnamentGreen : GleanXmasDeco { States { Spawn: GXOE A -1; Stop; } }
class GleanXmasCane : GleanXmasDeco { States { Spawn: GXCN A -1; Stop; } }
class GleanXmasStar : GleanXmasDeco { States { Spawn: GXST A -1; Stop; } }
class GleanXmasGiftRed : GleanXmasDeco { States { Spawn: GXGR A -1; Stop; } }
class GleanXmasGiftGreen : GleanXmasDeco { States { Spawn: GXGG A -1; Stop; } }
class GleanXmasGiftBlue : GleanXmasDeco { States { Spawn: GXGB A -1; Stop; } }

// static, so it also works in games saved before it existed
class GleanXmasHandler : StaticEventHandler
{
	transient Actor decos[48];		// the oldest goes when there are more
	transient int next;

	static bool On()
	{
		let cv = CVar.FindCVar('glean_xmas');
		if (!cv || !cv.GetBool() || multiplayer) return false;
		// (not where Doom Zoom's own story is being built: its levels, and the warehouse)
		let mo = DoomPlayer(players[consoleplayer].mo);
		return !(mo && (mo.hopScene != DoomPlayer.SCENE_None || mo.Level.MapName.Left(2) ~== "GL"));
	}

	void Keep(Actor deco)
	{
		if (decos[next]) decos[next].Destroy();
		decos[next] = deco;
		next = (next + 1) % 48;
	}

	override void CheckReplacement(ReplaceEvent e)
	{
		if (e.Replacee == "Blood" && On()) e.Replacement = "GleanXmasBlood";
	}

	override void WorldThingDied(WorldEvent e)
	{
		let m = e.Thing;
		if (!m || !m.bIsMonster || m.player || !On()) return;
		bool sound = CVar.FindCVar('glean_xmas_sound').GetBool();
		if (sound) m.A_StartSound("gleanxmas/kill", CHAN_AUTO, CHANF_DEFAULT, 0.7);
		if (m is "LostSoul") return;		// burns up, no blood

		bool gibbed = m.health < m.GetGibHealth() && m.FindState("XDeath");
		// Doom keeps its pure reds for blood. A cacodemon is red all over, but bleeds blue.
		if (m is "Cacodemon") m.A_SetTranslation("GleanSnowCaco");
		else if (m is "BaronOfHell") m.A_SetTranslation("GleanSnowBaron");
		else m.A_SetTranslation(gibbed ? "GleanSnowGibs" : "GleanSnow");

		if (gibbed)
		{
			Vector3 at = m.pos + (0, 0, m.height * 0.5);
			for (int i = 0; i < 10; i++)
			{
				GleanXmasDeco.Throw(at, (frandom[glean](-5, 5), frandom[glean](-5, 5), frandom[glean](4, 10)));
			}
			for (int i = 0; i < 24; i++)
			{
				GleanXmasFlake.Throw(at, (frandom[glean](-5, 5), frandom[glean](-5, 5), frandom[glean](1, 7)));
			}
			if (sound) m.A_StartSound("gleanxmas/burst", CHAN_AUTO);
		}
	}

	override void WorldThingRevived(WorldEvent e)
	{
		if (e.Thing && e.Thing.bIsMonster) e.Thing.Translation = e.Thing.Default.Translation;
	}
}
