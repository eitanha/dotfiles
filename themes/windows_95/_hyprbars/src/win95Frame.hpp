#pragma once

// A Win95 window frame: a raised 3D bevel around the window and its bar, in
// place of Hyprland's flat border. Enabled by plugin:hyprbars:win95_frame
// (its width in px, 0 = off).

#include <hyprland/src/render/decorations/IHyprWindowDecoration.hpp>
#include <hyprland/src/render/pass/PassElement.hpp>

class CWin95Frame : public IHyprWindowDecoration {
  public:
    CWin95Frame(PHLWINDOW);
    virtual ~CWin95Frame() = default;

    virtual SDecorationPositioningInfo getPositioningInfo() override;
    virtual void                       onPositioningReply(const SDecorationPositioningReply& reply) override;
    virtual void                       draw(Render::CRenderContext& ctx, PHLMONITOR, float const& a, const Render::SWindowRenderPresentation& presentation) override;
    virtual eDecorationType            getDecorationType() override;
    virtual void                       updateWindow(PHLWINDOW) override;
    virtual void                       damageEntire() override;
    virtual eDecorationLayer           getDecorationLayer() override;
    virtual uint64_t                   getDecorationFlags() override;
    virtual std::string                getDisplayName() override;

    // the configured width, or 0 when this window shouldn't have a frame
    int width();

  private:
    PHLWINDOWREF m_window;
    CBox         m_assignedGeometry = {0};
    int          m_lastWidth        = -1;

    CBox         assignedBoxGlobal(const Vector2D& workspaceOffset);
};

class CWin95FramePassElement : public IPassElement {
  public:
    struct SData {
        CBox  box;       // the frame's outer box, monitor-local logical px
        int   width = 0; // frame width, logical px
        float a     = 1.F;
    };

    CWin95FramePassElement(const SData& data);
    virtual ~CWin95FramePassElement() = default;

    virtual std::vector<UP<IPassElement>> draw(Render::CRenderContext& ctx) override;
    virtual bool                          needsLiveBlur(Render::CRenderContext&) override {
        return false;
    }
    virtual bool needsPrecomputeBlur(Render::CRenderContext&) override {
        return false;
    }
    virtual std::optional<CBox> boundingBox(Render::CRenderContext&) override {
        return m_data.box;
    }
    virtual const char* passName() override {
        return "CWin95FramePassElement";
    }
    virtual ePassElementType type() override {
        return EK_CUSTOM;
    }

  private:
    SData m_data;
};
