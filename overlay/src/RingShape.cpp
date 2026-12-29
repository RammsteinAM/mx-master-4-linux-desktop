#include "RingShape.h"

#include <QLinearGradient>
#include <QPainter>
#include <QPainterPath>
#include <QPainterPathStroker>
#include <QPen>
#include <QRadialGradient>
#include <QtMath>

namespace mx4 {

namespace {
constexpr qreal kFullCircle = 360.0;
constexpr qreal kShadowDrop = 5.0;     // shadow offset below the ring
constexpr qreal kShadowOpacity = 0.36; // at its darkest

QRectF circleRect(qreal radius)
{
    return {-radius, -radius, 2 * radius, 2 * radius};
}

// Half-angle (degrees) left at `radius` once `margin` pixels are taken off
// each side. A constant margin in pixels keeps the sides of neighbouring
// segments parallel instead of fanning out.
qreal halfAngle(qreal sweep, qreal margin, qreal radius)
{
    const qreal taken = qAsin(qBound(0.0, margin / qMax(radius, 1.0), 1.0));
    return qMax(0.0, sweep / 2 - qRadiansToDegrees(taken));
}
} // namespace

RingShape::RingShape(QQuickItem *parent)
    : QQuickPaintedItem(parent)
{
    setAntialiasing(true);
    connect(this, &RingShape::shapeChanged, this, [this]() { update(); });
}

QPainterPath RingShape::shapePath() const
{
    QPainterPath path;
    if (m_sweep >= kFullCircle) {
        path.setFillRule(Qt::OddEvenFill);
        path.addEllipse(circleRect(m_outerRadius));
        if (m_innerRadius > 0) {
            path.addEllipse(circleRect(m_innerRadius));
        }
        return path;
    }

    // Build the segment smaller by the corner radius, then grow it back with a
    // round-joined outline: that rounds all four corners evenly.
    const qreal r = m_cornerRadius;
    const qreal outer = m_outerRadius - r;
    const qreal inner = m_innerRadius + r;
    const qreal outerHalf = halfAngle(m_sweep, m_inset + r, outer);
    const qreal innerHalf = halfAngle(m_sweep, m_inset + r, inner);
    // QPainterPath angles: 90 = 12 o'clock, positive = counter-clockwise.
    path.arcMoveTo(circleRect(outer), 90 + outerHalf);
    path.arcTo(circleRect(outer), 90 + outerHalf, -2 * outerHalf);
    path.arcTo(circleRect(inner), 90 - innerHalf, 2 * innerHalf);
    path.closeSubpath();
    if (r <= 0) {
        return path;
    }
    QPainterPathStroker grow;
    grow.setWidth(2 * r);
    grow.setJoinStyle(Qt::RoundJoin);
    return path.united(grow.createStroke(path)).simplified();
}

void RingShape::paintShadow(QPainter *painter) const
{
    const qreal reach = m_outerRadius + m_shadowSize;
    const QPointF center(0, kShadowDrop);
    QRadialGradient shadow(center, reach);
    // Quadratic falloff looks like a real blur. It starts just inside the edge
    // so the dropped side has no flat band below the ring.
    constexpr int kSteps = 8;
    const qreal edge = (m_outerRadius - kShadowDrop) / reach;
    for (int i = 0; i <= kSteps; ++i) {
        const qreal t = qreal(i) / kSteps;
        shadow.setColorAt(edge + (1 - edge) * t,
                          QColor::fromRgbF(0, 0, 0,
                                           kShadowOpacity * (1 - t) * (1 - t)));
    }
    // Only outside the shape, so a translucent fill is not darkened.
    QPainterPath outside;
    outside.setFillRule(Qt::OddEvenFill);
    outside.addEllipse(center, reach, reach);
    outside.addEllipse(circleRect(m_outerRadius - 0.5));
    painter->fillPath(outside, shadow);
}

void RingShape::paint(QPainter *painter)
{
    painter->setRenderHint(QPainter::Antialiasing);
    painter->translate(width() / 2, height() / 2);
    if (m_shadowSize > 0) {
        paintShadow(painter);
    }
    const QPainterPath path = shapePath();
    QLinearGradient fill(0, -m_outerRadius, 0,
                         m_sweep >= kFullCircle ? m_outerRadius
                                                : -m_innerRadius);
    fill.setColorAt(0, m_topColor);
    fill.setColorAt(1, m_bottomColor);
    painter->fillPath(path, fill);
    if (m_borderColor.alpha() > 0) {
        painter->strokePath(path, QPen(m_borderColor, 1));
    }
}

} // namespace mx4
