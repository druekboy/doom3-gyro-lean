/*
	Gyro Lean controls for classic Doom, carried over from the Doom 3 BFG version.

	- the controller sends its gyro as a mouse; the triggers are read as analog lean
	- lean: the eye moves sideways and the view rolls; shots come from the leaned eye,
	  and enemies can only see and hit you there when the rest of you is behind cover
	- neck: the right stick looks around while the gun keeps its aim
	- wheel: hold the wheel key (Q, sent by R2) and point the right stick at a weapon
*/
#include <math.h>
#include <algorithm>
#include <vector>
#include <chrono>
#include <thread>
#ifdef _WIN32
#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <xinput.h>
#endif
#include "gyrolean.h"
#include "a_dynlight.h"
#include <zmusic.h>
#include "s_music.h"
#include "i_sound.h"
#include "c_cvars.h"
#include "c_dispatch.h"
#include "c_bind.h"
#include "d_event.h"
#include "d_player.h"
#include "d_net.h"
#include "doomstat.h"
#include "g_game.h"
#include "g_levellocals.h"
#include "i_time.h"
#include "i_interface.h"
#include "keydef.h"
#include "menu.h"
#include "c_console.h"
#include "p_local.h"
#include "p_setup.h"
#include "p_trace.h"
#include "p_lnspec.h"
#include "p_maputl.h"
#include "p_spec.h"
#include "a_doors.h"
#include "a_keys.h"
#include "r_utility.h"
#include "s_sound.h"
#include "sbar.h"
#include "texturemanager.h"
#include "v_draw.h"
#include "v_video.h"
#include "v_font.h"
#include "vm.h"
#include "actorinlines.h"

EXTERN_CVAR(Int, screenblocks)
#define GLCVAR(type, name, value) CVAR(type, name, value, CVAR_ARCHIVE | CVAR_GLOBALCONFIG)
GLCVAR(Bool, glean_enabled, true)
// degrees per count with the mouse sensitivity at Doom's own 2.00; the menu's slider scales it. This is what Doom does,
// a gyro gets its own
GLCVAR(Float, glean_mouse_yaw, 0.17578125f)
GLCVAR(Float, glean_mouse_pitch, 0.17578125f)
GLCVAR(Bool, glean_classic, true)				// no looking up and down, jumping or crouching; Doom aims at heights itself
bool GyroLean_Looks = false;
GLCVAR(Bool, glean_slidehop, true)				// jump, land in a slide, jump out of it: see DoomPlayer.MovePlayer
// Carved status bar in the corners instead of the original one (DoomStatusBar.DrawCarvedBar)
CUSTOM_CVAR(Bool, glean_slimbar, true, CVAR_ARCHIVE | CVAR_GLOBALCONFIG)
{
	R_SetViewSize(screenblocks);
}
GLCVAR(Bool, glean_minimap, true)
GLCVAR(Bool, glean_minimap_rotate, false)			// it turns, the arrow points up
GLCVAR(Float, glean_minimap_zoom, 1.f)
GLCVAR(Float, glean_minimap_back, 0.f)			// 0 = only the walls, 1 = black
GLCVAR(Float, glean_speed_fov, 2.f)				// the view widens with the arrows: 0 = never, 1 = standard, 2 = dramatic
CVAR(Int, glean_arrow, 0, CVAR_ARCHIVE | CVAR_GLOBALCONFIG)		// the shape of the arrows: chunky, horns, steel, dart
CVAR(Int, glean_arcade, 1, CVAR_ARCHIVE | CVAR_GLOBALCONFIG)		// 1 = everything the arrows' power does to the eye, 0 = without flashing
EXTERN_CVAR(Float, snd_musicvolume)
CVAR(Bool, glean_arcade_world, true, CVAR_ARCHIVE | CVAR_GLOBALCONFIG)	// an ult turns the world into an arcade
GLCVAR(Float, glean_speed_lines, 1.f)			// stretched rim of the picture at speed, 0 = never
GLCVAR(Float, glean_music_speed, 1.25f)			// of the level's music while you have six arrows
GLCVAR(Float, glean_move_walk, 0.5f)			// on foot, 1 = Doom's walking speed
GLCVAR(Float, glean_move_none, 1.2f)				// top speed of slide hopping without arrows
GLCVAR(Float, glean_move_six, 2.1f)				// and with six
GLCVAR(Float, glean_max, 45.f)
GLCVAR(Float, glean_peek, 16.f)
GLCVAR(Float, glean_dip, 3.f)
GLCVAR(Float, glean_clearance, 10.f)
GLCVAR(Float, glean_viewroll, 1.f)
GLCVAR(Float, glean_filter_min, 1.5f)
GLCVAR(Float, glean_filter_beta, 0.15f)
GLCVAR(Float, glean_ocr, 10.f)
GLCVAR(Float, glean_ocr_soft, 4.f)
GLCVAR(Float, glean_ocr_aimfix, 1.f)
GLCVAR(Float, glean_gun_weight, 7.f)
GLCVAR(Float, glean_gun_bounce, 0.65f)
GLCVAR(Int, glean_rstick, 2)					// right stick: 0 turns you, 1 flick stick: push it to face that way, turn it to turn, 2 weapon wheel
static bool FlickStick() { return glean_rstick == 1; }
static bool WheelStick() { return glean_rstick >= 2; }
GLCVAR(Float, glean_flick_time, 0.1f)			// seconds
GLCVAR(Float, glean_flick_edge, 0.8f)			// how far the stick has to be out
GLCVAR(Bool, glean_neck, false)
GLCVAR(Float, glean_neck_reach_h, 90.f)
GLCVAR(Float, glean_neck_reach_v, 20.f)
GLCVAR(Float, glean_neck_curve, 2.f)
GLCVAR(Float, glean_neck_speed, 520.f)
GLCVAR(Float, glean_neck_settle, 0.22f)
GLCVAR(Float, glean_neck_steady, 0.2f)
GLCVAR(Float, glean_neck_resp, 0.2f)
GLCVAR(Float, glean_neck_hold, 0.04f)
GLCVAR(Float, glean_neck_hold_settle, 0.5f)
GLCVAR(Float, glean_neck_lowpass, 4.f)
GLCVAR(Float, glean_neck_deadzone, 0.12f)
GLCVAR(Float, glean_stick_curve, 2.f)
GLCVAR(Float, glean_stick_deadzone, 0.15f)
GLCVAR(Bool, glean_wheel, true)
GLCVAR(String, glean_wheel_hide, "BFG9000")		// has its own button
GLCVAR(Float, glean_wheel_open, 0.5f)
GLCVAR(Float, glean_wheel_release, 0.25f)
GLCVAR(Float, glean_wheel_size, 0.34f)
GLCVAR(Bool, glean_wheel_sound, true)
// Christmas mode, see gyrolean_xmas.zs
GLCVAR(Bool, glean_xmas, true)
GLCVAR(Bool, glean_xmas_sound, true)
GLCVAR(Float, glean_xmas_deco, 0.6f)		// chance that a hit knocks out a decoration
GLCVAR(Int, glean_setup, 0)					// which of our default settings this config already has
EXTERN_CVAR(Bool, cl_run)
EXTERN_CVAR(Int, crosshair)
EXTERN_CVAR(Float, m_sensitivity_x)
EXTERN_CVAR(Float, m_sensitivity_y)

extern const AActor* SendItemUse;
extern bool automapactive;

static constexpr double PI = 3.14159265358979323846;

static struct
{
	double lastTime = 0;
	bool can = false;
	// lean (degrees, + = right)
	float lean = 0, leanSpeed = 0, gun = 0, gunVel = 0, room = 1000;
	DVector3 offset = { 0, 0, 0 };
	// neck (degrees, + = right / up)
	float fY = 0, fP = 0, sVy = 0, sVp = 0, nY = 0, nP = 0, hVy = 0, hVp = 0;
	float gX = 0, gY = 0, aX = 0, aY = 0, lpX[4] = {}, lpY[4] = {};
	bool lpReady = false, hold = false;
	float holdIn = 0;
	// flick stick
	bool flicking = false;
	float flickAngle = 0, flickLeft = 0, flickT = 1, flickSoft = 0;
	int leanKeys = 0;		// 1 = left, 2 = right
	double aimX = 0, aimY = 0, focal = 0;
	bool aimVisible = true;
	// wheel
	bool keyDown = false, pressed = false, open = false, used = false, centerOnly = false;
	int count = 0, pointed = -1;
	AActor* slots[12] = {};		// only valid while open
	double openTime = 0;
	// jump and slide buttons: held, and pressed since the last tic
	int mapZoom = 0;
	int moves = 0, movesHit = 0;
	// run toggle
	bool run = false;
	float runStop = 0;
} gl;

//==========================================================================
// controller
//==========================================================================
struct FPad { float lt, rt, lx, ly, rx, ry; };
static unsigned padButtons = 0;

