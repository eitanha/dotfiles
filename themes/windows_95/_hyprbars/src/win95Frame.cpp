#include "win95Frame.hpp"

#include <hyprland/src/Compositor.hpp>
#include <hyprland/src/desktop/view/window/Window.hpp>
#include <hyprland/src/desktop/view/window/WindowPresentation.hpp>
#include <hyprland/src/managers/fullscreen/FullscreenController.hpp>
#include <hyprland/src/render/OpenGL.hpp>
#include <hyprland/src/render/Renderer.hpp>
#include <hyprland/src/render/WindowRenderPresentation.hpp>

#include <cmath>

#include "globals.hpp"

using namespace Render::GL;

// below the bar (10005) and Hyprland's border (10000): the frame goes around both
constexpr int FRAME_PRIORITY = 9000;
constexpr auto ALL_EDGES     = DECORATION_EDGE_TOP | DECORATION_EDGE_BOTTOM | DECORATION_EDGE_LEFT | DECORATION_EDGE_RIGHT;

CWin95Frame::CWin95Frame(PHLWINDOW pWindow) : IHyprWindowDecoration(pWindow), m_window(pWindow) {
    ;
}

int CWin95Frame::width() {
    const auto PWINDOW = m_window.lock();
    if (!PWINDOW || !validMapped(PWINDOW))
        return 0;

    if ((PWINDOW->m_workspace && Fullscreen::controller()->getFullscreenModes(PWINDOW).internal == Fullscreen::FSMODE_FULLSCREEN) ||
        !PWINDOW->m_ruleApplicator->decorate().valueOrDefault())
        return 0;

    return std::max<int>(0, g_pGlobalState->config.win95Frame->value());
}

SDecorationPositioningInfo CWin95Frame::getPositioningInfo() {
    const int                  W = width();

    SDecorationPositioningInfo info;
    info.priority       = FRAME_PRIORITY;
    info.policy         = DECORATION_POSITION_STICKY;
    info.desiredExtents = {{W, W}, {W, W}};
    info.reserved       = true;
    info.edges          = ALL_EDGES;
    m_lastWidth         = W;
    return info;
}

void CWin95Frame::onPositioningReply(const SDecorationPositioningReply& reply) {
    m_assignedGeometry = reply.assignedGeometry;
}

CBox CWin95Frame::assignedBoxGlobal(const Vector2D& workspaceOffset) {
    CBox box = m_assignedGeometry;
    box.translate(g_pDecorationPositioner->getEdgeDefinedPoint(ALL_EDGES, m_window.lock()));
    return box.translate(workspaceOffset);
}

void CWin95Frame::draw(Render::CRenderContext& ctx, PHLMONITOR pMonitor, float const& a, const Render::SWindowRenderPresentation& presentation) {
    const int W = width();
    if (W <= 0 || W != m_lastWidth)
        return;

    CBox box = assignedBoxGlobal(presentation.workspaceOffset).translate(-pMonitor->m_position + presentation.floatingOffset);
    if (box.w <= 2 * W || box.h <= 2 * W)
        return;

    Render::IHyprRenderer::addPassElement(ctx, makeUnique<CWin95FramePassElement>(CWin95FramePassElement::SData{box, W, a}));
}

eDecorationType CWin95Frame::getDecorationType() {
    return DECORATION_CUSTOM;
}

void CWin95Frame::updateWindow(PHLWINDOW) {
    // fullscreen, a decorate rule or the config changed the width
    if (width() != m_lastWidth)
        g_pDecorationPositioner->repositionDeco(this);
    damageEntire();
}

void CWin95Frame::damageEntire() {
    const auto PWINDOW = m_window.lock();
    if (!PWINDOW || !validMapped(PWINDOW))
        return;

    g_pHyprRenderer->damageBox(assignedBoxGlobal(PWINDOW->presentation().renderPresentation().workspaceOffset).expand(2));
}

eDecorationLayer CWin95Frame::getDecorationLayer() {
    return DECORATION_LAYER_OVER;
}

uint64_t CWin95Frame::getDecorationFlags() {
    return DECORATION_PART_OF_MAIN_WINDOW;
}

std::string CWin95Frame::getDisplayName() {
    return "Win95Frame";
}

CWin95FramePassElement::CWin95FramePassElement(const SData& data) : m_data(data) {
    ;
}

// Win95's raised window frame, from the outside in:
//   light gray / black      (top-left / bottom-right)
//   white      / dark gray
//   face gray for the rest
// The bottom and right lines run the full length, so they own the
// bottom-left and top-right corners, as in Win95.
std::vector<UP<IPassElement>> CWin95FramePassElement::draw(Render::CRenderContext& ctx) {
    const auto   PMONITOR = ctx.m_data.pMonitor.lock();
    const double SCALE    = PMONITOR ? PMONITOR->m_scale : 1.0;

    CBox         outer = m_data.box.copy().scale(SCALE).round();
    // one bevel line: a quarter of the frame, whole device pixels
    const double U    = std::max(1.0, std::round(m_data.width * SCALE / 4.0));
    const double FULL = std::round(m_data.width * SCALE);

    auto         rect = [&](double x, double y, double w, double h, CHyprColor col) {
        if (w <= 0 || h <= 0)
            return;
        col.a *= m_data.a;
        g_pHyprOpenGL->renderRect(ctx, CBox{x, y, w, h}, col, {});
    };

    const CHyprColor FACE(0xFFC0C0C0), LIGHT(0xFFC0C0C0), WHITE(0xFFFFFFFF), SHADOW(0xFF808080), DARK(0xFF000000);

    // face: the whole ring
    rect(outer.x, outer.y, outer.w, FULL, FACE);
    rect(outer.x, outer.y + outer.h - FULL, outer.w, FULL, FACE);
    rect(outer.x, outer.y + FULL, FULL, outer.h - 2 * FULL, FACE);
    rect(outer.x + outer.w - FULL, outer.y + FULL, FULL, outer.h - 2 * FULL, FACE);

    auto bevel = [&](double inset, CHyprColor tl, CHyprColor br) {
        const double X = outer.x + inset, Y = outer.y + inset, W = outer.w - 2 * inset, H = outer.h - 2 * inset;
        rect(X, Y, W, U, tl);         // top
        rect(X, Y, U, H, tl);         // left
        rect(X, Y + H - U, W, U, br); // bottom
        rect(X + W - U, Y, U, H, br); // right
    };
    bevel(0, LIGHT, DARK);
    if (FULL >= 2 * U)
        bevel(U, WHITE, SHADOW);

    return {};
}
