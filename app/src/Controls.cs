using System;
using System.Collections.Generic;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Windows.Forms;

namespace ScreenCycle
{
    internal static class Ui
    {
        public static Label Text(string text, Font font, Color fore, Color back)
        {
            Label l = new Label();
            l.AutoSize = true;
            l.UseMnemonic = false;
            l.Margin = Padding.Empty;
            l.Padding = Padding.Empty;
            l.Font = font;
            l.ForeColor = fore;
            l.BackColor = back;
            l.Text = text;
            return l;
        }

        public static Label Wrap(string text, Font font, Color fore, Color back, int width)
        {
            Label l = Text(text, font, fore, back);
            l.MaximumSize = new Size(width, 0);
            return l;
        }

        public static Label Centered(string text, Font font, Color fore, Color back, int width, int y)
        {
            Label l = Text(text, font, fore, back);
            l.AutoSize = false;
            l.TextAlign = ContentAlignment.TopCenter;
            Size s = TextRenderer.MeasureText(text, font, new Size(Math.Max(1, width - 12), 0), TextFormatFlags.WordBreak | TextFormatFlags.TextBoxControl);
            l.Bounds = new Rectangle(0, y, width, s.Height + 2);
            return l;
        }

        public static Panel Scroller(Rectangle bounds)
        {
            Panel p = new ScrollPane();
            p.Bounds = bounds;
            p.BackColor = Theme.P.Bg;
            return p;
        }

        public static ContextMenuStrip Menu(float sc)
        {
            ContextMenuStrip m = new ContextMenuStrip();
            m.ShowImageMargin = false;
            m.ShowCheckMargin = false;
            m.Renderer = new MenuRenderer();
            m.BackColor = Theme.P.Surface;
            m.Font = Fonts.Body(14f * sc);
            m.Padding = new Padding(2, 4, 2, 4);
            m.Closed += delegate { m.BeginInvoke((Action)m.Dispose); };
            return m;
        }

        public static ToolStripMenuItem Item(ContextMenuStrip m, float sc, string text, bool enabled, EventHandler click)
        {
            ToolStripMenuItem it = new ToolStripMenuItem(text, null, click);
            it.Enabled = enabled;
            int px = (int)Math.Round(6 * sc), py = (int)Math.Round(5 * sc);
            it.Padding = new Padding(px, py, px, py);
            m.Items.Add(it);
            return it;
        }
    }

    internal class Pane : Panel
    {
        public Pane()
        {
            DoubleBuffered = true;
            SetStyle(ControlStyles.ResizeRedraw, true);
        }
    }

    internal sealed class ScrollPane : Pane
    {
        public ScrollPane()
        {
            AutoScroll = true;
        }

        protected override void OnHandleCreated(EventArgs e)
        {
            base.OnHandleCreated(e);
            try { Native.SetWindowTheme(Handle, Theme.P.Dark ? "DarkMode_Explorer" : "Explorer", null); } catch { }
        }

        protected override Point ScrollToControl(Control activeControl)
        {
            return DisplayRectangle.Location;
        }
    }

    internal sealed class Card : Pane
    {
        private readonly float sc;
        public readonly List<int> Dividers = new List<int>();

        public Card(float sc)
        {
            this.sc = sc;
            BackColor = Theme.P.Surface;
        }

        protected override void OnPaintBackground(PaintEventArgs e)
        {
            Graphics g = e.Graphics;
            Palette p = Theme.P;
            g.Clear(Parent != null ? Parent.BackColor : p.Bg);
            Icons.Smooth(g);
            RectangleF r = new RectangleF(0.5f, 0.5f, Width - 1.5f, Height - 1.5f);
            using (GraphicsPath path = Icons.Rounded(r, 14 * sc))
            using (SolidBrush br = new SolidBrush(p.Surface))
            using (Pen pen = new Pen(p.Border, Math.Max(1f, sc)))
            {
                g.FillPath(br, path);
                g.DrawPath(pen, path);
            }
            g.SmoothingMode = SmoothingMode.None;
            using (Pen pen = new Pen(p.Border, Math.Max(1f, (float)Math.Floor(sc))))
                foreach (int y in Dividers) g.DrawLine(pen, (int)(20 * sc), y, Width - (int)(20 * sc), y);
        }
    }

    internal abstract class Painted : Control
    {
        protected readonly float Sc;
        protected bool Hover;

        protected Painted(float sc)
        {
            Sc = sc;
            SetStyle(ControlStyles.UserPaint | ControlStyles.AllPaintingInWmPaint | ControlStyles.OptimizedDoubleBuffer | ControlStyles.ResizeRedraw, true);
            Cursor = Cursors.Hand;
        }

        protected int D(float v) { return (int)Math.Round(v * Sc); }

        protected Color Under { get { return Parent != null ? Parent.BackColor : Theme.P.Bg; } }

        protected Graphics Prepare(PaintEventArgs e)
        {
            Graphics g = e.Graphics;
            g.Clear(Under);
            Icons.Smooth(g);
            return g;
        }

        protected bool ShowRing { get { return Focused && ShowFocusCues; } }

        protected void Ring(Graphics g, RectangleF r, float radius)
        {
            using (GraphicsPath path = Icons.Rounded(r, radius))
            using (Pen pen = new Pen(Color.FromArgb(110, Theme.P.Orange), 2f * Sc))
                g.DrawPath(pen, path);
        }

