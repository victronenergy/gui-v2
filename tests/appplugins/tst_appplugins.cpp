/*
** Copyright (C) 2026 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

#include "backendconnection.h"
#include "guiplugins.h"

#include "testutils.h"

#include <QCoreApplication>
#include <QDir>

namespace {
// Load the plugins that tests/plugins compiles, as tst_quickaccesspanecards.cpp does.
void useTestPlugins()
{
	const QString buildDir = QStringLiteral(VENUS_TEST_PLUGINS_DIR);
	const QString pluginsDir = QDir(buildDir).exists()
			? buildDir
			: QCoreApplication::applicationDirPath() + QStringLiteral("/tests/test-plugins");
	qputenv("VENUS_GUI_PLUGINS_DIR", pluginsDir.toLocal8Bit());
	Victron::VenusOS::GuiPluginLoader::setAcceptExampleAndTestAppIds(true);
}
}

Q_COREAPP_STARTUP_FUNCTION(useTestPlugins)

VENUS_MOCK_TEST_MAIN(appplugins)
