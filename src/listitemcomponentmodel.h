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

	effectiveVisible is what the model actually filters on; it is
	preferredVisible combined with the current system access level. If the
	access level is not known, the entry is only shown if showAccessLevel is
	'User'.

	The model never inspects the instantiated delegate. Set showAccessLevel on
	the ListItemComponent, not only on the list item:

		ListItemComponent {
			showAccessLevel: VenusOS.User_AccessType_SuperUser
			ListText {} // Does not set showAccessLevel.
		}

	When the list item is constructed, ListItemComponentModel sets
	listItemComponent on AbstractListItem so ListSetting can copy
	showAccessLevel (and show an access level indicator) without a separate
	binding.

	The optional dataItem property provides a VeQuickItem that lives on the
	ListItemComponent, not in the instantiated delegate. preferredVisible (and
	other bindings) must use objects that exist while the row is off-screen
	or not yet built. An id on the inner ListItem is not usable from its
	ListItemComponent or anywhere else outside of the ListItem scope.

		ListItemComponent {
			dataItem: VeQuickItem { uid: root.bindPrefix + "/Foo" }
			preferredVisible: dataItem.valid

			ListText {
				// This id is not accessible from the ListItemComponent or
				// anywhere else outside of this ListText scope.
				id: textItem

				// Also, this does not need to set preferredVisible as it
				// is already set in the ListItemComponent.
			}
		}

	The default property is the delegate QQmlComponent, so it cannot have a
	sibling VeQuickItem { } child; this is a compile error (two default
	property objects) so create the extra VeQuickItem as a property instead
	like `property VeQuickItem foo: VeQuickItem { }`.

	The delegate's own dataItem can refer to the same VeQuickItem of its
	ListItemComponent, by referencing listItemComponent.dataItem. This avoids
	the need to define the same VeQuickItem uid multiple times, or create
	multiple VeQuickItem instances for the same path:

		ListItemComponent {
			dataItem: VeQuickItem { uid: root.bindPrefix + "/Foo" }
			preferredVisible: dataItem.valid

			// Use the dataItem that has already been defined.
			ListText { dataItem: listItemComponent.dataItem }
		}

*/
class ListItemComponent : public QObject
{
	Q_OBJECT
	QML_ELEMENT

	Q_PROPERTY(QQmlComponent *delegate READ delegate WRITE setDelegate NOTIFY delegateChanged FINAL)
	Q_PROPERTY(VeQuickItem *dataItem READ dataItem WRITE setDataItem NOTIFY dataItemChanged FINAL)
	Q_PROPERTY(bool preferredVisible READ preferredVisible WRITE setPreferredVisible NOTIFY preferredVisibleChanged FINAL)
	Q_PROPERTY(int showAccessLevel READ showAccessLevel WRITE setShowAccessLevel NOTIFY showAccessLevelChanged FINAL)
	Q_PROPERTY(bool effectiveVisible READ effectiveVisible NOTIFY effectiveVisibleChanged FINAL)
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

Q_SIGNALS:
	void delegateChanged();
	void dataItemChanged();
	void preferredVisibleChanged();
	void showAccessLevelChanged();
	void effectiveVisibleChanged();

private:
	bool computedEffectiveVisible() const;
	void accessLevelPossiblyChanged();

	QPointer<QQmlComponent> m_delegate;
	QPointer<VeQuickItem> m_dataItem;
	bool m_preferredVisible = true;
	int m_showAccessLevel = 0; // Enums::User_AccessType_User
	bool m_effectiveVisible = true;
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
	no row, no delegate, no object. The instantiated list item's effectiveVisible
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