        protected override void OnMouseEnter(EventArgs e) { Hover = true; Invalidate(); base.OnMouseEnter(e); }
        protected override void OnMouseLeave(EventArgs e) { Hover = false; Invalidate(); base.OnMouseLeave(e); }
        protected override void OnGotFocus(EventArgs e) { Invalidate(); base.OnGotFocus(e); }
        protected override void OnLostFocus(EventArgs e) { Invalidate(); base.OnLostFocus(e); }
        protected override void OnEnabledChanged(EventArgs e) { Invalidate(); base.OnEnabledChanged(e); }
    }

    internal abstract class HoverRow : Painted
    {
        private bool hot;

        protected HoverRow(float sc) : base(sc)
        {
            BackColor = Theme.P.Surface;
            Cursor = Cursors.Default;
        }

        protected bool Hot { get { return hot; } }

        protected override void OnControlAdded(ControlEventArgs e)
        {
            base.OnControlAdded(e);
            e.Control.MouseEnter += delegate { Check(); };
            e.Control.MouseLeave += delegate { Check(); };
        }

        protected override void OnMouseEnter(EventArgs e) { base.OnMouseEnter(e); Check(); }
        protected override void OnMouseLeave(EventArgs e) { base.OnMouseLeave(e); Check(); }

        protected void Check()
        {
            bool now = IsHandleCreated && ClientRectangle.Contains(PointToClient(Cursor.Position));
            if (now == hot) return;
            hot = now;
            BackColor = hot ? Theme.P.Surface2 : Theme.P.Surface;
            Invalidate(true);
        }

        protected void PaintBase(Graphics g)
        {
            g.Clear(Theme.P.Surface);
            Icons.Smooth(g);
            if (!hot) return;
            using (GraphicsPath path = Icons.Rounded(new RectangleF(0, 0, Width - 1, Height - 1), 10 * Sc))
            using (SolidBrush br = new SolidBrush(Theme.P.Surface2))
                g.FillPath(br, path);
        }
    }

    internal sealed class Toggle : Painted
    {
        private bool on;
        public event EventHandler Changed;

        public Toggle(float sc, bool value) : base(sc)
        {
            on = value;
            Size = new Size(D(50), D(30));
        }

        public bool Checked
        {
            get { return on; }
            set { if (on != value) { on = value; Invalidate(); } }
        }

        protected override void OnClick(EventArgs e)
        {
            base.OnClick(e);
            Focus();
            Flip();
        }

        protected override void OnKeyDown(KeyEventArgs e)
        {
            if (e.KeyCode == Keys.Space || e.KeyCode == Keys.Enter) { Flip(); e.Handled = true; }
            base.OnKeyDown(e);
        }

        private void Flip()
        {
            on = !on;
            Invalidate();
            EventHandler h = Changed;
            if (h != null) h(this, EventArgs.Empty);
        }

        protected override void OnPaint(PaintEventArgs e)
        {
            Graphics g = Prepare(e);
            Palette p = Theme.P;
            float m = 3 * Sc;
            RectangleF track = new RectangleF(m, m, Width - 2 * m - 1, Height - 2 * m - 1);
            Color fill = on ? (Hover ? p.OrangeHover : p.Orange) : (Hover ? p.Faint : p.Track);
            using (GraphicsPath path = Icons.Rounded(track, track.Height / 2f))
            using (SolidBrush br = new SolidBrush(fill))
                g.FillPath(br, path);
            float k = track.Height - 6 * Sc;
            float kx = on ? track.Right - 3 * Sc - k : track.X + 3 * Sc;
            using (SolidBrush br = new SolidBrush(on ? Theme.Charcoal : Color.White))
                g.FillEllipse(br, kx, track.Y + 3 * Sc, k, k);
            if (ShowRing) Ring(g, RectangleF.Inflate(track, 2 * Sc, 2 * Sc), track.Height / 2f + 2 * Sc);
        }
    }

    internal sealed class Segmented : Painted
    {
        private readonly string[] items;
        private readonly int[] widths;
        private int selected, hover = -1;
        public event EventHandler Changed;

        public Segmented(float sc, string[] items, int selected) : base(sc)
        {
            this.items = items;
            this.selected = Math.Max(0, selected);
            widths = new int[items.Length];
            int total = D(8);
            for (int i = 0; i < items.Length; i++)
            {
                widths[i] = TextRenderer.MeasureText(items[i], Fonts.Strong(13.5f * sc), Size.Empty, TextFormatFlags.NoPadding).Width + D(28);
                total += widths[i];
            }
            Size = new Size(total, D(38));
        }

        public int SelectedIndex { get { return selected; } }

        private RectangleF Segment(int i)
        {
            float x = 4 * Sc;
            for (int j = 0; j < i; j++) x += widths[j];
            return new RectangleF(x, 4 * Sc, widths[i], Height - 8 * Sc - 1);
        }

        private int HitTest(Point pt)
        {
            for (int i = 0; i < items.Length; i++) if (Segment(i).Contains(pt)) return i;
            return -1;
        }

        protected override void OnMouseMove(MouseEventArgs e)
        {
            int h = HitTest(e.Location);
            if (h != hover) { hover = h; Invalidate(); }
            base.OnMouseMove(e);
        }

        protected override void OnMouseLeave(EventArgs e) { hover = -1; base.OnMouseLeave(e); }

        protected override void OnMouseDown(MouseEventArgs e)
        {
            base.OnMouseDown(e);
            int h = HitTest(e.Location);
            if (h >= 0) Select(h);
        }

