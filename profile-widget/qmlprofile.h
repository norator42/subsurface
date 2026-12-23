// SPDX-License-Identifier: GPL-2.0
#ifndef QMLPROFILE_H
#define QMLPROFILE_H

#include "core/subsurface-qt/divelistnotifier.h"
#include <QImage>
#include <QQuickPaintedItem>
#include <QTimer>
#include <memory>

class ProfileScene;

class QMLProfile : public QQuickPaintedItem
{
	Q_OBJECT
	Q_PROPERTY(int diveId MEMBER m_diveId WRITE setDiveId)
	Q_PROPERTY(int numDC READ numDC NOTIFY numDCChanged)
	Q_PROPERTY(qreal devicePixelRatio READ devicePixelRatio WRITE setDevicePixelRatio NOTIFY devicePixelRatioChanged)
	// AI-generated
	Q_PROPERTY(int dc MEMBER m_dc WRITE setDC NOTIFY dcChanged)
	// The zoom only affects the time axis. The position is between 0 (start of the dive) and 1 (end).
	Q_PROPERTY(qreal zoom MEMBER m_zoom WRITE setZoom NOTIFY zoomChanged)
	Q_PROPERTY(qreal zoomedPosition MEMBER m_zoomedPosition WRITE setZoomedPosition NOTIFY zoomedPositionChanged)
	Q_PROPERTY(bool fitDepth MEMBER m_fitDepth) // scale the depth axis to the dive
	Q_PROPERTY(int maxTime READ maxTime NOTIFY plotChanged) // length of the time axis in seconds when not zoomed
	Q_PROPERTY(QRectF plotRegion READ plotRegion NOTIFY plotChanged) // area inside of the axes as fraction of the item

public:
	explicit QMLProfile(QQuickItem *parent = 0);
	~QMLProfile();

	void paint(QPainter *painter);

	int diveId() const;
	void setDiveId(int diveId);
	qreal devicePixelRatio() const;
	void setDevicePixelRatio(qreal dpr);
	void setDC(int dc);
	void setZoom(qreal value);
	void setZoomedPosition(qreal value);
	int maxTime() const;
	QRectF plotRegion() const;
	Q_INVOKABLE QStringList details(int time) const; // the values shown in the info box on the desktop
	Q_INVOKABLE void nextDC();
	Q_INVOKABLE void prevDC();

public slots:
	void setMargin(int margin);
	void screenChanged(QScreen *screen);
	void triggerUpdate();

private:
	int m_diveId;
	int m_dc;
	qreal m_devicePixelRatio;
	int m_margin;
	bool m_fitDepth;
	qreal m_zoom, m_zoomedPosition;
	bool m_zoomOnly; // only the zoom changed, no need to recalculate the profile
	// Drawing the profile is too slow to follow a finger on a phone. Therefore, while the zoom
	// is changing, move and stretch the last image and redraw when the finger rests.
	QImage m_image, m_overview; // last image and last image without zoom
	qreal m_imageZoom, m_imagePosition;
	QTimer m_redrawTimer;
	bool m_redraw;
	void drawPreview(QPainter *painter) const;
	void zoomUpdated();
	bool m_recalculate; // the plot data is outdated
	std::unique_ptr<ProfileScene> m_profileWidget;
	void createProfileView();
	void rotateDC(int dir);
	int numDC() const;

private slots:
	void divesChanged(const QVector<dive *> &dives, DiveField);

signals:
	void rightAlignedChanged();
	void devicePixelRatioChanged();
	void dcChanged();
	void zoomChanged();
	void zoomedPositionChanged();
	void plotChanged();
	void numDCChanged();
};

#endif // QMLPROFILE_H
