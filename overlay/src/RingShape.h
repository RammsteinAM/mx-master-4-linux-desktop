#ifndef MX4_RINGSHAPE_H
#define MX4_RINGSHAPE_H

#include <QColor>
#include <QQuickPaintedItem>

namespace mx4 {

/**
 * One anti-aliased shape of the Actions Ring, centered in the item: a disc, a
 * full ring, or a ring segment with rounded corners.
 *
 * Painted with QPainter rather than QtQuick.Shapes: Shapes triangulates curves,
 * which leaves jagged edges without multisampling and pinholes where
 * translucent triangles meet. The result is cached in a texture and repainted
 * only when a property changes; animating rotation, scale or opacity does not
 * repaint.
 *
 * Owned by the QML scene; paint() runs on the render thread while the GUI
 * thread is blocked (the QQuickPaintedItem contract), so it needs no locking.
 */
class RingShape : public QQuickPaintedItem
{
    Q_OBJECT
    // Radii in logical pixels. innerRadius 0 makes a disc.
    Q_PROPERTY(qreal innerRadius MEMBER m_innerRadius NOTIFY shapeChanged)
    Q_PROPERTY(qreal outerRadius MEMBER m_outerRadius NOTIFY shapeChanged)
    // Angular width in degrees, centered on 12 o'clock. 360 = full ring.
    Q_PROPERTY(qreal sweep MEMBER m_sweep NOTIFY shapeChanged)
    // Segment only: space left to each neighbour, and corner rounding.
    Q_PROPERTY(qreal inset MEMBER m_inset NOTIFY shapeChanged)
    Q_PROPERTY(qreal cornerRadius MEMBER m_cornerRadius NOTIFY shapeChanged)
    // Vertical fill gradient; set both to the same color for a flat fill.
    Q_PROPERTY(QColor topColor MEMBER m_topColor NOTIFY shapeChanged)
    Q_PROPERTY(QColor bottomColor MEMBER m_bottomColor NOTIFY shapeChanged)
    Q_PROPERTY(QColor borderColor MEMBER m_borderColor NOTIFY shapeChanged)
    // Soft shadow around outerRadius (0 = none).
    Q_PROPERTY(qreal shadowSize MEMBER m_shadowSize NOTIFY shapeChanged)

public:
    explicit RingShape(QQuickItem *parent = nullptr);

    void paint(QPainter *painter) override;

signals:
    void shapeChanged();

private:
    QPainterPath shapePath() const;
    void paintShadow(QPainter *painter) const;

    qreal m_innerRadius = 0;
    qreal m_outerRadius = 100;
    qreal m_sweep = 360;
    qreal m_inset = 0;
    qreal m_cornerRadius = 0;
    qreal m_shadowSize = 0;
    QColor m_topColor = Qt::black;
    QColor m_bottomColor = Qt::black;
    QColor m_borderColor = Qt::transparent;
};

} // namespace mx4

#endif // MX4_RINGSHAPE_H