        protected override bool IsInputKey(Keys keyData)
        {
            return keyData == Keys.Left || keyData == Keys.Right || base.IsInputKey(keyData);
        }

        protected override void OnKeyDown(KeyEventArgs e)
        {
            if (e.KeyCode == Keys.Left && selected > 0) { Select(selected - 1); e.Handled = true; }
            else if (e.KeyCode == Keys.Right && selected < items.Length - 1) { Select(selected + 1); e.Handled = true; }
            base.OnKeyDown(e);
        }

        private void Select(int i)
        {
            if (i == selected) return;
            selected = i;
            Invalidate();
            EventHandler h = Changed;
            if (h != null) h(this, EventArgs.Empty);
        }

        protected override void OnPaint(PaintEventArgs e)
        {
            Graphics g = Prepare(e);
            Palette p = Theme.P;
            RectangleF box = new RectangleF(0.5f, 0.5f, Width - 1.5f, Height - 1.5f);
            using (GraphicsPath path = Icons.Rounded(box, 10 * Sc))
            using (SolidBrush br = new SolidBrush(p.Surface2))
            using (Pen pen = new Pen(p.Border, Math.Max(1f, Sc)))
            {
                g.FillPath(br, path);
                g.DrawPath(pen, path);
            }
            Font f = Fonts.Strong(13.5f * Sc);
            for (int i = 0; i < items.Length; i++)
            {
                RectangleF r = Segment(i);
                Color text = p.Muted;
                if (i == selected)
                {
                    using (GraphicsPath path = Icons.Rounded(r, 7 * Sc))
                    using (SolidBrush br = new SolidBrush(p.Orange))
                        g.FillPath(br, path);
                    text = p.OnOrange;
                }
                else if (i == hover)
                {
                    using (GraphicsPath path = Icons.Rounded(r, 7 * Sc))
                    using (SolidBrush br = new SolidBrush(p.HoverFill))
                        g.FillPath(br, path);
                    text = p.Text;
                }
                TextRenderer.DrawText(g, items[i], f, Rectangle.Round(r), text,
                    TextFormatFlags.HorizontalCenter | TextFormatFlags.VerticalCenter | TextFormatFlags.NoPadding | TextFormatFlags.SingleLine);
            }
            if (ShowRing) Ring(g, RectangleF.Inflate(box, -1, -1), 10 * Sc);
        }
    }

    internal sealed class PillButton : Painted
    {
        private readonly bool primary;
        private readonly bool hasGlyph;
        private readonly Glyphs glyph;
        public bool Danger;

        public PillButton(float sc, string text, bool primary, EventHandler click) : this(sc, text, primary, click, 40) { }

        public PillButton(float sc, string text, bool primary, EventHandler click, int height) : this(sc, text, primary, click, height, false, Glyphs.Plus) { }

        public PillButton(float sc, string text, bool primary, EventHandler click, int height, Glyphs glyph) : this(sc, text, primary, click, height, true, glyph) { }

        private PillButton(float sc, string text, bool primary, EventHandler click, int height, bool withGlyph, Glyphs glyph) : base(sc)
        {
            this.primary = primary;
            hasGlyph = withGlyph;
            this.glyph = glyph;
            Text = text;
            Font = Fonts.Strong((height < 38 ? 13f : height > 42 ? 14.5f : 13.5f) * sc);
            Size s = TextRenderer.MeasureText(text, Font, Size.Empty, TextFormatFlags.NoPadding);
            int extra = height < 38 ? 28 : height > 42 ? 44 : 36;
            Size = new Size(s.Width + D(extra) + (hasGlyph ? D(26) : 0), D(height));
            if (click != null) Click += click;
        }

        protected override void OnKeyDown(KeyEventArgs e)
        {
            if (e.KeyCode == Keys.Space || e.KeyCode == Keys.Enter) { OnClick(EventArgs.Empty); e.Handled = true; }
            base.OnKeyDown(e);
        }

        protected override void OnPaint(PaintEventArgs e)
        {
            Graphics g = Prepare(e);
            Palette p = Theme.P;
            RectangleF r = new RectangleF(0.5f, 0.5f, Width - 1.5f, Height - 1.5f);
            Color fill = !Enabled ? p.HoverFill : Danger ? (Hover ? ControlPaint.Dark(p.Danger, 0.05f) : p.Danger) : primary ? (Hover ? p.OrangeHover : p.Orange) : (Hover ? p.HoverFill : p.Surface);
            using (GraphicsPath path = Icons.Rounded(r, 10 * Sc))
            using (SolidBrush br = new SolidBrush(fill))
            {
                g.FillPath(br, path);
                if (!primary && !Danger && Enabled) using (Pen pen = new Pen(p.Border, Math.Max(1f, Sc))) g.DrawPath(pen, path);
            }
            Color text = !Enabled ? p.Faint : Danger ? Color.White : primary ? p.OnOrange : p.Text;
            Rectangle tr = ClientRectangle;
            if (hasGlyph)
            {
                Size ts = TextRenderer.MeasureText(Text, Font, Size.Empty, TextFormatFlags.NoPadding);
                int total = D(20) + D(6) + ts.Width;
                int x = (Width - total) / 2;
                Icons.Draw(g, glyph, new RectangleF(x, (Height - D(20)) / 2f, D(20), D(20)), text, 1.8f * Sc);
                tr = new Rectangle(x + D(26), 0, ts.Width + D(4), Height);
                TextRenderer.DrawText(g, Text, Font, tr, text, TextFormatFlags.VerticalCenter | TextFormatFlags.NoPadding | TextFormatFlags.SingleLine);
            }
            else
                TextRenderer.DrawText(g, Text, Font, tr, text, TextFormatFlags.HorizontalCenter | TextFormatFlags.VerticalCenter | TextFormatFlags.NoPadding | TextFormatFlags.SingleLine);
            if (ShowRing) Ring(g, RectangleF.Inflate(r, -1, -1), 10 * Sc);
        }
    }

