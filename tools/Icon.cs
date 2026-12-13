using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Imaging;

// Build the native iFruit tile from vector shapes without an external asset pack.
class IconBuilder
{
    static void Main(string[] args)
    {
        using (var bmp = new Bitmap(256,256,PixelFormat.Format32bppArgb))
        using (var g = Graphics.FromImage(bmp))
        using (var background = new LinearGradientBrush(new Rectangle(0,0,256,256),
                   Color.FromArgb(22,55,61),Color.FromArgb(7,21,29),90f))
        using (var car = new SolidBrush(Color.FromArgb(126,255,207)))
        using (var window = new SolidBrush(Color.FromArgb(13,36,45)))
        using (var light = new SolidBrush(Color.FromArgb(255,185,69)))
        {
            g.SmoothingMode=SmoothingMode.AntiAlias;
            g.FillEllipse(background,0,0,255,255);
            using (var shape=new GraphicsPath()) {
                shape.AddBezier(44,125,58,120,59,75,82,72);
                shape.AddBezier(82,72,109,67,147,67,174,72);
                shape.AddBezier(174,72,197,75,198,120,212,125);
                shape.AddLine(212,125,212,174);
                shape.AddLine(212,174,44,174);
                shape.CloseFigure();
                g.FillPath(car,shape);
            }
            g.FillRectangle(car,54,164,29,25);
            g.FillRectangle(car,173,164,29,25);
            g.FillPolygon(window,new[]{new Point(71,112),new Point(87,82),new Point(169,82),new Point(185,112)});
            g.FillRectangle(window,91,150,74,13);
            foreach (int x in new[]{54,166}) {
                g.FillRectangle(window,x,128,36,18);
                g.FillRectangle(light,x+4,131,28,12);
            }
            bmp.Save(args[0],ImageFormat.Png);
        }
    }
}