#ifdef _WIN32
static bool ReadPad(FPad& p)
{
	typedef DWORD(WINAPI* GetState_t)(DWORD, XINPUT_STATE*);
	static GetState_t getState = nullptr;
	static bool tried = false;
	static int pad = -1;
	static double nextScan = 0;
	if (!tried)
	{
		tried = true;
		for (const char* name : { "xinput1_4.dll", "xinput1_3.dll", "xinput9_1_0.dll" })
		{
			HMODULE dll = LoadLibraryA(name);
			if (dll && (getState = (GetState_t)GetProcAddress(dll, "XInputGetState"))) break;
		}
	}
	XINPUT_STATE xs = {};
	if (!getState) return false;
	if (pad < 0 || getState(pad, &xs) != ERROR_SUCCESS)
	{
		pad = -1;
		double now = I_msTimeF();
		if (now < nextScan) return false;	// looking for a missing controller is slow
		nextScan = now + 2000;
		for (int i = 0; i < 4 && pad < 0; i++) if (getState(i, &xs) == ERROR_SUCCESS) pad = i;
		if (pad < 0) return false;
	}
	auto stick = [](SHORT v) { return std::clamp(v / 32767.f, -1.f, 1.f); };
	padButtons = xs.Gamepad.wButtons;
	p = { xs.Gamepad.bLeftTrigger / 255.f, xs.Gamepad.bRightTrigger / 255.f, stick(xs.Gamepad.sThumbLX), stick(xs.Gamepad.sThumbLY), stick(xs.Gamepad.sThumbRX), stick(xs.Gamepad.sThumbRY) };
	return true;
}
#else
static double Room(AActor* mo, const DVector2& dir, double want);
// no XInput here: values set by hand, for trying things out
CVAR(Float, glean_test_lt, 0.f, 0)
CVAR(Float, glean_test_rt, 0.f, 0)
CVAR(Float, glean_test_lx, 0.f, 0)
CVAR(Float, glean_test_ly, 0.f, 0)
CVAR(Float, glean_test_rx, 0.f, 0)
CVAR(Float, glean_test_ry, 0.f, 0)
CCMD(glean_test_key) { event_t ev = {}; ev.type = argv.argc() > 1 && atoi(argv[1]) ? EV_KeyDown : EV_KeyUp; ev.data1 = argv.argc() > 2 ? atoi(argv[2]) : 0x10; GyroLean_Event(&ev); }
CCMD(glean_test_mouse) { event_t ev = {}; ev.type = EV_Mouse; ev.x = float(atof(argv[1]) * m_sensitivity_x); ev.y = float(-atof(argv[2]) * m_sensitivity_y); GyroLean_Event(&ev); }
CCMD(glean_test_move) { event_t ev = {}; ev.type = atoi(argv[2]) ? EV_KeyDown : EV_KeyUp; ev.data1 = atoi(argv[1]) ? 0x1D : 0x39; GyroLean_Event(&ev); }
CCMD(glean_test_vel) { AActor* mo = players[consoleplayer].mo; Printf("GL t%d held %d chain %d ult %d keep %d hp %d vel %.2f air %d z %.1f eye %.1f at %.0f %.0f\n", mo->Level->maptime, mo->IntVar("hopHeld"), mo->IntVar("hopChain"), mo->IntVar("hopUlt"), mo->IntVar("hopKeep"), mo->health, mo->Vel.XY().Length(), mo->Z() > mo->floorz, mo->Z() - mo->floorz, players[consoleplayer].viewz - mo->Z(), mo->X(), mo->Y()); }
static int testRecord = 0;
CCMD(glean_test_record) { testRecord = atoi(argv[1]); }		// writes down a run, for a ghost to do again
static void Record()
{
	static int last = 0;
	AActor* m = players[consoleplayer].mo;
	if (!testRecord || !m || m->Level->maptime == last) return;
	last = m->Level->maptime;
	const uint32_t b = players[consoleplayer].cmd.buttons;
	const int f = (m->Z() <= m->floorz + 0.1 ? 1 : 0) | (m->BoolVar("hopSliding") ? 2 : 0) | (b & BT_JUMP ? 4 : 0) | (b & BT_CROUCH ? 8 : 0) | (b & BT_ATTACK ? 16 : 0) | (b & BT_ALTATTACK ? 32 : 0) | (b & BT_USER1 ? 64 : 0) | (b & BT_USER2 ? 128 : 0) | (m->IntVar("hopTic") == last ? 256 : 0);
	Printf("GLR %.1f %.1f %.1f %.1f %.1f %d %d\n", m->X(), m->Y(), m->Z(), m->Angles.Yaw.Degrees(), players[consoleplayer].viewz - m->Z(), f, m->IntVar("hopChain"));
}
CCMD(glean_test_add)		// a clean hop, or one that counts for two
{
	static VMFunction* add = PClass::FindFunction("DoomPlayer", "ChainAdd");
	VMValue params[] = { players[consoleplayer].mo, argv.argc() > 1 ? atoi(argv[1]) : 1 };
	VMCall(add, params, 2, nullptr, 0);
}
CCMD(glean_test_chain) { players[consoleplayer].mo->IntVar("hopChain") = players[consoleplayer].mo->IntVar("hopHeld") = atoi(argv[1]); players[consoleplayer].mo->IntVar("hopKeep") = argv.argc() > 2 ? atoi(argv[2]) : 200; }
static int testBalls = 0, testHurt = 0;
CCMD(glean_test_balls)		// fireballs at me; without a number: how many hit
{
	AActor* mo = players[consoleplayer].mo;
	if (argv.argc() < 2) { Printf("GL balls: damage %d from %d (90 is all of them), offset %.1f\n", 1000 - mo->health, testBalls, gl.offset.XY().Length()); return; }
	mo->health = players[consoleplayer].health = 1000;
	testBalls = atoi(argv[1]);
	AActor* m = nullptr;
	auto it = mo->Level->GetThinkerIterator<AActor>();
	while (AActor* a = it.Next()) if (a->flags3 & MF3_ISMONSTER && (!m || a->Distance2D(mo) < m->Distance2D(mo))) m = a;
	if (m) { m->health = 5000; m->Speed = 0; m->target = nullptr; m->SetIdle(); }
	for (int i = 0; m && i < testBalls; i++)
	{
		AActor* ball = P_SpawnMissile(m, mo, PClass::FindActor("DoomImpBall"));
		if (ball) { ball->SetDamage(1); }
	}
}
CCMD(glean_test_door) { auto& s = players[consoleplayer].mo->Level->sectors[1]; Printf("GL door %.0f me %.0f vel %.1f high %.0f z %.0f fit %.0f\n", s.ceilingplane.ZatPoint(s.centerspot), players[consoleplayer].mo->X(), players[consoleplayer].mo->Vel.X, players[consoleplayer].mo->Height, players[consoleplayer].mo->Z(), GyroLean_Fit(players[consoleplayer].mo, players[consoleplayer].mo->Pos().XY())); }
CCMD(glean_test_yaw) { Printf("GL yaw %.2f lean %.1f neck %.1f open %d\n", (players[consoleplayer].mo->Angles.Yaw + DAngle::fromBam(LocalViewAngle)).Normalized360().Degrees(), gl.lean, gl.nY, gl.open); }
CCMD(glean_test_tear) { players[consoleplayer].mo->IntVar("hopScene") = 3; players[consoleplayer].mo->IntVar("hopSceneTic") = argv.argc() > 1 ? atoi(argv[1]) : 64; }
extern bool singletics;
CCMD(glean_test_single) { singletics = argv.argc() < 2 || atoi(argv[1]); }		// one tic for every picture, however slow this is
CCMD(glean_test_state) { AActor* m = players[consoleplayer].mo; Printf("GLS %.0f %.0f scene %d tic %d tube %d arc %d hp %d php %d st %d frozen %d vh %.0f time %d\n", m->X(), m->Y(), m->IntVar("hopScene"), m->IntVar("hopSceneTic"), m->IntVar("hopTube"), m->BoolVar("hopArcade"), m->health, players[consoleplayer].health, players[consoleplayer].playerstate, m->Level->isFrozen(), players[consoleplayer].viewheight, m->Level->maptime); }
CCMD(glean_test_still) { AActor* m = players[consoleplayer].mo; AActor* b = m->PointerVar<AActor>("hopBig"); Printf("STL %d part %d t %d ult %d road %d kills %d | ask %d final %d waits %d hopUlt %d rest %d cut %d | big %d at %.0f | pos %.0f %.0f %.0f crouch %.2f said %d\n", m->Level->maptime, m->IntVar("hopStillPart"), m->IntVar("hopStillTic"), m->IntVar("hopStillUlt"), m->IntVar("hopRoad"), m->IntVar("hopBackKills"), m->IntVar("hopAsk"), m->IntVar("hopFinal"), m->IntVar("hopFinalWaits"), m->IntVar("hopUlt"), m->IntVar("hopFinalRest"), m->BoolVar("hopCutOut"), b ? b->health : -1, b ? b->X() : 0., m->X(), m->Y(), m->Z() - m->floorz, players[consoleplayer].crouchfactor, m->IntVar("hopBackSaid")); }
CCMD(glean_test_cabs) { auto i2 = players[consoleplayer].mo->Level->GetThinkerIterator<AActor>(); while (AActor* a = i2.Next()) if (a->GetClass()->TypeName == FName("WhCab") && a->BoolVar("isPlug")) Printf("CAB %.0f %.0f %.0f yaw %.0f pitch %.0f roll %.0f scale %.2f alpha %.2f sprite %d frame %d\n", a->X(), a->Y(), a->Z(), a->Angles.Yaw.Degrees(), a->Angles.Pitch.Degrees(), a->Angles.Roll.Degrees(), a->Scale.X, a->Alpha, a->sprite, a->frame); }
CCMD(glean_test_set) { players[consoleplayer].mo->IntVar(FName(argv[1])) = atoi(argv[2]); }
CCMD(glean_test_clock) { primaryLevel->maptime = atoi(argv[1]); }		// (as if you had been in here for that long)
CCMD(glean_test_coin) { AActor* mo = players[consoleplayer].mo; if (AActor* c = mo->PointerVar<AActor>("hopCoin"); c && c->IntVar("how") < 3) { mo->SetOrigin(c->X() + 12, c->Y(), 0, false); P_FindFloorCeiling(mo); mo->SetZ(mo->floorz); } }
CCMD(glean_test_scene) { players[consoleplayer].mo->IntVar("hopScene") = atoi(argv[1]); players[consoleplayer].mo->IntVar("hopSceneTic") = atoi(argv[2]); }
CCMD(glean_test_at) { AActor* mo = players[consoleplayer].mo; mo->SetOrigin(atof(argv[1]), atof(argv[2]), 0, false); P_FindFloorCeiling(mo); mo->SetZ(mo->floorz); mo->Angles.Yaw = DAngle::fromDeg(atof(argv[3])); mo->Vel.Zero(); }
CCMD(glean_test_exit) { primaryLevel->ExitLevel(0, false); }
CCMD(glean_test_secret) { P_GiveSecret(primaryLevel, players[consoleplayer].mo, true, true, -1); }
CCMD(glean_test_l3) { event_t ev = {}; ev.type = EV_KeyDown; ev.data1 = KEY_PAD_LTHUMB; GyroLean_Event(&ev); }
CCMD(glean_test_info)
{
	AActor* mo = players[consoleplayer].mo;
	Printf("GL pos %.1f %.1f %.1f yaw %.3f pitch %.3f health %d ammo-weapon %s\n", mo->X(), mo->Y(), mo->Z(), mo->Angles.Yaw.Degrees(), mo->Angles.Pitch.Degrees(), mo->health, players[consoleplayer].ReadyWeapon ? players[consoleplayer].ReadyWeapon->GetClass()->TypeName.GetChars() : "-");
	auto it = mo->Level->GetThinkerIterator<AActor>();
	while (AActor* a = it.Next())
	{
		if (a->flags3 & MF3_ISMONSTER && a->Distance2D(mo) < 1200) Printf("GL   %s %.0f %.0f health %d sees %d target %d\n", a->GetClass()->TypeName.GetChars(), a->X(), a->Y(), a->health, (int)!!P_CheckSight(a, mo, 0), a->target == mo);
		if (a->GetClass()->TypeName == FName("BulletPuff")) Printf("GL   puff %.1f %.1f %.1f\n", a->X(), a->Y(), a->Z());
	}
}
void A_Face(AActor *self, AActor *other, DAngle max_turn, DAngle max_pitch, DAngle ang_offset, DAngle pitch_offset, int flags, double z_add);
CCMD(glean_test_fire)
{
	AActor* mo = players[consoleplayer].mo;
	AActor* m = nullptr;
	auto it = mo->Level->GetThinkerIterator<AActor>();
	while (AActor* a = it.Next()) if (a->flags3 & MF3_ISMONSTER && (!m || a->Distance2D(mo) < m->Distance2D(mo))) m = a;
	if (!m) return;
	const int h0 = mo->health, m0 = m->health;
	m->health = 1000; mo->health = players[consoleplayer].health = 1000;
	m->target = mo;
	const DVector3 before = mo->Pos();
	for (int i = 0; i < 100; i++)
	{
		A_Face(m, mo, nullAngle, DAngle::fromDeg(270), nullAngle, nullAngle, 0, 0);
		DAngle pitch = P_AimLineAttack(m, m->Angles.Yaw, 2048);
		P_LineAttack(m, m->Angles.Yaw, 2048, pitch, 1, NAME_Hitscan, NAME_BulletPuff);
	}
	const int hurtMe = 1000 - mo->health;
	const DAngle yaw = mo->Angles.Yaw, pit = mo->Angles.Pitch;
	const DVector3 eye = DVector3(mo->Pos().XY(), players[consoleplayer].viewz) + gl.offset, to = m->Pos() + DVector3(0, 0, 28) - eye;
	mo->Angles.Yaw = to.XY().Angle();
	mo->Angles.Pitch = DAngle::fromRad(-atan2(to.Z, to.XY().Length()));
	for (int i = 0; i < 100; i++) P_LineAttack(mo, mo->Angles.Yaw, 2048, mo->Angles.Pitch, 1, NAME_Hitscan, NAME_BulletPuff);
	const int hurtIt = 1000 - m->health;
	mo->Angles.Yaw = yaw; mo->Angles.Pitch = pit;
	Printf("GL fire offset %.1f %.1f %.1f: sees %d, enemy hits me %d/100, I hit it %d/100, moved %d\n", gl.offset.X, gl.offset.Y, gl.offset.Z, P_CheckSight(m, mo, 0), hurtMe, hurtIt, before != mo->Pos());
	m->health = m0; mo->health = players[consoleplayer].health = h0;
}
CCMD(glean_test_aim)		// nearest monster at someone running sideways: bullets that hit of 1000, how far fireballs miss
{
	AActor* mo = players[consoleplayer].mo; AActor* m = nullptr;
	auto it = mo->Level->GetThinkerIterator<AActor>();
	while (AActor* a = it.Next()) if (a->flags3 & MF3_ISMONSTER && (!m || a->Distance2D(mo) < m->Distance2D(mo))) m = a;
	m->target = mo; m->health = 9999;
	for (int arrows = 0; arrows <= 6; arrows += 2) for (double v : { 0., 4., 10., 17.5 })
	{
		mo->Vel = DVector3(0, v, 0); mo->IntVar("hopHeld") = arrows;
		mo->health = players[consoleplayer].health = 100000;
		A_Face(m, mo, nullAngle, DAngle::fromDeg(270), nullAngle, nullAngle, 0, 0);
		for (int i = 0; i < 1000; i++) mo->Vel = DVector3(0, v, 0), P_LineAttack(m, m->Angles.Yaw + DAngle::fromDeg(((rand() & 255) - (rand() & 255)) * 22.5 / 256), 2048, P_AimLineAttack(m, m->Angles.Yaw, 2048), 1, NAME_Hitscan, NAME_BulletPuff);
		const int hits = 100000 - mo->health;
		mo->Vel = DVector3(0, v, 0);
		int straight = 0, turned = 0, stopped = 0;
		for (int n = 0; n < 200; n++)
		{
			AActor* b = P_SpawnMissile(m, mo, PClass::FindActor("DoomImpBall"));
			double best[3] = { 9999, 9999, 9999 };
			for (int t = 0; b && t < 200; t++) for (int k = 0; k < 3; k++)
			{
				const double y = k == 0 || t < 15 ? v * t : k == 1 ? v * 15 - v * (t - 15) : v * 15;		// goes on, turns back or stops after 15 tics
				best[k] = std::min(best[k], (b->Pos().XY() + b->Vel.XY() * t - mo->Pos().XY() - DVector2(0, y)).Length());
			}
			straight += best[0] < 22; turned += best[1] < 22; stopped += best[2] < 22;
			if (b) b->Destroy();
		}
		Printf("GL aim arrows %d speed %.1f distance %.0f: bullets %d, fireballs of 200 that hit: straight on %d, turned back %d, stopped %d\n", arrows, v, m->Distance2D(mo), hits, straight, turned, stopped);
	}
	mo->Vel = DVector3(0, 0, 0);
}
CCMD(glean_test_cover)
{
	AActor* mo = players[consoleplayer].mo;
	AActor* m = nullptr;
	auto it = mo->Level->GetThinkerIterator<AActor>();
	while (AActor* a = it.Next()) if (a->flags3 & MF3_ISMONSTER && (!m || a->Distance2D(mo) < m->Distance2D(mo))) m = a;
	if (!m) return;
	const DVector3 home = mo->Pos();
	sector_t* sec = mo->Sector;
	int found = 0;
	for (int y = -480; y <= 480 && found < 400; y += 8) for (int x = -480; x <= 480; x += 8)
	{
		DVector2 at(m->X() + x, m->Y() + y);
		sector_t* sn = mo->Level->PointInSector(at);
		DVector3 p(at, sn->floorplane.ZatPoint(at));
		if (sn->ceilingplane.ZatPoint(at) - p.Z < 56 || !P_CheckPosition(mo, at, false) || fabs(p.Z - home.Z) > 24) continue;
		mo->SetXYZ(p); mo->Sector = sn;
		const bool plain = P_CheckSight(m, mo, 0);
		for (int side = -1; side <= 1 && !plain; side += 2)
		{
			DVector2 d = (m->Pos().XY() - at).Unit(), r = DVector2(d.Y, -d.X) * side;
			if (Room(mo, r, 16) < 16) continue;
			DVector2 w = at + r * 16;
			mo->SetXYZ(DVector3(w, p.Z)); mo->Sector = mo->Level->PointInSector(w);
			const bool leaned = P_CheckSight(m, mo, 0);
			mo->SetXYZ(p); mo->Sector = sn;
			if (leaned && x * x + y * y > 128 * 128 && !(found++ % 20)) Printf("GL cover %.0f %.0f side %d yaw %.1f monster %.0f %.0f\n", at.X, at.Y, side, d.Angle().Degrees(), m->X(), m->Y());
		}
	}
	mo->SetXYZ(home); mo->Sector = sec;
}
static bool ReadPad(FPad& p)
{
	p = { glean_test_lt, glean_test_rt, glean_test_lx, glean_test_ly, glean_test_rx, glean_test_ry };
	return true;
}
#endif

static AActor* Me()
{
	return gamestate == GS_LEVEL ? players[consoleplayer].mo : nullptr;
}

static bool Playing()
{
	AActor* mo = Me();
	return glean_enabled && mo && mo->health > 0 && players[consoleplayer].camera == mo && !demoplayback && !multiplayer
		&& menuactive == MENU_Off && ConsoleState == c_up && !paused;
}

bool GyroLean_Active()
{
	return Playing();
}

bool GyroLean_MapPan(double& x, double& y)
{
	FPad pad = {};
	x = y = 0;
	if (!automapactive || !Playing() || gl.open || gl.hold || !ReadPad(pad)) return false;
	const double raw = sqrt(pad.rx * pad.rx + pad.ry * pad.ry);
	if (raw < 0.2) return false;
	const double go = pow(std::min((raw - 0.2) / 0.75, 1.), 1.5) * 1.6;
	x = pad.rx / raw * go;
	y = pad.ry / raw * go;
	return true;
}

// 0 = the engine reads the sticks, 1 = it only turns with the right one, 2 = they are all ours
int GyroLean_StickUse()
{
	return !Playing() ? 0 : WheelStick() || FlickStick() || glean_neck || gl.open || gl.hold ? 2 : 1;
}

static void Sound(const char* name)
{
	if (glean_wheel_sound) S_Sound(CHAN_AUTO, CHANF_UI, name, 0.7f, ATTN_NONE);
}

//==========================================================================
// lean
//==========================================================================

// Small leans move you without tilting the camera (ocular counter-roll).
static float CameraLean(float lean)
{
	float z = glean_ocr;
	if (z <= 0) return lean;
	float x = fabsf(lean), w = std::min<float>(glean_ocr_soft, 2 * z), out;
	if (w <= 0) out = std::max(0.f, x - z);
	else if (x <= z - 0.5f * w) out = 0;
	else if (x >= z + 0.5f * w) out = x - z;
	else { float t = x - (z - 0.5f * w); out = t * t / (2 * w); }
	return lean < 0 ? -out : out;
}

