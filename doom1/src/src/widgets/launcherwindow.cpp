/*
** launcherwindow.cpp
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

#include <zwidget/core/resourcedata.h>
#include <zwidget/widgets/tabwidget/tabwidget.h>
#include <zwidget/window/window.h>

#include "aboutpage.h"
#include "gstrings.h"
#include "i_interface.h"
#include "launcherbanner.h"
#include "launcherbuttonbar.h"
#include "launcherwindow.h"
#include "gamescreen.h"
#include "networkpage.h"
#include "playgamepage.h"
#include "releasepage.h"
#include "settingspage.h"
#include "version.h"
#include "themedata.h"

#ifdef HAS_UPDATER
#include "updatebuttonbar.h"
#include "curl_loader.h"
#endif

bool LauncherWindow::ExecModal(FStartupSelectionInfo& info)
{
#ifdef HAS_UPDATER
	LoadCurl();
#endif

	bool picked = false;
	if (GameScreen_Pick(info, picked)) return picked;

	auto launcher = std::make_unique<LauncherWindow>(info, WindowParams{
		.size = {
			560,
			500,
		},
		.resizable = true,
		.minSize = { 500, 420 },
		.centered = true,
	});

	launcher->Show();

	DisplayWindow::RunLoop();

	return launcher->ExecResult;
}

LauncherWindow::LauncherWindow(FStartupSelectionInfo& info, struct WindowParams params) : Widget(nullptr, WidgetType::Window, RenderAPI::Unspecified, params), Info(&info)
{
	SetWindowTitle(GAMENAME);
	this->SetStyleColor("background-color", Theme::getHeader(COLOR_BACKGROUND));

	Banner = new LauncherBanner(this, info.prideColors, info.prideMix);
	Buttonbar = new LauncherButtonbar(this);
	Buttonbar->SetStyleColor("background-color", Theme::getMain(COLOR_BACKGROUND));
	PlayGame = new PlayGamePage(this, info);
	PlayGame->SetParent(this);
	PlayGame->SetStyleColor("background-color", Theme::getHeader(COLOR_BACKGROUND));

	UpdateLanguage();

	PlayGame->SetFocus();

#ifdef HAS_UPDATER
	if(IsCurlLoaded())
	{
		UpdateBar->CheckForUpdate();
	}
#endif
}

void LauncherWindow::Notify(Widget* source, const WidgetEvent type)
{
#ifdef HAS_UPDATER  
	if (source == UpdateBar && type==WidgetEvent::VisibilityChange) OnGeometryChanged();
#endif
}

void LauncherWindow::ForceCheckUpdate()
{
#ifdef HAS_UPDATER
	if(IsCurlLoaded())
	{
		UpdateBar->CheckForUpdate(true);
	}
#endif
}

#ifndef HAS_UPDATER
void LauncherWindow::OnWindowClose()
{
	Close();
}
#endif

void LauncherWindow::UpdatePlayButton()
{
	Buttonbar->UpdateLanguage();
}

bool LauncherWindow::IsInMultiplayer() const
{
	return false;
}

bool LauncherWindow::IsHosting() const
{
	return false;
}

void LauncherWindow::SetValues()
{
	Info->bNetStart = IsInMultiplayer();

	PlayGame->SetValues(*Info);
}

void LauncherWindow::Start()
{
	SetValues();
	ExecResult = true;
	DisplayWindow::ExitLoop();
}

void LauncherWindow::Exit()
{
	SetValues();
	ExecResult = false;
	DisplayWindow::ExitLoop();
}

void LauncherWindow::UpdateLanguage()
{
	PlayGame->UpdateLanguage();
	Buttonbar->UpdateLanguage();

#ifdef HAS_UPDATER
	if(IsCurlLoaded())
	{
		UpdateBar->UpdateLanguage();
	}
#endif

	OnGeometryChanged();
}

void LauncherWindow::OnClose()
{
	Exit();
}

void LauncherWindow::OnGeometryChanged()
{
	double top = Banner->GetPreferredHeight();
	double bottom = GetHeight();

	if (top > bottom * 0.5) top = 0;

	Banner->SetFrameGeometry(0, 0, GetWidth(), top);

#ifdef HAS_UPDATER
	if(IsCurlLoaded() && UpdateBar->IsVisible())
	{
		double updateBarHeight = UpdateBar->GetPreferredHeight();
		UpdateBar->SetFrameGeometry(0.0, top, GetWidth(), updateBarHeight);
		top += updateBarHeight + UpdateBar->GetMargin();
	}
#endif

	bottom -= Buttonbar->GetPreferredHeight();
	Buttonbar->SetFrameGeometry(0.0, bottom, GetWidth(), Buttonbar->GetPreferredHeight());

	PlayGame->SetFrameGeometry(20.0, top, GetWidth() - 40.0, std::max(bottom - top, 0.0));
}