    internal sealed class TabPill : Painted
    {
        private readonly bool selected;

        public TabPill(float sc, string text, bool selected) : base(sc)
        {
            this.selected = selected;
            SetStyle(ControlStyles.Selectable, false);
            TabStop = false;
            Text = text;
            Font = Fonts.Strong(14f * sc);
            Size s = TextRenderer.MeasureText(text, Font, Size.Empty, TextFormatFlags.NoPadding);
            Size = new Size(s.Width + D(26), D(34));
        }

        protected override void OnPaint(PaintEventArgs e)
        {
            Graphics g = Prepare(e);
            Palette p = Theme.P;
            RectangleF r = new RectangleF(0, 0, Width - 1, Height - 1);
            if (selected || Hover)
            {
                using (GraphicsPath path = Icons.Rounded(r, 9 * Sc))
                using (SolidBrush br = new SolidBrush(selected ? p.OrangeSoft : p.HoverFill))
                    g.FillPath(br, path);
            }
            TextRenderer.DrawText(g, Text, Font, ClientRectangle, selected || Hover ? p.Text : p.Muted,
                TextFormatFlags.HorizontalCenter | TextFormatFlags.VerticalCenter | TextFormatFlags.NoPadding | TextFormatFlags.SingleLine);
            if (selected)
            {
                float w = Width * 0.36f;
                using (GraphicsPath bar = Icons.Rounded(new RectangleF((Width - w) / 2f, Height - 4 * Sc, w, 3 * Sc), 1.5f * Sc))
                using (SolidBrush br = new SolidBrush(p.Orange))
                    g.FillPath(br, bar);
            }
        }
    }

    internal sealed class WinButton : Painted
    {
        private readonly bool minimize;

        public WinButton(float sc, bool minimize) : base(sc)
        {
            this.minimize = minimize;
            SetStyle(ControlStyles.Selectable, false);
            TabStop = false;
            Size = new Size(D(34), D(34));
        }

        protected override void OnPaint(PaintEventArgs e)
        {
            Graphics g = Prepare(e);
            Palette p = Theme.P;
            RectangleF r = new RectangleF(0, 0, Width - 1, Height - 1);
            if (Hover)
            {
                using (GraphicsPath path = Icons.Rounded(r, 9 * Sc))
                using (SolidBrush br = new SolidBrush(p.HoverFill))
                    g.FillPath(br, path);
            }
            Color c = Hover ? p.Text : p.Muted;
            if (minimize) Icons.Draw(g, Glyphs.Minimize, new RectangleF(D(7), D(7), D(20), D(20)), c, 1.7f * Sc);
            else Icons.DrawClose(g, r, c, 1.7f * Sc);
        }
    }

    internal sealed class ImageBox : Painted
    {
        private readonly Image image;

        public ImageBox(float sc, Image image) : base(sc)
        {
            this.image = image;
            SetStyle(ControlStyles.Selectable, false);
            TabStop = false;
            Cursor = Cursors.Default;
            Size = image.Size;
        }

        protected override void OnPaint(PaintEventArgs e)
        {
            Graphics g = Prepare(e);
            g.InterpolationMode = InterpolationMode.HighQualityBicubic;
            g.DrawImage(image, 0, 0, Width, Height);
        }

        protected override void Dispose(bool disposing)
        {
            if (disposing) image.Dispose();
            base.Dispose(disposing);
        }
    }

    internal sealed class NovaLink : Painted
    {
        private readonly Image nova;
        private readonly string title, sub;

        public NovaLink(float sc, string title, string sub) : base(sc)
        {
            this.title = title;
            this.sub = sub;
            nova = Program.LoadNova();
            AccessibleName = "novafox.fr";
            int tw = Math.Max(TextRenderer.MeasureText(title, Fonts.Strong(14.5f * sc), Size.Empty, TextFormatFlags.NoPadding).Width,
                TextRenderer.MeasureText(sub, Fonts.Body(12.5f * sc), Size.Empty, TextFormatFlags.NoPadding).Width);
            Size = new Size(D(14) + D(36) + D(12) + tw + D(22), D(62));
            Click += delegate { Program.OpenPath("https://novafox.fr"); };
        }

        protected override void OnKeyDown(KeyEventArgs e)
        {
            if (e.KeyCode == Keys.Space || e.KeyCode == Keys.Enter) { OnClick(EventArgs.Empty); e.Handled = true; }
            base.OnKeyDown(e);
        }

