using System;
using System.Drawing;
using System.Drawing.Drawing2D;
partial class Palmshift
{
    void Filters(Graphics g)
    {
        if (page == "filters")
        {
            var values = new[] { T(types[filter]),
                                 brand==0 ? T("all") : brands[brand],
                                 orders[sort],
                                 onlyFav ? T("yes") : T("no"),
                                 affordable ? T("yes") : T("no"),
                                 search == "" ? T("query") : search,
                                 "",
                                 Grid().Length.ToString(culture), LanguageName() };
            for (int i = 0; i < 9; i++)
            {
                int y = 135 + i * 86;
                bool on = i == cursor;
                Box(g, 22, y, 468, 77, on ? mint : "#192E37");
                Fit(g, Options()[i], 36, y + 25, 207, 21, on ? dark : white);
                Fit(g, (i < 5 || i == 8 ? "‹  " : "") + values[i] + (i < 5 || i == 8 ? "  ›" : ""), 248, y + 26, 233, 20, on ? dark : mint);
            }
            Text(g, T("change"), 26, 926, 22, mint, true);
            Text(g, T("grid"), 26, 963, 19, faint);
        }
        else
        {
            Box(g, 22, 146, 468, 95, "#1C3039");
            Fit(g, draft + "_", 37, 173, 433, 32, white);
            for (int i = 0; i < 39; i++)
            {
                int x = 22 + (i < 36 ? i % 6 * 79 : (i - 36) * 158), y = 273 + i / 6 * 86;
                bool on = cursor == i;
                Box(g, x, y, i < 36 ? 72 : 151, 78, on ? mint : "#1C3039");
                Fit(g, i < 36 ? chars[i].ToString() : new[] { T("space"), T("delete"), T("search") }[i - 36],
                     x + (i < 36 ? 23 : 19), y + 22, i < 36 ? 46 : 121, i < 36 ? 25 : 21, on ? dark : white);
            }
            Text(g, T("hint"), 24, 902, 22, mint, true);
            Text(g, T("cancelHint"), 24, 954, 20, faint, true);
        }
    }
    static void Illustrate(Graphics g, int id, int x, int y, int w, int h)
    {
        var saved = g.Save();
        g.TranslateTransform(x, y);
        g.ScaleTransform(w / 460f, h / 300f);
        g.SetClip(new Rectangle(0, 0, 460, 300));
        int seed = 0;
        foreach (char ch in ids[id])
            seed = (seed * 31 + ch) % 60013;
        string kind = classes[id];
        bool van = kind == "vans", truck = kind == "pickup",
             tall = van || kind == "suv" || truck || kind == "offroad",
             fast = kind == "sports" || kind == "super", shorter = kind == "compact";
        string[] colors = { "#FF774A", "#FFB936", "#39C9BF", "#64A1FF", "#E4566C", "#C6D9E7", "#A890FF", "#A9D566" };
        Color body = C(colors[seed % 8]);
        Color shade = Color.FromArgb(body.R / 3, body.G / 3, body.B / 3);
        using (var back = new LinearGradientBrush(new Rectangle(0, 0, 460, 300),
                                                  Color.FromArgb(42 + body.R / 6, 49 + body.G / 6, 63 + body.B / 6),
                                                  C("#101B24"), 90f)) g.FillRectangle(back, 0, 0, 460, 300);
        using (var halo = new SolidBrush(Color.FromArgb(38, body))) g.FillEllipse(halo, 230, -28, 250, 250);
        using (var b = new SolidBrush(Color.FromArgb(80, body))) g.FillRectangle(b, 0, 213, 460, 2);
        Text(g, T(kind).ToUpper(culture), 17, 11, 21, white, true);
        Text(g, "N° " + (id + 1).ToString("000"), 442, 11, 20, white, true, true);
        using (var b = new SolidBrush(Color.FromArgb(160, 0, 0, 0))) g.FillEllipse(b, 18, 211, 424, 24);
        int top = (van    ? 67
                   : tall ? 88
                   : fast ? 122
                          : 102) +
                  seed % 11,
            baseY = tall ? 187 : 198, hood = fast ? 159 : 144, front = shorter ? 333 : 363, rear = shorter ? 126 : 100;
        int l = shorter ? 75 : 33, r = shorter ? 390 : 428,
            cab = truck  ? 172
                  : van  ? l + 15
                  : tall ? l + 28
                  : fast ? 164
                         : 117,
            roof = van    ? 294
                   : fast ? 249
                          : 263 + (seed % 17);
        Point[] chassis = { new Point(l, baseY),         new Point(l - 3, hood + 7),
                            new Point(l + 9, hood - 5),  new Point(cab - 12, hood - 10),
                            new Point(cab, top + 6),     new Point(cab + 12, top),
                            new Point(roof, top),        new Point(roof + 17, top + 5),
                            new Point(344, hood - 6),    new Point(r - 23, hood + 4),
                            new Point(r - 2, hood + 14), new Point(r + 2, baseY - 6),
                            new Point(r - 4, baseY),     new Point(l, baseY + 2) };
        if (!tall)
        {
            chassis[3] = new Point(l + 55, hood - 12);
            chassis[4] = new Point(cab, top + 3);
        }
        using (var paint = new LinearGradientBrush(new Rectangle(0, top, 460, baseY - top + 6), body, shade, 90f))
        {
            paint.InterpolationColors = new ColorBlend { Colors = new[] { Color.White, body, body, shade, body },
                                                         Positions = new[] { 0f, .07f, .57f, .9f, 1f } };
            g.FillPolygon(paint, chassis);
        }
        using (var line = new Pen(Color.FromArgb(155, 255, 255, 255), 2)) g.DrawLines(line, chassis);
        int split = truck ? 223 : van ? 232 : 205;
        using (var glass =
                   new LinearGradientBrush(new Rectangle(0, top, 460, hood - top), C("#506979"), C("#08131B"), 90f))
        {
            if (!van)
                g.FillPolygon(glass, new[] { new Point(cab + 7, top + 8), new Point(split - 5, top + 8),
                                             new Point(split - 9, hood - 12),
                                             new Point(tall ? cab : Math.Max(l + 63, cab - 41), hood - 12) });
            g.FillPolygon(glass, new[] { new Point(split + 3, top + 8), new Point(roof + 9, top + 8),
                                         new Point(327, hood - 9), new Point(split - 4, hood - 11) });
        }
        using (var pen = new Pen(shade, 3))
        {
            g.DrawLine(pen, split - 5, hood - 8, split - 7, baseY - 7);
            g.DrawLine(pen, l + 8, hood + 11, r - 14, hood + 14);
            g.DrawLine(pen, split + 6, hood + 1, split + 24, hood + 1);
        }
        using (var b = new SolidBrush(C("#FF4857"))) g.FillRectangle(b, l, hood, 27, 9);
        g.FillPolygon(Brushes.Ivory, new[] { new Point(r - 44, hood + 6), new Point(r - 20, hood + 6),
                                             new Point(r - 6, hood + 15), new Point(r - 30, hood + 14) });
        int rad = tall ? 36 : 31;
        foreach (int wx in new[] { rear, front })
        {
            int wy = 222 - rad;
            g.FillEllipse(Brushes.Black, wx - rad - 3, wy - rad - 3, rad * 2 + 6, rad * 2 + 6);
            using (var pen = new Pen(C("#A7B9C1"), 4))
            {
                g.DrawEllipse(pen, wx - 21, wy - 21, 42, 42);
                for (int j = 0; j < 7; j++)
                {
                    double a = j * 2 * Math.PI / 7;
                    g.DrawLine(pen, wx, wy, wx + (float)Math.Cos(a) * 19, wy + (float)Math.Sin(a) * 19);
                }
            }
            using (var b = new SolidBrush(body)) g.FillEllipse(b, wx - 5, wy - 5, 10, 10);
        }
        Text(g, T("art").ToUpper(culture), 15, 256, 17, faint, true);
        Text(g, ids[id], 443, 252, 20, white, true, true);
        g.Restore(saved);
    }
}
