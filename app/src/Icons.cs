using System;
using System.Collections.Generic;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Imaging;
using System.IO;

namespace ScreenCycle
{
    internal enum IconState { Running, Paused, Stopped }

    internal enum Glyphs { Plus, More, Edit, Trash, Copy, Play, Up, Down, Globe, Apps, Window, Drag, Chevron, Minimize, Check, Folder, Stop }

    internal static class Icons
    {
        public static GraphicsPath Rounded(RectangleF r, float radius)
        {
            GraphicsPath p = new GraphicsPath();
            float d = Math.Min(radius * 2, Math.Min(r.Width, r.Height));
            if (d <= 0.5f) { p.AddRectangle(r); return p; }
            p.AddArc(r.X, r.Y, d, d, 180, 90);
            p.AddArc(r.Right - d, r.Y, d, d, 270, 90);
            p.AddArc(r.Right - d, r.Bottom - d, d, d, 0, 90);
            p.AddArc(r.X, r.Bottom - d, d, d, 90, 90);
            p.CloseFigure();
            return p;
        }

        public static void Smooth(Graphics g)
        {
            g.SmoothingMode = SmoothingMode.AntiAlias;
            g.PixelOffsetMode = PixelOffsetMode.HighQuality;
        }

        public static Bitmap App(int size, IconState state)
        {
            Bitmap bmp = new Bitmap(size, size, PixelFormat.Format32bppArgb);
            using (Graphics g = Graphics.FromImage(bmp))
            {
                Smooth(g);
                g.Clear(Color.Transparent);
                float s = size;
                Color back = state == IconState.Stopped ? Theme.Grey : Theme.Orange;
                using (GraphicsPath bg = Rounded(new RectangleF(0, 0, s, s), s * 0.22f))
                using (SolidBrush br = new SolidBrush(back))
                    g.FillPath(br, bg);
                DrawCycle(g, new RectangleF(0, 0, s, s), Theme.Charcoal);
                if (state == IconState.Paused)
                {
                    float bd = s * 0.46f;
                    RectangleF b = new RectangleF(s - bd, s - bd, bd, bd);
                    using (SolidBrush ob = new SolidBrush(Theme.Charcoal)) g.FillEllipse(ob, b);
                    float bw = bd * 0.14f, bh = bd * 0.44f;
                    float bx = b.X + bd / 2f, by = b.Y + (bd - bh) / 2f;
                    using (SolidBrush wb = new SolidBrush(Theme.OffWhite))
                    {
                        g.FillRectangle(wb, bx - bw * 1.5f, by, bw, bh);
                        g.FillRectangle(wb, bx + bw * 0.5f, by, bw, bh);
                    }
                }
            }
            return bmp;
        }

        public static void DrawCycle(Graphics g, RectangleF box, Color c)
        {
            float s = Math.Min(box.Width, box.Height);
            float cx = box.X + box.Width / 2f, cy = box.Y + box.Height / 2f;
            float r = s * 0.25f;
            float w = Math.Max(1.6f, s * 0.095f);
            using (Pen pen = new Pen(c, w))
            {
                pen.StartCap = LineCap.Round;
                pen.EndCap = LineCap.Flat;
                RectangleF arc = new RectangleF(cx - r, cy - r, r * 2, r * 2);
                g.DrawArc(pen, arc, 200, 125);
                g.DrawArc(pen, arc, 20, 125);
            }
            Head(g, cx, cy, r, 325, s, c);
            Head(g, cx, cy, r, 145, s, c);
        }

        private static void Head(Graphics g, float cx, float cy, float r, float angleDeg, float s, Color c)
        {
            double a = angleDeg * Math.PI / 180.0;
            PointF tip = new PointF(cx + (float)(r * Math.Cos(a)), cy + (float)(r * Math.Sin(a)));
            double tx = -Math.Sin(a), ty = Math.Cos(a);
            double nx = Math.Cos(a), ny = Math.Sin(a);
            float len = Math.Max(2.5f, s * 0.16f);
            float half = Math.Max(2.2f, s * 0.13f);
            PointF front = new PointF(tip.X + (float)(tx * len * 0.75), tip.Y + (float)(ty * len * 0.75));
            PointF left = new PointF(tip.X + (float)(nx * half - tx * len * 0.25), tip.Y + (float)(ny * half - ty * len * 0.25));
            PointF right = new PointF(tip.X - (float)(nx * half + tx * len * 0.25), tip.Y - (float)(ny * half + ty * len * 0.25));
            using (SolidBrush br = new SolidBrush(c)) g.FillPolygon(br, new PointF[] { front, left, right });
        }

        public static Icon MakeIcon(int size, IconState state)
        {
            using (Bitmap bmp = App(size, state))
            {
                IntPtr h = bmp.GetHicon();
                try
                {
                    using (Icon tmp = Icon.FromHandle(h)) return (Icon)tmp.Clone();
                }
                finally { Native.DestroyIcon(h); }
            }
        }

