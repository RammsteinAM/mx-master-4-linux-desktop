#include "ActionCatalog.h"

#include <QCoreApplication>
#include <QDirIterator>
#include <QFile>
#include <QLocale>
#include <QMap>
#include <QSet>
#include <QStandardPaths>

#include <algorithm>

namespace mx4 {

namespace {

QVariantMap entry(const QString &kind, const QString &name, const QString &icon,
                  const QString &command)
{
    return {{QStringLiteral("kind"), kind},
            {QStringLiteral("name"), name},
            {QStringLiteral("icon"), icon},
            {QStringLiteral("command"), command}};
}

bool installed(const QString &program)
{
    return !QStandardPaths::findExecutable(program).isEmpty();
}

// Exec= with its field codes (%f, %U, ...) removed: the ring passes no files.
QString withoutFieldCodes(const QString &exec)
{
    QString out;
    for (int i = 0; i < exec.size(); ++i) {
        if (exec[i] == QLatin1Char('%') && i + 1 < exec.size()) {
            if (exec[++i] == QLatin1Char('%')) {
                out += QLatin1Char('%');
            }
            continue;
        }
        out += exec[i];
    }
    return out.trimmed();
}

// The [Desktop Entry] group of a .desktop file as key -> raw value.
QMap<QString, QString> readDesktopEntry(const QString &path)
{
    QMap<QString, QString> values;
    QFile file(path);
    if (!file.open(QIODevice::ReadOnly | QIODevice::Text)) {
        return values;
    }
    bool inEntry = false;
    while (!file.atEnd()) {
        const QString line = QString::fromUtf8(file.readLine()).trimmed();
        if (line.startsWith(QLatin1Char('['))) {
            inEntry = line == QLatin1String("[Desktop Entry]");
            continue;
        }
        const int equals = line.indexOf(QLatin1Char('='));
        if (inEntry && equals > 0 && !line.startsWith(QLatin1Char('#'))) {
            values.insert(line.left(equals).trimmed(),
                          line.mid(equals + 1).trimmed());
        }
    }
    return values;
}

// Name in the user's language ("Name[de_DE]", then "Name[de]"), else "Name".
QString localizedName(const QMap<QString, QString> &values)
{
    const QString locale = QLocale().name();
    for (const QString &tag :
         {locale, locale.section(QLatin1Char('_'), 0, 0)}) {
        const QString name =
            values.value(QStringLiteral("Name[%1]").arg(tag));
        if (!name.isEmpty()) {
            return name;
        }
    }
    return values.value(QStringLiteral("Name"));
}

QVariantList desktopActions()
{
    const QString action = QStringLiteral("action");
    QVariantList list;

    // Our own helper, normally next to this program: toggles the active player.
    const QString helper = QStringLiteral("mx4-playpause");
    QString playPause = QStandardPaths::findExecutable(
        helper, {QCoreApplication::applicationDirPath()});
    if (playPause.isEmpty()) {
        playPause = QStandardPaths::findExecutable(helper);
    }
    if (!playPause.isEmpty()) {
        list << entry(action, QObject::tr("Play / Pause"),
                      QStringLiteral("media-playback-start"), playPause);
    }
    if (installed(QStringLiteral("pactl"))) {
        list << entry(action, QObject::tr("Mute"),
                      QStringLiteral("audio-volume-muted"),
                      QStringLiteral("pactl set-sink-mute @DEFAULT_SINK@ toggle"))
             << entry(action, QObject::tr("Mute Microphone"),
                      QStringLiteral("microphone-sensitivity-muted"),
                      QStringLiteral(
                          "pactl set-source-mute @DEFAULT_SOURCE@ toggle"));
    }
    if (installed(QStringLiteral("loginctl"))) {
        list << entry(action, QObject::tr("Lock Screen"),
                      QStringLiteral("system-lock-screen"),
                      QStringLiteral("loginctl lock-session"));
    }

    // KWin actions through its global shortcuts, the same on Plasma 5 and 6.
    // dbus-send rather than qdbus, whose name differs between distributions.
    const bool kde =
        qEnvironmentVariable("XDG_CURRENT_DESKTOP").contains(QLatin1String("KDE"));
    if (kde && installed(QStringLiteral("dbus-send"))) {
        const auto kwin = [&action](const QString &name, const QString &icon,
                                    const QString &shortcut) {
            return entry(
                action, name, icon,
                QStringLiteral("dbus-send --session --type=method_call "
                               "--dest=org.kde.kglobalaccel /component/kwin "
                               "org.kde.kglobalaccel.Component.invokeShortcut "
                               "\"string:%1\"")
                    .arg(shortcut));
        };
        list << kwin(QObject::tr("Next Desktop"), QStringLiteral("go-next"),
                     QStringLiteral("Switch to Next Desktop"))
             << kwin(QObject::tr("Previous Desktop"),
                     QStringLiteral("go-previous"),
                     QStringLiteral("Switch to Previous Desktop"))
             << kwin(QObject::tr("Show Desktop"), QStringLiteral("user-desktop"),
                     QStringLiteral("Show Desktop"))
             << kwin(QObject::tr("Minimize Window"),
                     QStringLiteral("window-minimize"),
                     QStringLiteral("Window Minimize"))
             << kwin(QObject::tr("Maximize Window"),
                     QStringLiteral("window-maximize"),
                     QStringLiteral("Window Maximize"))
             << kwin(QObject::tr("Close Window"), QStringLiteral("window-close"),
                     QStringLiteral("Window Close"));
    }
    return list;
}

QVariantList applications()
{
    const auto isTrue = [](const QString &value) {
        return value.compare(QLatin1String("true"), Qt::CaseInsensitive) == 0;
    };
    QVariantList list;
    QSet<QString> seen; // file names: a user's copy overrides the system's
    const QStringList dirs =
        QStandardPaths::standardLocations(QStandardPaths::ApplicationsLocation);
    for (const QString &dir : dirs) {
        QDirIterator it(dir, {QStringLiteral("*.desktop")}, QDir::Files,
                        QDirIterator::Subdirectories
                            | QDirIterator::FollowSymlinks);
        while (it.hasNext()) {
            const QString path = it.next();
            if (seen.contains(it.fileName())) {
                continue;
            }
            seen.insert(it.fileName());
            const auto values = readDesktopEntry(path);
            const QString name = localizedName(values);
            const QString command =
                withoutFieldCodes(values.value(QStringLiteral("Exec")));
            if (values.value(QStringLiteral("Type"))
                    != QLatin1String("Application")
                || name.isEmpty() || command.isEmpty()
                || isTrue(values.value(QStringLiteral("NoDisplay")))
                || isTrue(values.value(QStringLiteral("Hidden")))
                || isTrue(values.value(QStringLiteral("Terminal")))) {
                continue;
            }
            list << entry(QStringLiteral("app"), name,
                          values.value(QStringLiteral("Icon")), command);
        }
    }
    std::sort(list.begin(), list.end(), [](const QVariant &a, const QVariant &b) {
        const QString key = QStringLiteral("name");
        return QString::localeAwareCompare(a.toMap().value(key).toString(),
                                           b.toMap().value(key).toString()) < 0;
    });
    return list;
}

} // namespace

ActionCatalog::ActionCatalog(QObject *parent)
    : QObject(parent)
{
}

QVariantList ActionCatalog::entries()
{
    if (m_entries.isEmpty()) {
        m_entries = desktopActions() + applications();
    }
    return m_entries;
}

} // namespace mx4
