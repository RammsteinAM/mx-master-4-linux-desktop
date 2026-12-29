#include <QGuiApplication>
#include <QIcon>
#include <QLoggingCategory>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QQuickStyle>

#include "ActionCatalog.h"
#include "ConfigModel.h"
#include "DaemonBridge.h"
#include "RingShape.h"
#include "ThemeSupport.h"

Q_LOGGING_CATEGORY(lcMain, "mx4.config.main")

int main(int argc, char *argv[])
{
    QGuiApplication app(argc, argv);
    app.setApplicationName(QStringLiteral("mx4-config"));
    app.setOrganizationName(QStringLiteral("usidiamond"));
    app.setApplicationDisplayName(
        QStringLiteral("MX Master 4 Settings"));
    app.setApplicationVersion(QStringLiteral("0.1.0"));
    app.setWindowIcon(QIcon::fromTheme(QStringLiteral("input-mouse")));

    // The window draws its own controls on top of Basic, the one style every Qt 6
    // install has, so it looks the same on every desktop.
    QQuickStyle::setStyle(QStringLiteral("Basic"));
    mx4::ensureIconTheme();
    qmlRegisterType<mx4::RingShape>("mx4", 1, 0, "RingShape");

    // Backends exposed to QML. Parented to the app -> no leaks.
    auto *config = new mx4::ConfigModel(&app);
    auto *daemon = new mx4::DaemonBridge(&app);
    auto *catalog = new mx4::ActionCatalog(&app);

    QQmlApplicationEngine engine;
    engine.rootContext()->setContextProperty(QStringLiteral("Config"), config);
    engine.rootContext()->setContextProperty(QStringLiteral("Daemon"), daemon);
    engine.rootContext()->setContextProperty(QStringLiteral("Catalog"), catalog);
    const bool dark = mx4::desktopIsDark();
    engine.rootContext()->setContextProperty(QStringLiteral("DesktopDark"), dark);
    engine.rootContext()->setContextProperty(QStringLiteral("AccentColor"),
                                             mx4::accentColor());
    // "icon" suits the window's background, "ring" the always dark preview.
    engine.addImageProvider(QStringLiteral("icon"),
                            new mx4::ThemeIconProvider(dark));
    engine.addImageProvider(QStringLiteral("ring"),
                            new mx4::ThemeIconProvider(/*onDark=*/true));

    // objectCreated(nullptr) rather than objectCreationFailed: the latter only
    // exists since Qt 6.4.
    QObject::connect(
        &engine, &QQmlApplicationEngine::objectCreated, &app,
        [](QObject *object, const QUrl &) {
            if (!object) {
                qCCritical(lcMain) << "QML failed to load";
                QCoreApplication::exit(1);
            }
        },
        Qt::QueuedConnection);

    engine.load(QUrl(QStringLiteral("qrc:/qml/Main.qml")));
    if (engine.rootObjects().isEmpty()) {
        qCCritical(lcMain) << "no root QML object; aborting";
        return 1;
    }

    return app.exec();
}