        public static void WriteIco(string path)
        {
            int[] sizes = { 16, 20, 24, 32, 40, 48, 64, 128, 256 };
            List<byte[]> pngs = new List<byte[]>();
            foreach (int sz in sizes)
            {
                using (Bitmap b = App(sz, IconState.Running))
                using (MemoryStream ms = new MemoryStream())
                {
                    b.Save(ms, ImageFormat.Png);
                    pngs.Add(ms.ToArray());
                }
            }
            Directory.CreateDirectory(Path.GetDirectoryName(path));
            using (FileStream fs = File.Create(path))
            using (BinaryWriter w = new BinaryWriter(fs))
            {
                w.Write((short)0); w.Write((short)1); w.Write((short)sizes.Length);
                int offset = 6 + 16 * sizes.Length;
                for (int i = 0; i < sizes.Length; i++)
                {
                    byte dim = (byte)(sizes[i] >= 256 ? 0 : sizes[i]);
                    w.Write(dim); w.Write(dim);
                    w.Write((byte)0); w.Write((byte)0);
                    w.Write((short)1); w.Write((short)32);
                    w.Write(pngs[i].Length);
                    w.Write(offset);
                    offset += pngs[i].Length;
                }
                foreach (byte[] p in pngs) w.Write(p);
            }
        }

        public static void DrawClose(Graphics g, RectangleF r, Color c, float width)
        {
            float d = r.Width * 0.22f;
            float cx = r.X + r.Width / 2f, cy = r.Y + r.Height / 2f;
            using (Pen pen = new Pen(c, width))
            {
                pen.StartCap = LineCap.Round;
                pen.EndCap = LineCap.Round;
                g.DrawLine(pen, cx - d, cy - d, cx + d, cy + d);
                g.DrawLine(pen, cx + d, cy - d, cx - d, cy + d);
            }
        }

