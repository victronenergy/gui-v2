/*
** Copyright (C) 2026 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

#ifndef VICTRON_GUIV2_LISTITEMCOMPONENTMODEL_H
#define VICTRON_GUIV2_LISTITEMCOMPONENTMODEL_H

#include <private/qqmlobjectmodel_p.h>
#include <qqmlintegration.h>
#include <QQmlComponent>
#include <QQuickItem>
#include <veutil/qt/ve_quick_item.hpp>

namespace Victron {
namespace VenusOS {

class ListItemComponentModelPrivate;

/*
	A lightweight entry in a ListItemComponentModel.

	Each entry holds a QQmlComponent that will only be instantiated when the
	ListView needs the item (i.e. when it scrolls into or near the viewport).
	The preferredVisible property is the author-controlled "should this row
	exist" flag (data valid, feature enabled, and so on). showAccessLevel is
	the minimum user access level required to include the row (default User).

	effectiveVisible is what the model actually filters on. By default it is
	preferredVisible combined with the current access level (the same rule as
	SystemSettings.canAccess). A page may bind effectiveVisible to a different
	expression; that binding then replaces the default.

	The model never inspects the incubated delegate. Put access membership on
	the ListItemComponent, not only on the list item:

		ListItemComponent {
			showAccessLevel: VenusOS.User_AccessType_SuperUser
			dataItem: VeQuickItem { uid: root.bindPrefix + "/Foo" }
			preferredVisible: dataItem.valid
			ListText { dataItem.uid: root.bindPrefix + "/Foo" }
		}

	When the list item is constructed, ListItemComponentModel sets
	listItemComponent on AbstractListItem so ListSetting can copy
	showAccessLevel (SuperUser stripe) without a per-call-site binding.

	The optional dataItem property provides a VeQuickItem that lives on the
	ListItemComponent, not in the incubated delegate. preferredVisible (and
	other bindings) must use objects that exist while the row is off-screen
	or not yet built.

	The default property is the delegate QQmlComponent, so a sibling
	VeQuickItem { } child is not a persistent DC helper: it is either a
	compile error (two default-property objects) or it is swallowed into the
	delegate and only created when the ListView incubates the row. An id on
	that inner item is also unusable from preferredVisible. A per-row
	`property VeQuickItem foo: VeQuickItem { }` works, but needs a unique
	name; dataItem is the standard name so preferredVisible: dataItem.valid
	does not require document-scoped ids.

		ListItemComponent {
			dataItem: VeQuickItem { uid: root.bindPrefix + "/Foo" }
			preferredVisible: dataItem.valid
			ListText { dataItem.uid: root.bindPrefix + "/Foo" }
		}

	Note: the delegate's own dataItem.uid will create a second VeQuickItem
	bound to the same path. This duplication is intentional and cheap — the
	backend shares the actual subscription data, so a duplicate VeQuickItem
	is just a lightweight QObject wrapper with negligible overhead. List
	item types expose dataItem as a readonly alias to an inner VeQuickItem,
	so ListText { dataItem: someOtherItem } is not supported. Making that
	alias writable so it could point at the ListItemComponent instance would
	be highly invasive, error-prone, and save only a single QObject per
	visible delegate.
*/
class ListItemComponent : public QObject
{
	Q_OBJECT
	QML_ELEMENT

	Q_PROPERTY(QQmlComponent *delegate READ delegate WRITE setDelegate NOTIFY delegateChanged FINAL)
	Q_PROPERTY(VeQuickItem *dataItem READ dataItem WRITE setDataItem NOTIFY dataItemChanged FINAL)
	Q_PROPERTY(bool preferredVisible READ preferredVisible WRITE setPreferredVisible NOTIFY preferredVisibleChanged FINAL)
	Q_PROPERTY(int showAccessLevel READ showAccessLevel WRITE setShowAccessLevel NOTIFY showAccessLevelChanged FINAL)
	Q_PROPERTY(bool effectiveVisible READ effectiveVisible WRITE setEffectiveVisible NOTIFY effectiveVisibleChanged FINAL)
	Q_CLASSINFO("DefaultProperty", "delegate")

public:
	explicit ListItemComponent(QObject *parent = nullptr);