// how far the eye can move that way before a wall gets close
static double Room(AActor* mo, const DVector2& dir, double want)
{
	const double c = glean_clearance;
	const DVector2 along(-dir.Y, dir.X);
	const double z = players[consoleplayer].viewz;
	double room = want;
	for (int side = -1; side <= 1; side++)
	{
		for (double dz : { 0., -8. })
		{
			DVector3 start(mo->X() + along.X * side * 7, mo->Y() + along.Y * side * 7, z + dz);
			FTraceResults res;
			if (Trace(start, mo->Level->PointInSector(start.XY()), DVector3(dir, 0), want + c, 0, ML_BLOCKEVERYTHING, mo, res) && res.HitType != TRACE_HitNone)
			{
				room = std::min(room, res.Distance - c);
			}
		}
	}
	return std::max(0., room);
}

static void UpdateLean(AActor* mo, const FPad& pad, float dt, bool can)
{
	const float target = can ? std::clamp(pad.rt - pad.lt + !!(gl.leanKeys & 2) - !!(gl.leanKeys & 1), -1.f, 1.f) * glean_max : 0.f;
	if (dt > 0)
	{
		// steady when still, instant when moving fast (One Euro filter)
		float tauD = 1 / (2 * (float)PI);
		gl.leanSpeed += ((target - gl.lean) / dt - gl.leanSpeed) * (dt / (dt + tauD));
		float cutoff = glean_filter_min + glean_filter_beta * fabsf(gl.leanSpeed);
		float tau = 1 / (2 * (float)PI * std::max(0.01f, cutoff));
		gl.lean += (target - gl.lean) * (dt / (dt + tau));
		if (target == 0 && fabsf(gl.lean) < 0.02f) gl.lean = 0;
	}

	gl.offset.Zero();
	if (mo && gl.lean != 0)
	{
		const double frac = std::clamp(gl.lean / std::max(1.f, *glean_max), -1.f, 1.f);
		const DAngle yaw = mo->Angles.Yaw + DAngle::fromBam(LocalViewAngle);
		DVector2 right(yaw.Sin(), -yaw.Cos());
		if (frac < 0) right = -right;
		const double want = fabs(frac) * glean_peek;
		const double room = Room(mo, right, glean_peek);
		// a wall stops the eye at once, room opening up again is eased into
		gl.room = room < gl.room ? (float)room : gl.room + (float)(room - gl.room) * (1 - expf(-dt * 10));
		const double go = std::min<double>(want, gl.room);
		gl.offset = DVector3(right * go, -fabs(frac) * glean_dip * (want > 0 ? go / want : 0));
	}
	else gl.room = glean_peek;

	// the gun tilts by the full lean, with some weight
	const float hz = glean_gun_weight;
	const float gunTarget = gl.lean * glean_viewroll;
	if (hz <= 0 || dt <= 0) { gl.gun = gunTarget; gl.gunVel = 0; }
	else
	{
		float w = 2 * (float)PI * hz, z = std::clamp<float>(glean_gun_bounce, 0.2f, 2.f);
		int steps = std::max(1, (int)ceilf(dt / 0.002f));
		for (int i = 0; i < steps; i++)
		{
			float h = dt / steps;
			gl.gunVel += (w * w * (gunTarget - gl.gun) - 2 * z * w * gl.gunVel) * h;
			gl.gun += gl.gunVel * h;
		}
	}
}

double GyroLean_GunRoll()
{
	return gl.gun - CameraLean(gl.lean) * glean_viewroll;
}

//==========================================================================
// weapon wheel
//==========================================================================
static const char* const wheelOrder[] = { "Pistol", "Shotgun", "SuperShotgun", "Chaingun", "RocketLauncher", "PlasmaRifle", "ID24Incinerator", "BFG9000", "ID24CalamityBlade", "Chainsaw" };
static const struct { const char* cls; const char* icon; } wheelIcons[] =
{
	{ "Fist", "PUNGC0" }, { "Pistol", "PISGA0" }, { "Shotgun", "SHOTA0" }, { "SuperShotgun", "SGN2A0" }, { "Chaingun", "MGUNA0" },
	{ "RocketLauncher", "LAUNA0" }, { "PlasmaRifle", "PLASA0" }, { "BFG9000", "BFUGA0" }, { "Chainsaw", "CSAWA0" },
	{ "ID24Incinerator", "INCNA0" }, { "ID24CalamityBlade", "CBLDA0" },		// Legacy of Rust
};

bool GyroLean_Arcade();
static void BuildWheel(AActor* mo)
{
	gl.count = 0;
	FString hide = " ";
	hide << *glean_wheel_hide << " ";
	for (auto name : wheelOrder)
	{
		FString key;
		key.Format(" %s ", !strcmp(name, "ID24CalamityBlade") ? "BFG9000" : name);		// takes its place, on its button too
		if (hide.IndexOf(key) >= 0) continue;
		if (AActor* item = mo->FindInventory(FName(name))) gl.slots[gl.count++] = item;
	}
}

static void Pick(AActor* item)
{
	auto& pl = players[consoleplayer];
	if (item && item != pl.ReadyWeapon)
	{
		Sound("misc/w_pkup");
		SendItemUse = item;
	}
}

// fists out, and with fists out back to the gun you had
static FName lastGun = NAME_None;
static void WatchGun(AActor* mo)
{
	static const FName fist("Fist");
	AActor* gun = mo ? players[consoleplayer].ReadyWeapon : nullptr;
	if (gun && !gun->IsKindOf(fist)) lastGun = gun->GetClass()->TypeName;
}
// the first level as nobody knows it
static void FirstLevel(int which, const char* map);
CCMD(glean_first_level)
{
	// 1 = as nobody knows it, 6 = after the warehouse, 8 = in the warehouse: the second fight, right before she comes
	const int which = argv.argc() > 1 ? std::clamp(atoi(argv[1]), 1, 9) : 1;
	FirstLevel(which, which == 8 ? "GLWH" : "E1M1");
}

// the room editor (gyrolean_build.zs): the warehouse, and nobody in it
CCMD(glean_build)
{
	FirstLevel(4, "GLWH");
}

CCMD(glean_fists)
{
	if (!Playing()) return;
	static const FName fist("Fist");
	auto& pl = players[consoleplayer];
	AActor* mo = Me();
	AActor* now = pl.PendingWeapon != WP_NOCHANGE && pl.PendingWeapon ? pl.PendingWeapon : pl.ReadyWeapon;
	AActor* to = nullptr;
	if (now && now->IsKindOf(fist))
	{
		if (lastGun != NAME_None) to = mo->FindInventory(lastGun);
		if (!to) to = mo->FindInventory(FName("Pistol"));
	}
	else to = mo->FindInventory(fist);
	if (to) Pick(to);
}

static void UpdateWheel(AActor* mo, const FPad& pad, bool can)
{
	const float mag = sqrtf(pad.rx * pad.rx + pad.ry * pad.ry);
	if (!can || !glean_wheel)
	{
		gl.open = gl.centerOnly = false;
		gl.pointed = -1;
		if (!can) gl.keyDown = gl.pressed = false;
		return;
	}
	static bool byStick = false;
	if (!gl.keyDown && !gl.pressed && (byStick || (WheelStick() && !gl.open && !gl.centerOnly)))
	{
		// No button: pushing the stick opens it. Letting go picks what you pointed at.
		if (automapactive || gl.hold)
		{
			if (byStick) { gl.open = byStick = false; gl.pointed = -1; }
			return;
		}
		if (!byStick)
		{
			if (mag < glean_wheel_open) return;
			BuildWheel(mo);
			if (gl.count == 0) return;
			gl.open = byStick = true;
			gl.openTime = I_msTimeF();
			gl.pointed = -1;
			Sound("switches/normbutn");
		}
		BuildWheel(mo);
		if (mag >= glean_wheel_open && gl.count > 0)
		{
			const float step = 360.f / gl.count;
			float a = atan2f(pad.rx, pad.ry) * 180 / (float)PI + step * 0.5f;
			if (a < 0) a += 360;
			const int slice = std::clamp(int(a / step), 0, gl.count - 1);
			if (slice != gl.pointed) { gl.pointed = slice; Sound(GyroLean_Arcade() ? "glean/tally" : "menu/cursor"); }
		}
		else if (mag < glean_wheel_release)
		{
			if (gl.pointed >= 0 && gl.pointed < gl.count) Pick(gl.slots[gl.pointed]);
			gl.open = byStick = false;
			gl.pointed = -1;
		}
		return;
	}
	byStick = false;
	if (!gl.keyDown)
	{
		if (gl.open || gl.centerOnly || gl.pressed)		// pressed: down and up between two frames
		{
			if (gl.open) BuildWheel(mo);
			if (gl.pointed >= 0 && gl.pointed < gl.count) { Pick(gl.slots[gl.pointed]); gl.hold = true; gl.holdIn = 0; }
			else if (AActor* fist = mo->FindInventory(FName("Fist"))) Pick(fist);		// tapped without the stick
			else if (gl.count == 0) C_DoCommand("weapnext");		// a mod with other guns
		}
		gl.open = gl.centerOnly = gl.used = gl.pressed = false;
		gl.pointed = -1;
		return;
	}
	gl.pressed = false;
	if (gl.used) return;
	BuildWheel(mo);
	if (!gl.open && !gl.centerOnly)
	{
		gl.pointed = -1;
		if (gl.count > 0) { gl.open = true; gl.openTime = I_msTimeF(); Sound("switches/normbutn"); }
		else gl.centerOnly = true;
	}
	if (gl.centerOnly && mag >= glean_wheel_open) { gl.centerOnly = false; gl.used = true; }
	if (gl.open)
	{
		if (mag >= glean_wheel_open)
		{
			const float step = 360.f / gl.count;
			float a = atan2f(pad.rx, pad.ry) * 180 / (float)PI + step * 0.5f;
			if (a < 0) a += 360;
			const int slice = std::clamp(int(a / step), 0, gl.count - 1);
			if (slice != gl.pointed) { gl.pointed = slice; Sound(GyroLean_Arcade() ? "glean/tally" : "menu/cursor"); }
		}
		else if (mag < glean_wheel_release && gl.pointed >= 0)
		{
			if (gl.pointed < gl.count) Pick(gl.slots[gl.pointed]);
			gl.hold = true;
			gl.holdIn = 0;
			gl.open = false;
			gl.pointed = -1;
			gl.used = true;
		}
	}
}

//==========================================================================
// neck
//==========================================================================
static float LPStep(float* s, float x, float b0, float b1, float b2, float a1, float a2)
{
	float y = b0 * x + b1 * s[0] + b2 * s[1] - a1 * s[2] - a2 * s[3];
	s[1] = s[0]; s[0] = x; s[3] = s[2]; s[2] = y;
	return y;
}

static void ResetNeck()
{
	gl.fY = gl.fP = gl.sVy = gl.sVp = gl.nY = gl.nP = gl.hVy = gl.hVp = gl.gX = gl.gY = gl.aX = gl.aY = 0;
	gl.lpReady = false;
}

// some moments are heavy to turn in: the beam, and a mounted gun
static double TurnWeight()
{
	static const FName marine("DoomPlayer"), mount("hopMount");
	if (GyroLean_BeamStage() > 1) return 0.15;
	return Me() && Me()->IsKindOf(marine) && Me()->IntVar(mount) > 0 ? 0.5 : 1;
}

static void Turn(double degrees)		// + = right
{
	static double rest = 0;
	const double a = -degrees * TurnWeight() * (4294967296. / 360) + rest;
	const int64_t i = llround(a);
	rest = a - i;
	LocalKeyboardTurner = false;
	LocalViewAngle += (int)(uint32_t)i;
}

// Flick stick (Jibb Smart's): pushing the stick out turns you to where it points, moving it along the rim turns you with it.
static void UpdateFlick(const FPad& pad, float dt, bool can)
{
	const float raw = sqrtf(pad.rx * pad.rx + pad.ry * pad.ry);
	if (gl.hold)		// after a pick, wait until the stick has come back
	{
		if (!can) gl.hold = false;
		else if (raw < 0.15f) { gl.holdIn += dt; if (gl.holdIn >= 0.12f) gl.hold = false; }
		else gl.holdIn = 0;
	}
	if (!can || !FlickStick() || gl.open || gl.hold)
	{
		if (gl.open && raw > glean_wheel_open && !WheelStick()) { gl.hold = true; gl.holdIn = 0; }
		gl.flicking = false;
		gl.flickLeft = gl.flickSoft = 0;
		gl.flickT = 1;
		return;
	}
	if (dt <= 0) return;
	double turn = 0;
	const float edge = std::clamp<float>(glean_flick_edge, 0.3f, 0.95f);
	if (raw >= (gl.flicking ? edge * 0.85f : edge))
	{
		const float a = atan2f(pad.rx, pad.ry) * 180 / (float)PI;
		if (!gl.flicking)
		{
			gl.flicking = true;
			gl.flickLeft = a;
			gl.flickT = gl.flickSoft = 0;
		}
		else
		{
			// at once when it moves fast, a little smoothed when it hardly moves
			const float d = remainderf(a - gl.flickAngle, 360.f), quick = std::clamp((fabsf(d) / dt - 40) / 80, 0.f, 1.f);
			turn += d * quick;
			gl.flickSoft += d * (1 - quick);
		}
		gl.flickAngle = a;
	}
	else gl.flicking = false;
	if (gl.flickT < 1)
	{
		// quick at first, soft at the end
		const float t = glean_flick_time > 0 ? std::min(1.f, gl.flickT + dt / glean_flick_time) : 1.f;
		turn += gl.flickLeft * ((1 - gl.flickT) * (1 - gl.flickT) - (1 - t) * (1 - t));
		gl.flickT = t;
	}
	const float s = gl.flickSoft * (dt / (dt + 0.03f));
	gl.flickSoft -= s;
	turn += s;
	if (turn != 0) Turn(turn);
}

