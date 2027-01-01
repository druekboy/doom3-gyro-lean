// Gyro Lean: carving. In the air your key and your mouse (or the stick and the gyro) lean the same way, and you go into the
// curve with them, like a snake. One bend after the other, left and right, and there is an arrow in it

extend class DoomPlayer
{
	const CARVE_FULL = 30.;			// degrees that make a bend
	const CARVE_SWAP = 42;			// tics from the end of one to the end of the other
	int hopCarve;					// the side you lean to: 1 left, -1 right, 0 not at all
	int hopCarveTic;				// when that began
	double hopTurned;				// how fast the view turns, smoothed: a mouse comes in bits
	double hopBent;					// degrees of this bend so far
	int hopBend, hopBendTic;		// the last whole one: which side, and when
	bool hopCarved;					// this jump has had its arrow
	double hopTilt;					// what the view does with it, -1 to 1
	int hopSnakeTic;				// when the last one came off
	bool hopWhoosh;

	// is he leaning in?
	private bool CarveThink(UserCmd cmd, bool fast)
	{
		hopTurned = hopTurned * 0.75 + cmd.yaw * (360. / 65536.) * 0.25;
		int side = cmd.sidemove > 1500 ? -1 : cmd.sidemove < -1500 ? 1 : 0;
		if (!fast || side == 0 || player.onground && !hopSliding && !hopLanded && hopGround > 4 || !CVar.FindCVar('glean_carve').GetBool())
		{
			CarveEnd();
			return false;
		}
		if (hopCarve != 0 && (side != hopCarve || hopTurned * side < -0.5)) CarveEnd();
		if (hopCarve == 0 && !player.onground && hopTurned * side > 0.35)		// it begins in the air
		{
			hopCarve = side;
			hopCarveTic = Level.maptime;
			hopBent = 0;
			hopWhoosh = false;
		}
		return hopCarve != 0;
	}

	private void CarveEnd()
	{
		hopCarve = 0;
		hopBent = 0;
	}

	// he goes around by so much. Returns the speed that he has now
	private double CarveBend(double by, double speed, double top)
	{
		double was = hopBent;
		hopBent += by * hopCarve;
		if (hopBent > 12 && !hopWhoosh)
		{
			hopWhoosh = true;
			if (!FeetSay("abend", 0.3 + 0.03 * hopHeld)) A_StartSound("glean/carve", CHAN_AUTO, CHANF_DEFAULT, 0.3 + 0.06 * hopHeld, ATTN_NORM, 0.92 + 0.05 * hopHeld);
		}
		if (hopHeld > 0 && by * hopCarve > 0.5) hopKeep = max(hopKeep, 14);		// nothing falls off while you go around
		CarveTrail();
		if (was >= CARVE_FULL || hopBent < CARVE_FULL) return speed;
		// a whole bend. Was there one the other way, just now?
		bool snake = hopBend == -hopCarve && Level.maptime - hopBendTic <= CARVE_SWAP;
		hopBend = hopCarve;
		hopBendTic = Level.maptime;
		if (!snake || hopCarved || hopHeld <= 0) return speed;
		hopCarved = true;
		hopSnakeTic = Level.maptime;
		if (!FeetSay("asnake", 0.7)) A_StartSound("glean/snake", CHAN_AUTO, CHANF_DEFAULT, 0.8, ATTN_NORM, 0.96 + 0.03 * hopHeld);
		ChainAdd();
		top = HopTop() * 1.1;
		if (speed < top) speed += (top - speed) * 0.6;
		hopKick = false;
		return speed;
	}

	// only the arcade paints it: a golden line that hangs in the air where he went
	private void CarveTrail()
	{
		if (!hopArcade) return;
		FSpawnParticleParams p;
		p.style = STYLE_Add;
		p.flags = SPF_FULLBRIGHT;
		p.startalpha = 0.9;
		p.lifetime = 56;
		p.fadestep = 0.016;
		Vector2 side = AngleToVector(VectorAngle(vel.x, vel.y) + 90, 9);
		for (int i = -1; i <= 1; i += 2) for (int k = 0; k < 3; k++)
		{
			p.pos = (pos.xy + side * i - vel.xy * (k / 3.), pos.z + 5 + (i == hopCarve ? -3 : 3));		// the inner side is lower
			p.color1 = k == 0 ? 0xfff6d8 : 0xffb428;
			p.size = k == 0 ? 3 : 4.5;
			Level.SpawnParticle(p);
		}
	}

	private void LeanThink()
	{
		double want = wallSide != 0 ? wallSide * 1.3 : hopCarve == 0 || player.onground ? 0 :			// (away from the wall)
			 hopCarve * clamp(0.4 + hopBent / 40, 0, 1);
		if (want == 0 && hopTilt == 0) return;
		hopTilt += (want - hopTilt) * (want == 0 ? 0.16 : 0.2);
		if (want == 0 && abs(hopTilt) < 0.02) hopTilt = 0;
		A_SetRoll(-hopTilt * 3.4 * CVar.FindCVar('glean_viewroll').GetFloat(), SPF_INTERPOLATE);
	}
}
