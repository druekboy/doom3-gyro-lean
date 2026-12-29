#pragma once
// Doom Zoom's full screen game selection, drawn from the games' own art

#include <zwidget/core/widget.h>
#include "tarray.h"
#include "zstring.h"

struct FStartupSelectionInfo;

struct FGameArt
{
	FString Name;
	TArray<FString> Files;	// where its logo and title picture may be
	FString Base;			// the game it runs on: font, colors, sounds
};
extern TArray<FGameArt> GyroLean_Games;		// same order as the list to choose from

void GameScreen_Raise();	// the game's window just came up, still black
void GameScreen_Done();		// the game is on the screen, or an error has to be
bool GameScreen_Pick(FStartupSelectionInfo& info, bool& picked);		// false: there is no art to draw it with