        protected override void OnPaint(PaintEventArgs e)
        {
            Graphics g = Prepare(e);
            Palette p = Theme.P;
            RectangleF r = new RectangleF(0.5f, 0.5f, Width - 1.5f, Height - 1.5f);
            using (GraphicsPath path = Icons.Rounded(r, 14 * Sc))
            using (SolidBrush br = new SolidBrush(Hover ? p.Surface2 : p.Surface))
            using (Pen pen = new Pen(Hover ? p.Orange : p.Border, Math.Max(1f, Sc)))
            {
                g.FillPath(br, path);
                g.DrawPath(pen, path);
            }
            RectangleF ib = new RectangleF(D(14), (Height - D(36)) / 2f, D(36), D(36));
            if (nova != null)
            {
                g.InterpolationMode = InterpolationMode.HighQualityBicubic;
                g.DrawImage(nova, ib);
            }
            int tx = (int)ib.Right + D(12);
            TextRenderer.DrawText(g, title, Fonts.Strong(14.5f * Sc), new Rectangle(tx, D(11), Width - tx - D(10), D(22)), p.Text,
                TextFormatFlags.NoPadding | TextFormatFlags.SingleLine | TextFormatFlags.VerticalCenter);
            TextRenderer.DrawText(g, sub, Fonts.Body(12.5f * Sc), new Rectangle(tx, D(32), Width - tx - D(10), D(20)), p.Muted,
                TextFormatFlags.NoPadding | TextFormatFlags.SingleLine | TextFormatFlags.VerticalCenter);
            if (ShowRing) Ring(g, RectangleF.Inflate(r, -1, -1), 14 * Sc);
        }

        protected override void Dispose(bool disposing)
        {
            if (disposing && nova != null) nova.Dispose();
            base.Dispose(disposing);
        }
    }

    internal class TextField : Painted
    {
        protected readonly TextBox Box;
        private string suffix;
        public event EventHandler Changed;

        public TextField(float sc, string value, int width) : base(sc)
        {
            Cursor = Cursors.IBeam;
            SetStyle(ControlStyles.Selectable, false);
            TabStop = false;
            Size = new Size(width, D(40));
            Box = new TextBox();
            Box.BorderStyle = BorderStyle.None;
            Box.Font = Fonts.Body(14f * sc);
            Box.Text = value ?? "";
            Box.MaxLength = 2000;
            Box.BackColor = Theme.P.Surface2;
            Box.AutoSize = false;
            Box.ForeColor = Theme.P.Text;
            Box.TextChanged += delegate { OnValueChanged(); };
            Box.GotFocus += delegate { Invalidate(); };
            Box.LostFocus += delegate { Invalidate(); OnLeave(); };
            Controls.Add(Box);
            Place();
        }

        public string Value { get { return Box.Text; } set { Box.Text = value ?? ""; } }

        public string Suffix { get { return suffix; } set { suffix = value; Place(); Invalidate(); } }

        public void FocusBox() { Box.Focus(); Box.SelectAll(); }

        public bool Digits
        {
            set { if (value) Box.KeyPress += delegate(object s, KeyPressEventArgs e) { if (!char.IsDigit(e.KeyChar) && !char.IsControl(e.KeyChar)) e.Handled = true; }; }
        }

        private void Place()
        {
            int right = D(14);
            if (!string.IsNullOrEmpty(suffix)) right += TextRenderer.MeasureText(suffix, Fonts.Body(13.5f * Sc), Size.Empty, TextFormatFlags.NoPadding).Width + D(8);
            int bh = (int)Math.Ceiling(Box.Font.GetHeight() * 1.35f);
            Box.Bounds = new Rectangle(D(14), (Height - bh) / 2 + D(1), Math.Max(D(20), Width - D(14) - right), bh);
        }

        protected override void OnResize(EventArgs e)
        {
            base.OnResize(e);
            if (Box != null) Place();
        }

        protected virtual void OnValueChanged()
        {
            EventHandler h = Changed;
            if (h != null) h(this, EventArgs.Empty);
        }

        protected virtual void OnLeave() { }

        protected override void OnEnabledChanged(EventArgs e)
        {
            base.OnEnabledChanged(e);
            Box.ForeColor = Enabled ? Theme.P.Text : Theme.P.Faint;
        }

        protected override void OnMouseDown(MouseEventArgs e)
        {
            base.OnMouseDown(e);
            Box.Focus();
        }

        protected override void OnPaint(PaintEventArgs e)
        {
            Graphics g = Prepare(e);
            Palette p = Theme.P;
            bool on = Box.Focused;
            RectangleF r = new RectangleF(Sc, Sc, Width - 2 * Sc - 1, Height - 2 * Sc - 1);
            using (GraphicsPath path = Icons.Rounded(r, 10 * Sc))
            using (SolidBrush br = new SolidBrush(p.Surface2))
            using (Pen pen = new Pen(on ? p.Orange : p.Border, on ? 1.6f * Sc : Math.Max(1f, Sc)))
            {
                g.FillPath(br, path);
                g.DrawPath(pen, path);
            }
            if (!string.IsNullOrEmpty(suffix))
                TextRenderer.DrawText(g, suffix, Fonts.Body(13.5f * Sc), new Rectangle(0, 0, Width - D(14), Height), Enabled ? p.Muted : p.Faint,
                    TextFormatFlags.Right | TextFormatFlags.VerticalCenter | TextFormatFlags.NoPadding | TextFormatFlags.SingleLine);
        }
    }

    internal sealed class NumberField : TextField
    {
        private readonly int min, max;
        private int value;
        public event EventHandler ValueChanged;

        public NumberField(float sc, int min, int max, int value, string suffix, int width) : base(sc, "", width)
        {
            this.min = min;
            this.max = max;
            this.value = Math.Max(min, Math.Min(max, value));
            Digits = true;
            Box.MaxLength = 6;
            Box.TextAlign = HorizontalAlignment.Right;
            Box.Text = this.value.ToString();
            Suffix = suffix;
        }

