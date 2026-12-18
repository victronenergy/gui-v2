/*
** Copyright (C) 2026 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

#include "camperconfiguration.h"

#include <QTest>

using Victron::VenusOS::CamperConfiguration;

class tst_CamperConfiguration : public QObject
{
	Q_OBJECT

private Q_SLOTS:
	void fromArguments_data();
	void fromArguments();
	void fromUrlQuery_data();
	void fromUrlQuery();
	void colorScheme_data();
	void colorScheme();
};

void tst_CamperConfiguration::fromArguments_data()
{
	QTest::addColumn<QStringList>("arguments");
	QTest::addColumn<bool>("useVrmBroker");
	QTest::addColumn<QString>("address");
	QTest::addColumn<QString>("portalId");
	QTest::addColumn<QString>("username");
	QTest::addColumn<QString>("password");
	QTest::addColumn<QString>("token");

	QTest::newRow("none") << QStringList { "camperview" } << true
		<< QString() << QString() << QString() << QString() << QString();
	QTest::newRow("long options") << QStringList { "camperview", "--mqtt", "192.168.1.5:9001", "--id", "c0619ab12345",
			"--user", "me", "--pass", "secret", "--token", "t0k" } << true
		<< "192.168.1.5:9001" << "c0619ab12345" << "me" << "secret" << "t0k";
	QTest::newRow("short options") << QStringList { "camperview", "-m", "host", "-i", "abc", "-u", "u", "-p", "p", "-t", "t" } << false
		<< "host" << "abc" << "u" << "p" << "t";
	QTest::newRow("mqtt wins over shard") << QStringList { "camperview", "--mqtt", "host", "--shard", "3" } << true
		<< "host" << QString() << QString() << QString() << QString();
	QTest::newRow("shard") << QStringList { "camperview", "--shard", "3", "--id", "c0619ab12345" } << true
		<< "wss://webmqtt3.victronenergy.com/mqtt" << "c0619ab12345" << QString() << QString() << QString();
	QTest::newRow("portal id") << QStringList { "camperview", "--id", "c0619ab12345" } << true
		<< "wss://webmqtt117.victronenergy.com/mqtt" << "c0619ab12345" << QString() << QString() << QString();
	QTest::newRow("vrm shard uses portal id") << QStringList { "camperview", "--shard", "VRM", "--id", "c0619ab12345" } << true
		<< "wss://webmqtt117.victronenergy.com/mqtt" << "c0619ab12345" << QString() << QString() << QString();
	QTest::newRow("no vrm broker on the desktop") << QStringList { "camperview", "--shard", "3", "--id", "c0619ab12345" } << false
		<< QString() << "c0619ab12345" << QString() << QString() << QString();
	QTest::newRow("unknown option ignored") << QStringList { "camperview", "--bogus", "--mqtt", "host" } << false
		<< "host" << QString() << QString() << QString() << QString();
}

void tst_CamperConfiguration::fromArguments()
{
	QFETCH(QStringList, arguments);
	QFETCH(bool, useVrmBroker);

	if (arguments.contains(QStringLiteral("--bogus"))) {
		QTest::ignoreMessage(QtWarningMsg, "Unknown option 'bogus'.");
	} else if (arguments.contains(QStringLiteral("VRM"))) {
		QTest::ignoreMessage(QtWarningMsg, "shard=vrm (VRM API login) is not supported; pass --mqtt or --id");
	}
	const CamperConfiguration configuration = CamperConfiguration::fromArguments(arguments, useVrmBroker);
	QTEST(configuration.address, "address");
	QTEST(configuration.portalId, "portalId");
	QTEST(configuration.username, "username");
	QTEST(configuration.password, "password");
	QTEST(configuration.token, "token");
}

void tst_CamperConfiguration::fromUrlQuery_data()
{
	QTest::addColumn<QString>("query");
	QTest::addColumn<QString>("address");
	QTest::addColumn<QString>("portalId");
	QTest::addColumn<QString>("username");
	QTest::addColumn<QString>("password");
	QTest::addColumn<QString>("token");

	QTest::newRow("empty") << QString() << QString() << QString() << QString() << QString() << QString();
	QTest::newRow("plain") << "mqtt=ws://host:9001/&id=abc&user=me&pass=secret&token=t0k"
		<< "ws://host:9001/" << "abc" << "me" << "secret" << "t0k";
	QTest::newRow("percent-encoded") << "mqtt=wss%3A%2F%2Fwebmqtt3.victronenergy.com%2Fmqtt%3FidUser%3D7&user=a%40b.com&pass=p%26ss%3D%2B1"
		<< "wss://webmqtt3.victronenergy.com/mqtt?idUser=7" << QString() << "a@b.com" << "p&ss=+1" << QString();
	QTest::newRow("mqtt wins over shard") << "mqtt=ws://host:9001/&shard=3"
		<< "ws://host:9001/" << QString() << QString() << QString() << QString();
	QTest::newRow("shard") << "shard=12&id=abc" << "wss://webmqtt12.victronenergy.com/mqtt" << "abc" << QString() << QString() << QString();
	QTest::newRow("portal id") << "id=c0619ab12345" << "wss://webmqtt117.victronenergy.com/mqtt" << "c0619ab12345" << QString() << QString() << QString();
	QTest::newRow("vrm shard uses portal id") << "shard=vrm&id=c0619ab12345"
		<< "wss://webmqtt117.victronenergy.com/mqtt" << "c0619ab12345" << QString() << QString() << QString();
}

void tst_CamperConfiguration::fromUrlQuery()
{
	QFETCH(QString, query);

	if (query.contains(QStringLiteral("shard=vrm"))) {
		QTest::ignoreMessage(QtWarningMsg, "shard=vrm (VRM API login) is not supported; pass --mqtt or --id");
	}
	const CamperConfiguration configuration = CamperConfiguration::fromUrlQuery(query, true);
	QTEST(configuration.address, "address");
	QTEST(configuration.portalId, "portalId");
	QTEST(configuration.username, "username");
	QTEST(configuration.password, "password");
	QTEST(configuration.token, "token");
}

void tst_CamperConfiguration::colorScheme_data()
{
	QTest::addColumn<QString>("value");
	QTest::addColumn<int>("scheme");

	QTest::newRow("dark") << "dark" << int(CamperConfiguration::ColorSchemeDark);
	QTest::newRow("Light") << "Light" << int(CamperConfiguration::ColorSchemeLight);
	QTest::newRow("AUTO") << "AUTO" << int(CamperConfiguration::ColorSchemeAuto);
	QTest::newRow("default") << "default" << int(CamperConfiguration::ColorSchemeDefault);
	QTest::newRow("empty") << QString() << int(CamperConfiguration::ColorSchemeDefault);
	QTest::newRow("unknown") << "purple" << int(CamperConfiguration::ColorSchemeDefault);
}

void tst_CamperConfiguration::colorScheme()
{
	QFETCH(QString, value);

	QTEST(int(CamperConfiguration::colorSchemeFromString(value)), "scheme");
	const QStringList arguments { "camperview", "--colorScheme", value };
	QTEST(int(CamperConfiguration::fromArguments(arguments, false).colorScheme), "scheme");
	QTEST(int(CamperConfiguration::fromUrlQuery(QStringLiteral("colorScheme=") + value, false).colorScheme), "scheme");
}

QTEST_GUILESS_MAIN(tst_CamperConfiguration)
#include "tst_camperconfiguration.moc"
