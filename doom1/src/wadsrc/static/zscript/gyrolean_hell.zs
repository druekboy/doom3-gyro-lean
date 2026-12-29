// Gyro Lean: what a slide leaves behind in Doom's own world: scorched ground and fire. The faster the wider and the higher.
// In the arcade the same track is a rainbow, and what is already there turns with the world.

class HellSmear : Actor
{
	Default
	{
		+NOBLOCKMAP
		+NOGRAVITY
		+NOINTERACTION
		+FLATSPRITE
	}

	static void Lay(Vector2 at, double z, double way, double heat)
	{
		let s = Spawn("HellSmear", (at, z + 0.4 + 0.08 * random[Arcade](0, 5)), NO_REPLACE);
		if (!s) return;
		s.angle = way + (random[Arcade](0, 1) ? 180 : 0);
		s.scale.x = (0.35 + 0.85 * heat) * frandom[Arcade](0.85, 1.15);
		s.special1 = int(100 * heat);
		s.tics += int(10 * heat);
		double wide = 3 + 19 * heat;
		int many = 2 + int(5 * heat + frandom[Arcade](0, 0.9));
		Vector2 along = AngleToVector(way), side = (-along.y, along.x);
		for (int i = 0; i < many; i++)
		{
			// highest in the middle, small tongues at the edges
			double off = frandom[Arcade](-1, 1);
			HellFlame.Light((Level.Vec2Offset(at, along * frandom[Arcade](-9, 9) + side * off * wide), z), (0.24 + 0.74 * heat) * (1.1 - 0.6 * abs(off)) * frandom[Arcade](0.75, 1.15), 12 + int(24 * heat) + random[Arcade](0, 8));
		}
	}

	override void Tick()
	{
		Super.Tick();
		if (bDestroyed) return;
		let mo = DoomPlayer(players[consoleplayer].mo);
		if (!mo || !mo.hopArcade) return;
		ArcadeSmear.Lay(mo, pos.xy, angle, 2 + special1 * 4 / 100);
		Destroy();
	}

	States
	{
	Spawn:
		GNHS A 2 Bright;
		GNHS B 5 Bright;
		GNHS C 9 Bright;
		GNHS D 12 Bright;
		GNHS E 14;
		GNHS E 20 A_SetTranslucent(0.6);
		GNHS E 20 A_SetTranslucent(0.3);
		Stop;
	}
}

// the flame of Doom's short red torch, without the torch
class HellFlame : Actor
{
	double size;
	int life;

	Default
	{
		+NOBLOCKMAP
		+NOGRAVITY
		+NOINTERACTION
		RenderStyle "Add";
		Alpha 0.85;
	}

	static HellFlame Light(Vector3 at, double size, int life, Vector3 vel = (0, 0, 0))
	{
		let f = HellFlame(Spawn("HellFlame", at, NO_REPLACE));
		if (!f) return null;
		f.size = size;
		f.life = life;
		f.vel = vel;
		f.bXFlip = random[Arcade](0, 1);
		f.A_SetTranslation("GleanHell");
		f.SetStateLabel("Spawn");
		f.A_SetScale(size * 0.3);
		return f;
	}

	override void Tick()
	{
		Super.Tick();
		if (bDestroyed || isFrozen()) return;
		int t = GetAge();
		let mo = DoomPlayer(players[consoleplayer].mo);
		if (t >= life || mo && mo.hopArcade)
		{
			if (t < life) GleanArcade.Bits(pos + (0, 0, 6), 1, 1, 2, 6, 12, 3);
			Destroy();
			return;
		}
		// jumps up, licks, and sinks into the ground
		double s = size * min(1, 0.3 + t * 0.2) * (1 - (double(t) / life) ** 2) * (1 + 0.12 * sin(t * 47 + life * 31));
		scale = (max(0.04, s * 0.95 + 0.03), max(0.03, s));
	}

	States
	{
	Spawn:
		GLFR ABCD 3 Bright;
		Loop;
	}
}

extend class DoomPlayer
{
	// 0: a slow slide, 1: as fast as six arrows
	double HellHeat(double speed)
	{
		return clamp((speed / HOP_NOW - 0.6) / 1.5, 0, 1);
	}

	// under the boots, where you see it yourself
	void HellBoots(Vector2 way, double speed, double heat)
	{
		if (heat <= 0.02) return;
		Vector2 side = (-way.y, way.x);
		int tongues = heat > 0.15 ? 1 + int(2.2 * heat + 0.3) : Level.maptime % 3 == 0;
		for (int i = 0; i < tongues; i++)
		{
			int s = random[Arcade](0, 1) * 2 - 1;
			HellFlame.Light((Level.Vec2Offset(pos.xy, way * frandom[Arcade](34, 58) + side * s * frandom[Arcade](13, 17 + 20 * heat)), floorz), (0.12 + 0.36 * heat) * frandom[Arcade](0.7, 1.2), 10 + int(6 * heat), (way * speed * 0.82, 0));
		}
		// embers
		FSpawnParticleParams p;
		p.style = STYLE_Add;
		p.flags = SPF_FULLBRIGHT;
		p.startalpha = 1;
		p.fadestep = -1;
		static const int glow[] = { 0xFFD070, 0xFF9428, 0xFF5A10, 0xD02808 };
		int many = 1 + int(4 * heat);
		for (int i = 0; i < many; i++)
		{
			int s = random[Arcade](0, 1) * 2 - 1;
			p.color1 = glow[random[Arcade](0, 3)];
			p.pos = (Level.Vec2Offset(pos.xy, way * frandom[Arcade](16, 46) + side * s * frandom[Arcade](6, 10 + 10 * heat)), floorz + 1);
			p.vel = (way * speed * frandom[Arcade](0.3, 0.85) + side * s * frandom[Arcade](0.6, 1.2 + 2.2 * heat), frandom[Arcade](0.8, 1.6 + 2.4 * heat));
			p.accel = (0, 0, -0.22);
			p.lifetime = random[Arcade](10, 22);
			p.size = frandom[Arcade](1, 2.2);
			Level.SpawnParticle(p);
		}
	}
}
