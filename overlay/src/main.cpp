#include <QCommandLineParser>
#include <QDBusConnection>
#include <QGuiApplication>
#include <QIcon>
#include <QLoggingCategory>
#include <QPainter>
#include <QPixmap>
#include <QQmlContext>
#include <QQmlEngine>
#include <QQuickImageProvider>
#include <QQuickView>
#include <QQuickWindow>
#include <QScreen>
#include <QSettings>
#include <QStandardPaths>
#include <QTimer>

#include <cmath>
#include <functional>
#include <memory>

#include "DaemonHaptics.h"
#include "MenuConfig.h"
#include "MprisController.h"
#include "OverlayService.h"
#include "PlatformWindow.h"
#include "RadialController.h"
#include "RingShape.h"

Q_LOGGING_CATEGORY(lcMain, "mx4.main")

using namespace mx4;

namespace {

constexpr int kOverlaySize = 520;  // square content size for the radial ring
constexpr int kMediaWidth = 600;   // media-controls panel window size
constexpr int kMediaHeight = 264;
constexpr int kFocusLossDelayMs = 50; // ignore focus flicker shorter than this

// Single-color dark icons (common for actions in light desktop themes) vanish on
// the overlay's dark background: repaint those in a light color. Icons with
// real colors or shading, and solid tiles (which would become a light block),
// are left alone.
QImage legibleOnDark(QImage icon)
{
    constexpr int kOpaque = 128;            // ignore soft edges
    constexpr double kMaxSaturation = 0.25; // above this the icon has color
    constexpr double kMaxSpread = 0.12;     // above this it has shading
    constexpr double kMaxCoverage = 0.6;    // above this it is a solid tile
    constexpr double kDark = 0.55;
    const QColor light(0xee, 0xf0, 0xf4);

    double saturation = 0, sum = 0, squares = 0;
    int count = 0;
    for (int y = 0; y < icon.height(); ++y) {
        for (int x = 0; x < icon.width(); ++x) {
            const QColor c = icon.pixelColor(x, y);
            if (c.alpha() < kOpaque) {
                continue;
            }
            const double luminance = qGray(c.rgb()) / 255.0;
            const int high = qMax(c.red(), qMax(c.green(), c.blue()));
            const int low = qMin(c.red(), qMin(c.green(), c.blue()));
            saturation += (high - low) / 255.0;
            sum += luminance;
            squares += luminance * luminance;
            ++count;
        }
    }
    if (count == 0) {
        return icon;
    }
    const double mean = sum / count;
    const double spread = std::sqrt(qMax(0.0, squares / count - mean * mean));
    const double coverage = double(count) / (icon.width() * icon.height());
    if (mean > kDark || spread > kMaxSpread || coverage > kMaxCoverage
        || saturation / count > kMaxSaturation) {
        return icon;
    }
    QPainter painter(&icon);
    painter.setCompositionMode(QPainter::CompositionMode_SourceIn);
    painter.fillRect(icon.rect(), light);
    return icon;
}

// A value from KDE's global settings. The generic Qt 6 build has no Plasma
// integration on Plasma 5 desktops, so the overlay reads what it needs itself.
QVariant kdeSetting(const QString &key)
{
    const QSettings kde(
        QStandardPaths::locate(QStandardPaths::GenericConfigLocation,
                               QStringLiteral("kdeglobals")),
        QSettings::IniFormat);
    return kde.value(key);
}

// The desktop's highlight color ("r,g,b" in kdeglobals), darkened if needed so
// that white text on it stays readable.
QColor accentColor()
{
    constexpr double kMaxLuminance = 0.26; // about 3.4:1 against white
    const QStringList rgb =
        kdeSetting(QStringLiteral("Colors:Selection/BackgroundNormal"))
            .toStringList();
    QColor color(0x33, 0x8c, 0xf2);
    if (rgb.size() >= 3) {
        color = QColor(rgb[0].toInt(), rgb[1].toInt(), rgb[2].toInt());
    }
    const auto linear = [](double c) { return std::pow(c, 2.2); };
    while (0.2126 * linear(color.redF()) + 0.7152 * linear(color.greenF())
               + 0.0722 * linear(color.blueF())
           > kMaxLuminance) {
        color = color.darker(104);
    }
    return color;
}

// Use the desktop's icon theme when Qt could not detect one itself.
void ensureIconTheme()
{
    const QString current = QIcon::themeName();
    if (!current.isEmpty() && current != QLatin1String("hicolor")) {
        return;
    }
    const QString theme = kdeSetting(QStringLiteral("Icons/Theme")).toString();
    QIcon::setThemeName(theme.isEmpty() ? QStringLiteral("breeze") : theme);
}

// Serves freedesktop theme icons to QML as "image://theme/<icon-name>".
// A missing icon becomes a transparent 1x1 placeholder, so QML never logs an
// error for it and can hide the image (implicitWidth <= 1).
class ThemeIconProvider : public QQuickImageProvider
{
public:
    ThemeIconProvider()
        : QQuickImageProvider(QQuickImageProvider::Pixmap) {}

