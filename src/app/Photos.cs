using System;
using System.IO;
using System.Drawing;
using System.Drawing.Drawing2D;

using System.Collections.Generic;
partial class Palmshift
{
    static readonly Dictionary<int, Bitmap> cache = new Dictionary<int, Bitmap>();
    static readonly Queue<int> fifo = new Queue<int>();
    static void LoadPhotos()
    {
        var bs = new List<string>();
        foreach (string make in makes)
            if (make != "" && !bs.Contains(make))
                bs.Add(make);
        bs.Sort();
        bs.Insert(0, "all");
        brands = bs.ToArray();
    }
    static Bitmap Decode(byte[] b)
    {
        using (var ms = new MemoryStream(b)) using (var img = Image.FromStream(ms, true, true))
        {
            if (img.Width < 32 || img.Height < 32 || (long)img.Width * img.Height > 24000000)
                throw new InvalidDataException();
            return new Bitmap(img);
        }
    }
    static Bitmap GetPhoto(int i)
    {
        Bitmap bmp;
        if (cache.TryGetValue(i, out bmp))
            return bmp;
        foreach (string ext in new[] { ".jpg", ".jpeg", ".png" })
        {
            string path = Path.Combine(root, @"palmshift\photos", ids[i] + ext);
            if (!File.Exists(path))
                continue;
            try
            {
                bmp = Decode(File.ReadAllBytes(path));
                break;
            }
            catch (Exception)
            {
            }
        }
        if (bmp == null)
            return null;
        if (fifo.Count >= 16)
        {
            int first = fifo.Dequeue();
            cache[first].Dispose();
            cache.Remove(first);
        }
        fifo.Enqueue(i);
        cache[i] = bmp;
        return bmp;
    }
    static void Photo(Graphics g, int id, int x, int y, int w, int h)
    {
        Bitmap img;
        try
        {
            img = GetPhoto(id);
        }
        catch
        {
            Illustrate(g, id, x, y, w, h);
            return;
        }
        if (img == null)
        {
            Illustrate(g, id, x, y, w, h);
            return;
        }
        using (var path = new GraphicsPath())
        {
            const int d = 20;
            path.AddArc(x, y, d, d, 180, 90);
            path.AddArc(x + w - d, y, d, d, 270, 90);
            path.AddArc(x + w - d, y + h - d, d, d, 0, 90);
            path.AddArc(x, y + h - d, d, d, 90, 90);
            path.CloseFigure();
            var state = g.Save();
            g.SetClip(path, CombineMode.Intersect);
            using (var bg = new LinearGradientBrush(new Rectangle(x, y, w, h), C("#E5E9F1"), C("#A5B6CE"), 90f))
                g.FillRectangle(bg, x, y, w, h);
            float scale = Math.Min((float)w / img.Width, (float)h / img.Height);
            if (img.Width == img.Height)
                scale *= 1.33f;
            int nw = (int)Math.Round(scale * img.Width), nh = (int)Math.Round(scale * img.Height);
            g.DrawImage(img, new Rectangle(x + (w - nw) / 2, y + (h - nh) / 2, nw, nh), 0, 0, img.Width, img.Height,
                        GraphicsUnit.Pixel);
            g.Restore(state);
        }
    }
}
