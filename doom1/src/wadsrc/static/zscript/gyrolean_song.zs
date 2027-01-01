// Doom Zoom: Draco has music of her own, and it isn't from the arcade and not from anywhere else you know (the sounds: warehouse/song.py). Two tones, 432 and 528,
// that take turns, and a flute that plays what lies between our notes. Time stands still and she is there: all of it. She shows you something: only the two tones,
// far away, and small bells for what happens in her picture.
// What she does happens on the beat, a second each, four to a bar. The scenes wait for the beat, never you.
extend class DoomPlayer
{
	const SONG_BEAT = 35;
	const SONG_BAR = 140;
	const SONG_BED = 6210;
	const SONG_FLUTE = 6211;
	int hopSong;					// tics since her song began
	double hopBed;					// how loud it is
	int hopFluteNext, hopFluteAt;	// when he takes his next breath, and what he plays then
	int hopBells;					// tics into a run of bells, 0: none
	double hopTapeWas;

	bool OnBeat(int each = SONG_BEAT) const { return hopSong % each == 0; }
	void SongStart()
	{
		hopSong = hopFluteAt = hopBells = 0;
		hopFluteNext = SONG_BAR;
	}
	// one of her bells: the h-th overtone of 48
	void Bell(double h, double loud = 0.35) { A_StartSound("glean/chime", CHAN_AUTO, CHANF_UI, loud, ATTN_NONE, h / 9.); }
	void Flute(int which, double loud = 0.5)
	{
		A_StartSound(String.Format("glean/flute%d", which), SONG_FLUTE, CHANF_UI, loud, ATTN_NONE);
		hopFluteNext = hopSong + 2 * SONG_BAR;
	}
	private double SongWant() const
	{
		if (health <= 0) return 0;
		if (hopScene == SCENE_Still)
		{
			if (hopStillPart == STILL_Freeze) return hopStillTic < 30 ? 0 : 0.85;
			if (hopStillPart < STILL_Fight) return hopStillUlt > 0 ? 0.6 : 0.85;
			if (hopStillPart == STILL_Joy) return 0.7;
		}
		return hopDream != DREAM_None && hopDreamGone == 0 ? 0.42 : 0;
	}
	void SongThink()
	{
		hopSong++;
		double want = SongWant();
		hopBed += clamp(want - hopBed, StillHolds() || hopBed < 0.5 ? -0.02 : -0.09, 0.016);
		if (hopBed <= 0 && want <= 0) { hopBed = 0; A_StopSound(SONG_BED); }
		else
		{
			A_StartSound("glean/dracobed", SONG_BED, CHANF_UI | CHANF_LOOPING | CHANF_NOSTOP, 0.01, ATTN_NONE);
			A_SoundVolume(SONG_BED, hopBed);
		}
		if (hopBells > 0)
		{
			static const int run[] = { 8, 9, 10, 11, 12, 14 };
			if (hopBells % 4 == 1) Bell(run[hopBells / 4], 0.3 + 0.03 * hopBells / 4);
			if (++hopBells > 22) hopBells = 0;
		}
		if (StillHolds() && hopSong >= hopFluteNext && OnBeat(SONG_BAR))
		{
			static const int plays[] = { 1, 2, 0, 5, 4, 0, 6, 3 };
			int which = plays[hopFluteAt++ % 8];
			if (which) Flute(which);
			else hopFluteNext = hopSong + SONG_BAR;
		}
		BellsThink();
	}

	// what happens in her picture rings. (The pictures: gyrolean_thought.zs)
	int hopBellDoes;
	private void BellsThink()
	{
		if (hopDream == DREAM_None || hopDreamGone > 0) return;
		if (hopDream == DREAM_Hop)
		{
			// somebody runs there: every time he leaves the ground, and every time he ducks
			int does = hopGhost ? hopGhost.does : 0, now = does & ~hopBellDoes;
			if (now & GleanRun.RUN_Hop) Bell(12, 0.3);
			else if ((hopBellDoes & GleanRun.RUN_Ground) == 0 && does & GleanRun.RUN_Ground) Bell(9, 0.22);
			hopBellDoes = does;
			return;
		}
		if (hopDreamTic < DREAM_FROM) return;
		int t = DreamAt();
		if (t == 0) Bell(8, 0.2);
		switch (hopDream)
		{
		case DREAM_Duck:
			if (t == 35) Bell(11, 0.32); else if (t == 39) Bell(9, 0.28); else if (t == 43) Bell(8, 0.24);
			else if (t == 70) Bell(9, 0.24); else if (t == 74) Bell(11, 0.28);
			break;
		case DREAM_Jump:
			if (t == 35) Bell(9, 0.28); else if (t == 39) Bell(12, 0.32); else if (t == 43) Bell(16, 0.3);
			else if (t == 61) Bell(8, 0.34);
			break;
		case DREAM_Door:
		case DREAM_Kick:
		case DREAM_Barrel:
			if (t == 35) Bell(11, 0.2);
			else if (t == 38) { Bell(8, 0.4); Bell(16, 0.3); }
			else if (t == 53) Bell(13, 0.26);
			break;
		case DREAM_Ult:
			{
				static const int star[] = { 8, 9, 10, 11, 12, 14 };
				if (t > 0 && t < 36 && t % 6 == 0) Bell(star[t / 6 - 1], 0.2);
				if (t == 40) { Bell(9, 0.34); Bell(11, 0.3); Bell(16, 0.3); }
			}
			break;
		}
	}
}
