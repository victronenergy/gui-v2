/*
** Copyright (C) 2026 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

#ifndef VICTRON_VENUSOS_GUI_V2_CAMPERCONFIGURATION_H
#define VICTRON_VENUSOS_GUI_V2_CAMPERCONFIGURATION_H

#include <QString>
#include <QStringList>

namespace Victron {
namespace VenusOS {

/*
	The MQTT connection of the standalone illustration, read from the same options as gui-v2
	(mqtt, id, shard, user, pass, token, colorScheme). Kept apart from CamperBackend so the
	parsing can be unit tested without a broker.
*/
struct CamperConfiguration
{
	// The colorScheme option, as in gui-v2's Theme::ForcedColorScheme.
	enum ColorScheme {
		ColorSchemeDark,
		ColorSchemeLight,
		ColorSchemeAuto,
		ColorSchemeDefault
	};

	// Only a WebAssembly build can reach the wss:// VRM broker that a shard or portal id gives.
#if defined(VENUS_WEBASSEMBLY_BUILD)
	static constexpr bool DefaultUseVrmBroker = true;
#else
	static constexpr bool DefaultUseVrmBroker = false;
#endif

	QString address;     // ws(s):// URL in WebAssembly, host[:port] on the desktop
	QString portalId;
	QString username;
	QString password;
	QString token;
	ColorScheme colorScheme = ColorSchemeDefault;

	static CamperConfiguration fromArguments(const QStringList &arguments, bool useVrmBroker = DefaultUseVrmBroker);
	static CamperConfiguration fromUrlQuery(const QString &query, bool useVrmBroker = DefaultUseVrmBroker);
	static ColorScheme colorSchemeFromString(const QString &value);
};

}
}

#endif // VICTRON_VENUSOS_GUI_V2_CAMPERCONFIGURATION_H
