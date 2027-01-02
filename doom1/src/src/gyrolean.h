// Gyro Lean controls for classic Doom: trigger lean, right stick neck, weapon wheel, 1:1 gyro aim.
#pragma once
#include "vectors.h"
class AActor;
struct sector_t;
struct event_t;
struct FRenderViewpoint;
struct FViewWindow;

void GyroLean_Frame();										// once per drawn frame, before the view
double GyroLean_WideView(const AActor* camera);				// degrees that the arrows add to the field of view
void GyroLean_View(FRenderViewpoint& vp);					// moves the camera: lean and neck
void GyroLean_AfterView(FRenderViewpoint& vp, const FViewWindow& vw);	// where the gun aims on the screen
bool GyroLean_Event(event_t* ev);							// true = event used up
uint32_t GyroLean_Buttons();									// jump and slide
bool GyroLean_Running();									// run toggled with the left stick click
void GyroLean_Move(int& forward, int& side, int speed);		// left stick
void GyroLean_Draw2D();										// weapon wheel
void GyroLean_AddTextures();									// the carved status bar
bool GyroLean_SlimBar();										// the carved status bar is on, the view goes behind it
void GyroLean_GunOffset(double& x, double& y);
bool GyroLean_AimOffset(double& x, double& y);				// pixels from the middle of the view
void GyroLean_GunShape(class FGameTexture* tex, const FVector2* corners, float u1, float v1, float u2, float v2);	// where the gun was drawn
void GyroLean_LegShape(class FGameTexture* tex, const FVector2* corners, float u1, float v1, float u2, float v2);	// ... and the legs
void GyroLean_GunFire();										// its flames, once per frame before the status bar
double GyroLean_GunHeat(bool& spent);
AActor* GyroLean_Torch();									// the pistol's light, that works with dynamic lights off too
void GyroLean_Setup();
double GyroLean_BeamStage();
struct PalEntry;
PalEntry GyroLean_HueMix(double at);									// the arrows' colours, one into the next
extern bool GyroLean_HandMarked;									// the arcade is on: what you hold is drawn 253 of 255, so that arcade.fp knows it
extern bool GyroLean_SolidSprites;								// a tear is open: whoever stands before it has to be in the depth buffer
void GyroLean_Log();											// what happened, in "Doom Zoom log.txt" next to the game
void GyroLean_LogEnd(int how);
bool GyroLean_DeadInHall();										// dead in the warehouse: a quick load takes the save from its door
bool GyroLean_Arcade();											// the world is one right now
void GyroLean_TickLights(struct FLevelLocals* Level);				// ours, when Doom's are off
bool GyroLean_HasLights(struct FLevelLocals* Level);
void GyroLean_BeamEnd(double& x, double& y, double& reach);
void GyroLean_Beam();											// the plasma rifle's, over the view and under the status bar
void GyroLean_Music();
void GyroLean_TitleGlitch(class FGameTexture* tex);
extern double GyroLean_Quiet;		// what is left of the music
uint32_t GyroLean_GunGlow(const AActor* owner);					// colour a charged gun glows in, 0 = none
double GyroLean_GunRoll();									// degrees, relative to the camera
bool GyroLean_Active();										// controller handled by this code
DVector2 GyroLean_Body(const AActor* actor);					// how far the player's body is over while leaning
bool GyroLean_AcidClock(AActor* actor, int interval, bool& due);		// acid keeps its own time for the player
void GyroLean_SafeGround(const AActor* actor);
bool GyroLean_Sight(AActor* t1, AActor* t2, int flags, int& result);

struct line_t;
bool GyroLean_MapPan(double& x, double& y);						// the right stick on the open map, -1 to 1
double GyroLean_Fit(const AActor* actor);						// room an actor needs to pass
double GyroLean_Fit(const AActor* actor, const DVector2& at, const line_t* line = nullptr);		// there: a slide fits under a rising door
double GyroLean_Head(const AActor* actor);						// where its head meets the ceiling
struct FGyroLeanStand { AActor* actor; double height; FGyroLeanStand(AActor* a); ~FGyroLeanStand(); };

// Moves an actor to where it leans for the length of a scope.
struct FGyroLeanShift
{
	AActor* actor = nullptr;
	DVector3 pos, moved;
	sector_t* sector = nullptr;

	static FGyroLeanShift Shooter(AActor* shooter);						// the player's shots come from the lean
	static FGyroLeanShift Target(AActor* attacker, AActor* target);		// attacks go for the part that shows
	FGyroLeanShift() = default;
	FGyroLeanShift(const FGyroLeanShift&) = delete;
	FGyroLeanShift(FGyroLeanShift&& o) noexcept : actor(o.actor), pos(o.pos), moved(o.moved), sector(o.sector) { o.actor = nullptr; }
	~FGyroLeanShift() { End(); }
	void Begin(AActor* a, const DVector3& offset);
	void End();
};
void GyroLean_MakeHands();		// the fists, with longer arms
struct line_t;
bool GyroLean_KickedDoor(line_t* line, AActor*& shooter, int side);			// a door you can open by hand also opens to your boot
void GyroLean_Lead(AActor* source, AActor* dest, AActor* missile);		// fireballs aim ahead of a player with arrows
DAngle GyroLean_Scatter(AActor* shooter, DAngle angle);					// bullets miss a fast player more often
