// Doom Zoom: the sword has always stopped time for a blink when it hits somebody. In that blink whoever is hit is nothing but light: one flat shape, one color, and
// then the world goes on. Only he, never the whole screen, and never more often than you can look at. Options - Sword turns it off.
extend class DoomPlayer
{
	int hopHit, hopHitLast;			// pictures left; when the last one was
	transient Array<Actor> hitWho;
	transient Array<int> hitStyle;
	transient Array<double> hitAlpha;
	transient Array<bool> hitLit;
	const HIT_REST = 7;

	private void HitInk(Actor m)
	{
		if (!m || m.bDestroyed || hitWho.Find(m) != hitWho.Size()) return;
		hitWho.Push(m);
		hitStyle.Push(m.GetRenderStyle());
		hitAlpha.Push(m.alpha);
		hitLit.Push(m.bBright);
		m.bBright = true;
		m.SetShade(0xf4ead6);
		m.A_SetRenderStyle(1, STYLE_Stencil);
	}
	// long_: a real blow shows a little longer
	void Impact(Actor m, int long_)
	{
		let cv = CVar.FindCVar('glean_impact');
		if (!cv || cv.GetFloat() <= 0) return;
		if (hopHit > 0) HitOver();
		int since = Level.maptime - hopHitLast;
		if (since >= 0 && since < HIT_REST) return;
		hopHitLast = Level.maptime;
		hopHit = long_ > 0 ? 3 : 2;
		if (m && m.health > 0) HitInk(m);
		for (int i = 0; i < swHit.Size(); i++) if (swHit[i] && swHit[i].health > 0 && swHit[i].bIsMonster && Distance2D(swHit[i]) < 260) HitInk(swHit[i]);
		// who has just come apart is still all there, only in pieces
		let it = ThinkerIterator.Create("GleanGore");
		GleanGore g;
		while (g = GleanGore(it.Next())) if (g.GetAge() <= 1) HitInk(g);
		if (hopStop < hopHit + 1) { hopStop = hopHit + 1; Level.SetFrozen(true); }
	}
	void ImpactThink()
	{
		if (hopHit > 0 && --hopHit == 0) HitOver();
	}
	private void HitOver()
	{
		for (int i = 0; i < hitWho.Size(); i++) if (hitWho[i])
		{
			hitWho[i].A_SetRenderStyle(hitAlpha[i], hitStyle[i]);
			hitWho[i].bBright = hitLit[i];
		}
		hitWho.Clear(); hitStyle.Clear(); hitAlpha.Clear(); hitLit.Clear();
		hopHit = 0;
	}
}