	QQmlComponent *delegate() const;
	void setDelegate(QQmlComponent *delegate);

	VeQuickItem *dataItem() const;
	void setDataItem(VeQuickItem *dataItem);

	bool preferredVisible() const;
	void setPreferredVisible(bool visible);

	int showAccessLevel() const;
	void setShowAccessLevel(int level);

	bool effectiveVisible() const;
	void setEffectiveVisible(bool visible);

Q_SIGNALS:
	void delegateChanged();
	void dataItemChanged();
	void preferredVisibleChanged();
	void showAccessLevelChanged();
	void effectiveVisibleChanged();

private:
	bool computedEffectiveVisible() const;
	void accessLevelPossiblyChanged();

	QQmlComponent *m_delegate = nullptr;
	VeQuickItem *m_dataItem = nullptr;
	bool m_preferredVisible = true;
	int m_showAccessLevel = 0; // Enums::User_AccessType_User
	bool m_effectiveVisible = true;
	bool m_effectiveVisibleExplicit = false;
};

/*
	A virtualized replacement for VisibleItemModel.

	Where VisibleItemModel eagerly constructs every child item at declaration
	time, ListItemComponentModel holds only lightweight ListItemComponent objects.
	The actual delegate component for each entry is instantiated on demand by
	the ListView (when the entry scrolls into or near the viewport) and
	destroyed when the ListView releases it (when it scrolls out).

	Usage:

		GradientListView {
			model: ListItemComponentModel {
				ListItemComponent {
					ListSwitch { text: "Enable X" }
				}
				ListItemComponent {
					preferredVisible: someCondition
					showAccessLevel: VenusOS.User_AccessType_SuperUser
					ListNavigation { text: "Advanced" }
				}
			}
		}

	Entries with effectiveVisible=false are excluded from the model entirely:
	no row, no delegate, no object. The incubated list item's effectiveVisible
	is not consulted.
*/
class ListItemComponentModel : public QQmlInstanceModel
{
	Q_OBJECT
	QML_ELEMENT

	Q_PROPERTY(QQmlListProperty<Victron::VenusOS::ListItemComponent> entries READ entries NOTIFY entriesChanged FINAL)
	Q_CLASSINFO("DefaultProperty", "entries")

public:
	explicit ListItemComponentModel(QObject *parent = nullptr);
	~ListItemComponentModel() override;

	int count() const override;
	bool isValid() const override;
	QObject *object(int index, QQmlIncubator::IncubationMode incubationMode = QQmlIncubator::AsynchronousIfNested) override;
	ReleaseFlags release(QObject *object, ReusableFlag reusable = NotReusable) override;
	QVariant variantValue(int index, const QString &role) override;
	void setWatchedRoles(const QList<QByteArray> &) override {}
	QQmlIncubator::Status incubationStatus(int index) override;
	int indexOf(QObject *object, QObject *context) const override;

	QQmlListProperty<ListItemComponent> entries();

Q_SIGNALS:
	void entriesChanged();

private:
	static void entries_append(QQmlListProperty<ListItemComponent> *prop, ListItemComponent *entry);
	static qsizetype entries_count(QQmlListProperty<ListItemComponent> *prop);
	static ListItemComponent *entries_at(QQmlListProperty<ListItemComponent> *prop, qsizetype index);
	static void entries_clear(QQmlListProperty<ListItemComponent> *prop);
	static void entries_removeLast(QQmlListProperty<ListItemComponent> *prop);

	void entryVisibilityChanged(ListItemComponent *entry);

	Q_DECLARE_PRIVATE(ListItemComponentModel)
};

} /* VenusOS */
} /* Victron */

#endif // VICTRON_GUIV2_LISTITEMCOMPONENTMODEL_H
