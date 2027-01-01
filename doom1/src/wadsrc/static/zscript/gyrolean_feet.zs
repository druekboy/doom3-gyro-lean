// Doom Zoom: what your feet sound like. In Doom they are boots. Where the arcade is, while an ult runs or where its paint lies, they are notes: D major, five of
// them (the sounds: tools/move_sounds.py). One for every step, always the same one, and with every wall you run along after another it is the next one up. There is
// no end to that, except for you: as soon as you are back on foot, or the arcade is over, it begins at the bottom again.
// Draco has her own notes, and they are not from here (gyrolean_song.zs).
extend class DoomPlayer
{
	int hopNote;					// how many walls, one after the other
	double hopFeet;					// how far since the last step
	int hopFeetTic;					// ... and when that was
	Vector3 wallNoted;				// the wall that made the last one

	// does it answer, where you stand?
	bool ArcadeFeet() const { return hopArcade || OnPaint(); }
	// what came out of the hole lies there, until it goes back
	private bool OnPaint() const
	{
		if (hopScene != SCENE_Torn && hopScene != SCENE_Second || !(Level.MapName ~== "E1M1")) return false;
		Vector2 off = pos.xy - (BLAST_X, BLAST_FACE);
		double far = (max(abs(off.x) - 26, 0), off.y).Length();
		if (hopScene == SCENE_Torn) return off.y <= 0 && far <= Splashed() * 0.62;
		return far < min(SPLASH * 4, PaintHome());
	}

	// the n-th of the series. Higher than the samples go they just run faster, as high as you like
	private void Note(String what, int n, double loud)
	{
		n = max(n, 0);
		A_StartSound(String.Format("glean/%s%d", what, n % 5 + 1), CHAN_AUTO, CHANF_DEFAULT, loud, ATTN_NORM, 2. ** (n / 5));
	}
	private void FeetStep(double loud = 0.5) { Note("afeet", hopNote, loud); hopFeetTic = Level.maptime; }

	// on the ground (gyrolean_wall.zs has the walls)
	private void FeetThink(double speed)
	{
		if (hopNote > 0 && (!ArcadeFeet() || player.onground && !hopSliding && hopGround > 35)) { hopNote = 0; wallNoted = (0, 0, 0); }
		if (!player.onground || hopSliding || hopGround < 3 || speed < 1.5) { if (speed < 1.5) hopFeet = 30; return; }
		hopFeet += speed;
		if (hopFeet < 62 || Level.maptime - hopFeetTic < 7) return;
		hopFeet = 0;
		if (ArcadeFeet()) FeetStep();
	}
	// what you do with them. True: that was it, Doom has nothing to say
	private bool FeetSay(String what, double loud)
	{
		if (!ArcadeFeet()) return false;
		A_StartSound("glean/" .. what, CHAN_AUTO, CHANF_DEFAULT, loud);
		return true;
	}
	// a wall has you
	private void FeetGrab(Vector3 which)
	{
		if (!ArcadeFeet()) { A_StartSound("glean/boot3", CHAN_AUTO, CHANF_DEFAULT, 1, ATTN_NORM, 0.75); return; }
		// (the same one doesn't count twice)
		bool same = wallNoted != (0, 0, 0) && (which.xy dot wallNoted.xy) > 0.98 && abs(which.z - wallNoted.z) < 24;
		if (!same) hopNote++;
		wallNoted = which;
		Note("agrab", hopNote, 0.75);
	}
}