        public int Number
        {
            get { return value; }
            set { this.value = Math.Max(min, Math.Min(max, value)); Box.Text = this.value.ToString(); }
        }

        protected override void OnValueChanged()
        {
            base.OnValueChanged();
            int v;
            if (!int.TryParse(Box.Text, out v) || v < min || v > max || v == value) return;
            value = v;
            EventHandler h = ValueChanged;
            if (h != null) h(this, EventArgs.Empty);
        }

        protected override void OnLeave()
        {
            int v;
            if (!int.TryParse(Box.Text, out v)) v = value;
            v = Math.Max(min, Math.Min(max, v));
            bool changed = v != value;
            value = v;
            if (Box.Text != v.ToString()) Box.Text = v.ToString();
            if (changed)
            {
                EventHandler h = ValueChanged;
                if (h != null) h(this, EventArgs.Empty);
            }
        }
    }

    internal sealed class Choice : Painted
    {
        private string[] items;
        private int selected;
        public event EventHandler Changed;

        public Choice(float sc, string[] items, int selected, int width) : base(sc)
        {
            this.items = items;
            this.selected = Math.Max(0, Math.Min(items.Length - 1, selected));
            Size = new Size(width, D(40));
        }

        public int SelectedIndex
        {
            get { return selected; }
            set { selected = Math.Max(0, Math.Min(items.Length - 1, value)); Invalidate(); }
        }

        public void SetItems(string[] list, int index)
        {
            items = list;
            selected = Math.Max(0, Math.Min(list.Length - 1, index));
            Invalidate();
        }

        protected override void OnClick(EventArgs e)
        {
            base.OnClick(e);
            Focus();
            Open();
        }

        protected override void OnKeyDown(KeyEventArgs e)
        {
            if (e.KeyCode == Keys.Space || e.KeyCode == Keys.Enter || e.KeyCode == Keys.Down) { Open(); e.Handled = true; }
            base.OnKeyDown(e);
        }

        private void Open()
        {
            if (!Enabled) return;
            ContextMenuStrip m = Ui.Menu(Sc);
            for (int i = 0; i < items.Length; i++)
            {
                int index = i;
                ToolStripMenuItem it = Ui.Item(m, Sc, items[i], true, delegate { Select(index); });
                if (i == selected) it.Font = Fonts.Strong(14f * Sc);
            }
            m.MinimumSize = new Size(Width, 0);
            m.Show(this, new Point(0, Height + D(4)));
        }

        private void Select(int i)
        {
            if (i == selected) return;
            selected = i;
            Invalidate();
            EventHandler h = Changed;
            if (h != null) h(this, EventArgs.Empty);
        }

        protected override void OnPaint(PaintEventArgs e)
        {
            Graphics g = Prepare(e);
            Palette p = Theme.P;
            RectangleF r = new RectangleF(0.5f, 0.5f, Width - 1.5f, Height - 1.5f);
            using (GraphicsPath path = Icons.Rounded(r, 10 * Sc))
            using (SolidBrush br = new SolidBrush(Hover && Enabled ? p.HoverFill : p.Surface2))
            using (Pen pen = new Pen(p.Border, Math.Max(1f, Sc)))
            {
                g.FillPath(br, path);
                g.DrawPath(pen, path);
            }
            Rectangle tr = new Rectangle(D(14), 0, Width - D(48), Height);
            TextRenderer.DrawText(g, items.Length > 0 ? items[selected] : "", Fonts.Body(14f * Sc), tr, Enabled ? p.Text : p.Faint,
                TextFormatFlags.VerticalCenter | TextFormatFlags.NoPadding | TextFormatFlags.SingleLine | TextFormatFlags.EndEllipsis);
            Icons.Draw(g, Glyphs.Chevron, new RectangleF(Width - D(34), (Height - D(20)) / 2f, D(20), D(20)), Enabled ? p.Muted : p.Faint, 1.8f * Sc);
            if (ShowRing) Ring(g, RectangleF.Inflate(r, -1, -1), 10 * Sc);
        }
    }

    internal sealed class KeyBox : Painted
    {
        private HotkeySpec value;
        private string temp;
        public event EventHandler Changed;
        public event Action<bool> Recording;

        public KeyBox(float sc, HotkeySpec value) : base(sc)
        {
            this.value = value == null ? new HotkeySpec() : value.Clone();
            Size = new Size(D(190), D(40));
            TabStop = true;
        }

        public HotkeySpec Value
        {
            get { return value.Clone(); }
            set { this.value = value == null ? new HotkeySpec() : value.Clone(); Invalidate(); }
        }

        protected override void OnMouseDown(MouseEventArgs e)
        {
            base.OnMouseDown(e);
            if (!Focused) Focus();
        }

        protected override void OnGotFocus(EventArgs e)
        {
            temp = L.T("recording");
            RaiseRecording(true);
            base.OnGotFocus(e);
        }

        protected override void OnLostFocus(EventArgs e)
        {
            temp = null;
            RaiseRecording(false);
            base.OnLostFocus(e);
        }

        private void RaiseRecording(bool on)
        {
            Action<bool> h = Recording;
            if (h != null) h(on);
        }

        protected override bool IsInputKey(Keys keyData) { return true; }

        protected override bool ProcessCmdKey(ref Message msg, Keys keyData)
        {
            if (!Focused) return base.ProcessCmdKey(ref msg, keyData);
            Keys key = keyData & Keys.KeyCode;
            Keys mods = keyData & Keys.Modifiers;
            if (key == Keys.Tab && mods == Keys.None) return base.ProcessCmdKey(ref msg, keyData);
            Record(key, mods);
            return true;
        }

