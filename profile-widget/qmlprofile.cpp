// SPDX-License-Identifier: GPL-2.
#include "qmlprofile.h"
#include "profilescene.h"
#include "divecartesianaxis.h"
#include "diveeventitem.h"
#include "divetextitem.h"
#include "mobile-widgets/qmlmanager.h"
#include "core/divelist.h"
#include "core/errorhelper.h"
#include "core/subsurface-float.h"
#include "core/metrics.h"
#include "core/subsurface-string.h"
#include <QPainter>
#include <QTransform>
#include <QScreen>
#include <QElapsedTimer>

QMLProfile::QMLProfile(QQuickItem *parent) :
	QQuickPaintedItem(parent),
	m_diveId(0),
	m_dc(0),
	m_devicePixelRatio(1.0),
	m_margin(0),
	m_fitDepth(false),
	m_zoom(1.0),
	m_zoomedPosition(0.0),
	m_zoomOnly(false),
	m_imageZoom(1.0),
	m_imagePosition(0.0),
	m_redraw(false),
	m_recalculate(true)
{
	createProfileView();
	m_redrawTimer.setSingleShot(true);
	m_redrawTimer.setInterval(100);
	connect(&m_redrawTimer, &QTimer::timeout, this, [this] {
		if (!m_zoomOnly)
			return; // has already been redrawn
		m_redraw = true;
		update();
	});
	setAntialiasing(true);
	setFlags(QQuickItem::ItemClipsChildrenToShape | QQuickItem::ItemHasContents );
	connect(QMLManager::instance(), &QMLManager::sendScreenChanged, this, &QMLProfile::screenChanged);
	connect(&diveListNotifier, &DiveListNotifier::divesChanged, this, &QMLProfile::divesChanged);
	setDevicePixelRatio(QMLManager::instance()->lastDevicePixelRatio());
}

QMLProfile::~QMLProfile()
{
}

void QMLProfile::createProfileView()
{
	m_profileWidget.reset(new ProfileScene(m_devicePixelRatio * 0.8, false, false));
}

// Recalculate and redraw the profile
void QMLProfile::triggerUpdate()
{
	m_zoomOnly = false;
	m_recalculate = true;
	update();
}

void QMLProfile::paint(QPainter *painter)
{
	QElapsedTimer timer;
	if (verbose)
		timer.start();

	// let's look at the intended size of the content and scale our scene accordingly
	// for some odd reason the painter transformation is set up to scale by the dpr - which results
	// in applying that dpr scaling twice. So we hard-code it here to be the identity matrix
	QRect painterRect = painter->viewport();
	painter->resetTransform();
	if (m_diveId < 0)
		return;
	struct dive *d = divelog.dives.get_by_uniq_id(m_diveId);
	if (!d)
		return;

	if (m_zoomOnly && !m_redraw && m_image.size() == painterRect.size()) {
		drawPreview(painter);
		return;
	}

	if (!m_zoomOnly)
		m_overview = QImage();
	m_image = QImage(painterRect.size(), QImage::Format_ARGB32_Premultiplied);
	QPainter imagePainter(&m_image);
	m_profileWidget->fitDepth = m_fitDepth;
	m_profileWidget->draw(&imagePainter, m_image.rect(), d, m_dc, nullptr, false, m_zoomOnly, m_zoom, m_zoomedPosition);
	imagePainter.end();
	painter->drawImage(painterRect, m_image);
	m_imageZoom = m_zoom;
	m_imagePosition = m_zoomedPosition;
	if (nearly_equal(m_zoom, 1.0))
		m_overview = m_image;
	m_redraw = false;
	m_zoomOnly = false;
	m_recalculate = false;
	// This is called by the render thread, therefore don't emit the signal directly.
	QMetaObject::invokeMethod(this, &QMLProfile::plotChanged, Qt::QueuedConnection);
}

// AI-generated
void QMLProfile::drawPreview(QPainter *painter) const
{
	painter->setCompositionMode(QPainter::CompositionMode_Source); // the images are opaque

	// everything between the axes including the labels of the time axis
	QRectF area = m_profileWidget->profileRegion;
	area.setBottom(m_profileWidget->diveComputerText->y());
	// don't paint anything twice, this has to be fast
	painter->setClipRegion(QRegion(m_image.rect()) - area.toAlignedRect());
	painter->drawImage(0, 0, m_image);
	QRegion missing(area.toAlignedRect());
	const qreal start = (1.0 - 1.0 / m_zoom) * m_zoomedPosition;
	auto draw = [&] (const QImage &image, qreal imageZoom, qreal imagePosition) {
		if (image.size() != m_image.size())
			return;
		const qreal imageStart = (1.0 - 1.0 / imageZoom) * imagePosition;
		const QRectF target(area.x() + (imageStart - start) * m_zoom * area.width(), area.y(),
				    area.width() * m_zoom / imageZoom, area.height());
		painter->setClipRegion(missing);
		painter->drawImage(target, image, area);
		missing -= target.toRect();
	};
	draw(m_image, m_imageZoom, m_imagePosition);
	draw(m_overview, 1.0, 0.0); // fills the parts that are missing in the last image
}