        public static void Draw(Graphics g, Glyphs glyph, RectangleF r, Color c, float stroke)
        {
            Smooth(g);
            float s = Math.Min(r.Width, r.Height);
            float x = r.X + (r.Width - s) / 2f, y = r.Y + (r.Height - s) / 2f;
            using (Pen pen = new Pen(c, stroke))
            using (SolidBrush br = new SolidBrush(c))
            {
                pen.StartCap = LineCap.Round;
                pen.EndCap = LineCap.Round;
                pen.LineJoin = LineJoin.Round;
                switch (glyph)
                {
                    case Glyphs.Plus:
                        g.DrawLine(pen, x + s * 0.5f, y + s * 0.2f, x + s * 0.5f, y + s * 0.8f);
                        g.DrawLine(pen, x + s * 0.2f, y + s * 0.5f, x + s * 0.8f, y + s * 0.5f);
                        break;
                    case Glyphs.Minimize:
                        g.DrawLine(pen, x + s * 0.28f, y + s * 0.5f, x + s * 0.72f, y + s * 0.5f);
                        break;
                    case Glyphs.More:
                        {
                            float d = s * 0.14f;
                            for (int i = 0; i < 3; i++) g.FillEllipse(br, x + s * (0.22f + 0.28f * i) - d / 2f, y + s * 0.5f - d / 2f, d, d);
                            break;
                        }
                    case Glyphs.Drag:
                        {
                            float d = s * 0.13f;
                            for (int i = 0; i < 2; i++)
                                for (int j = 0; j < 3; j++)
                                    g.FillEllipse(br, x + s * (0.38f + 0.24f * i) - d / 2f, y + s * (0.26f + 0.24f * j) - d / 2f, d, d);
                            break;
                        }
                    case Glyphs.Chevron:
                        g.DrawLines(pen, new[] { new PointF(x + s * 0.28f, y + s * 0.4f), new PointF(x + s * 0.5f, y + s * 0.62f), new PointF(x + s * 0.72f, y + s * 0.4f) });
                        break;
                    case Glyphs.Up:
                        g.DrawLine(pen, x + s * 0.5f, y + s * 0.2f, x + s * 0.5f, y + s * 0.8f);
                        g.DrawLines(pen, new[] { new PointF(x + s * 0.28f, y + s * 0.42f), new PointF(x + s * 0.5f, y + s * 0.2f), new PointF(x + s * 0.72f, y + s * 0.42f) });
                        break;
                    case Glyphs.Down:
                        g.DrawLine(pen, x + s * 0.5f, y + s * 0.2f, x + s * 0.5f, y + s * 0.8f);
                        g.DrawLines(pen, new[] { new PointF(x + s * 0.28f, y + s * 0.58f), new PointF(x + s * 0.5f, y + s * 0.8f), new PointF(x + s * 0.72f, y + s * 0.58f) });
                        break;
                    case Glyphs.Check:
                        g.DrawLines(pen, new[] { new PointF(x + s * 0.2f, y + s * 0.52f), new PointF(x + s * 0.42f, y + s * 0.73f), new PointF(x + s * 0.8f, y + s * 0.3f) });
                        break;
                    case Glyphs.Play:
                        using (GraphicsPath p = new GraphicsPath())
                        {
                            p.AddPolygon(new[] { new PointF(x + s * 0.3f, y + s * 0.2f), new PointF(x + s * 0.8f, y + s * 0.5f), new PointF(x + s * 0.3f, y + s * 0.8f) });
                            g.FillPath(br, p);
                            g.DrawPath(pen, p);
                        }
                        break;
                    case Glyphs.Stop:
                        using (GraphicsPath p = Rounded(new RectangleF(x + s * 0.25f, y + s * 0.25f, s * 0.5f, s * 0.5f), s * 0.08f)) g.FillPath(br, p);
                        break;
                    case Glyphs.Trash:
                        g.DrawLine(pen, x + s * 0.18f, y + s * 0.27f, x + s * 0.82f, y + s * 0.27f);
                        g.DrawLine(pen, x + s * 0.4f, y + s * 0.15f, x + s * 0.6f, y + s * 0.15f);
                        using (GraphicsPath p = new GraphicsPath())
                        {
                            p.AddLine(x + s * 0.27f, y + s * 0.27f, x + s * 0.32f, y + s * 0.85f);
                            p.AddLine(x + s * 0.32f, y + s * 0.85f, x + s * 0.68f, y + s * 0.85f);
                            p.AddLine(x + s * 0.68f, y + s * 0.85f, x + s * 0.73f, y + s * 0.27f);
                            g.DrawPath(pen, p);
                        }
                        break;
                    case Glyphs.Edit:
                        using (GraphicsPath p = new GraphicsPath())
                        {
                            p.AddPolygon(new[] { new PointF(x + s * 0.2f, y + s * 0.8f), new PointF(x + s * 0.24f, y + s * 0.62f), new PointF(x + s * 0.64f, y + s * 0.22f), new PointF(x + s * 0.78f, y + s * 0.36f), new PointF(x + s * 0.38f, y + s * 0.76f) });
                            g.DrawPath(pen, p);
                        }
                        g.DrawLine(pen, x + s * 0.56f, y + s * 0.3f, x + s * 0.7f, y + s * 0.44f);
                        break;
                    case Glyphs.Copy:
                        using (GraphicsPath p = Rounded(new RectangleF(x + s * 0.34f, y + s * 0.34f, s * 0.48f, s * 0.48f), s * 0.08f)) g.DrawPath(pen, p);
                        using (GraphicsPath p = new GraphicsPath())
                        {
                            p.AddLine(x + s * 0.22f, y + s * 0.62f, x + s * 0.18f, y + s * 0.62f);
                            p.AddLine(x + s * 0.18f, y + s * 0.62f, x + s * 0.18f, y + s * 0.18f);
                            p.AddLine(x + s * 0.18f, y + s * 0.18f, x + s * 0.62f, y + s * 0.18f);
                            p.AddLine(x + s * 0.62f, y + s * 0.18f, x + s * 0.62f, y + s * 0.22f);
                            g.DrawPath(pen, p);
                        }
                        break;
                    case Glyphs.Globe:
                        g.DrawEllipse(pen, x + s * 0.15f, y + s * 0.15f, s * 0.7f, s * 0.7f);
                        g.DrawEllipse(pen, x + s * 0.34f, y + s * 0.15f, s * 0.32f, s * 0.7f);
                        g.DrawLine(pen, x + s * 0.16f, y + s * 0.5f, x + s * 0.84f, y + s * 0.5f);
                        break;
                    case Glyphs.Apps:
                        for (int i = 0; i < 2; i++)
                            for (int j = 0; j < 2; j++)
                                using (GraphicsPath p = Rounded(new RectangleF(x + s * (0.17f + 0.36f * i), y + s * (0.17f + 0.36f * j), s * 0.3f, s * 0.3f), s * 0.07f))
                                    g.DrawPath(pen, p);
                        break;
                    case Glyphs.Window:
                        using (GraphicsPath p = Rounded(new RectangleF(x + s * 0.13f, y + s * 0.2f, s * 0.74f, s * 0.6f), s * 0.09f)) g.DrawPath(pen, p);
                        g.DrawLine(pen, x + s * 0.14f, y + s * 0.37f, x + s * 0.86f, y + s * 0.37f);
                        break;
                    case Glyphs.Folder:
                        using (GraphicsPath p = new GraphicsPath())
                        {
                            p.AddLine(x + s * 0.12f, y + s * 0.78f, x + s * 0.12f, y + s * 0.24f);
                            p.AddLine(x + s * 0.12f, y + s * 0.24f, x + s * 0.4f, y + s * 0.24f);
                            p.AddLine(x + s * 0.4f, y + s * 0.24f, x + s * 0.48f, y + s * 0.33f);
                            p.AddLine(x + s * 0.48f, y + s * 0.33f, x + s * 0.88f, y + s * 0.33f);
                            p.AddLine(x + s * 0.88f, y + s * 0.33f, x + s * 0.88f, y + s * 0.78f);
                            p.CloseFigure();
                            g.DrawPath(pen, p);
                        }
                        break;
                }
            }
        }

        public static Glyphs KindGlyph(ItemKind k)
        {
            return k == ItemKind.Website ? Glyphs.Globe : k == ItemKind.Application ? Glyphs.Apps : Glyphs.Window;
        }
    }
}