        private void Record(Keys key, Keys mods)
        {
            bool win = (Native.GetKeyState(0x5B) & 0x8000) != 0 || (Native.GetKeyState(0x5C) & 0x8000) != 0;
            bool modifierOnly = key == Keys.ControlKey || key == Keys.ShiftKey || key == Keys.Menu || key == Keys.LWin || key == Keys.RWin || key == Keys.None;
            if (modifierOnly)
            {
                string t = "";
                if ((mods & Keys.Control) != 0) t += "Ctrl + ";
                if ((mods & Keys.Alt) != 0) t += "Alt + ";
                if ((mods & Keys.Shift) != 0) t += L.T("keyShift") + " + ";
                if (win) t += "Win + ";
                temp = t.Length > 0 ? t + "..." : L.T("recording");
                Invalidate();
                return;
            }
            if (mods == Keys.None && !win)
            {
                if (key == Keys.Escape) { Done(); return; }
                if (key == Keys.Back || key == Keys.Delete) { Commit(new HotkeySpec()); return; }
                bool fkey = key >= Keys.F1 && key <= Keys.F24;
                if (!fkey && key != Keys.Pause && key != Keys.Scroll)
                {
                    temp = L.T("addModifier");
                    Invalidate();
                    return;
                }
            }
            HotkeySpec h = new HotkeySpec();
            h.Key = key;
            h.Ctrl = (mods & Keys.Control) != 0;
            h.Alt = (mods & Keys.Alt) != 0;
            h.Shift = (mods & Keys.Shift) != 0;
            h.Win = win;
            Commit(h);
        }

        private void Commit(HotkeySpec h)
        {
            value = h;
            temp = null;
            Invalidate();
            EventHandler ev = Changed;
            if (ev != null) ev(this, EventArgs.Empty);
            Done();
        }

        private void Done()
        {
            Form f = FindForm();
            if (f != null && f.ActiveControl == this) f.ActiveControl = null;
            temp = null;
            Invalidate();
        }

        protected override void OnKeyUp(KeyEventArgs e)
        {
            base.OnKeyUp(e);
            if (Focused && temp != null && (temp.EndsWith("...") || temp == L.T("addModifier")) && Control.ModifierKeys == Keys.None)
            {
                temp = L.T("recording");
                Invalidate();
            }
        }

        protected override void OnPaint(PaintEventArgs e)
        {
            Graphics g = Prepare(e);
            Palette p = Theme.P;
            RectangleF r = new RectangleF(Sc, Sc, Width - 2 * Sc - 1, Height - 2 * Sc - 1);
            bool rec = Focused;
            using (GraphicsPath path = Icons.Rounded(r, 10 * Sc))
            using (SolidBrush br = new SolidBrush(rec ? p.OrangeSoft : (Hover ? p.HoverFill : p.Surface2)))
            using (Pen pen = new Pen(rec ? p.Orange : p.Border, rec ? 1.6f * Sc : Math.Max(1f, Sc)))
            {
                g.FillPath(br, path);
                g.DrawPath(pen, path);
            }
            string text = rec && temp != null ? temp : value.Display();
            Color c = rec ? p.Text : (value.IsEmpty ? p.Faint : p.Text);
            TextRenderer.DrawText(g, text, Fonts.Strong(13.5f * Sc), ClientRectangle, c,
                TextFormatFlags.HorizontalCenter | TextFormatFlags.VerticalCenter | TextFormatFlags.NoPadding | TextFormatFlags.SingleLine | TextFormatFlags.EndEllipsis);
        }
    }

    internal sealed class IconButton : Painted
    {
        private readonly Glyphs glyph;
        private readonly ToolTip tip;

        public IconButton(float sc, Glyphs glyph, string tipText, EventHandler click) : base(sc)
        {
            this.glyph = glyph;
            Size = new Size(D(36), D(36));
            AccessibleName = tipText;
            if (click != null) Click += click;
            if (!string.IsNullOrEmpty(tipText))
            {
                tip = new ToolTip();
                tip.SetToolTip(this, tipText);
            }
        }

        protected override void OnKeyDown(KeyEventArgs e)
        {
            if (e.KeyCode == Keys.Space || e.KeyCode == Keys.Enter) { OnClick(EventArgs.Empty); e.Handled = true; }
            base.OnKeyDown(e);
        }

        protected override void OnPaint(PaintEventArgs e)
        {
            Graphics g = Prepare(e);
            Palette p = Theme.P;
            RectangleF r = new RectangleF(0, 0, Width - 1, Height - 1);
            if (Hover)
                using (GraphicsPath path = Icons.Rounded(r, 9 * Sc))
                using (SolidBrush br = new SolidBrush(p.HoverFill))
                    g.FillPath(br, path);
            float s = D(20);
            Icons.Draw(g, glyph, new RectangleF((Width - s) / 2f, (Height - s) / 2f, s, s), Hover ? p.Text : p.Muted, 1.7f * Sc);
            if (ShowRing) Ring(g, RectangleF.Inflate(r, -1, -1), 9 * Sc);
        }

        protected override void Dispose(bool disposing)
        {
            if (disposing && tip != null) tip.Dispose();
            base.Dispose(disposing);
        }
    }

    internal sealed class OptionRow : Painted
    {
        private readonly string title, text;
        public bool Selected;