    QPixmap requestPixmap(const QString &id, QSize *size,
                          const QSize &requestedSize) override
    {
        // requestedSize is already in device pixels, hence the ratio of 1.
        const int dim = requestedSize.width() > 0 ? requestedSize.width() : 48;
        QPixmap pm = QIcon::fromTheme(id).pixmap(QSize(dim, dim), 1.0);
        if (pm.isNull()) {
            pm = QPixmap(1, 1);
            pm.fill(Qt::transparent);
        } else {
            pm = QPixmap::fromImage(legibleOnDark(
                pm.toImage().convertToFormat(QImage::Format_ARGB32)));
        }
        if (size) {
            *size = pm.size();
        }
        return pm;
    }
};

// Build (or rebuild) the QQuickView for a fresh menu show. Returns a raw
// pointer owned by the QObject tree (parented to app).
QQuickView *makeView(QGuiApplication &app,
                     RadialController *controller,
                     PlatformWindow *platform)
{
    // QQuickView's parent must be a QWindow; we manage its lifetime explicitly
    // via deleteLater() on hide, so it takes no parent here (no leak).
    Q_UNUSED(app);
    auto *view = new QQuickView();
    view->setResizeMode(QQuickView::SizeRootObjectToView);
    view->resize(kOverlaySize, kOverlaySize);

    // Engine takes ownership of the provider.
    view->engine()->addImageProvider(QStringLiteral("theme"),
                                     new ThemeIconProvider);

    view->rootContext()->setContextProperty(QStringLiteral("Radial"),
                                             controller);
    view->rootContext()->setContextProperty(QStringLiteral("AccentColor"),
                                            accentColor());

    // Backend-appropriate frameless/translucent/top-most setup BEFORE loading
    // the QML so the surface role is set before first map.
    platform->configure(view, QSize(kOverlaySize, kOverlaySize));

    view->setSource(QUrl(QStringLiteral("qrc:/qml/RadialMenu.qml")));
    if (view->status() == QQuickView::Error) {
        const auto errs = view->errors();
        for (const auto &e : errs) {
            qCCritical(lcMain) << "QML error:" << e.toString();
        }
    }
    return view;
}

} // namespace