void QMLProfile::zoomUpdated()
{
	m_zoomOnly = !m_recalculate;
	m_redrawTimer.start();
	update();
}

void QMLProfile::setMargin(int margin)
{
	m_margin = margin;
}

int QMLProfile::diveId() const
{
	return m_diveId;
}

void QMLProfile::setDiveId(int diveId)
{
	m_diveId = diveId;
	m_zoomOnly = false;
	m_recalculate = true;
	emit numDCChanged();
}

qreal QMLProfile::devicePixelRatio() const
{
	return m_devicePixelRatio;
}

void QMLProfile::setDevicePixelRatio(qreal dpr)
{
	if (dpr != m_devicePixelRatio) {
		m_devicePixelRatio = dpr;
		// Recreate the view to redraw the text items with the new scale.
		createProfileView();
		emit devicePixelRatioChanged();
	}
}

// AI-generated
void QMLProfile::setDC(int dc)
{
	if (dc == m_dc)
		return;
	m_dc = dc;
	emit dcChanged();
	triggerUpdate();
}

void QMLProfile::setZoom(qreal value)
{
	if (nearly_equal(value, m_zoom))
		return;
	m_zoom = value;
	emit zoomChanged();
	zoomUpdated();
}

void QMLProfile::setZoomedPosition(qreal value)
{
	if (value == m_zoomedPosition)
		return;
	m_zoomedPosition = value;
	emit zoomedPositionChanged();
	zoomUpdated();
}

int QMLProfile::maxTime() const
{
	return m_profileWidget->empty ? 0 : m_profileWidget->maxtime;
}

QRectF QMLProfile::plotRegion() const
{
	const QSizeF size = m_profileWidget->sceneRect().size();
	if (m_profileWidget->empty || size.isEmpty())
		return QRectF();
	const QRectF &r = m_profileWidget->profileRegion;
	return QRectF(r.x() / size.width(), r.y() / size.height(), r.width() / size.width(), r.height() / size.height());
}

QStringList QMLProfile::details(int time) const
{
	QStringList res;
	const struct dive *d = divelog.dives.get_by_uniq_id(m_diveId);
	// before the profile is redrawn, the plot data may belong to a different dive
	if (!d || m_recalculate || m_profileWidget->empty)
		return res;
	for (const std::string &line: get_plot_details_new(d, m_profileWidget->plotInfo, time).second)
		res.append(QString::fromStdString(line));
	// as on the desktop, add the events whose icon is at this position
	const double x = m_profileWidget->timeAxis->posAtValue(time);
	for (const DiveEventItem *item: m_profileWidget->eventItems) {
		const QRectF rect = item->sceneBoundingRect();
		if (item->isVisible() && x >= rect.left() && x <= rect.right())
			res.append(item->toolTip().section("&nbsp;", 1).trimmed()); // without the icon
	}
	return res;
}

void QMLProfile::screenChanged(QScreen *screen)
{
	setDevicePixelRatio(screen->devicePixelRatio());
}

void QMLProfile::divesChanged(const QVector<dive *> &dives, DiveField)
{
	for (struct dive *d: dives) {
		if (d->id == m_diveId) {
			report_info("dive #%d changed, trigger profile update", d->number);
			triggerUpdate();
			return;
		}
	}
}

void QMLProfile::nextDC()
{
	rotateDC(1);
}

void QMLProfile::prevDC()
{
	rotateDC(-1);
}

void QMLProfile::rotateDC(int dir)
{
	struct dive *d = divelog.dives.get_by_uniq_id(m_diveId);
	if (!d)
		return;
	int numDC = d->number_of_computers();
	if (numDC == 1)
		return;
	setDC((m_dc + dir + numDC) % numDC);
}

int QMLProfile::numDC() const
{
	struct dive *d = divelog.dives.get_by_uniq_id(m_diveId);
	return d ? d->number_of_computers() : 0;
}
