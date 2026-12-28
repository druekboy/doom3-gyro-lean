/*
** playgamepage.cpp
**
**
**
**---------------------------------------------------------------------------
**
** Copyright 2024 Magnus Norddahl
** Copyright 2025 GZDoom Maintainers and Contributors
** Copyright 2025-2026 UZDoom Maintainers and Contributors
**
** SPDX-License-Identifier: GPL-3.0-or-later
**
**---------------------------------------------------------------------------
**
*/

#include <zwidget/widgets/checkboxlabel/checkboxlabel.h>
#include <zwidget/widgets/lineedit/lineedit.h>
#include <zwidget/widgets/listview/listview.h>
#include <zwidget/widgets/textlabel/textlabel.h>

#include "gstrings.h"
#include "i_interface.h"
#include "launcherwindow.h"
#include "playgamepage.h"
#include "version.h"

PlayGamePage::PlayGamePage(LauncherWindow* launcher, const FStartupSelectionInfo& info) : Widget(nullptr), Launcher(launcher)
{
	VersionLabel = new TextLabel(this);
	SelectLabel = new TextLabel(this);
	GamesList = new ListView(this);

	for (const auto& wad : *info.Wads)
	{
		GamesList->AddItem(wad.Name.GetChars());
	}

	if (info.DefaultIWAD >= 0 && info.DefaultIWAD < info.Wads->SSize())
	{
		GamesList->SetSelectedItem(info.DefaultIWAD);
	}

	GamesList->OnActivated = [this]() { OnGamesListActivated(); };
}

void PlayGamePage::SetValues(FStartupSelectionInfo& info) const
{
	info.DefaultIWAD = GamesList->GetSelectedItem();
	info.DefaultArgs = Added.c_str();		// mods dropped on the window, for this time
	info.bSaveArgs = false;
}

void PlayGamePage::UpdateLanguage()
{
	SelectLabel->SetText("Which one do you want to play?");
	VersionLabel->SetText("Doom Zoom is built on UZDoom. DOOM and DOOM II are by id Software.");
}

void PlayGamePage::OnGamesListActivated()
{
	Launcher->Start();
}

void PlayGamePage::OnSetFocus()
{
	GamesList->SetFocus();
}

bool PlayGamePage::OnFileDrop(std::string path)
{
	auto text = Added;
	if (!text.empty()) text += " ";

	std::string arg;
	auto ext = path.substr(path.length() - 4u);
	if (!stricmp(ext.c_str(), ".deh"))
		arg = "-deh";
	else if (!stricmp(ext.c_str(), ".bex"))
		arg = "-bex";
	else
		arg = "-file";

	text += arg;
	text += " \"";
	text += path;
	text += "\"";
	Added = text;
	SelectLabel->SetText("Added " + path.substr(path.find_last_of("/\\") + 1));
	return true;
}

void PlayGamePage::OnGeometryChanged()
{
	double y = 14.0;
	SelectLabel->SetFrameGeometry(0.0, y, GetWidth(), SelectLabel->GetPreferredHeight());
	y += SelectLabel->GetPreferredHeight() + 8.0;
	const double foot = GetHeight() - VersionLabel->GetPreferredHeight();
	VersionLabel->SetFrameGeometry(0.0, foot, GetWidth(), VersionLabel->GetPreferredHeight());
	GamesList->SetFrameGeometry(0.0, y, GetWidth(), std::max(foot - 12.0 - y, 0.0));

	Launcher->UpdatePlayButton();

	GamesList->ScrollToItem(GamesList->GetSelectedItem());
}