static void UpdateNeck(const FPad& pad, float dt, bool can)
{
	if (!can || !glean_neck || FlickStick() || WheelStick()) { ResetNeck(); return; }
	if (dt <= 0) return;
	float x = pad.rx, y = pad.ry;
	const float raw = sqrtf(x * x + y * y), dz = std::clamp<float>(glean_neck_deadzone, 0.f, 0.9f);
	if (gl.hold || gl.open) { gl.lpReady = false; gl.gX = gl.aX = x; gl.gY = gl.aY = y; }

	// second order low-pass
	if (glean_neck_lowpass > 0)
	{
		if (!gl.lpReady)
		{
			for (int i = 0; i < 4; i++) { gl.lpX[i] = x; gl.lpY[i] = y; }
			gl.lpReady = true;
		}
		float hz = std::min<float>(glean_neck_lowpass, 0.4f / dt), w = tanf((float)PI * hz * dt), k = w * w, q = 1.41421356f, n = 1 / (1 + q * w + k);
		float b0 = k * n, b1 = 2 * k * n, a1 = 2 * (k - 1) * n, a2 = (1 - q * w + k) * n;
		x = LPStep(gl.lpX, x, b0, b1, b0, a1, a2);
		y = LPStep(gl.lpY, y, b0, b1, b0, a1, a2);
	}
	// a held stick's own wobble is ignored
	if (glean_neck_hold > 0)
	{
		float ka = 1 - expf(-dt / 0.25f);
		gl.aX += (x - gl.aX) * ka;
		gl.aY += (y - gl.aY) * ka;
		float dx = x - gl.gX, dy = y - gl.gY, d = sqrtf(dx * dx + dy * dy);
		if (d > glean_neck_hold)
		{
			float f = (d - glean_neck_hold) / d;
			gl.gX += dx * f; gl.gY += dy * f; gl.aX = gl.gX; gl.aY = gl.gY;
		}
		else
		{
			float kc = 1 - expf(-dt / std::max<float>(0.02f, glean_neck_hold_settle));
			gl.gX += (gl.aX - gl.gX) * kc; gl.gY += (gl.aY - gl.gY) * kc;
		}
		x = gl.gX; y = gl.gY;
	}
	float m = sqrtf(x * x + y * y), tY = 0, tP = 0;
	if (raw >= 0.95f && m > 0.001f && m < raw) { x *= raw / m; y *= raw / m; m = raw; }
	if (!gl.open && !gl.hold && m > dz)
	{
		float r = powf(std::clamp((m - dz) / (1 - dz), 0.f, 1.f), std::clamp<float>(glean_neck_curve, 1.f, 4.f)) / m;
		tY = x * r * glean_neck_reach_h;
		tP = glean_classic && !GyroLean_Looks ? 0 : y * r * glean_neck_reach_v;
	}
	float ad = 1 / (1 + 1 / (2 * (float)PI * dt));
	gl.sVy += ((tY - gl.fY) / dt - gl.sVy) * ad;
	gl.sVp += ((tP - gl.fP) / dt - gl.sVp) * ad;
	float cut = glean_neck_steady + glean_neck_resp * sqrtf(gl.sVy * gl.sVy + gl.sVp * gl.sVp);
	float k = 1 / (1 + 1 / (2 * (float)PI * std::max(0.01f, cut) * dt));
	gl.fY += (tY - gl.fY) * k;
	gl.fP += (tP - gl.fP) * k;
	float w = 4 / std::max<float>(0.02f, glean_neck_settle);
	int steps = std::max(1, (int)ceilf(dt / 0.004f));
	for (int i = 0; i < steps; i++)
	{
		float h = dt / steps;
		gl.hVy += (w * w * (gl.fY - gl.nY) - 2 * w * gl.hVy) * h;
		gl.hVp += (w * w * (gl.fP - gl.nP) - 2 * w * gl.hVp) * h;
		float v = sqrtf(gl.hVy * gl.hVy + gl.hVp * gl.hVp);
		if (v > glean_neck_speed) { gl.hVy *= glean_neck_speed / v; gl.hVp *= glean_neck_speed / v; }
		gl.nY += gl.hVy * h;
		gl.nP += gl.hVp * h;
	}
	if (tY == 0 && tP == 0 && fabsf(gl.nY) < 0.02f && fabsf(gl.nP) < 0.02f) gl.nY = gl.nP = 0;
}

//==========================================================================
// per frame
//==========================================================================
static int heldKeys[7][4];		// keys that hold each of our actions down
static void AddBinds();

// brings older settings up to date, once
void GyroLean_Setup()
{
	if (glean_setup >= 16) return;
	const int was = glean_setup;
	if (glean_setup > 0 && glean_setup < 8)
	{
		// from before the menu's slider worked: it was made for a gyro at 6 real world sensitivity, that is 2.00 now
		glean_mouse_yaw = 0.0736851f;
		glean_mouse_pitch = 0.041448f;
		m_sensitivity_x = m_sensitivity_y = 2.f;
	}
	if (glean_setup < 4)		// aiming with the gun in the middle is gone
	{
		for (int key = 0; key < NUM_KEYS; key++)
		{
			const char* now = Bindings.GetBind(key);
			if (now && !stricmp(now, "+glean_center")) Bindings.SetBind(key, "");
		}
	}
	if (glean_setup < 3)
	{
		AddBinds();
	}
	if (glean_setup < 2)
	{
		// configs from before these defaults: no crosshair, walking unless you choose to run
		crosshair = 0;
		cl_run = false;
	}
	if (glean_setup < 5)
	{
		// the minimap's keys, where Doom has flying and looking up and down
		static const struct { int key; const char *old, *cmd; } binds[] =
		{
			{ KEY_PGUP, "+moveup", "+glean_mapin" }, { KEY_PGDN, "+lookup", "+glean_mapout" },
			{ 0xc7, "land", "glean_minimap_zoom 1" }, { 0x32, "", "toggle glean_minimap" },
		};
		for (auto& b : binds)
		{
			const char* now = Bindings.GetBind(b.key);
			if (!now || !*now || !stricmp(now, b.old)) Bindings.SetBind(b.key, b.cmd);
		}
		glean_setup = 5;
	}
	if (glean_setup < 6)
	{
		// spending the arrows goes on the left bumper, free since aiming is gone
		const char* now = Bindings.GetBind(KEY_PAD_LSHOULDER);
		if (!now || !*now) Bindings.SetBind(KEY_PAD_LSHOULDER, "+user1");
		glean_setup = 6;
	}
	if (glean_setup < 7)
	{
		// alt fire: the left bumper, or the right mouse button that some layouts send for it
		for (int key : { (int)KEY_PAD_LSHOULDER, (int)KEY_MOUSE2 })
		{
			const char* now = Bindings.GetBind(key);
			if (!now || !*now || !stricmp(now, "+user1")) Bindings.SetBind(key, "+altattack");
		}
		glean_setup = 7;
	}
	if (glean_setup < 9)
	{
		// spending the arrows: left stick click, F on a keyboard
		for (int key : { (int)KEY_PAD_LTHUMB, 0x21 })
		{
			const char* now = Bindings.GetBind(key);
			if (!now || !*now || !stricmp(now, "toggle cl_run")) Bindings.SetBind(key, "+user1");
		}
		glean_setup = 9;
	}
	if (glean_setup < 10)
	{
		// the trail on the map
		for (int key : { 0x14, (int)KEY_PAD_Y })
		{
			const char* now = AutomapBindings.GetBind(key);
			if (!now || !*now) AutomapBindings.SetBind(key, "am_toggletrail");
		}
		glean_setup = 10;
	}
	if (glean_setup < 11)
	{
		// leaning without a controller, and the right stick turns you instead of only your head
		for (int key : { 0x2c, 0x2e })
		{
			const char* now = Bindings.GetBind(key);
			if (!now || !*now) Bindings.SetBind(key, key == 0x2c ? "+glean_leanleft" : "+glean_leanright");
		}
		glean_neck = false;
		glean_setup = 11;
	}
	if (glean_setup < 12)
	{
		// it was a slider, now there are three steps
		glean_speed_fov = glean_speed_fov < 0.25f ? 0.f : glean_speed_fov < 1.f ? 1.f : 2.f;
		glean_setup = 12;
	}
	if (glean_setup < 13)
	{
		glean_setup = 13;		// (that was looking up and down, and it is gone)
	}
	if (glean_setup < 14)
	{
		// melee: V, the second thumb button, a click on the right stick
		for (int key : { 0x2f, (int)KEY_MOUSE5, (int)KEY_PAD_RTHUMB })
		{
			const char* now = Bindings.GetBind(key);
			if (!now || !*now) Bindings.SetBind(key, "+user2");
		}
		glean_setup = 14;
	}
	if (glean_setup < 15)
	{
		// the wheel is on the right stick now, and a click on it is for the fists. What opened the wheel kicks
		glean_rstick = 2;
		const char* click = Bindings.GetBind(KEY_PAD_RTHUMB);
		if (!click || !*click || !stricmp(click, "+user2")) Bindings.SetBind(KEY_PAD_RTHUMB, "glean_fists");
		const char* q = Bindings.GetBind(0x10);
		if (was > 0 && q && !stricmp(q, "+glean_wheel")) Bindings.SetBind(0x10, "+user2");
		glean_setup = 15;
	}
	if (glean_setup < 16)
	{
		// only on and off now, and on is what used to be the dramatic one
		if (glean_speed_fov > 0) glean_speed_fov = 2;
		glean_setup = 16;
	}
}

// The machine has too much on its plate: the picture that is on the screen stays there, and the last bit of music with it.
// It hangs for real, only never for long. The picture of the moment in which it is asked for is the one that stays.
void S_GleanTape(double rate, double low, double gain, double pan, double wow);
void S_GleanStick(double at, double ms);
static struct { double rate = 1, low = 1, gain = 1, pan = 0, wow = 0; } tape;
static void Tape() { S_GleanTape(tape.rate, tape.low, tape.gain, tape.pan, tape.wow); }

static const int chugs[][2] = { { 140, 90 }, { 300, 70 }, { 440, 380 } };		// when, and for how long, milliseconds
static double chugBegan = -1;
static int chugNext = 0;

// it begins now
DEFINE_ACTION_FUNCTION(_DoomPlayer, ChugStart)
{
	chugBegan = I_msTimeF();
	chugNext = 0;
	for (auto& c : chugs) S_GleanStick(chugBegan + c[0], c[1]);		// what you hear is made a moment ahead
	return 0;
}

// which one is next, or -1; and milliseconds until then
DEFINE_ACTION_FUNCTION(_DoomPlayer, ChugStage)
{
	PARAM_PROLOGUE;
	if (numret > 0) ret[0].SetInt(chugBegan < 0 ? -1 : chugNext);
	if (numret > 1) ret[1].SetInt(chugBegan < 0 ? 0 : int(chugBegan + chugs[chugNext][0] - I_msTimeF()));
	return std::min(numret, 2);
}

static void Chug()
{
	if (chugBegan < 0) return;
	const double at = I_msTimeF() - chugBegan;
	if (gamestate != GS_LEVEL || paused || menuactive != MENU_Off || at > 9000) { chugBegan = -1; S_GleanStick(0, 0); return; }
	if (at < chugs[chugNext][0]) return;
	std::this_thread::sleep_for(std::chrono::milliseconds(int(std::clamp(chugs[chugNext][0] + chugs[chugNext][1] - at, 1., 1000.))));
	I_ResetFrameTime();		// nothing is caught up on
	if (++chugNext >= int(countof(chugs))) chugBegan = -1;
}

// the same level again, from the beginning, and this time the machine lets you do things. No melting: there is a dot, and it opens
extern int NoWipe;
static void FirstLevel(int which, const char* map)
{
	if (netgame) return;
	if (!P_CheckMapData(map)) { Printf("That one is a level of Doom, not of Doom II\n"); return; }
	if (auto cv = FindCVar("glean_tutorial", nullptr)) { UCVarValue v; v.Int = which; cv->ForceSet(v, CVAR_Int); }
	G_DeferedInitNew(map);
}

DEFINE_ACTION_FUNCTION(_DoomPlayer, SecondRun)
{
	PARAM_PROLOGUE;
	PARAM_INT(which);
	NoWipe = 35;
	const FString map = primaryLevel->MapName;
	FirstLevel(which, map.CompareNoCase("GLWH") ? map.GetChars() : "E1M1");
	return 0;
}

// through the hole, into the warehouse: no melting, no list of what you have shot
DEFINE_ACTION_FUNCTION(_DoomPlayer, LookFree)
{
	PARAM_PROLOGUE;
	PARAM_BOOL(on);
	GyroLean_Looks = on;
	return 0;
}

DEFINE_ACTION_FUNCTION(_DoomPlayer, HallGo)
{
	PARAM_PROLOGUE;
	PARAM_STRING(where);
	NoWipe = 35;
	primaryLevel->ChangeLevel(where.GetChars(), 0, CHANGELEVEL_NOINTERMISSION, -1);
	return 0;
}

// a door slams, wherever it was
DEFINE_ACTION_FUNCTION(_DoomPlayer, ShutDoor)
{
	PARAM_PROLOGUE;
	PARAM_POINTER_NOT_NULL(sec, sector_t);
	DDoor* door = sec->ceilingdata ? dyn_cast<DDoor>(sec->ceilingdata.Get()) : nullptr;
	if (!sec->ceilingdata && sec->CenterCeiling() - sec->CenterFloor() > 1)
	{
		door = sec->Level->CreateThinker<DDoor>(sec, DDoor::doorClose, 14., 0, 0, 0);
	}
	if (door)
	{
		door->m_Type = DDoor::doorClose;
		door->m_Direction = -1;
		door->m_Speed = 14;
		door->m_Kick = 0;
	}
	return 0;
}

// a switch does what it does without doing anything
DEFINE_ACTION_FUNCTION(_DoomPlayer, FlipSwitch)
{
	PARAM_PROLOGUE;
	PARAM_POINTER_NOT_NULL(line, line_t);
	if (line->sidedef[0]) P_ChangeSwitchTexture(line->sidedef[0], 0, line->special, nullptr);
	return 0;
}

// the level's song from its first note
DEFINE_ACTION_FUNCTION(_DoomPlayer, SongAgain)
{
	PARAM_PROLOGUE;
	const FString name = mus_playing.name;
	if (name.IsNotEmpty()) S_ChangeMusic(name.GetChars(), mus_playing.baseorder, mus_playing.loop, true);
	return 0;
}

void GyroLean_Frame()
{
	Chug();
	GyroLean_Setup();
	const double now = I_msTimeF();
	double dt = (now - gl.lastTime) / 1000;
	gl.lastTime = now;
	if (dt < 0 || dt > 0.25) dt = 0;		// level load or a hitch

	FPad pad = {};
	const bool have = glean_enabled && ReadPad(pad);
	gl.can = glean_enabled && Playing();
	AActor* mo = Me();
	if (paused || menuactive != MENU_Off || ConsoleState != c_up)
	{
		if (mo && mo->health > 0) { memset(heldKeys, 0, sizeof(heldKeys)); gl.keyDown = false; gl.moves = gl.mapZoom = gl.leanKeys = 0; gl.open = gl.centerOnly = false; gl.pointed = -1; return; }	// frozen as it is
	}
	if (!Playing()) { gl.moves = gl.mapZoom = gl.leanKeys = 0; memset(heldKeys, 0, sizeof(heldKeys)); }
	if (gl.mapZoom) glean_minimap_zoom = std::clamp(glean_minimap_zoom * expf(gl.mapZoom * 1.8f * (float)dt), 0.2f, 5.f);
	// a run lasts until you stop
	if (gl.run)
	{
		gl.runStop = gl.can && sqrtf(pad.lx * pad.lx + pad.ly * pad.ly) > 0.25f ? 0 : gl.runStop + (float)dt;
		if (gl.runStop > 0.15f) gl.run = false;
	}
	UpdateLean(mo, pad, (float)dt, gl.can);
	UpdateWheel(mo, pad, gl.can);
	WatchGun(mo);
	UpdateFlick(pad, (float)dt, gl.can && !automapactive);		// there it moves the map
	UpdateNeck(pad, (float)dt, gl.can && !automapactive);
}

