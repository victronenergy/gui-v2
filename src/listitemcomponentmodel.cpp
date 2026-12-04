/*
** Copyright (C) 2026 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

#include "listitemcomponentmodel.h"
#include "abstractlistitem.h"
#include "backendconnection.h"
#include "enums.h"

#include <private/qqmlchangeset_p.h>
#include <QPointer>
#include <QQmlContext>
#include <QQmlEngine>
#include <QQmlInfo>
#include <QQuickItem>
#include <QVariant>
#include <veutil/qt/ve_quick_item.hpp>

using namespace Victron::VenusOS;

namespace {

class AccessLevelMonitor
{
public:
	static AccessLevelMonitor *instance()
	{
		static AccessLevelMonitor monitor;
		return &monitor;
	}

	VeQuickItem &item()
	{
		return m_item;
	}

	bool valid() const
	{
		return m_item.getIsValid();
	}

	int value() const
	{
		return const_cast<VeQuickItem &>(m_item).getValue().toInt();
	}

private:
	AccessLevelMonitor()
	{
		if (BackendConnection *backend = BackendConnection::create()) {
			m_item.setUid(backend->serviceUidForType(QStringLiteral("settings"))
					+ QStringLiteral("/Settings/System/AccessLevel"));
		}
	}

	VeQuickItem m_item;
};

}

// --- ListItemComponentModelPrivate ---

class Victron::VenusOS::ListItemComponentModelPrivate : public QObjectPrivate
{
	Q_DECLARE_PUBLIC(ListItemComponentModel)
public:
	struct ObjectInfo {
		// A QPointer, not a raw pointer: nothing in the tree currently destroys a
		// delegate from QML, but if anything ever does, object(), release(),
		// variantValue() and indexOf() all dereference this.
		QPointer<QObject> object;
		int refCount = 0;
	};

	int visibleIndexOf(ListItemComponent *entry) const
	{
		return visibleEntries.indexOf(entry);
	}

	int visibleInsertionIndex(ListItemComponent *entry) const
	{
		const int overallIndex = allEntries.indexOf(entry);
		if (overallIndex < 0) {
			return -1;
		}
		for (int i = overallIndex - 1; i >= 0; --i) {
			const int visIndex = visibleEntries.indexOf(allEntries.at(i));
			if (visIndex >= 0) {
				return visIndex + 1;
			}
		}
		return 0;
	}

	void destroyObject(ListItemComponent *entry, ListItemComponentModel *model)
	{
		auto it = objects.find(entry);
		if (it != objects.end()) {
			// Take the object and drop the hash entry before emitting. A slot connected
			// to destroyingItem may reenter and insert into objects, which rehashes and
			// invalidates any iterator held across the emit.
			QObject *const object = it->object;
			objects.erase(it);
			if (object) {
				if (QQuickItem *item = qobject_cast<QQuickItem *>(object)) {
					emit model->destroyingItem(item);
				}
				object->deleteLater();
			}
		}
	}

	QVector<ListItemComponent *> allEntries;
	QVector<ListItemComponent *> visibleEntries;
	QHash<ListItemComponent *, ObjectInfo> objects;
};

// --- ListItemComponent ---

ListItemComponent::ListItemComponent(QObject *parent)
	: QObject(parent)
	, m_showAccessLevel(static_cast<int>(Enums::User_AccessType_User))
{
	AccessLevelMonitor *monitor = AccessLevelMonitor::instance();
	connect(&monitor->item(), &VeQuickItem::valueChanged, this, &ListItemComponent::accessLevelPossiblyChanged);
	connect(&monitor->item(), &VeQuickItem::isValidChanged, this, &ListItemComponent::accessLevelPossiblyChanged);
	m_effectiveVisible = computedEffectiveVisible();
}

QQmlComponent *ListItemComponent::delegate() const
{
	return m_delegate;
}

void ListItemComponent::setDelegate(QQmlComponent *delegate)
{
	if (m_delegate != delegate) {
		m_delegate = delegate;
		emit delegateChanged();
	}
}

VeQuickItem *ListItemComponent::dataItem() const
{
	return m_dataItem;
}

void ListItemComponent::setDataItem(VeQuickItem *dataItem)
{
	if (m_dataItem != dataItem) {
		m_dataItem = dataItem;
		emit dataItemChanged();
	}
}

bool ListItemComponent::preferredVisible() const
{
	return m_preferredVisible;
}

void ListItemComponent::setPreferredVisible(bool visible)
{
	if (m_preferredVisible != visible) {
		m_preferredVisible = visible;

		// Update effectiveVisible if needed; update m_effectiveVisible before emitting any change
		// signals.
		const bool prevEffectiveVisible = m_effectiveVisible;
		m_effectiveVisible = computedEffectiveVisible();
		if (prevEffectiveVisible != m_effectiveVisible) {
			emit effectiveVisibleChanged();
		}

		emit preferredVisibleChanged();
	}
}

int ListItemComponent::showAccessLevel() const
{
	return m_showAccessLevel;
}

void ListItemComponent::setShowAccessLevel(int level)
{
	if (m_showAccessLevel != level) {
		m_showAccessLevel = level;

		// Update effectiveVisible if needed; update m_effectiveVisible before emitting any change
		// signals.
		const bool prevEffectiveVisible = m_effectiveVisible;
		m_effectiveVisible = computedEffectiveVisible();
		if (prevEffectiveVisible != m_effectiveVisible) {
			emit effectiveVisibleChanged();
		}

		emit showAccessLevelChanged();
	}
}

bool ListItemComponent::effectiveVisible() const
{
	return m_effectiveVisible;
}

bool ListItemComponent::computedEffectiveVisible() const
{
	if (!m_preferredVisible) {
		return false;
	}
	AccessLevelMonitor *monitor = AccessLevelMonitor::instance();
	if (!monitor->valid()) {
		// Until the access level is known, only User-level rows are included. That matches a
		// logged-in User and ensures unit tests without a backend still show User-level rows.
		return m_showAccessLevel <= static_cast<int>(Enums::User_AccessType_User);
	}
	return monitor->value() >= m_showAccessLevel;
}

void ListItemComponent::accessLevelPossiblyChanged()
{
	const bool prevEffectiveVisible = m_effectiveVisible;
	m_effectiveVisible = computedEffectiveVisible();
	if (prevEffectiveVisible != m_effectiveVisible) {
		emit effectiveVisibleChanged();
	}
}

// --- ListItemComponentModel ---

ListItemComponentModel::ListItemComponentModel(QObject *parent)
	: QQmlInstanceModel(*(new ListItemComponentModelPrivate), parent)
{
}

ListItemComponentModel::~ListItemComponentModel()
{
	Q_D(ListItemComponentModel);
	for (auto it = d->objects.begin(); it != d->objects.end(); ++it) {
		if (it->object) {
			it->object->deleteLater();
		}
	}
}

// --- List property operations ---

void ListItemComponentModel::entries_append(QQmlListProperty<ListItemComponent> *prop, ListItemComponent *entry)
{
	auto *model = static_cast<ListItemComponentModel *>(prop->object);
	auto *d = model->d_func();
	d->allEntries.append(entry);

	QObject::connect(entry, &ListItemComponent::effectiveVisibleChanged, model, [model, entry]() {
		model->entryVisibilityChanged(entry);
	});

	if (entry->effectiveVisible()) {
		const int insertIndex = d->visibleEntries.count();
		d->visibleEntries.append(entry);
		QQmlChangeSet changeSet;
		changeSet.insert(insertIndex, 1);
		emit model->modelUpdated(changeSet, false);
		emit model->countChanged();
	}

	emit model->entriesChanged();
}

qsizetype ListItemComponentModel::entries_count(QQmlListProperty<ListItemComponent> *prop)
{
	return static_cast<ListItemComponentModel *>(prop->object)->d_func()->allEntries.count();
}

ListItemComponent *ListItemComponentModel::entries_at(QQmlListProperty<ListItemComponent> *prop, qsizetype index)
{
	return static_cast<ListItemComponentModel *>(prop->object)->d_func()->allEntries.value(index);
}

void ListItemComponentModel::entries_clear(QQmlListProperty<ListItemComponent> *prop)
{
	auto *model = static_cast<ListItemComponentModel *>(prop->object);
	auto *d = model->d_func();

	for (ListItemComponent *entry : d->allEntries) {
		entry->disconnect(model);
	}
	d->allEntries.clear();

	if (!d->visibleEntries.isEmpty()) {
		QQmlChangeSet changeSet;
		changeSet.remove(0, d->visibleEntries.count());
		d->visibleEntries.clear();
		emit model->modelUpdated(changeSet, false);
		emit model->countChanged();
	}

	// Detach the whole map before emitting: a slot connected to destroyingItem may
	// reenter and insert into objects, which would rehash under the iterator.
	QList<QPointer<QObject>> createdObjects;
	for (auto it = d->objects.begin(); it != d->objects.end();) {
		// Only destroy the object if the view is not still holding a reference to it, as per
		// entries_removeLast().
		if (it->refCount <= 0) {
			createdObjects.append(it->object);
			it = d->objects.erase(it);
		} else {
			++it;
		}
	}

	for (const QPointer<QObject> &object : createdObjects) {
		if (object) {
			if (QQuickItem *item = qobject_cast<QQuickItem *>(object.data())) {
				emit model->destroyingItem(item);
			}
			object->deleteLater();
		}
	}

	emit model->entriesChanged();
}

void ListItemComponentModel::entries_removeLast(QQmlListProperty<ListItemComponent> *prop)
{
	auto *model = static_cast<ListItemComponentModel *>(prop->object);
	auto *d = model->d_func();
	if (d->allEntries.isEmpty()) {
		return;
	}

	ListItemComponent *last = d->allEntries.takeLast();
	last->disconnect(model);

	const int visIndex = d->visibleIndexOf(last);
	if (visIndex >= 0) {
		d->visibleEntries.removeAt(visIndex);
		QQmlChangeSet changeSet;
		changeSet.remove(visIndex, 1);
		emit model->modelUpdated(changeSet, false);
		emit model->countChanged();
	}

	// Only destroy the object if the view is not still holding a reference to it.
	// If it is, the view's own release() will destroy it. Matches the refCount
	// guard in entryVisibilityChanged().
	auto objIt = d->objects.find(last);
	if (objIt != d->objects.end() && objIt->refCount <= 0) {
		d->destroyObject(last, model);
	}
	emit model->entriesChanged();
}

QQmlListProperty<ListItemComponent> ListItemComponentModel::entries()
{
	return QQmlListProperty<ListItemComponent>(this, nullptr,
		entries_append,
		entries_count,
		entries_at,
		entries_clear,
		nullptr,
		entries_removeLast);
}

// --- QQmlInstanceModel implementation ---

int ListItemComponentModel::count() const
{
	Q_D(const ListItemComponentModel);
	return d->visibleEntries.count();
}

bool ListItemComponentModel::isValid() const
{
	return true;
}

QObject *ListItemComponentModel::object(int index, QQmlIncubator::IncubationMode)
{
	Q_D(ListItemComponentModel);
	if (index < 0 || index >= d->visibleEntries.count()) {
		return nullptr;
	}

	ListItemComponent *entry = d->visibleEntries.at(index);
	auto it = d->objects.find(entry);

	if (it != d->objects.end() && it->object) {
		it->refCount++;
		return it->object;
	}

	QQmlComponent *component = entry->delegate();
	if (!component) {
		qmlWarning(this) << "ListItemComponentModel: entry at index" << index << "has no delegate component";
		return nullptr;
	}

	if (component->status() != QQmlComponent::Ready) {
		qmlWarning(this) << "ListItemComponentModel: delegate component at index" << index
						 << "is not ready:" << component->errorString();
		return nullptr;
	}

	QQmlContext *context = component->creationContext();
	if (!context) {
		context = qmlContext(this);
	}

	QObject *object = component->beginCreate(context);
	if (!object) {
		qmlWarning(this) << "ListItemComponentModel: failed to create object from delegate at index" << index;
		return nullptr;
	}

	if (auto *item = qobject_cast<AbstractListItem *>(object)) {
		item->setListItemComponent(entry);
	}

	QQmlEngine::setObjectOwnership(object, QQmlEngine::CppOwnership);

	// Record the object before completeCreate(), not after. completeCreate() evaluates
	// bindings and runs Component.onCompleted, which can change a ListItemComponent's
	// preferredVisible and reenter entryVisibilityChanged(). If the bookkeeping is not
	// in place by then, that path cannot see the object it needs to account for.
	d->objects[entry] = { object, 1 };

	component->completeCreate();

	// completeCreate() may have hidden this entry. entryVisibilityChanged() then
	// removes the row but leaves the object because refCount is 1. Do not publish
	// a removed row; the view never received the object so it will not release().
	const int currentIndex = d->visibleIndexOf(entry);
	if (currentIndex < 0) {
		auto objIt = d->objects.find(entry);
		if (objIt != d->objects.end()) {
			d->objects.erase(objIt);
		}
		object->deleteLater();
		return nullptr;
	}

	if (QQuickItem *item = qobject_cast<QQuickItem *>(object)) {
		emit initItem(currentIndex, item);
		emit createdItem(currentIndex, item);
	}

	return object;
}

QQmlInstanceModel::ReleaseFlags ListItemComponentModel::release(QObject *object, ReusableFlag)
{
	Q_D(ListItemComponentModel);
	for (auto it = d->objects.begin(); it != d->objects.end(); ++it) {
		if (it->object == object) {
			if (--it->refCount > 0) {
				return QQmlInstanceModel::Referenced;
			}
			// Drop the hash entry before emitting; destroyingItem may reenter and
			// insert into objects, invalidating an iterator held across the emit.
			d->objects.erase(it);
			if (QQuickItem *item = qobject_cast<QQuickItem *>(object)) {
				emit destroyingItem(item);
			}
			object->deleteLater();
			return QQmlInstanceModel::Destroyed;
		}
	}
	return {};
}

QVariant ListItemComponentModel::variantValue(int index, const QString &role)
{
	Q_D(const ListItemComponentModel);
	if (index < 0 || index >= d->visibleEntries.count()) {
		return {};
	}

	auto it = d->objects.constFind(d->visibleEntries.at(index));
	if (it == d->objects.constEnd() || !it->object) {
		return {};
	}
	return it->object->property(role.toUtf8().constData());
}

QQmlIncubator::Status ListItemComponentModel::incubationStatus(int)
{
	return QQmlIncubator::Ready;
}

int ListItemComponentModel::indexOf(QObject *object, QObject *) const
{
	Q_D(const ListItemComponentModel);
	for (auto it = d->objects.constBegin(); it != d->objects.constEnd(); ++it) {
		if (it->object == object) {
			return d->visibleEntries.indexOf(it.key());
		}
	}
	return -1;
}

// --- Visibility filtering ---

void ListItemComponentModel::entryVisibilityChanged(ListItemComponent *entry)
{
	Q_D(ListItemComponentModel);
	if (entry->effectiveVisible()) {
		if (d->visibleIndexOf(entry) >= 0) {
			return;
		}
		const int insertIndex = d->visibleInsertionIndex(entry);
		if (insertIndex < 0) {
			return;
		}
		d->visibleEntries.insert(insertIndex, entry);
		QQmlChangeSet changeSet;
		changeSet.insert(insertIndex, 1);
		emit modelUpdated(changeSet, false);
		emit countChanged();
	} else {
		const int removeIndex = d->visibleIndexOf(entry);
		if (removeIndex < 0) {
			return;
		}
		d->visibleEntries.removeAt(removeIndex);
		QQmlChangeSet changeSet;
		changeSet.remove(removeIndex, 1);
		emit modelUpdated(changeSet, false);
		emit countChanged();

		// The ListView will release the object if it held one. If we still have a
		// created object with refCount 0 (should not normally happen), clean it up.
		auto objIt = d->objects.find(entry);
		if (objIt != d->objects.end() && objIt->refCount <= 0) {
			d->destroyObject(entry, this);
		}
	}
}
