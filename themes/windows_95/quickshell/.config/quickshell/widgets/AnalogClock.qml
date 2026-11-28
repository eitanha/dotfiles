// The Date/Time Properties clock face: 60 minute dots, teal hour blocks,
// teal diamond hour and minute hands and a thin black second hand.

import QtQuick
import qs

Canvas {
    id: root

    property date time

    onTimeChanged: requestPaint()
    onWidthChanged: requestPaint()

    onPaint: {
        const ctx = getContext("2d");
        ctx.reset();
        const u = Theme.u, c = width / 2, r = c - 2 * u;
        const at = (turns, len) => [c + Math.sin(turns * 2 * Math.PI) * len,
                                    c - Math.cos(turns * 2 * Math.PI) * len];

        // face: dots for minutes, raised teal blocks for hours
        for (let i = 0; i < 60; i++) {
            const [x, y] = at(i / 60, r - 2 * u);
            if (i % 5 === 0) {
                const s = 3 * u;
                ctx.fillStyle = Theme.white.toString();
                ctx.fillRect(x - s / 2, y - s / 2, s, s);
                ctx.fillStyle = Theme.dark.toString();
                ctx.fillRect(x - s / 2 + u, y - s / 2 + u, s - u, s - u);
                ctx.fillStyle = "#008080";
                ctx.fillRect(x - s / 2 + u / 2, y - s / 2 + u / 2, s - u, s - u);
            } else {
                ctx.fillStyle = Theme.dark.toString();
                ctx.fillRect(x - u / 2, y - u / 2, u, u);
            }
        }

        // a diamond hand from the center out to `len`
        const hand = (turns, len, halfWidth) => {
            const [tx, ty] = at(turns, len);
            const [bx, by] = at(turns + 0.5, len * 0.15);
            const [lx, ly] = at(turns - 0.25, halfWidth);
            const [rx, ry] = at(turns + 0.25, halfWidth);
            ctx.beginPath();
            ctx.moveTo(tx, ty);
            ctx.lineTo(lx, ly);
            ctx.lineTo(bx, by);
            ctx.lineTo(rx, ry);
            ctx.closePath();
            ctx.fillStyle = "#008080";
            ctx.fill();
            ctx.lineWidth = u / 2;
            ctx.strokeStyle = Theme.dark.toString();
            ctx.stroke();
        };

        const h = time.getHours() % 12, m = time.getMinutes(), s = time.getSeconds();
        hand((h + m / 60) / 12, r * 0.5, 3 * u);
        hand((m + s / 60) / 60, r * 0.78, 2.5 * u);

        const [sx, sy] = at(s / 60, r * 0.85);
        ctx.beginPath();
        ctx.moveTo(c, c);
        ctx.lineTo(sx, sy);
        ctx.lineWidth = u / 2;
        ctx.strokeStyle = Theme.dark.toString();
        ctx.stroke();
    }
}