int main(int argc, char *argv[])
{
    QGuiApplication app(argc, argv);
    app.setApplicationName(QStringLiteral("mx4-radial"));
    app.setOrganizationName(QStringLiteral("usidiamond"));
    app.setApplicationVersion(QStringLiteral("0.1.0"));

    QCommandLineParser parser;
    parser.setApplicationDescription(
        QStringLiteral("MX Master 4 radial menu overlay"));
    parser.addHelpOption();
    parser.addVersionOption();
    QCommandLineOption demoOpt(
        QStringList{QStringLiteral("demo")},
        QStringLiteral("Show the menu immediately and quit on dismiss "
                       "(standalone, no daemon needed)."));
    QCommandLineOption menuOpt(
        QStringList{QStringLiteral("menu")},
        QStringLiteral("Menu id to show (default 'default')."),
        QStringLiteral("id"), QStringLiteral("default"));
    parser.addOption(demoOpt);
    parser.addOption(menuOpt);
    parser.process(app);

    const bool demo = parser.isSet(demoOpt);
    const QString cliMenuId = parser.value(menuOpt);

    ensureIconTheme();
    qmlRegisterType<RingShape>("mx4", 1, 0, "RingShape");

    // --- core objects (all parented to app -> no leaks) -------------------
    auto *haptics = new DaemonHaptics(&app);
    auto *controller = new RadialController(haptics, &app);
    auto *platform = new PlatformWindow(&app);
    auto *mpris = new MprisController(&app); // backs the press-and-hold panel

    // The currently-shown view (recreated per Show so the surface role is fresh
    // on Wayland). nullptr when hidden.
    QQuickView *view = nullptr;

    // Helper to hide & destroy the current view (and stop the media poll).
    auto hideView = [&view, mpris]() {
        if (view) {
            // Clear `view` first: hiding also deactivates the window, and
            // closeOnFocusLoss() must not treat that as an outside click.
            QQuickView *closing = view;
            view = nullptr;
            closing->hide();
            closing->deleteLater();
        }
        mpris->suspend();
    };

    // Close `shown` when another window takes focus, i.e. on a click anywhere
    // outside it. Armed only once it has been active, so an overlay the window
    // manager never focuses stays up. The check is delayed to skip the brief
    // focus flicker some window managers cause while mapping.
    auto closeOnFocusLoss = [&view](QQuickView *shown,
                                    std::function<void()> close) {
        auto wasActive = std::make_shared<bool>(false);
        QObject::connect(
            shown, &QWindow::activeChanged, shown,
            [&view, shown, wasActive, close = std::move(close)]() {
                if (shown->isActive()) {
                    *wasActive = true;
                    return;
                }
                if (!*wasActive) {
                    return;
                }
                QTimer::singleShot(kFocusLossDelayMs, shown,
                                   [&view, shown, close]() {
                    if (view == shown && !shown->isActive()) {
                        close();
                    }
                });
            });
    };

    // Helper to (re)show the menu for a given menu id (selects the config
    // section; empty/"default" -> [radial]).
    auto showView = [&](const QString &menuId) {
        if (view) {
            hideView();
        }
        // Reload config each show so live edits land without a restart. The
        // menu id selects the [radial:<id>] section (falls back to [radial]).
        MenuConfig fresh(menuId.isEmpty() ? QStringLiteral("default") : menuId);
        controller->setMenu(fresh);
        view = makeView(app, controller, platform);
        // Position (and bind to the cursor's screen) BEFORE show: an X11 WM maps
        // a Qt::Tool window at its own default first, and a post-map move is
        // unreliable / can leave the ring on the primary monitor. Placing it
        // pre-map lands it on the monitor the pointer is on.
        platform->positionForShow(view, QSize(kOverlaySize, kOverlaySize));
        closeOnFocusLoss(view, [controller]() { controller->cancel(); });
        view->show();
        view->requestActivate();
    };

    // Helper to (re)show the MPRIS media-controls panel (the hold target).
    auto showMediaView = [&]() {
        if (view) {
            hideView();
        }
        mpris->refresh(); // re-scan players + read metadata before drawing
        auto *v = new QQuickView();
        v->setResizeMode(QQuickView::SizeRootObjectToView);
        v->resize(kMediaWidth, kMediaHeight);
        v->engine()->addImageProvider(QStringLiteral("theme"),
                                       new ThemeIconProvider);
        v->rootContext()->setContextProperty(QStringLiteral("Media"), mpris);
        platform->configure(v, QSize(kMediaWidth, kMediaHeight));
        v->setSource(QUrl(QStringLiteral("qrc:/qml/MediaPanel.qml")));
        if (v->status() == QQuickView::Error) {
            for (const auto &e : v->errors()) {
                qCCritical(lcMain) << "QML error:" << e.toString();
            }
        }
        view = v;
        platform->positionForShow(view, QSize(kMediaWidth, kMediaHeight));
        closeOnFocusLoss(view, [mpris]() { mpris->dismiss(); });
        view->show();
        view->requestActivate();
    };

    // The overlay's D-Bus service (created below in non-demo mode). Declared
    // here so the dismiss wiring can notify it when the ring closes.
    OverlayService *service = nullptr;

    // controller -> dismiss wiring (Escape / commit / outside click).
    QObject::connect(controller, &RadialController::dismissRequested,
                     &app, [&]() {
        hideView();
        if (service) {
            service->notifyDismissed(); // tell the daemon the overlay closed
        }
        if (demo) {
            QTimer::singleShot(120, &app, &QGuiApplication::quit);
        }
    });

    // media panel -> same dismiss path (Escape / click-outside / close button).
    QObject::connect(mpris, &MprisController::dismissRequested,
                     &app, [&]() {
        hideView();
        if (service) {
            service->notifyDismissed();
        }
        if (demo) {
            QTimer::singleShot(120, &app, &QGuiApplication::quit);
        }
    });

    // --- D-Bus Overlay service (skipped in demo for standalone runnability) -
    if (!demo) {
        service = new OverlayService(&app);

        QObject::connect(service, &OverlayService::showRequested,
                         &app, [&](const QString &menuId) {
                             // An empty menu id from the bus falls back to the
                             // CLI default (--menu), then to [radial].
                             showView(menuId.isEmpty() ? cliMenuId : menuId);
                         });
        QObject::connect(service, &OverlayService::showMediaRequested,
                         &app, [&]() { showMediaView(); });
        QObject::connect(service, &OverlayService::hideRequested,
                         &app, [&]() {
                             hideView();
                             service->notifyDismissed();
                         });

        // Flick (thumb-slide) ring: open the ring in flick mode, then let the
        // daemon steer the highlight by direction and commit it on release.
        QObject::connect(service, &OverlayService::showFlickRequested,
                         &app, [&](const QString &menuId) {
                             showView(menuId.isEmpty() ? cliMenuId : menuId);
                             controller->beginFlick();
                         });
        QObject::connect(service, &OverlayService::flickVectorChanged,
                         controller, &RadialController::setFlickVector);
        QObject::connect(service, &OverlayService::flickCommitRequested,
                         controller, &RadialController::commitFlick);
        // Seek-scrub on the media panel (the hold target): a horizontal slide
        // previews a seek; release commits it.
        QObject::connect(service, &OverlayService::scrubRequested,
                         mpris, &MprisController::scrubBy);
        QObject::connect(service, &OverlayService::scrubCommitRequested,
                         mpris, &MprisController::commitScrub);

        // Programmatic Commit/Activate: ensure the menu is loaded (show it if
        // hidden, so the controller holds the right segments), then drive the
        // SAME commit path a user release would. The commit emits dismissed,
        // which tears the view down — full show->commit->launch, no tap needed.
        // These are plain handlers (not signals), so QtDBus never tries to relay
        // them and there is no spurious "pointers not supported" warning.
        service->setCommitHandler([&](const QString &actionId) -> bool {
            if (!view) {
                showView(cliMenuId);
            }
            return controller->commitById(actionId);
        });
        service->setActivateHandler([&](int index) -> bool {
            if (!view) {
                showView(cliMenuId);
            }
            return controller->commitByIndex(index);
        });

        // Bridge the controller's choice out over the bus.
        QObject::connect(controller, &RadialController::actionChosen,
                         service, &OverlayService::ActionChosen);

        QDBusConnection bus = QDBusConnection::sessionBus();
        if (!bus.isConnected()) {
            qCWarning(lcMain) << "no session bus; running headless idle";
        } else {
            if (!bus.registerObject(
                    QString::fromLatin1(OverlayService::objectPath()),
                    service,
                    QDBusConnection::ExportScriptableContents)) {
                qCWarning(lcMain) << "failed to register D-Bus object"
                                  << OverlayService::objectPath();
            }
            if (!bus.registerService(
                    QString::fromLatin1(OverlayService::busName()))) {
                // We own a name distinct from the daemon's, so a failure here
                // means another overlay instance is already running. The object
                // is still exported on this connection; log & continue.
                qCWarning(lcMain) << "could not own bus name"
                                  << OverlayService::busName()
                                  << "(another overlay running?); object still"
                                  << "exported";
            } else {
                qCInfo(lcMain) << "registered" << OverlayService::busName()
                               << "waiting for Show()";
            }
        }
    }

    // --- run --------------------------------------------------------------
    if (demo) {
        // Show immediately. A safety timer auto-dismisses so the process never
        // hangs forever in a headless CI even if no input arrives.
        showView(cliMenuId);
        QTimer::singleShot(15000, &app, [&]() {
            qCInfo(lcMain) << "demo safety timeout; dismissing";
            controller->cancel();
        });
    }

    return app.exec();
}
