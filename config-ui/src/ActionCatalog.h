#ifndef MX4_ACTIONCATALOG_H
#define MX4_ACTIONCATALOG_H

#include <QObject>
#include <QVariantList>

namespace mx4 {

/**
 * What a ring item can do, for the picker: ready-made desktop actions plus every
 * application in the menu. Each entry is {name, icon, command, kind}, with
 * `command` in the argv form the overlay runs (no shell) and `kind` "action" or
 * "app". Actions whose program is not installed are left out.
 *
 * Built on first use and then kept; lives on the GUI thread.
 */
class ActionCatalog : public QObject
{
    Q_OBJECT
    Q_PROPERTY(QVariantList entries READ entries CONSTANT)

public:
    explicit ActionCatalog(QObject *parent = nullptr);

    QVariantList entries();

private:
    QVariantList m_entries;
};

} // namespace mx4

#endif // MX4_ACTIONCATALOG_H