        public OptionRow(float sc, string title, string text, bool selected) : base(sc)
        {
            this.title = title;
            this.text = text;
            Selected = selected;
            SetStyle(ControlStyles.Selectable, false);
            Sync();
        }

        public Color Fill { get { Palette p = Theme.P; return Selected ? p.OrangeSoft : (Hover ? p.HoverFill : p.Surface); } }

        public void Sync()
        {
            Color f = Fill;
            BackColor = f;
            foreach (Control c in Controls) if (c is Label) c.BackColor = f;
            Invalidate(true);
        }

        protected override void OnControlAdded(ControlEventArgs e)
        {
            base.OnControlAdded(e);
            e.Control.MouseEnter += delegate { Sync(); };
            e.Control.MouseLeave += delegate { Sync(); };
            if (e.Control is Label) e.Control.BackColor = Fill;
        }

        protected override void OnMouseEnter(EventArgs e) { base.OnMouseEnter(e); Sync(); }
        protected override void OnMouseLeave(EventArgs e) { base.OnMouseLeave(e); Hover = IsHandleCreated && ClientRectangle.Contains(PointToClient(Cursor.Position)); Sync(); }

        protected override void OnPaint(PaintEventArgs e)
        {
            Graphics g = Prepare(e);
            Palette p = Theme.P;
            RectangleF r = new RectangleF(0.5f, 0.5f, Width - 1.5f, Height - 1.5f);
            using (GraphicsPath path = Icons.Rounded(r, 14 * Sc))
            using (SolidBrush br = new SolidBrush(Fill))
            using (Pen pen = new Pen(Selected ? p.Orange : p.Border, Selected ? 1.6f * Sc : Math.Max(1f, Sc)))
            {
                g.FillPath(br, path);
                g.DrawPath(pen, path);
            }
            RectangleF dot = new RectangleF(D(18), D(17), D(20), D(20));
            using (Pen pen = new Pen(Selected ? p.Orange : p.Faint, 1.8f * Sc)) g.DrawEllipse(pen, dot);
            if (Selected) using (SolidBrush br = new SolidBrush(p.Orange)) g.FillEllipse(br, RectangleF.Inflate(dot, -D(5), -D(5)));
            TextRenderer.DrawText(g, title, Fonts.Strong(15f * Sc), new Rectangle(D(50), D(14), Width - D(64), D(24)), p.Text,
                TextFormatFlags.NoPadding | TextFormatFlags.SingleLine | TextFormatFlags.VerticalCenter);
            TextRenderer.DrawText(g, text, Fonts.Body(13f * Sc), new Rectangle(D(50), D(40), Width - D(64), D(22)), p.Muted,
                TextFormatFlags.NoPadding | TextFormatFlags.SingleLine | TextFormatFlags.VerticalCenter | TextFormatFlags.EndEllipsis);
        }
    }

    internal sealed class MenuRenderer : ToolStripProfessionalRenderer
    {
        public MenuRenderer() : base(new MenuColors()) { RoundedEdges = false; }

        protected override void OnRenderItemText(ToolStripItemTextRenderEventArgs e)
        {
            Palette p = Theme.P;
            e.TextColor = e.Item.Enabled ? p.Text : p.Faint;
            if (e.Item.Enabled && (e.TextFormat & TextFormatFlags.Right) != 0) e.TextColor = p.Muted;
            base.OnRenderItemText(e);
        }

        protected override void OnRenderArrow(ToolStripArrowRenderEventArgs e)
        {
            e.ArrowColor = Theme.P.Muted;
            base.OnRenderArrow(e);
        }

        protected override void OnRenderItemCheck(ToolStripItemImageRenderEventArgs e)
        {
            Rectangle r = e.ImageRectangle;
            float s = Math.Min(r.Width, r.Height);
            Icons.Draw(e.Graphics, Glyphs.Check, new RectangleF(r.X + (r.Width - s) / 2f, r.Y + (r.Height - s) / 2f, s, s), Theme.P.Orange, Math.Max(1.6f, s * 0.13f));
        }
    }

    internal sealed class MenuColors : ProfessionalColorTable
    {
        private static Palette P { get { return Theme.P; } }
        public override Color MenuItemSelected { get { return P.HoverFill; } }
        public override Color MenuItemBorder { get { return P.HoverFill; } }
        public override Color MenuBorder { get { return P.Border; } }
        public override Color ToolStripDropDownBackground { get { return P.Surface; } }
        public override Color ImageMarginGradientBegin { get { return P.Surface; } }
        public override Color ImageMarginGradientMiddle { get { return P.Surface; } }
        public override Color ImageMarginGradientEnd { get { return P.Surface; } }
        public override Color SeparatorDark { get { return P.Border; } }
        public override Color SeparatorLight { get { return P.Surface; } }
        public override Color CheckBackground { get { return P.Surface; } }
        public override Color CheckSelectedBackground { get { return P.HoverFill; } }
        public override Color CheckPressedBackground { get { return P.HoverFill; } }
        public override Color ButtonSelectedBorder { get { return P.HoverFill; } }
        public override Color MenuItemSelectedGradientBegin { get { return P.HoverFill; } }
        public override Color MenuItemSelectedGradientEnd { get { return P.HoverFill; } }
        public override Color MenuItemPressedGradientBegin { get { return P.HoverFill; } }
        public override Color MenuItemPressedGradientEnd { get { return P.HoverFill; } }
    }
}