static bool MyView(const FRenderViewpoint& vp)
{
	AActor* mo = Me();
	return mo && vp.camera == mo && !vp.showviewer;
}

void GyroLean_View(FRenderViewpoint& vp)
{
	if (!MyView(vp)) return;
	if (!gl.offset.isZero())
	{
		vp.Pos += gl.offset;
		vp.sector = vp.ViewLevel->PointInRenderSubsector(vp.Pos)->sector;
	}
	vp.Angles.Roll += DAngle::fromDeg(CameraLean(gl.lean) * glean_viewroll);
	vp.Angles.Yaw -= DAngle::fromDeg(gl.nY);
	vp.Angles.Pitch = DAngle::fromDeg(std::clamp(vp.Angles.Pitch.Normalized180().Degrees() - gl.nP, -89., 89.));
}

// the camera of this frame, for the picture filters
static struct { DVector3 pos, ahead, side, up; } cam;

bool GyroLean_Camera(const char* name, float* out)
{
	const DVector3* v = !strcmp(name, "camPos") ? &cam.pos : !strcmp(name, "camAhead") ? &cam.ahead : !strcmp(name, "camSide") ? &cam.side : !strcmp(name, "camUp") ? &cam.up : nullptr;
	if (!v) return false;
	out[0] = float(v->X); out[1] = float(v->Y); out[2] = float(v->Z);
	return true;
}

// where a point of the world is in the picture: x and y from -1 to 1, and how deep in it. (As the last picture was made)
DEFINE_ACTION_FUNCTION(_DoomPlayer, OnScreen)
{
	PARAM_PROLOGUE;
	PARAM_FLOAT(x);
	PARAM_FLOAT(y);
	PARAM_FLOAT(z);
	const double tall = primaryLevel ? primaryLevel->pixelstretch : 1.2;
	auto up = [&](DVector3 v) { v.Z *= tall; return v; };
	const DVector3 d = up(DVector3(x, y, z) - cam.pos), a = up(cam.ahead), s = up(cam.side), u = up(cam.up);
	const double deep = d | a;
	DVector3 on((d | s) < 0 ? -2 : 2, 0, deep);
	const double wide = s.LengthSquared(), high = u.LengthSquared();
	if (deep >= 1 && wide > 0 && high > 0) { on.X = (d | s) / wide / deep; on.Y = (d | u) / high / deep; }
	ACTION_RETURN_VEC3(on);
}

static void KeepCamera(const FRenderViewpoint& vp, const FViewWindow& vw)
{
	// Doom's pixels are taller than wide: the picture is made in a world that is stretched upwards
	const double tall = vp.ViewLevel ? vp.ViewLevel->pixelstretch : 1.2;
	const double yaw = vp.Angles.Yaw.Radians(), pitch = atan(tan(-vp.Angles.Pitch.Normalized180().Radians()) * tall), roll = vp.Angles.Roll.Radians();
	const DVector3 ahead(cos(pitch) * cos(yaw), cos(pitch) * sin(yaw), sin(pitch)), right(sin(yaw), -cos(yaw), 0), above(-sin(pitch) * cos(yaw), -sin(pitch) * sin(yaw), cos(pitch));
	DVector3 side = right * cos(roll) - above * sin(roll), up = above * cos(roll) + right * sin(roll);
	side *= vw.FocalTangent;
	up *= vw.FocalTangent * viewheight / std::max(1, viewwidth);
	cam.pos = vp.Pos;
	cam.ahead = ahead; cam.side = side; cam.up = up;
	cam.ahead.Z /= tall; cam.side.Z /= tall; cam.up.Z /= tall;
}

void GyroLean_AfterView(FRenderViewpoint& vp, const FViewWindow& vw)
{
	gl.focal = viewwidth * 0.5 / vw.FocalTangent;
	if (!MyView(vp)) return;
	KeepCamera(vp, vw);
	static const FName marine("DoomPlayer"), shine("hopShine");
	if (Me()->IsKindOf(marine)) if (AActor* l = Me()->PointerVar<AActor>(shine)) for (auto light : l->AttachedLights) light->Pos = vp.Pos + DVector3(vp.Angles.Yaw.Cos() * 34, vp.Angles.Yaw.Sin() * 34, -16);
	gl.aimX = gl.aimY = 0;
	gl.aimVisible = true;
	if (gl.nY == 0 && gl.nP == 0) return;
	// the gun's direction in the camera's axes
	const double camYaw = vp.Angles.Yaw.Radians(), camPitch = -vp.Angles.Pitch.Normalized180().Radians(), roll = vp.Angles.Roll.Radians();
	const double yaw = camYaw + gl.nY * PI / 180;
	const double pitch = -Me()->Angles.Pitch.Normalized180().Radians() + DAngle::fromBam(LocalViewPitch).Normalized180().Radians();
	DVector3 d(cos(pitch) * cos(yaw - camYaw), cos(pitch) * sin(yaw - camYaw), sin(pitch));
	const double f = d.X * cos(camPitch) + d.Z * sin(camPitch), u = -d.X * sin(camPitch) + d.Z * cos(camPitch), r = -d.Y;
	if (f < 0.02) { gl.aimVisible = false; gl.aimX = gl.nY > 0 ? -1e4 : 1e4; return; }
	const double px = viewwidth * 0.5 / vw.FocalTangent;
	const double x = r / f * px, y = -u / f * px;
	gl.aimX = x * cos(roll) + y * sin(roll);
	gl.aimY = -x * sin(roll) + y * cos(roll);
}

// 0 = no beam, up to 1 while it charges, 2 when it starts and near 3 when its time runs out
double GyroLean_BeamStage()
{
	static const FName marine("DoomPlayer"), beam("hopBeam"), ult("hopUlt");
	AActor* mo = Me();
	if (!mo || mo->health <= 0 || !mo->IsKindOf(marine)) return 0;
	const int t = mo->IntVar(beam), left = mo->IntVar(ult);
	if (t <= 18) return t / 18.;
	return left < 12 ? 3 - (left + 1) / 60. : 2 + std::min((t - 18) / 100., 0.5);
}

// the timed ult of the gun in your hands: tics left, and whether it is the plasma rifle's
static int UltLeft(bool* plasma = nullptr)
{
	static const FName marine("DoomPlayer"), ult("hopUlt"), gun("hopUltGun"), rifle("PlasmaRifle");
	AActor* mo = Me();
	if (!mo || mo->health <= 0 || !mo->IsKindOf(marine)) return 0;
	AActor* w = mo->PointerVar<AActor>(gun);
	if (!w || w != players[consoleplayer].ReadyWeapon) return 0;
	if (plasma) *plasma = w->IsKindOf(rifle);
	return mo->IntVar(ult);
}

// where on the screen the beam ends
void GyroLean_BeamEnd(double& x, double& y, double& reach)
{
	static const FName pitch("hopBeamPitch"), dist("hopBeamFar");
	x = viewwindowx + viewwidth / 2. + gl.aimX;
	y = viewwindowy + viewheight / 2. + gl.aimY;
	reach = 512;
	if (GyroLean_BeamStage() < 2) return;
	y += tan(Me()->FloatVar(pitch) * PI / 180) * gl.focal;
	reach = Me()->FloatVar(dist);
}

// where the gun is drawn
void GyroLean_GunOffset(double& x, double& y)
{
	const bool turned = gl.nY != 0 || gl.nP != 0;
	x = turned ? gl.aimX : 0;
	y = turned ? gl.aimY : 0;
}

bool GyroLean_AimOffset(double& x, double& y)
{
	x = gl.aimX;
	y = gl.aimY;
	return gl.aimVisible && !gl.open;
}

//==========================================================================
// input
//==========================================================================
// Our buttons are normal binds, so they can be changed and removed in the menu.
// Handled here instead of as commands because taps shorter than a tic must count.
static const char* const actionNames[] = { "+glean_wheel", "+jump", "+crouch", "+glean_mapin", "+glean_mapout", "+glean_leanleft", "+glean_leanright" };
enum { ACT_Wheel, ACT_Jump, ACT_Crouch, ACT_MapIn, ACT_MapOut, ACT_LeanLeft, ACT_LeanRight, NUM_ACTS };

static_assert(sizeof(heldKeys) / sizeof(heldKeys[0]) == NUM_ACTS);
static void NoCommand(FCommandLine&, int) {}
static FConsoleCommand cmdWheelDown("+glean_wheel", NoCommand), cmdWheelUp("-glean_wheel", NoCommand);

static FConsoleCommand cmdInDown("+glean_mapin", NoCommand), cmdInUp("-glean_mapin", NoCommand);
static FConsoleCommand cmdOutDown("+glean_mapout", NoCommand), cmdOutUp("-glean_mapout", NoCommand);

static FConsoleCommand cmdLeftDown("+glean_leanleft", NoCommand), cmdLeftUp("-glean_leanleft", NoCommand);
static FConsoleCommand cmdRightDown("+glean_leanright", NoCommand), cmdRightUp("-glean_leanright", NoCommand);

static bool Held(int action)
{
	for (int key : heldKeys[action]) if (key) return true;
	return false;
}

static void SetAction(int action, bool down)
{
	switch (action)
	{
	case ACT_Wheel: gl.keyDown = down; if (down) gl.pressed = true; break;
	case ACT_MapIn: gl.mapZoom = down; break;
	case ACT_MapOut: gl.mapZoom = -(int)down; break;
	case ACT_LeanLeft: gl.leanKeys = (gl.leanKeys & 2) | (int)down; break;
	case ACT_LeanRight: gl.leanKeys = (gl.leanKeys & 1) | (down ? 2 : 0); break;
	case ACT_Jump: gl.moves = down ? gl.moves | 1 : gl.moves & ~1; if (down) gl.movesHit |= 1; break;
	case ACT_Crouch: gl.moves = down ? gl.moves | 4 : gl.moves & ~4; if (down) gl.movesHit |= 4; break;
	}
}

// configs from before these were binds
static void AddBinds()
{
	static const struct { int key; const char* cmd; } binds[] =
	{
		{ 0x10, "+glean_wheel" },
		{ 0x39, "+jump" }, { KEY_PAD_X, "+jump" }, { 0x1D, "+crouch" }, { KEY_PAD_B, "+crouch" },
	};
	for (auto& b : binds)
	{
		const char* now = Bindings.GetBind(b.key);
		if (!now || (b.key == 0x39 && !stricmp(now, "+use"))) Bindings.SetBind(b.key, b.cmd);
	}
}

// What is not put back when you load a game: how often you have died in the warehouse, and what you know of it
CVAR(Int, glean_hall, 0, CVAR_ARCHIVE | CVAR_NOSET)
DEFINE_ACTION_FUNCTION(_DoomPlayer, Memory)
{
	PARAM_PROLOGUE;
	PARAM_INT(now);
	if (now >= 0) { UCVarValue v; v.Int = now; glean_hall->ForceSet(v, CVAR_Int); }
	ACTION_RETURN_INT(glean_hall);
}

extern FString (*PreferredSave)();
extern FString BackupSaveName;
// Everything that the console says goes into a file next to the game as well, line by line, so that it is all there however
// the game ends. The last few times are kept; one that has no "Closed." at its end didn't end by itself
extern FILE* Logfile;
static FString LogName(const char* called) { return progdir + called; }
void GyroLean_Log()
{
	if (Logfile) return;
	const FString name = LogName("Doom Zoom log.txt"), old = LogName("Doom Zoom log (older).txt");
	if (FILE* f = fopen(name.GetChars(), "rb"))
	{
		fseek(f, 0, SEEK_END);
		const long size = ftell(f);
		fclose(f);
		if (size > 600000)
		{
			remove(old.GetChars());
			rename(name.GetChars(), old.GetChars());
		}
	}
	Logfile = fopen(name.GetChars(), "a");
	if (Logfile) Printf(PRINT_LOG, "\n\n================ %s\n", myasctime());
}
void GyroLean_LogEnd(int how)
{
	if (Logfile) Printf(PRINT_LOG, "Closed. (%d)\n", how);
}

// What stands in the warehouse is a list in a file next to the game. The editor writes it, and looks whether somebody else has: that way
// two can work on the same room
static int64_t layoutSeen = 0;
static FString LayoutText(bool again)
{
	FString text;
	const FString name = LogName("Warehouse.txt");
	FILE* f = fopen(name.GetChars(), "rb");
	if (!f) return text;
	fseek(f, 0, SEEK_END);
	const long size = ftell(f);
	fseek(f, 0, SEEK_SET);
	if (size > 0 && size < 4000000)
	{
		std::vector<char> all(size);
		const size_t got = fread(all.data(), 1, size, f);
		// (not when it was written, but what is in it: a copy keeps its old date)
		int64_t mark = 1469598103934665603LL;
		for (size_t i = 0; i < got; i++) mark = int64_t((uint64_t(mark) ^ uint8_t(all[i])) * 1099511628211ULL);
		if (again || mark != layoutSeen) text = FString(all.data(), got);
		layoutSeen = mark;
	}
	fclose(f);
	return text;
}
DEFINE_ACTION_FUNCTION(_DoomPlayer, LayoutRead)
{
	PARAM_PROLOGUE;
	PARAM_BOOL(again);
	ACTION_RETURN_STRING(LayoutText(again));
}
DEFINE_ACTION_FUNCTION(_DoomPlayer, LayoutWrite)
{
	PARAM_PROLOGUE;
	PARAM_STRING(text);
	const FString name = LogName("Warehouse.txt"), was = LogName("Warehouse (before).txt"), fresh = LogName("Warehouse.new");
	FILE* f = fopen(fresh.GetChars(), "wb");
	bool ok = f && fwrite(text.GetChars(), 1, text.Len(), f) == text.Len();
	if (f && fclose(f)) ok = false;
	if (ok)
	{
		remove(was.GetChars());
		rename(name.GetChars(), was.GetChars());
		ok = !rename(fresh.GetChars(), name.GetChars());
		LayoutText(true);
	}
	ACTION_RETURN_BOOL(ok);
}

bool GyroLean_DeadInHall()
{
	static const FName marine("DoomPlayer"), scene("hopScene");
	AActor* mo = gamestate == GS_LEVEL ? Me() : nullptr;
	if (!mo || mo->health > 0 || !mo->IsKindOf(marine)) return false;
	const int at = mo->IntVar(scene);
	return at == 6 || at == 7 || at >= 10;
}
// and the list of saves begins on that one
static const bool preferred = (PreferredSave = [] { return GyroLean_DeadInHall() ? BackupSaveName : FString(); }, true);

static bool padUsed = false;
static int PadUsed() { return padUsed; }
DEFINE_ACTION_FUNCTION_NATIVE(_DoomPlayer, PadUsed, PadUsed) { PARAM_PROLOGUE; ACTION_RETURN_BOOL(padUsed); }

