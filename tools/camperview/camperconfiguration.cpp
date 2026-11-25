/*
** Copyright (C) 2026 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

#include "camperconfiguration.h"
#include "mqttaddress.h"

#include <QCommandLineParser>
#include <QUrl>
#include <QUrlQuery>

namespace {

using Victron::VenusOS::CamperConfiguration;

QString queryValue(const QUrlQuery &query, const QString &key)
{
	return query.queryItemValue(key, QUrl::FullyDecoded);
}

// Fills in a missing VRM broker address from the shard or portal id, as gui-v2 does.
CamperConfiguration withDefaultAddress(CamperConfiguration configuration, const QString &shard, bool useVrmBroker)
{
	// gui-v2 asks the VRM API for the broker when shard=vrm, which this app does not do.
	const bool vrmApiShard = shard.compare(QStringLiteral("vrm"), Qt::CaseInsensitive) == 0;
	if (vrmApiShard && configuration.address.isEmpty()) {
		qWarning("shard=vrm (VRM API login) is not supported; pass --mqtt or --id");
	}
	if (useVrmBroker && configuration.address.isEmpty()) {
		if (!shard.isEmpty() && !vrmApiShard) {
			configuration.address = Victron::VenusOS::calculateMqttAddressFromShard(shard);
		} else if (!configuration.portalId.isEmpty()) {
			configuration.address = Victron::VenusOS::calculateMqttAddressFromPortalId(configuration.portalId);
		}
	}
	return configuration;
}

}

namespace Victron {
namespace VenusOS {

CamperConfiguration CamperConfiguration::fromArguments(const QStringList &arguments, bool useVrmBroker)
{
	// The same options as gui-v2, see src/main.cpp. VRM passes e.g.
	// --mqtt wss://webmqtt<n>.victronenergy.com/mqtt?idUser=<n> --id <portal> --user <u> --pass <JWT>.
	QCommandLineParser parser;
	parser.setApplicationDescription(QStringLiteral("Standalone RV illustration"));
	const QCommandLineOption help = parser.addHelpOption();
	const QCommandLineOption mqtt({ "m", "mqtt" }, QStringLiteral("MQTT broker: a ws(s):// URL in WebAssembly, host[:port] on the desktop."), QStringLiteral("address"));
	const QCommandLineOption id({ "i", "id" }, QStringLiteral("Portal id of the device."), QStringLiteral("portalId"));
	const QCommandLineOption shard({ "s", "shard" }, QStringLiteral("VRM broker shard."), QStringLiteral("shard"));
	const QCommandLineOption user({ "u", "user" }, QStringLiteral("MQTT user name."), QStringLiteral("user"));
	const QCommandLineOption pass({ "p", "pass" }, QStringLiteral("MQTT password."), QStringLiteral("password"));
	const QCommandLineOption token({ "t", "token" }, QStringLiteral("MQTT auth token."), QStringLiteral("token"));
	const QCommandLineOption colorScheme("colorScheme", QStringLiteral("light, dark, auto or default."), QStringLiteral("scheme"));
	parser.addOptions({ mqtt, id, shard, user, pass, token, colorScheme });

	// Report a bad option but keep going: a host may pass options this app does not know.
	if (!parser.parse(arguments)) {
		qWarning().noquote() << parser.errorText();
	}
	if (parser.isSet(help)) {
		parser.showHelp();
	}

	CamperConfiguration configuration;
	configuration.address = parser.value(mqtt);
	configuration.portalId = parser.value(id);
	configuration.username = parser.value(user);
	configuration.password = parser.value(pass);
	configuration.token = parser.value(token);
	configuration.colorScheme = colorSchemeFromString(parser.value(colorScheme));
	return withDefaultAddress(configuration, parser.value(shard), useVrmBroker);
}

CamperConfiguration CamperConfiguration::fromUrlQuery(const QString &queryString, bool useVrmBroker)
{
	// The same parameters as the gui-v2 WebAssembly build, see src/main.cpp.
	const QUrlQuery query(queryString);
	CamperConfiguration configuration;
	configuration.address = queryValue(query, QStringLiteral("mqtt"));
	configuration.portalId = queryValue(query, QStringLiteral("id"));
	configuration.username = queryValue(query, QStringLiteral("user"));
	configuration.password = queryValue(query, QStringLiteral("pass"));
	configuration.token = queryValue(query, QStringLiteral("token"));
	configuration.colorScheme = colorSchemeFromString(queryValue(query, QStringLiteral("colorScheme")));
	return withDefaultAddress(configuration, queryValue(query, QStringLiteral("shard")), useVrmBroker);
}

// Matches the colorScheme handling in gui-v2's src/main.cpp.
CamperConfiguration::ColorScheme CamperConfiguration::colorSchemeFromString(const QString &value)
{
	const QString scheme = value.toLower();
	if (scheme == QStringLiteral("dark")) {
		return ColorSchemeDark;
	} else if (scheme == QStringLiteral("light")) {
		return ColorSchemeLight;
	} else if (scheme == QStringLiteral("auto")) {
		return ColorSchemeAuto;
	}
	return ColorSchemeDefault;
}

}
}