// two hands, two things: one walks, one shoots (gyrolean_cybertron.zs). While that runs, the mouse, the right stick and the arrow
// keys belong to it
static struct { int live; double mx, my; unsigned arrows; } twin;
static bool TwinEvent(const event_t* ev)
{
	static const int keys[4] = { 0xcb, 0xcd, 0xc8, 0xd0 };		// left, right, up, down
	if (ev->type == EV_KeyUp) for (int i = 0; i < 4; i++) if (ev->data1 == keys[i]) twin.arrows &= ~(1 << i);
	if (twin.live <= 0 || !Playing()) return false;
	if (ev->type == EV_Mouse)
	{
		twin.mx += ev->x;
		twin.my -= ev->y;
		return true;
	}
	if (ev->type == EV_KeyDown || ev->type == EV_KeyUp) for (int i = 0; i < 4; i++) if (ev->data1 == keys[i])
	{
		if (ev->type == EV_KeyDown) twin.arrows |= 1 << i;
		return ev->type == EV_KeyDown;
	}
	return false;
}

bool GyroLean_Event(event_t* ev)
{
	if (TwinEvent(ev)) return true;
	if (!glean_enabled) return false;
	if (ev->type == EV_KeyDown)
	{
		// who is playing: the pad, or the keys you walk with
		if (ev->data1 >= KEY_FIRSTJOYBUTTON) padUsed = true;
		else if (ev->data1 == 0x11 || ev->data1 == 0x1e || ev->data1 == 0x1f || ev->data1 == 0x20 || ev->data1 == 0x39) padUsed = false;
	}
	if (ev->type == EV_KeyUp && ev->data1)
	{
		for (int a = 0; a < NUM_ACTS; a++) for (int& key : heldKeys[a]) if (key == ev->data1)
		{
			key = 0;
			if (!Held(a)) SetAction(a, false);
			return true;
		}
	}
	if (ev->type == EV_KeyDown && ev->data1 > 0 && ev->data1 < NUM_KEYS && Playing())
	{
		const FString& bind = Bindings.GetBinding(ev->data1);
		for (int a = 0; a < NUM_ACTS; a++)
		{
			if (bind.CompareNoCase(actionNames[a]) || (a == ACT_Wheel && !glean_wheel) || ((a == ACT_Jump || a == ACT_Crouch) && !glean_slidehop) || ((a == ACT_MapIn || a == ACT_MapOut) && !glean_minimap)) continue;
			for (int& key : heldKeys[a]) if (!key || key == ev->data1) { key = ev->data1; break; }
			SetAction(a, true);
			return true;
		}
	}
	if (ev->type == EV_KeyDown && ev->data1 == KEY_PAD_LTHUMB && Playing() && !glean_slidehop)
	{
		gl.run = !gl.run;
		gl.runStop = 0;
		return true;
	}
	if (ev->type == EV_Mouse && Playing())
	{
		double x = ev->x / 2, y = ev->y / 2;		// already times the sensitivity
		if (glean_classic && fabs(m_sensitivity_y) > 0.01f) y *= fabs(m_sensitivity_x / m_sensitivity_y);		// there is only one
		const double weight = TurnWeight();
		x *= weight;
		y *= weight;
		// the controller turns its aim by the full lean, the camera rolls a little less: turn it back
		const double rot = (gl.lean - CameraLean(gl.lean) * glean_viewroll) * glean_ocr_aimfix * PI / 180;
		const double down = -y, rx = x * cos(rot) + down * sin(rot), ry = down * cos(rot) - x * sin(rot);
		static double restX = 0, restY = 0;
		const double unit = 4294967296. / 360;
		const double yaw = -rx * glean_mouse_yaw * unit + restX, pitch = glean_classic && !GyroLean_Looks ? 0 : -ry * glean_mouse_pitch * unit + restY;
		const int iy = (int)llround(yaw), ip = (int)llround(pitch);
		restX = yaw - iy;
		restY = pitch - ip;
		LocalKeyboardTurner = false;
		LocalViewAngle += iy;
		LocalViewPitch = (int)std::clamp<int64_t>((int64_t)LocalViewPitch + ip, INT_MIN / 2, INT_MAX / 2);
		return true;
	}
	return false;
}

#ifndef _WIN32
CCMD(glean_test_hp) { players[consoleplayer].health = players[consoleplayer].mo->health = atoi(argv[1]); }
CCMD(glean_test_dark) { for (auto& sec : players[consoleplayer].mo->Level->sectors) sec.SetLightLevel(atoi(argv[1])); }
// test robot: presses crouch and jump a given number of tics from the landing
static int botCrouch = -99, botJump = 0, botRelease = 0;
CCMD(glean_test_bot) { botCrouch = atoi(argv[1]); botJump = atoi(argv[2]); botRelease = atoi(argv[3]); }


static int botParry = 0;		// presses the ult that many tics before something hits
CCMD(glean_test_parry) { botParry = atoi(argv[1]); }
static uint32_t Parrier()
{
	AActor* mo = Me();
	auto it = mo->Level->GetThinkerIterator<AActor>();
	while (AActor* a = it.Next())
	{
		if (!(a->flags & MF_MISSILE) || a->target == mo) continue;
		const double fast = a->Vel.XY().Length(), left = (a->Distance2D(mo) - mo->radius - a->radius) / std::max(fast, 1.);
		if (left <= botParry) { botParry = 0; return BT_USER1; }
	}
	return 0;
}
static uint32_t Bot()
{
	AActor* mo = Me();
	static int ground = 0, sinceJump = 99, landIn = 99;
	const bool on = mo->Z() <= mo->floorz;
	ground = on ? ground + 1 : 0;
	sinceJump++;
	landIn = 0;
	if (!on) { double z = mo->Z() - mo->floorz, v = mo->Vel.Z; while (z > 0 && landIn < 60) { z += v; v -= mo->Gravity; landIn++; } }
	const int t = on ? ground - 1 : -landIn;		// tics from the landing
	uint32_t b = 0;
	if (t == botJump || (on && ground > std::max(30, botJump + 30))) { b |= BT_JUMP; if (sinceJump > 5) sinceJump = 0; }
	const bool rising = !on && mo->Vel.Z > 0 && botCrouch > -30;
	if (botCrouch <= -30 || (!rising && t >= -botCrouch * -1 && t < botJump + 1 - botRelease)) b |= BT_CROUCH;
	return b;
}
#endif

uint32_t GyroLean_Buttons()
{
#ifndef _WIN32
	Record();
	if (botParry > 0 && Me()) return Parrier();
	if (botCrouch != -99 && Me()) return Bot();
#endif
	const int m = Playing() ? gl.moves | gl.movesHit : 0;
	gl.movesHit = 0;
	return (m & 3 ? BT_JUMP : 0) | (m & 12 ? BT_CROUCH : 0);
}

bool GyroLean_Running()
{
	return gl.run && Playing();
}

void GyroLean_Move(int& forward, int& side, int speed)
{
	FPad pad;
	if (!Playing() || !ReadPad(pad)) return;
	const float mag = sqrtf(pad.lx * pad.lx + pad.ly * pad.ly), dead = std::clamp<float>(glean_stick_deadzone, 0.f, 0.9f);
	if (mag <= dead) return;
	padUsed = true;
	const float m = powf(std::clamp((mag - dead) / (1 - dead), 0.f, 1.f), std::clamp<float>(glean_stick_curve, 0.5f, 4.f));
	// Doom's own running speeds: 50 forward, 40 sideways (walking 25 and 24)
	forward += (int)lroundf(pad.ly / mag * m * (speed ? 0x32 : 0x19));
	side += (int)lroundf(pad.lx / mag * m * (speed ? 0x28 : 0x18));
}

//==========================================================================
// shooting and being shot at
//==========================================================================
static bool s_shifted = false;		// attacks call each other: only the outermost one moves the actor

void FGyroLeanShift::Begin(AActor* a, const DVector3& offset)
{
	s_shifted = true;
	actor = a;
	pos = a->Pos();
	sector = a->Sector;
	moved = pos + offset;
	a->SetXYZ(moved);
	a->Sector = a->Level->PointInSector(a->Pos().XY());
}

void FGyroLeanShift::End()
{
	if (actor)
	{
		if (actor->Pos() == moved)
		{
			actor->SetXYZ(pos);
			actor->Sector = sector;
		}
		s_shifted = false;
		actor = nullptr;
	}
}

FGyroLeanShift FGyroLeanShift::Shooter(AActor* shooter)
{
	FGyroLeanShift s;
	if (shooter && shooter == Me() && glean_enabled && !s_shifted)
	{
		// Doom shoots from a little below the eye. When you aim up and down yourself that has to be the eye.
		const double height = glean_classic ? shooter->player->viewz : shooter->Center() - shooter->Floorclip + shooter->AttackOffset();
		s.Begin(shooter, gl.offset + DVector3(0, 0, shooter->player->viewz - height));
	}
	return s;
}

// The body enemies see, aim at and hit stands right under the camera.
DVector2 GyroLean_Body(const AActor* actor)
{
	return actor && actor == Me() && glean_enabled && !s_shifted ? gl.offset.XY() : DVector2(0, 0);
}

FGyroLeanShift FGyroLeanShift::Target(AActor* attacker, AActor* target)
{
	FGyroLeanShift s;
	const DVector2 body = GyroLean_Body(target);
	if (attacker && attacker != target && !body.isZero()) s.Begin(target, DVector3(body, 0));
	return s;
}

double GyroLean_WideView(const AActor* camera)
{
	static double wide = 0, punch = 0, last = 0;
	static int spent = 0;
	const double now = I_msTimeF(), dt = std::clamp((now - last) / 1000, 0., 0.1);
	last = now;
	static const FName marine("DoomPlayer"), chain("hopChain"), held("hopHeld"), tic("hopSpentTic"), arrows("hopSpent");
	AActor* mo = Me();
	if (!mo || camera != mo || glean_speed_fov <= 0 || !mo->IsKindOf(marine)) return wide = punch = 0;
	if (paused || menuactive != MENU_Off) return wide + punch;
	// degrees for 0 to 6 arrows, and how far the sixth and spending them kick it open
	static const double standard[] = { 0, 2, 4, 6, 8, 10, 12 }, dramatic[] = { 0, 3, 6.5, 10.5, 15, 20.5, 27 };
	const bool more = glean_speed_fov > 1.5f;
	static int had = 0;
	const int has = mo->IntVar(chain);
	if (has >= 6 && had < 6) punch = std::max(punch, more ? 9. : 4.);		// the last arrow
	had = has;
	const double want = (more ? dramatic : standard)[std::clamp(mo->IntVar(held), 0, 6)];
	wide += (want - wide) * (1 - exp(-dt / (want > wide ? 0.12 : 0.35)));
	if (fabs(want - wide) < 0.02) wide = want;
	if (mo->IntVar(tic) != spent)
	{
		// spending them kicks the view open for a moment
		spent = mo->IntVar(tic);
		if (spent > 0 && mo->Level->maptime >= spent && mo->Level->maptime - spent < 5) punch = (more ? 2.6 : 1.5) * mo->IntVar(arrows);
	}
	punch *= exp(-dt / 0.15);
	if (punch < 0.02) punch = 0;
	// while the arrows go in the view closes in on what you are about to hit
	static const FName wind("hopWind"), of("hopWindOf");
	static double near_ = 0;
	const int n = mo->IntVar(of), w = mo->IntVar(wind);
	const double close = w > 0 && n > 0 ? (more ? 1.5 : 0.7) * n * std::min(1., w / (4. + 4 * n)) : 0;
	near_ += (close - near_) * (1 - exp(-dt / (close > near_ ? 0.08 : 0.03)));
	return wide + punch - near_;
}

// 0 - 1: how much the arrows heat the gun. All six set it on fire, and so does spending them.
int GyroLean_UltLeft() { return UltLeft(); }

double GyroLean_GunHeat(bool& spent)
{
	static const FName marine("DoomPlayer"), chain("hopChain"), fade("hopFadeOf"), glow("hopGlow"), tic("hopSpentTic");
	AActor* mo = Me();
	spent = false;
	if (!mo || mo->health <= 0 || players[consoleplayer].camera != mo || !mo->IsKindOf(marine)) return 0;
	const int since = mo->Level->maptime - mo->IntVar(tic), g = mo->IntVar(glow);
	static const FName ult("hopUlt");
	static const FName wind("hopWind"), of("hopWindOf");
	if (mo->IntVar(wind) > 0)
	{
		static const FName locked("hopLocked");
		return 0.1 + 0.9 * mo->IntVar(locked) / std::max(1, mo->IntVar(of));
	}
	if (const int left = UltLeft()) return left < 35 ? 0.4 + 0.017 * left : 1;
	if (mo->IntVar(ult) > 0) return 0.2;		// it burns for another gun
	if (g > 0 && mo->IntVar(tic) > 0)
	{
		spent = since >= 0 && since < 10;
		return std::max(0.45, g / 255.);
	}
	static const double heat[] = { 0, 0, 0, 0.12, 0.2, 0.3, 1 };
	const double h = heat[std::clamp(mo->IntVar(chain), 0, 6)];
	return mo->IntVar(fade) > 0 ? std::min(h, 0.3) : h;
}

// 0 = no music, 1 = notes, which the arcade can play itself, 2 = a recording
DEFINE_ACTION_FUNCTION(_DoomPlayer, LevelSong)
{
	PARAM_PROLOGUE;
	auto song = mus_playing.handle;
	ACTION_RETURN_INT(!song || !ZMusic_IsPlaying(song) || snd_musicvolume <= 0 ? 0 : ZMusic_IsMIDI(song) ? 1 : 2);
}

// Six arrows: the band plays faster. Called all the time, also in menus and between the levels.
int GyroLean_Note(int slot);

// Everything that sounds, and the music, 1 = as it is. The moment before the blast is silent; what comes after it is not
// loud either; and when you die in the arcade its power goes first.
// Twenty at once are not twenty times as loud: the more there is to hear around you, the quieter each of them gets. This
// is what keeps every arcade, and every tear, from turning into a wall of noise. 1 = nothing to do
static double Crowd(AActor* mo, double most)
{
	static double gain = 1, last = 0;
	const double now = I_msTimeF(), dt = std::clamp((now - last) / 1000, 0., 0.1);
	last = now;
	double power = 0;
	if (mo && soundEngine) for (FSoundChan* c = soundEngine->GetChannels(); c; c = c->NextChan)
	{
		if (c->ChanFlags & (CHANF_FORGETTABLE | CHANF_LOOP | CHANF_UI | CHANF_EVICTED)) continue;
		// what is left of it where you stand; Doom's sounds are gone at 1200 units
		double close_ = c->Volume;
		if (c->Source != nullptr && c->Source != mo && c->DistanceScale > 0) close_ *= std::clamp(1.1 - (((AActor*)c->Source)->Pos() - mo->Pos()).Length() * c->DistanceScale / 1100, 0., 1.);
		power += close_ * close_;
	}
	const double want = most <= 0 ? 1 : 1 / sqrt(std::max(1., power / most));
	gain += (want - gain) * (1 - exp(-dt / (want < gain ? 0.04 : 0.6)));		// down at once, up slowly
	return gain;
}

static void Mood(AActor* mo)
{
	static const FName wind("hopWind"), of("hopWindOf"), hang("hopHang"), hangOf("hopHangOf"), tube("hopTube");
	static const int last[] = { 5, 10, 14, 18, 22, 26 };
	double sound = 1, song = 1;
	if (mo)
	{
		const int w = mo->IntVar(wind), t = mo->IntVar(tube);
		if (w > 0 && w >= last[std::clamp(mo->IntVar(of), 1, 6) - 1] + 3) sound = song = 0;
		else if (const int h = mo->IntVar(hang))
		{
			const double left = std::clamp(h / double(std::max(1, mo->IntVar(hangOf))), 0., 1.), k = std::min(1., left * 1.6);
			sound = 1 - 0.35 * k;
			song = 1 - 0.9 * k;
		}
		if (t > 0)
		{
			song = std::clamp((46 - t) / 14., 0., 1.);
			sound = t < 46 ? 1 : 0.4;
		}
	}
	static const FName scene("hopScene"), arcade("hopArcade");
	const int at = mo ? mo->IntVar(scene) : 0;
	const bool tear = at == 6 || at == 7 || at == 9 || at == 11;		// a swarm, or time itself
	sound *= Crowd(mo, tear ? 1.3 : mo && mo->BoolVar(arcade) ? 2. : 0.);
	if (tear) song *= 0.8;
	if (GyroLean_Note(7)) song *= 0.25;
	static double was = 1;
	if (fabs(sound - was) > 0.004)
	{
		was = sound;
		if (GSnd) GSnd->SetSfxVolume(float(snd_sfxvolume * snd_mastervolume * sound));
	}
	if (fabs(song - GyroLean_Quiet) > 0.004)
	{
		GyroLean_Quiet = song;
		if (GSnd) GSnd->SetMusicVolume(std::clamp(float(snd_musicvolume * relative_volume * snd_mastervolume * song), 0.f, 1.f));
	}
}

void GyroLean_Music()
{
	static double speed = 1, last = 0;
	const double now = I_msTimeF(), dt = std::clamp((now - last) / 1000, 0., 0.1);
	last = now;
	static const FName marine("DoomPlayer"), chain("hopHeld"), fade("hopFadeOf");
	static const FName world("hopArcade"), ult("hopUlt"), wind("hopWind"), of("hopWindOf"), power("hopPower");
	AActor* mo = gamestate == GS_LEVEL ? Me() : nullptr;
	if (mo && !mo->IsKindOf(marine)) mo = nullptr;
	Mood(mo);
	static const FName taped("hopTaped");
	static bool wasTaped = false;
	if (mo && mo->BoolVar(taped))
	{
		// somebody else has the music
		static const FName rate("hopTapeRate"), low("hopTapeLow"), gain("hopTapeGain"), pan("hopTapePan"), wow("hopTapeWow"), chips("hopTapeChips"), tempo("hopTapeSpeed"), up("hopTapeUp");
		wasTaped = true;
		const bool notes = mus_playing.handle && ZMusic_IsMIDI(mus_playing.handle), theirs = mo->BoolVar(chips);
		tape = { mo->FloatVar(rate), mo->FloatVar(low), mo->FloatVar(gain), mo->FloatVar(pan), mo->FloatVar(wow) };
		if (theirs && !notes) tape.rate *= mo->FloatVar(tempo);			// a recording: slower is deeper
		Tape();
		ZMusic_SetArcade(theirs ? 1 : 0, theirs ? mo->FloatVar(up) : 0);
		if (const double want = theirs ? mo->FloatVar(tempo) : 1; speed != want) ZMusic_SetSpeed(speed = want);
		return;
	}
	if (wasTaped)
	{
		wasTaped = false;
		tape = {};
		Tape();
	}
	static const FName tube("hopTube");
	if (const int t = mo ? mo->IntVar(tube) : 0)
	{
		// the plug is pulled: it gets slower and deeper until nothing is left
		const double k = std::clamp(t / 44., 0., 1.);
		ZMusic_SetArcade(t < 50 ? 1 : 0, t < 50 ? -16 * k * k : 0);
		ZMusic_SetSpeed(speed = t < 50 ? std::max(0.3, 1.25 - 0.95 * k) : 1);
		return;
	}
	if (GyroLean_Note(6))
	{
		// a level that ended in the arcade
		ZMusic_SetArcade(1, 0);
		if (speed != 1.1) ZMusic_SetSpeed(speed = 1.1);
		return;
	}
	if (mo && mo->health <= 0) mo = nullptr;
	// the arcade plays the level's own song. What it hears now you hear in a moment, so it is told a little early
	static const int over[] = { 8, 14, 21, 27, 33, 40 };
	const bool comes = mo && glean_arcade_world && mo->IntVar(wind) > 0 && mo->IntVar(wind) >= over[std::clamp(mo->IntVar(of), 1, 6) - 1] - 6;
	const int left = mo ? mo->IntVar(ult) : 0;
	const bool arcade = comes || mo && mo->BoolVar(world) && (left <= 0 || left > 5);
	ZMusic_SetArcade(arcade ? 1 : 0, arcade && left > 0 && left < 40 ? 2 : 0);		// a tone up: it runs out
	const bool full = mo && glean_music_speed > 1 && mo->IntVar(chain) >= 6 && mo->IntVar(fade) <= 0;
	double want = full ? std::min<double>(glean_music_speed, 2) : 1;
	if (arcade && glean_music_speed > 1) want = std::max(want, 1.15 + 0.045 * std::clamp(mo->IntVar(power), 1, 6));
	if (speed == want) return;
	speed = want > speed ? std::min(want, speed + dt * 1.6) : std::max(want, speed - dt * 0.4);
	ZMusic_SetSpeed(speed);
}

PalEntry GyroLean_HueMix(double at);
bool GyroLean_Arcade();
double GyroLean_Sparks(PalEntry& c);
double GyroLean_Lively();
double GyroLean_Pace();

bool GyroLean_SolidSprites = false, GyroLean_HandMarked = false;

uint32_t GyroLean_GunGlow(const AActor* owner)
{
	static const FName glow("hopGlow"), marine("DoomPlayer");
	if (!owner || owner != Me() || !owner->IsKindOf(marine)) return 0;
	static const FName scene("hopScene"), hole("hopTear"), wide("openWide");
	static const FName arcade_("hopArcade"), since("hopArcadeTic");
	GyroLean_HandMarked = Me()->BoolVar(arcade_) || Me()->IntVar(since) > 0 && Me()->Level->maptime - Me()->IntVar(since) < 20;
	GyroLean_SolidSprites = Me()->IntVar(scene) != 0 || GyroLean_HandMarked;
	if (const_cast<AActor*>(owner)->IntVar(scene) == 4)
	{
		AActor* t = const_cast<AActor*>(owner)->PointerVar<AActor>(hole);
		const double lit = t ? std::clamp(1 - owner->Distance2D(t) / 420, 0., 1.) * std::min(1., t->FloatVar(wide)) : 0;
		if (lit <= 0.02) return 0;
		const PalEntry c = GyroLean_HueMix(fmod(owner->Level->maptime * 0.05 * (0.3 + 0.7 * GyroLean_Pace()), 6.));
		const double k = lit * lit * 0.34;
		return uint32_t(PalEntry(255, uint8_t(c.r * k), uint8_t(c.g * k), uint8_t(c.b * k)));
	}
	bool spent;
	const int now = owner->Level->maptime, flicker = int((now * 7 % 5 + now * 3 % 7) * 3 * GyroLean_Lively());
	int g = std::max(const_cast<AActor*>(owner)->IntVar(glow), int(GyroLean_GunHeat(spent) * (105 + flicker)));
	if (g <= 0) return 0;
	static const FName wind("hopWind");
	if (!GyroLean_Arcade() && const_cast<AActor*>(owner)->IntVar(glow) <= 60 && const_cast<AActor*>(owner)->IntVar(wind) <= 0)
	{
		// the steel only shows what the sparks on it throw
		PalEntry s = 0;
		g = int(GyroLean_Sparks(s) * (105 + flicker));
		return g <= 0 ? 0 : uint32_t(PalEntry(255, uint8_t(s.r * g / 1300), uint8_t(s.g * g / 1300), uint8_t(s.b * g / 1300)));
	}
	static const FName power("hopPower");
	const PalEntry c = GyroLean_HueMix(fmod(now * 0.12 * GyroLean_Pace(), std::max(1, const_cast<AActor*>(owner)->IntVar(power) - 1)));
	return uint32_t(PalEntry(255, uint8_t(c.r * g / 1700), uint8_t(c.g * g / 1700), uint8_t(c.b * g / 1700)));
}

// the arcade is on: 1 = you see it
bool GyroLean_Arcade()
{
	static const FName marine("DoomPlayer"), on("hopArcade");
	AActor* mo = gamestate == GS_LEVEL ? Me() : nullptr;
	return mo && mo->IsKindOf(marine) && mo->BoolVar(on);
}

// Our own lights work even where Doom's stay dark (r_dynlights 0): what the arrows' power gives off.
static bool OurLight(FDynamicLight* light)
{
	static const FName ours("GleanLight");
	AActor* of = light->target.Get();
	return of && of->IsKindOf(ours);
}

void GyroLean_TickLights(FLevelLocals* Level)
{
	for (auto light = Level->lights; light;)
	{
		auto next = light->next;
		if (OurLight(light)) light->Tick();
		light = next;
	}
}

bool GyroLean_HasLights(FLevelLocals* Level)
{
	for (auto light = Level->lights; light; light = light->next) if (OurLight(light)) return true;
	return false;
}

DEFINE_ACTION_FUNCTION(_DoomPlayer, LeanBody)
{
	PARAM_PROLOGUE;
	PARAM_OBJECT(actor, AActor);
	ACTION_RETURN_VEC2(GyroLean_Body(actor));
}

//==========================================================================
// Doom's floors hurt whoever stands on them when the level's clock ticks, so a hopper slipped through.
// For the player the clock starts with the first touch, runs on in the air, and what came due there
// waits for the landing. Safe ground stops it, but stepping on and off is never worse than staying.
//==========================================================================
static struct { FLevelLocals* level = nullptr; int due = 0, last = 0; bool in = false; } acid;

bool GyroLean_AcidClock(AActor* actor, int interval, bool& due)
{
	if (multiplayer || !glean_slidehop || !actor || actor != Me()) return false;
	const int now = actor->Level->maptime;
	if (acid.level != actor->Level || now < acid.last) { acid = {}; acid.level = actor->Level; acid.last = now - interval; }
	if (!acid.in) acid.due = max(now, acid.last + interval);
	acid.in = true;
	due = now >= acid.due;
	if (due)
	{
		acid.due = max(acid.due + interval, now + interval / 2);
		acid.last = now;
	}
	return true;
}

void GyroLean_SafeGround(const AActor* actor)
{
	if (acid.in && actor == Me()) acid.in = false;
}

bool GyroLean_Sight(AActor* t1, AActor* t2, int flags, int& result)
{
	const DVector2 body = GyroLean_Body(t2);
	if (!t1 || t1 == t2 || body.isZero()) return false;
	FGyroLeanShift s;
	s.Begin(t2, DVector3(body, 0));
	result = P_CheckSight(t1, t2, flags);
	return true;
}

//==========================================================================
// Crouching lowers your head and what enemies can hit, but doesn't let you into places
// or under crushers that Doom's own marine doesn't fit.
//==========================================================================
double GyroLean_Fit(const AActor* actor)
{
	return glean_classic && actor->player && actor->player->mo == actor && actor->health > 0 ? std::max(actor->Height, 56.) : actor->Height;
}

static bool Rising(sector_t* sec)
{
	DSectorEffect* moving = sec ? sec->ceilingdata.Get() : nullptr;
	DDoor* door = moving ? dyn_cast<DDoor>(moving) : nullptr;
	return door && door->m_Direction >= 0;
}

double GyroLean_Fit(const AActor* actor, const DVector2& at, const line_t* line)
{
	const double full = GyroLean_Fit(actor);
	if (full <= actor->Height || !glean_slidehop) return full;
	if (line) return Rising(line->frontsector) || Rising(line->backsector) ? actor->Height : full;
	FBoundingBox box(at.X, at.Y, actor->radius);
	FBlockLinesIterator it(actor->Level, box);
	while (line_t* ld = it.Next())
	{
		if ((Rising(ld->frontsector) || Rising(ld->backsector)) && inRange(box, ld) && BoxOnLineSide(box, ld) == -1) return actor->Height;
	}
	return full;
}

// In a jump you pull your head in: it hits the ceiling just above your eyes (41 of 56 units up) and not
// 15 units before that. What enemies can hit stays as it is.
double GyroLean_Head(const AActor* a)
{
	const bool tucked = glean_classic && glean_slidehop && a->player && a->player->mo == a && a->health > 0
		&& a->Z() > a->floorz && !(a->flags & MF_NOGRAVITY) && !(a->flags2 & MF2_ONMOBJ);
	return tucked ? a->Height * (45. / 56.) : a->Height;
}

FGyroLeanStand::FGyroLeanStand(AActor* a) : actor(a), height(a->Height)
{
	const double head = GyroLean_Head(a);
	a->Height = head < a->Height ? head : GyroLean_Fit(a);
}
FGyroLeanStand::~FGyroLeanStand() { actor->Height = height; }

//==========================================================================
// weapon wheel drawing, from Doom's own pictures
//==========================================================================
static FGameTexture* Pic(const char* name, ETextureType type)
{
	FTextureID id = TexMan.CheckForTexture(name, type);
	return id.isValid() ? TexMan.GetGameTexture(id) : nullptr;
}

static void DrawPic(FGameTexture* tex, double cx, double cy, double maxW, double maxH, int scale, uint32_t color, double alpha)
{
	if (!tex) return;
	double w = tex->GetDisplayWidth(), h = tex->GetDisplayHeight();
	while (scale > 1 && (w * scale > maxW || h * scale * 1.2 > maxH)) scale--;
	w *= scale;
	h *= scale * 1.2;		// Doom's pixels are taller than wide
	for (int shadow = 1; shadow >= 0; shadow--)
	{
		DrawTexture(twod, tex, cx - w / 2 + shadow * scale, cy - h / 2 + shadow * scale, DTA_DestWidthF, w, DTA_DestHeightF, h, DTA_TopOffsetF, 0., DTA_LeftOffsetF, 0.,
			DTA_Alpha, shadow ? alpha * 0.6 : alpha, DTA_FillColor, shadow ? 0 : ~0u, DTA_Color, shadow ? MAKEARGB(255, 255, 255, 255) : color, TAG_DONE);
	}
}

static void Wedge(FGameTexture* flat, double cx, double cy, double r0, double r1, double a0, double a1, int scale, PalEntry color)
{
	TArray<FVector4> v;
	const int n = std::max(1, int((a1 - a0) / 3));
	auto at = [&](double r, double a)
	{
		const double x = sin(a * PI / 180) * r, y = -cos(a * PI / 180) * r;
		return FVector4(float(cx + x), float(cy + y), float(x / (64. * scale)), float(y / (76.8 * scale)));
	};
	for (int i = 0; i < n; i++)
	{
		const double b0 = a0 + (a1 - a0) * i / n, b1 = a0 + (a1 - a0) * (i + 1) / n;
		const FVector4 p[4] = { at(r0, b0), at(r1, b0), at(r1, b1), at(r0, b1) };
		for (int k : { 0, 1, 2, 0, 2, 3 }) v.Push(p[k]);
	}
	twod->AddPoly(flat, v.Data(), v.Size(), nullptr, 0, NO_TRANSLATION, color, LegacyRenderStyles[STYLE_Translucent], nullptr);
}

static void Number(int n, double cx, double cy, int scale, double alpha)
{
	FString s;
	s.Format("%d", n);
	double w = 0;
	TArray<FGameTexture*> digits;
	for (size_t i = 0; i < s.Len(); i++)
	{
		FString name;
		name.Format("STTNUM%c", s[i]);
		if (auto t = Pic(name.GetChars(), ETextureType::MiscPatch)) { digits.Push(t); w += t->GetDisplayWidth() * scale; }
	}
	double x = cx - w / 2;
	for (auto t : digits)
	{
		const double tw = t->GetDisplayWidth() * scale;
		DrawPic(t, x + tw / 2, cy, 1e5, 1e5, scale, 0xffffffff, alpha);
		x += tw;
	}
}

bool GyroLean_SlimBar()
{
	return glean_slimbar && screenblocks == 10 && StatusBar && StatusBar->IsKindOf(FName("DoomStatusBar"));
}

void GyroLean_ArcadeWheel(double cx, double cy, double radius, int count, int pointed, int held, FGameTexture* const* icons, const bool* empty, const char* name, int ammo, double open, double wait);

void GyroLean_Draw2D()
{
	if (!gl.open || gl.count <= 0 || !Me() || automapactive) return;
	BuildWheel(Me());
	const double H = viewheight, W = viewwidth, cx = viewwindowx + W / 2, cy = viewwindowy + H / 2;
	const double t = (I_msTimeF() - gl.openTime) / 200;
	const double e = t >= 1 ? 1 : 1 - pow(1 - std::clamp(t, 0., 1.), 3), items = std::clamp((t - 0.4) / 0.6, 0., 1.);
	const double R = twod->GetHeight() * std::clamp<double>(glean_wheel_size, 0.1, 0.46) * (0.94 + 0.06 * e), r = R * 0.42, step = 360. / gl.count, spin = (e - 1) * 20;
	const int scale = std::max(1, int(twod->GetHeight() / 360));
	FGameTexture* flat = Pic("FLAT20", ETextureType::Flat);		// Doom's grey metal
	if (!flat) flat = Pic("FLOOR4_8", ETextureType::Flat);
	const int fade = int(255 * std::clamp(t * 4, 0., 1.));
	auto& pl = players[consoleplayer];

	if (GyroLean_Arcade())
	{
		// while an ult runs it is one of the arcade's own
		static const struct { const char* cls; const char* name; } names[] = { { "Pistol", "PISTOL" }, { "Shotgun", "SHOTGUN" }, { "SuperShotgun", "SUPER" }, { "Chaingun", "CHAINGUN" }, { "RocketLauncher", "ROCKET" },
			{ "PlasmaRifle", "PLASMA" }, { "BFG9000", "BFG" }, { "Chainsaw", "CHAINSAW" }, { "ID24Incinerator", "FIRE" }, { "ID24CalamityBlade", "BLADE" } };
		TArray<FGameTexture*> icons(gl.count, true);
		TArray<bool> dry(gl.count, true);
		int held = -1, left = -1;
		const char* name = "FIST";
		for (int i = 0; i < gl.count; i++)
		{
			AActor* item = gl.slots[i];
			AActor* a = item->PointerVar<AActor>(NAME_Ammo1);
			icons[i] = nullptr;
			dry[i] = a && a->IntVar(NAME_Amount) <= 0;
			if (item == pl.ReadyWeapon) held = i;
			for (auto& ic : wheelIcons) if (item->GetClass()->TypeName == FName(ic.cls)) icons[i] = Pic(ic.icon, ETextureType::Sprite);
			if (i != gl.pointed) continue;
			name = "";
			for (auto& k : names) if (item->GetClass()->TypeName == FName(k.cls)) name = k.name;
			if (a) left = a->IntVar(NAME_Amount);
		}
		GyroLean_ArcadeWheel(cx, cy, R, gl.count, gl.pointed, held, icons.Data(), dry.Data(), name, left, e, t);
		return;
	}

	for (int i = 0; i < gl.count; i++)
	{
		AActor* item = gl.slots[i];
		const bool on = i == gl.pointed, held = item == pl.ReadyWeapon;
		AActor* ammo = item->PointerVar<AActor>(NAME_Ammo1);
		const bool empty = ammo && ammo->IntVar(NAME_Amount) <= 0;
		const double mid = i * step + spin, a0 = mid - step / 2 + 1.6, a1 = a0 + (step - 3.2) * e;
		Wedge(flat, cx, cy, r, R, a0, a1, scale, on ? PalEntry(fade * 235 / 255, 255, 235, 215) : PalEntry(fade * 190 / 255, 95, 95, 95));
		// bevelled rims like the status bar: light outside, dark inside
		const PalEntry rim = on ? PalEntry(fade, 235, 30, 20) : held ? PalEntry(fade, 215, 215, 215) : PalEntry(fade, 130, 130, 130);
		Wedge(flat, cx, cy, R, R + (on ? 5 : 3) * scale, a0, a1, scale, rim);
		Wedge(flat, cx, cy, r - 2 * scale, r, a0, a1, scale, PalEntry(fade, 40, 40, 40));
		if (items > 0)
		{
			const double m = (R + r) / 2 , x = cx + sin(mid * PI / 180) * m, y = cy - cos(mid * PI / 180) * m;
			for (auto& ic : wheelIcons)
			{
				if (item->GetClass()->TypeName == FName(ic.cls))
				{
					const int s = scale * 3 / 2 + (on ? 1 : 0);
					DrawPic(Pic(ic.icon, ETextureType::Sprite), x, y, (R - r) * 0.92, (R - r) * 0.8, s, empty ? 0xffff5040 : on || held ? 0xffffffff : 0xffc8c8c8, items);
				}
			}
		}
	}

	// middle: ammo of the weapon you point at, or the fist (what a tap takes out)
	Wedge(flat, cx, cy, 0, r - 6 * scale, 0, 360, scale, PalEntry(fade * 210 / 255, 80, 80, 80));
	Wedge(flat, cx, cy, r - 6 * scale, r - 4 * scale, 0, 360, scale, PalEntry(fade, 150, 150, 150));
	AActor* ammo = gl.pointed >= 0 && gl.pointed < gl.count ? gl.slots[gl.pointed]->PointerVar<AActor>(NAME_Ammo1) : nullptr;
	if (ammo) Number(ammo->IntVar(NAME_Amount), cx, cy, scale + 1, items);
	else DrawPic(Pic(gl.pointed >= 0 ? "CSAWA0" : "PUNGC0", ETextureType::Sprite), cx, cy, r * 1.3, r * 1.1, scale + 1, 0xffffffff, items);
}

//==========================================================================
// the levels and the monsters keep up with you
//==========================================================================
static bool kicks = false;
bool GyroLean_KickedDoor(line_t* line, AActor*& shooter, int side)
{
	if (!kicks || !glean_slidehop || !line->special || side != 0 || !line->backsector || !(line->activation & (SPAC_Use | SPAC_UseThrough))) return false;
	if (line->flags & ML_SECRET) return false;		// looks like a wall on the map: that is for you to find
	AActor* who = shooter;
	if (who && !who->player && (who->flags & MF_MISSILE)) who = who->target;
	if (!who || !who->player || who->health <= 0) return false;
	int lock = 0;
	switch (line->special)
	{
	case Door_Open: case Door_Raise: break;
	case Door_LockedRaise: lock = line->args[3]; break;
	case Generic_Door: lock = line->args[4]; break;
	default: return false;
	}
	if (line->args[0] != 0) return false;		// opens something somewhere else
	sector_t* door = line->backsector;
	if (door->ceilingdata)
	{
		// opening or open already, or on its way down: then it goes up again
		DDoor* moving = dyn_cast<DDoor>(door->ceilingdata.Get());
		if (!moving || moving->m_Direction != -1 || moving->m_Type != DDoor::doorRaise) return false;
	}
	else if (door->CenterCeiling() - door->CenterFloor() > 8) return false;
	if ((lock && !P_CheckKeys(who, lock, false, true)) || (line->locknumber > 0 && !P_CheckKeys(who, line->locknumber, false, true))) return false;
	shooter = who;
	return true;
}

// A kick opens what you can open by hand; one that is already on its way up only gets there sooner.
DEFINE_ACTION_FUNCTION(_DoomPlayer, KickDoor)
{
	PARAM_PROLOGUE;
	PARAM_OBJECT(who, AActor);
	PARAM_POINTER(line, line_t);
	PARAM_INT(side);
	PARAM_FLOAT(room);
	PARAM_INT(within);
	if (!who || !line || !line->backsector) ACTION_RETURN_BOOL(false);
	sector_t* sec = side == 0 ? line->backsector : line->frontsector;
	auto rising = [&]() { DDoor* d = sec->ceilingdata ? dyn_cast<DDoor>(sec->ceilingdata.Get()) : nullptr; return d && d->m_Direction == 1 ? d : nullptr; };
	DDoor* door = rising();
	if (!door)
	{
		AActor* shooter = who;
		kicks = true;			// a shot doesn't
		const bool opens = GyroLean_KickedDoor(line, shooter, side);
		if (opens) P_ActivateLine(line, who, side, SPAC_Impact);
		kicks = false;
		if (!opens) ACTION_RETURN_BOOL(false);
		door = rising();
	}
	if (!door) ACTION_RETURN_BOOL(false);
	const double open = sec->CenterCeiling() - sec->CenterFloor();
	if (open >= room) ACTION_RETURN_BOOL(false);
	door->m_KickTo = room;
	door->m_Kick = (room - open) / std::max(within, 1);
	if (within <= 1) door->Tick();		// no time: you are there in this very moment
	ACTION_RETURN_BOOL(true);
}

static double Arrows(AActor* actor)
{
	static const FName marine("DoomPlayer"), held("hopHeld");
	return glean_slidehop && actor && actor->player && actor->health > 0 && actor->IsKindOf(marine) ? clamp(actor->IntVar(held), 0, 6) : 0;
}

void GyroLean_Lead(AActor* source, AActor* dest, AActor* missile)
{
	if (source->player || (missile->flags2 & MF2_SEEKERMISSILE)) return;
	const double arrows = Arrows(dest) / 6;
	double speed = missile->Vel.Length();
	if (arrows <= 0 || speed < 1) return;
	// the slow ones could never catch you
	if (speed < 20)		// up to what they do on Nightmare
	{
		missile->Vel *= (speed + (20 - speed) * arrows) / speed;
		speed = missile->Vel.Length();
	}
	static FRandom random("GyroLeanLead");
	const double lead = arrows * (0.7 + 0.35 * random() / 255.);		// not always right: some land where you turn back to
	const DVector2 to = missile->Vec2To(dest), run = dest->Vel.XY() * lead;
	// when does it meet someone who runs like that
	const double a = run.LengthSquared() - speed * speed, b = 2 * (to | run), c = to.LengthSquared();
	double t = to.Length() / speed;
	if (fabs(a) > 0.01)
	{
		const double d = b * b - 4 * a * c;
		if (d >= 0)
		{
			const double t1 = (-b - sqrt(d)) / (2 * a), t2 = (-b + sqrt(d)) / (2 * a);
			const double first = std::min(t1, t2), second = std::max(t1, t2);
			if (first > 0) t = first; else if (second > 0) t = second;
		}
	}
	const DVector2 there = to + run * std::min(t, 45.);
	if (there.LengthSquared() < 1) return;
	missile->Vel = DVector3(there.Resized(missile->Vel.XY().Length()), missile->Vel.Z);
}

DAngle GyroLean_Scatter(AActor* shooter, DAngle angle)
{
	AActor* at = shooter->player ? nullptr : shooter->target.Get();
	static const FName marine("DoomPlayer");
	if (!glean_slidehop || !at || !at->player || !at->IsKindOf(marine)) return angle;
	const double off = deltaangle(shooter->Angles.Yaw, angle).Degrees();
	if (fabs(off) > 30) return angle;
	const double walk = 25. / 3, speed = at->Vel.XY().Length() / walk;		// as in HOP_NOW
	return shooter->Angles.Yaw + DAngle::fromDeg(off * (1 + std::clamp((speed - 0.6) / std::max(0.1, glean_move_six - 0.6), 0., 1.)));
}

// for the game selection, before there is a game
bool GyroLean_PadButtons(unsigned& buttons, float& up)
{
	FPad pad = {};
	if (!ReadPad(pad)) return false;
	buttons = padButtons;
	up = pad.ly;
	return true;
}

// CONFRONT was painted in this frame (gyrolean_confront.zs)
bool GyroLean_CanvasGame = false;
const char* GyroLean_CanvasName = "GNCONFR";
DEFINE_ACTION_FUNCTION(_DoomPlayer, CanvasGame)
{
	PARAM_PROLOGUE;
	PARAM_INT(which);
	GyroLean_CanvasGame = true;
	GyroLean_CanvasName = which ? "GNCYBER" : "GNCONFR";
	return 0;
}

// once a tic: the right stick (-1 to 1, down is more), how far the mouse has moved since, and which arrow keys are down
DEFINE_ACTION_FUNCTION(_DoomPlayer, TwinHands)
{
	PARAM_PROLOGUE;
	FPad pad = {};
	const bool have = ReadPad(pad);
	twin.live = 1;
	const double mx = twin.mx, my = twin.my;
	twin.mx = twin.my = 0;
	if (numret > 0) ret[0].SetFloat(have ? pad.rx : 0);
	if (numret > 1) ret[1].SetFloat(have ? -pad.ry : 0);
	if (numret > 2) ret[2].SetFloat(mx);
	if (numret > 3) ret[3].SetFloat(my);
	if (numret > 4) ret[4].SetInt(twin.arrows);
	return min(numret, 5);
}
// it is over
DEFINE_ACTION_FUNCTION(_DoomPlayer, TwinOver)
{
	PARAM_PROLOGUE;
	twin.live = 0;
	twin.arrows = 0;
	return 0;
}
// what the mouse has done since the last tic: for the crosshair, that is drawn more often than that
DEFINE_ACTION_FUNCTION(_DoomPlayer, TwinPeek)
{
	PARAM_PROLOGUE;
	if (numret > 0) ret[0].SetFloat(twin.mx);
	if (numret > 1) ret[1].SetFloat(twin.my);
	return min(numret, 2);
}
#ifndef _WIN32
CCMD(glean_test_twin) { twin.mx += atof(argv[1]); twin.my += atof(argv[2]); twin.arrows = argv.argc() > 3 ? atoi(argv[3]) : 0; }
#endif
