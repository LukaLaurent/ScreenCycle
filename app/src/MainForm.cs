using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Drawing;
using System.IO;
using System.Runtime.InteropServices;
using System.Windows.Forms;

namespace ScreenCycle
{
    internal sealed class MainForm : Form
    {
        private const int W = 880, H = 640, HeaderH = 64;
        private readonly TrayApp app;
        private float sc;
        private int tab;
        private Pane header, content;
        private Bitmap logo;
        private Panel list;
        private Panel dropLine;
        private Label summary, footHint, keyWarn;
        private readonly List<ScreenRow> rows = new List<ScreenRow>();
        private int dragFrom = -1, dropAt = -1;
        private readonly Dictionary<int, int> scrollMemory = new Dictionary<int, int>();
        private Panel scroller;

        public MainForm(TrayApp app, int tab)
        {
            this.app = app;
            this.tab = tab;
            Point cursor = Cursor.Position;
            sc = Native.ScaleAt(cursor);
            FormBorderStyle = FormBorderStyle.None;
            StartPosition = FormStartPosition.Manual;
            AutoScaleMode = AutoScaleMode.None;
            DoubleBuffered = true;
            KeyPreview = true;
            ShowInTaskbar = true;
            Text = "ScreenCycle";
            Icon = Icons.MakeIcon(Math.Max(32, D(32)), IconState.Running);
            Size = new Size(D(W), D(H));
            Rectangle work = Screen.FromPoint(cursor).WorkingArea;
            Location = new Point(work.Left + (work.Width - Width) / 2, work.Top + Math.Max(0, (work.Height - Height) / 2));
            Build();
        }

        private int D(float v) { return (int)Math.Round(v * sc); }

        private AppConfig Cfg { get { return app.Cfg; } }

        protected override CreateParams CreateParams
        {
            get
            {
                CreateParams cp = base.CreateParams;
                cp.ClassStyle |= 0x20000;
                cp.Style |= 0x20000 | 0x80000;
                return cp;
            }
        }

        protected override void OnHandleCreated(EventArgs e)
        {
            base.OnHandleCreated(e);
            Frame.Apply(Handle);
        }

        protected override void OnShown(EventArgs e)
        {
            base.OnShown(e);
            ActiveControl = null;
        }

        protected override void WndProc(ref Message m)
        {
            if (m.Msg == Native.WM_DPICHANGED)
            {
                sc = (m.WParam.ToInt32() & 0xFFFF) / 96f;
                Native.RECT r = (Native.RECT)Marshal.PtrToStructure(m.LParam, typeof(Native.RECT));
                Bounds = new Rectangle(r.Left, r.Top, D(W), D(H));
                Build();
                m.Result = IntPtr.Zero;
                return;
            }
            base.WndProc(ref m);
        }

        protected override bool ProcessCmdKey(ref Message msg, Keys keyData)
        {
            if (keyData == Keys.Escape) { Close(); return true; }
            return base.ProcessCmdKey(ref msg, keyData);
        }

        public void ShowTab(int i)
        {
            if (i == tab) return;
            tab = i;
            Rebuild();
        }

        public void Rebuild()
        {
            if (IsDisposed) return;
            if (IsHandleCreated) BeginInvoke((Action)Build); else Build();
        }

        private void Build()
        {
            if (IsDisposed) return;
            if (scroller != null && !scroller.IsDisposed) scrollMemory[tab] = -scroller.AutoScrollPosition.Y;
            SuspendLayout();
            if (Size != new Size(D(W), D(H))) Size = new Size(D(W), D(H));
            Control[] old = new Control[Controls.Count];
            Controls.CopyTo(old, 0);
            Controls.Clear();
            foreach (Control c in old) c.Dispose();
            list = null;
            dropLine = null;
            summary = footHint = keyWarn = null;
            scroller = null;
            rows.Clear();

            Palette p = Theme.P;
            BackColor = p.Bg;
            if (logo != null) logo.Dispose();
            logo = Icons.App(D(30), IconState.Running);

            header = new Pane();
            header.Bounds = new Rectangle(0, 0, ClientSize.Width, D(HeaderH));
            header.BackColor = p.Bg;
            header.Paint += PaintHeader;
            header.MouseDown += Drag;

            Font hf = Fonts.Head(18f * sc);
            int x = D(60) + TextRenderer.MeasureText("ScreenCycle", hf, Size.Empty, TextFormatFlags.NoPadding).Width + D(16);
            string[] names = { L.T("tabScreens"), L.T("tabBehavior"), L.T("tabShortcuts"), L.T("tabSettings"), L.T("tabAbout") };
            for (int i = 0; i < names.Length; i++)
            {
                int index = i;
                TabPill t = new TabPill(sc, names[i], i == tab);
                t.Location = new Point(x, (header.Height - t.Height) / 2);
                t.Click += delegate { ShowTab(index); };
                header.Controls.Add(t);
                x = t.Right + D(2);
            }
            WinButton close = new WinButton(sc, false);
            close.Location = new Point(header.Width - D(15) - close.Width, (header.Height - close.Height) / 2);
            close.Click += delegate { Close(); };
            header.Controls.Add(close);
            WinButton min = new WinButton(sc, true);
            min.Location = new Point(close.Left - D(4) - min.Width, close.Top);
            min.Click += delegate { WindowState = FormWindowState.Minimized; };
            header.Controls.Add(min);

            content = new Pane();
            content.Bounds = new Rectangle(0, header.Bottom, ClientSize.Width, ClientSize.Height - header.Bottom);
            content.BackColor = p.Bg;
            content.MouseDown += Drag;

            switch (tab)
            {
                case 0: BuildScreens(); break;
                case 1: BuildBehavior(); break;
                case 2: BuildShortcuts(); break;
                case 3: BuildSettings(); break;
                default: BuildAbout(); break;
            }

            Controls.Add(content);
            Controls.Add(header);
            ResumeLayout();
            if (IsHandleCreated) Frame.Apply(Handle);
            int saved;
            if (scroller != null && scrollMemory.TryGetValue(tab, out saved)) scroller.AutoScrollPosition = new Point(0, saved);
            ActiveControl = null;
        }

        private void PaintHeader(object sender, PaintEventArgs e)
        {
            Graphics g = e.Graphics;
            Palette p = Theme.P;
            Icons.Smooth(g);
            g.DrawImage(logo, D(20), (header.Height - logo.Height) / 2);
            TextRenderer.DrawText(g, "ScreenCycle", Fonts.Head(18f * sc), new Rectangle(D(60), 0, D(200), header.Height), p.Text,
                TextFormatFlags.VerticalCenter | TextFormatFlags.NoPadding | TextFormatFlags.SingleLine);
            using (Pen pen = new Pen(p.Border, Math.Max(1f, (float)Math.Floor(sc))))
                g.DrawLine(pen, 0, header.Height - 1, header.Width, header.Height - 1);
        }

        private void Drag(object sender, MouseEventArgs e)
        {
            if (e.Button == MouseButtons.Left) Native.Drag(Handle);
        }

        private void Save(AppConfig work)
        {
            work.Normalize();
            app.Apply(work);
        }

        private AppConfig Work() { return Cfg.Clone(); }

        private Label AddRow(Card card, int top, int height, string title, string hint, Control control)
        {
            Palette p = Theme.P;
            control.Location = new Point(card.Width - D(20) - control.Width, top + (height - control.Height) / 2);
            Label t = Ui.Text(title, Fonts.Strong(14.5f * sc), p.Text, p.Surface);
            card.Controls.Add(t);
            card.Controls.Add(control);
            if (hint == null)
            {
                t.Location = new Point(D(20), top + (height - t.PreferredHeight) / 2);
                return null;
            }
            Label h = Ui.Text(hint, Fonts.Body(13f * sc), p.Muted, p.Surface);
            h.MaximumSize = new Size(control.Left - D(40), 0);
            int block = t.PreferredHeight + D(4) + h.PreferredHeight;
            t.Location = new Point(D(20), top + (height - block) / 2);
            h.Location = new Point(D(20), t.Top + t.PreferredHeight + D(4));
            card.Controls.Add(h);
            return h;
        }

        private sealed class RowSpec
        {
            public string Title, Hint;
            public Control Control;
            public RowSpec(string title, string hint, Control control) { Title = title; Hint = hint; Control = control; }
        }

        private int Section(Control parent, int y, int width, string heading, params RowSpec[] specs)
        {
            Palette p = Theme.P;
            int pad = D(24);
            if (heading != null)
            {
                Label h = Ui.Text(heading, Fonts.Head(15f * sc), p.Text, p.Bg);
                h.Location = new Point(pad + D(2), y);
                parent.Controls.Add(h);
                y = h.Bottom + D(10);
            }
            Card card = new Card(sc);
            card.Bounds = new Rectangle(pad, y, width, 10);
            parent.Controls.Add(card);
            int top = 0;
            for (int i = 0; i < specs.Length; i++)
            {
                RowSpec s = specs[i];
                int height = s.Hint == null ? D(56) : D(70);
                if (s.Hint != null)
                {
                    Label probe = Ui.Text(s.Hint, Fonts.Body(13f * sc), p.Muted, p.Surface);
                    probe.MaximumSize = new Size(width - s.Control.Width - D(80), 0);
                    int need = Ui.Text(s.Title, Fonts.Strong(14.5f * sc), p.Text, p.Surface).PreferredHeight + D(4) + probe.PreferredHeight + D(28);
                    probe.Dispose();
                    height = Math.Max(height, need);
                }
                if (i > 0) card.Dividers.Add(top);
                AddRow(card, top, height, s.Title, s.Hint, s.Control);
                top += height;
            }
            card.Height = top;
            return card.Bottom + D(26);
        }

        private Panel MakeScroller()
        {
            scroller = Ui.Scroller(new Rectangle(0, 0, content.Width, content.Height));
            scroller.MouseDown += Drag;
            content.Controls.Add(scroller);
            return scroller;
        }

        private int ScrollWidth { get { return content.Width - D(24) - Math.Max(D(24), SystemInformation.VerticalScrollBarWidth + D(10)); } }

        private void EndScroll(Panel s, int y)
        {
            Panel spacer = new Panel();
            spacer.Bounds = new Rectangle(0, y, 1, 1);
            spacer.BackColor = Theme.P.Bg;
            s.Controls.Add(spacer);
        }

        private void BuildScreens()
        {
            Palette p = Theme.P;
            int pad = D(24), cw = content.Width - 2 * pad;
            if (Cfg.Items.Count == 0)
            {
                BuildEmpty();
                return;
            }

            Label title = Ui.Text(L.T("screensTitle"), Fonts.Head(19f * sc), p.Text, p.Bg);
            title.Location = new Point(pad + D(2), D(20));
            content.Controls.Add(title);
            summary = Ui.Text(Summary(), Fonts.Body(13.5f * sc), p.Muted, p.Bg);
            summary.Location = new Point(pad + D(2), title.Bottom + D(2));
            content.Controls.Add(summary);
            PillButton add = new PillButton(sc, L.T("addScreen"), false, null, 40, Glyphs.Plus);
            add.Click += delegate { ShowAddMenu(add); };
            add.Location = new Point(pad + cw - add.Width, D(24));
            content.Controls.Add(add);

            int footH = D(84);
            Card card = new Card(sc);
            int top = summary.Bottom + D(16);
            int fit = Math.Max(1, (content.Height - top - footH - D(12)) / D(70));
            card.Bounds = new Rectangle(pad, top, cw, fit * D(70) + D(12));
            list = Ui.Scroller(new Rectangle(D(6), D(6), cw - D(12), card.Height - D(12)));
            list.BackColor = p.Surface;
            card.Controls.Add(list);
            content.Controls.Add(card);
            scroller = list;
            FillRows();

            PillButton start = new PillButton(sc, L.T("startRotation"), true, delegate { StartRotation(null); }, 44, Glyphs.Play);
            start.Location = new Point(pad + cw - start.Width, card.Bottom + (content.Height - card.Bottom - start.Height) / 2);
            content.Controls.Add(start);
            int left = pad + D(2);
            int right = start.Left - D(12);
            if (app.WasRunning)
            {
                PillButton keep = new PillButton(sc, L.T("keepStopped"), false, delegate { app.StopRequested = true; Close(); }, 44);
                keep.Location = new Point(start.Left - D(10) - keep.Width, start.Top);
                content.Controls.Add(keep);
                right = keep.Left - D(12);
            }
            footHint = Ui.Wrap(L.T(app.WasRunning ? "footPaused" : "footStopped"), Fonts.Body(13f * sc), p.Muted, p.Bg, right - left);
            footHint.Location = new Point(left, start.Top + (start.Height - footHint.PreferredHeight) / 2);
            content.Controls.Add(footHint);
            start.Enabled = Cfg.Items.Exists(delegate(RotationItem i) { return i.Enabled; });
        }

        private void BuildEmpty()
        {
            Palette p = Theme.P;
            int width = content.Width;
            Image nova = Program.LoadNova();
            int y = D(70);
            if (nova != null)
            {
                Bitmap b = new Bitmap(D(96), D(96));
                using (Graphics g = Graphics.FromImage(b))
                {
                    g.InterpolationMode = System.Drawing.Drawing2D.InterpolationMode.HighQualityBicubic;
                    g.DrawImage(nova, 0, 0, b.Width, b.Height);
                }
                nova.Dispose();
                ImageBox img = new ImageBox(sc, b);
                img.Location = new Point((width - img.Width) / 2, y);
                content.Controls.Add(img);
                y = img.Bottom + D(20);
            }
            Label t = Ui.Centered(L.T("emptyTitle"), Fonts.Head(22f * sc), p.Text, p.Bg, width, y);
            content.Controls.Add(t);
            int inner = D(460);
            Label s = Ui.Centered(L.T("emptyText"), Fonts.Body(14.5f * sc), p.Muted, p.Bg, inner, t.Bottom + D(8));
            s.Left = (width - inner) / 2;
            content.Controls.Add(s);
            PillButton add = new PillButton(sc, L.T("addFirst"), true, null, 44, Glyphs.Plus);
            add.Click += delegate { ShowAddMenu(add); };
            add.Location = new Point((width - add.Width) / 2, s.Bottom + D(26));
            content.Controls.Add(add);
        }

        private string Summary()
        {
            int on = 0, total = 0;
            foreach (RotationItem i in Cfg.Items) if (i.Enabled) { on++; total += i.DurationSeconds; }
            string count = Cfg.Items.Count == 1 ? L.T("sumOne") : L.F("sumMany", Cfg.Items.Count);
            if (on == 0) return count + ", " + L.T("sumNoneOn");
            return count + ", " + L.F("sumOn", on) + ", " + L.F("sumRound", Duration(total));
        }

        internal static string Duration(int s)
        {
            if (s < 60) return s + " s";
            if (s < 3600) return s % 60 == 0 ? (s / 60) + " min" : (s / 60) + " min " + (s % 60) + " s";
            int m = (s % 3600) / 60;
            return m == 0 ? (s / 3600) + " h" : (s / 3600) + " h " + m + " min";
        }

        private void FillRows()
        {
            int rowH = D(70);
            int width = list.Width - SystemInformation.VerticalScrollBarWidth - D(2);
            if (Cfg.Items.Count * rowH <= list.Height) width = list.Width;
            for (int i = 0; i < Cfg.Items.Count; i++)
            {
                int index = i;
                RotationItem it = Cfg.Items[i];
                ScreenRow r = new ScreenRow(sc, it, i < Cfg.Items.Count - 1);
                r.Bounds = new Rectangle(0, i * rowH, width, rowH);
                r.Toggled += delegate(bool on) { SetEnabled(index, on); };
                r.MoreClicked += delegate(Control from) { ShowRowMenu(index, from); };
                r.DoubleClick += delegate { Edit(index); };
                r.DragMove += delegate(Point screen) { DragRow(index, screen); };
                r.DragEnd += delegate(bool drop) { DragDone(drop); };
                rows.Add(r);
                list.Controls.Add(r);
            }
            dropLine = new Panel();
            dropLine.BackColor = Theme.P.Orange;
            dropLine.Visible = false;
            list.Controls.Add(dropLine);
            dropLine.BringToFront();
        }

        private void DragRow(int from, Point screen)
        {
            if (list == null) return;
            dragFrom = from;
            Point pt = list.PointToClient(screen);
            int rowH = D(70);
            int y = pt.Y - list.AutoScrollPosition.Y;
            int at = Math.Max(0, Math.Min(Cfg.Items.Count, (y + rowH / 2) / rowH));
            if (pt.Y < D(20) && list.VerticalScroll.Visible) list.AutoScrollPosition = new Point(0, Math.Max(0, -list.AutoScrollPosition.Y - D(12)));
            else if (pt.Y > list.Height - D(20) && list.VerticalScroll.Visible) list.AutoScrollPosition = new Point(0, -list.AutoScrollPosition.Y + D(12));
            dropAt = at;
            bool same = at == from || at == from + 1;
            dropLine.Visible = !same;
            if (!same)
            {
                int w = rows.Count > 0 ? rows[0].Width : list.Width;
                dropLine.Bounds = new Rectangle(D(10), at * rowH + list.AutoScrollPosition.Y - D(1), w - D(20), Math.Max(2, D(3)));
                dropLine.BringToFront();
            }
        }

        private void DragDone(bool drop)
        {
            if (dropLine != null) dropLine.Visible = false;
            int from = dragFrom, at = dropAt;
            dragFrom = dropAt = -1;
            if (!drop || from < 0 || at < 0 || at == from || at == from + 1) return;
            AppConfig work = Work();
            RotationItem it = work.Items[from];
            work.Items.RemoveAt(from);
            if (at > from) at--;
            work.Items.Insert(at, it);
            Save(work);
            Rebuild();
        }

        private void SetEnabled(int index, bool on)
        {
            AppConfig work = Work();
            if (index >= work.Items.Count) return;
            work.Items[index].Enabled = on;
            Save(work);
            if (summary != null) summary.Text = Summary();
            Rebuild();
        }

        private void ShowAddMenu(Control from)
        {
            ContextMenuStrip m = Ui.Menu(sc);
            Ui.Item(m, sc, L.T("kindWebsite"), true, delegate { Add(ItemKind.Website); });
            Ui.Item(m, sc, L.T("kindApp"), true, delegate { Add(ItemKind.Application); });
            Ui.Item(m, sc, L.T("kindWindow"), true, delegate { Add(ItemKind.Window); });
            m.Show(from, new Point(0, from.Height + D(4)));
        }

        private void ShowRowMenu(int index, Control from)
        {
            int count = Cfg.Items.Count;
            ContextMenuStrip m = Ui.Menu(sc);
            Ui.Item(m, sc, L.T("rEdit"), true, delegate { Edit(index); });
            Ui.Item(m, sc, L.T("rDuplicate"), true, delegate { Duplicate(index); });
            Ui.Item(m, sc, L.T("rStartHere"), Cfg.Items[index].Enabled, delegate { StartRotation(Cfg.Items[index].Id); });
            m.Items.Add(new ToolStripSeparator());
            Ui.Item(m, sc, L.T("rUp"), index > 0, delegate { MoveItem(index, index - 1); });
            Ui.Item(m, sc, L.T("rDown"), index < count - 1, delegate { MoveItem(index, index + 1); });
            m.Items.Add(new ToolStripSeparator());
            Ui.Item(m, sc, L.T("rRemove"), true, delegate { Remove(index); });
            m.Show(from, new Point(from.Width - m.PreferredSize.Width, from.Height + D(2)));
        }

        private void Add(ItemKind kind)
        {
            RotationItem it = new RotationItem();
            it.Kind = kind;
            it.DurationSeconds = Cfg.DefaultDurationSeconds;
            using (ItemEditorForm f = new ItemEditorForm(it, true))
            {
                if (f.ShowDialog(this) != DialogResult.OK) return;
                AppConfig work = Work();
                work.Items.Add(f.Result);
                Save(work);
            }
            scrollMemory[0] = int.MaxValue / 4;
            Rebuild();
        }

        private void Edit(int index)
        {
            if (index >= Cfg.Items.Count) return;
            using (ItemEditorForm f = new ItemEditorForm(Cfg.Items[index], false))
            {
                if (f.ShowDialog(this) != DialogResult.OK) return;
                AppConfig work = Work();
                work.Items[index] = f.Result;
                Save(work);
            }
            Rebuild();
        }

        private void Duplicate(int index)
        {
            AppConfig work = Work();
            RotationItem copy = work.Items[index].Clone();
            copy.Id = Guid.NewGuid().ToString("N");
            if (copy.Name.Length > 0) copy.Name = L.F("copyOf", copy.Name);
            work.Items.Insert(index + 1, copy);
            Save(work);
            Rebuild();
        }

        private void MoveItem(int from, int to)
        {
            AppConfig work = Work();
            RotationItem it = work.Items[from];
            work.Items.RemoveAt(from);
            work.Items.Insert(to, it);
            Save(work);
            Rebuild();
        }

        private void Remove(int index)
        {
            RotationItem it = Cfg.Items[index];
            if (!Dialogs.Confirm(this, L.T("removeTitle"), L.F("removeAsk", it.DisplayName), L.T("remove"), true)) return;
            AppConfig work = Work();
            work.Items.RemoveAt(index);
            Save(work);
            Rebuild();
        }

        private void StartRotation(string at)
        {
            app.StartRequested = true;
            app.StartAtItemId = at;
            Close();
        }

        public void ScrollTo(int y)
        {
            if (scroller != null) scroller.AutoScrollPosition = new Point(0, y);
        }

        public void RefreshStatus()
        {
            if (IsDisposed || footHint == null) return;
            footHint.Text = L.T(app.WasRunning ? "footPaused" : "footStopped");
        }

        private void BuildBehavior()
        {
            Panel s = MakeScroller();
            int width = ScrollWidth;
            int y = D(22);

            List<string> screenNames = new List<string>();
            List<string> devices = new List<string>();
            screenNames.Add(L.T("monMain"));
            devices.Add("");
            Screen[] all = Screen.AllScreens;
            for (int i = 0; i < all.Length; i++)
            {
                Screen sc2 = all[i];
                screenNames.Add(L.F("monItem", i + 1, sc2.Bounds.Width, sc2.Bounds.Height) + (sc2.Primary ? " " + L.T("monPrimary") : ""));
                devices.Add(sc2.DeviceName);
            }
            int mi = devices.FindIndex(delegate(string d) { return string.Equals(d, Cfg.MonitorDevice, StringComparison.OrdinalIgnoreCase); });
            if (mi < 0 && Cfg.MonitorDevice.Length > 0)
            {
                screenNames.Add(L.F("monMissing", Cfg.MonitorDevice));
                devices.Add(Cfg.MonitorDevice);
                mi = devices.Count - 1;
            }
            Choice monitor = new Choice(sc, screenNames.ToArray(), Math.Max(0, mi), D(280));
            monitor.Changed += delegate { AppConfig w = Work(); w.MonitorDevice = devices[monitor.SelectedIndex]; Save(w); };
            Choice transition = new Choice(sc, new[] { L.T("trFade"), L.T("trBlack"), L.T("trNone") }, (int)Cfg.Transition, D(220));
            NumberField trMs = new NumberField(sc, 0, 5000, Cfg.TransitionMs, "ms", D(130));
            trMs.Enabled = Cfg.Transition != TransitionKind.None;
            transition.Changed += delegate
            {
                AppConfig w = Work();
                w.Transition = (TransitionKind)transition.SelectedIndex;
                Save(w);
                trMs.Enabled = w.Transition != TransitionKind.None;
            };
            trMs.ValueChanged += delegate { AppConfig w = Work(); w.TransitionMs = trMs.Number; Save(w); };
            NumberField defSec = new NumberField(sc, 1, 86400, Cfg.DefaultDurationSeconds, L.T("unitSeconds"), D(130));
            defSec.ValueChanged += delegate { AppConfig w = Work(); w.DefaultDurationSeconds = defSec.Number; Save(w); };
            y = Section(s, y, width, L.T("secDisplay"),
                new RowSpec(L.T("bScreen"), L.T("bScreenHint"), monitor),
                new RowSpec(L.T("bTransition"), null, transition),
                new RowSpec(L.T("bTransitionMs"), null, trMs),
                new RowSpec(L.T("bDefault"), L.T("bDefaultHint"), defSec));

            Toggle onLaunch = BoolToggle(Cfg.StartRotationOnLaunch, delegate(AppConfig w, bool v) { w.StartRotationOnLaunch = v; });
            NumberField delay = new NumberField(sc, 0, 3600, Cfg.StartupDelaySeconds, L.T("unitSeconds"), D(130));
            delay.ValueChanged += delegate { AppConfig w = Work(); w.StartupDelaySeconds = delay.Number; Save(w); };
            y = Section(s, y, width, L.T("secStart"),
                new RowSpec(L.T("bOnLaunch"), L.T("bOnLaunchHint"), onLaunch),
                new RowSpec(L.T("bDelay"), L.T("bDelayHint"), delay));

            NumberField resume = new NumberField(sc, 1, 3600, Cfg.ResumeAfterIdleSeconds, L.T("unitSeconds"), D(130));
            resume.Enabled = Cfg.PauseOnUserActivity;
            resume.ValueChanged += delegate { AppConfig w = Work(); w.ResumeAfterIdleSeconds = resume.Number; Save(w); };
            Toggle pause = BoolToggle(Cfg.PauseOnUserActivity, delegate(AppConfig w, bool v) { w.PauseOnUserActivity = v; resume.Enabled = v; });
            y = Section(s, y, width, L.T("secRunning"),
                new RowSpec(L.T("bAwake"), L.T("bAwakeHint"), BoolToggle(Cfg.KeepScreenAwake, delegate(AppConfig w, bool v) { w.KeepScreenAwake = v; })),
                new RowSpec(L.T("bPause"), L.T("bPauseHint"), pause),
                new RowSpec(L.T("bResume"), null, resume),
                new RowSpec(L.T("bReopen"), L.T("bReopenHint"), BoolToggle(Cfg.RelaunchClosedItems, delegate(AppConfig w, bool v) { w.RelaunchClosedItems = v; })));

            y = Section(s, y, width, L.T("secOnScreen"),
                new RowSpec(L.T("bProgress"), L.T("bProgressHint"), BoolToggle(Cfg.ShowProgressBar, delegate(AppConfig w, bool v) { w.ShowProgressBar = v; })),
                new RowSpec(L.T("bMouse"), L.T("bMouseHint"), BoolToggle(Cfg.ParkMouseCursor, delegate(AppConfig w, bool v) { w.ParkMouseCursor = v; })),
                new RowSpec(L.T("bTaskbar"), L.T("bTaskbarHint"), BoolToggle(Cfg.AutoHideTaskbar, delegate(AppConfig w, bool v) { w.AutoHideTaskbar = v; })),
                new RowSpec(L.T("bMessages"), L.T("bMessagesHint"), BoolToggle(Cfg.ShowNotifications, delegate(AppConfig w, bool v) { w.ShowNotifications = v; })));

            y = Section(s, y, width, L.T("secQuit"),
                new RowSpec(L.T("bClose"), L.T("bCloseHint"), BoolToggle(Cfg.CloseLaunchedAppsOnExit, delegate(AppConfig w, bool v) { w.CloseLaunchedAppsOnExit = v; })));
            EndScroll(s, y - D(2));
        }

        private Toggle BoolToggle(bool value, Action<AppConfig, bool> set)
        {
            Toggle t = new Toggle(sc, value);
            t.Changed += delegate { AppConfig w = Work(); set(w, t.Checked); Save(w); };
            return t;
        }

        private void BuildShortcuts()
        {
            Palette p = Theme.P;
            int pad = D(24), cw = content.Width - 2 * pad;
            Label hint = Ui.Wrap(L.T("keysHint"), Fonts.Body(14f * sc), p.Muted, p.Bg, cw);
            hint.Location = new Point(pad + D(2), D(22));
            content.Controls.Add(hint);

            string[] names = { L.T("hkPause"), L.T("hkNext"), L.T("hkPrev"), L.T("hkStartStop"), L.T("hkOpen"), L.T("hkQuit") };
            HotkeySpec[] specs = Cfg.Hotkeys.All;
            int row = D(58);
            Card card = new Card(sc);
            card.Bounds = new Rectangle(pad, hint.Top + hint.PreferredHeight + D(18), cw, row * names.Length);
            for (int i = 0; i < names.Length; i++)
            {
                int index = i;
                if (i > 0) card.Dividers.Add(row * i);
                KeyBox box = new KeyBox(sc, specs[i]);
                box.Recording += app.SuspendHotkeys;
                box.Changed += delegate { SetKey(index, box); };
                AddRow(card, row * i, row, names[i], null, box);
            }
            content.Controls.Add(card);

            PillButton reset = new PillButton(sc, L.T("keysReset"), false, delegate
            {
                AppConfig w = Work();
                w.Hotkeys = new HotkeySet();
                Save(w);
                Rebuild();
            });
            reset.Location = new Point(pad + cw - reset.Width, card.Bottom + D(18));
            content.Controls.Add(reset);
            keyWarn = Ui.Wrap("", Fonts.Body(13.5f * sc), p.Danger, p.Bg, cw - reset.Width - D(20));
            keyWarn.Location = new Point(pad + D(2), reset.Top + D(10));
            content.Controls.Add(keyWarn);
            ShowKeyWarning(null);
        }

        private void SetKey(int index, KeyBox box)
        {
            HotkeySpec v = box.Value;
            HotkeySpec[] all = Cfg.Hotkeys.All;
            string[] names = { L.T("hkPause"), L.T("hkNext"), L.T("hkPrev"), L.T("hkStartStop"), L.T("hkOpen"), L.T("hkQuit") };
            if (!v.IsEmpty)
            {
                for (int i = 0; i < all.Length; i++)
                {
                    if (i != index && all[i].Serialize() == v.Serialize())
                    {
                        box.Value = all[index];
                        ShowKeyWarning(L.F("keysDup", v.Display(), names[i]));
                        return;
                    }
                }
            }
            AppConfig w = Work();
            switch (index)
            {
                case 0: w.Hotkeys.PauseResume = v; break;
                case 1: w.Hotkeys.Next = v; break;
                case 2: w.Hotkeys.Previous = v; break;
                case 3: w.Hotkeys.StartStop = v; break;
                case 4: w.Hotkeys.Settings = v; break;
                default: w.Hotkeys.Exit = v; break;
            }
            Save(w);
            ShowKeyWarning(null);
        }

        private void ShowKeyWarning(string text)
        {
            if (keyWarn == null) return;
            if (text == null && app.HotkeyFailures.Count > 0) text = L.F("keysBusy", string.Join(", ", app.HotkeyFailures.ToArray()));
            keyWarn.Text = text ?? "";
        }

        private void BuildSettings()
        {
            Panel s = MakeScroller();
            int width = ScrollWidth;
            int y = D(22);

            Segmented lang = new Segmented(sc, new[] { "English", "Français" }, Cfg.Language == "fr" ? 1 : 0);
            lang.Changed += delegate
            {
                string v = lang.SelectedIndex == 1 ? "fr" : "en";
                BeginInvoke((Action)delegate { AppConfig w = Work(); w.Language = v; Save(w); L.Lang = v; Build(); });
            };
            string[] modes = { "light", "system", "dark" };
            Segmented theme = new Segmented(sc, new[] { L.T("light"), L.T("system"), L.T("dark") }, Array.IndexOf(modes, Cfg.Theme));
            theme.Changed += delegate
            {
                string v = modes[theme.SelectedIndex];
                BeginInvoke((Action)delegate { AppConfig w = Work(); w.Theme = v; Save(w); Theme.Apply(v); Build(); });
            };
            Toggle startup = BoolToggle(Cfg.StartWithWindows, delegate(AppConfig w, bool v) { w.StartWithWindows = v; });
            y = Section(s, y, width, L.T("secGeneral"),
                new RowSpec(L.T("language"), null, lang),
                new RowSpec(L.T("theme"), null, theme),
                new RowSpec(L.T("startup"), L.T("startupHint"), startup));

            Toggle desk = new Toggle(sc, File.Exists(Install.DesktopPath));
            desk.Changed += delegate { Install.SetShortcut(true, desk.Checked); };
            Toggle menu = new Toggle(sc, File.Exists(Install.StartMenuPath));
            menu.Changed += delegate { Install.SetShortcut(false, menu.Checked); };
            if (Program.Packaged) y = Section(s, y, width, L.T("secShortcuts"), new RowSpec(L.T("wDesktop"), null, desk));
            else y = Section(s, y, width, L.T("secShortcuts"),
                new RowSpec(L.T("wDesktop"), null, desk),
                new RowSpec(L.T("wStartMenu"), null, menu));

            Pane files = new Pane();
            PillButton export = new PillButton(sc, L.T("export"), false, delegate { Export(); }, 34);
            PillButton import = new PillButton(sc, L.T("import"), false, delegate { Import(); }, 34);
            files.Size = new Size(export.Width + D(8) + import.Width, export.Height);
            files.BackColor = Theme.P.Surface;
            import.Location = new Point(0, 0);
            export.Location = new Point(import.Right + D(8), 0);
            files.Controls.Add(import);
            files.Controls.Add(export);
            PillButton logs = new PillButton(sc, L.T("open"), false, delegate { OpenLogs(); }, 34, Glyphs.Folder);
            Control installButton;
            string installTitle, installHint;
            if (Install.IsInstalledCopy)
            {
                installButton = new PillButton(sc, L.T("uninstall"), false, delegate { Uninstall(); }, 34);
                installTitle = L.T("uninstallTitle");
                installHint = L.T("uninstallHint");
            }
            else
            {
                installButton = new PillButton(sc, L.T("install"), false, delegate { InstallNow(); }, 34);
                installTitle = L.T("installTitle");
                installHint = L.T("installHint");
            }
            if (Program.Packaged) y = Section(s, y, width, L.T("secFiles"),
                new RowSpec(L.T("settingsFile"), L.T("settingsFileHint"), files),
                new RowSpec(L.T("logs"), L.T("logsHint"), logs));
            else y = Section(s, y, width, L.T("secFiles"),
                new RowSpec(L.T("settingsFile"), L.T("settingsFileHint"), files),
                new RowSpec(L.T("logs"), L.T("logsHint"), logs),
                new RowSpec(installTitle, installHint, installButton));
            EndScroll(s, y - D(2));
        }

        private void Export()
        {
            using (SaveFileDialog d = new SaveFileDialog())
            {
                d.Title = L.T("exportTitle");
                d.Filter = L.T("jsonFiles") + "|*.json";
                d.FileName = "ScreenCycle-settings.json";
                if (d.ShowDialog(this) != DialogResult.OK) return;
                try
                {
                    Cfg.SaveTo(d.FileName);
                    Log.Info("Settings exported to " + d.FileName);
                }
                catch (Exception ex)
                {
                    Log.Error("Export: " + ex.Message);
                    Dialogs.Info(this, L.T("exportTitle"), L.F("fileError", ex.Message));
                }
            }
        }

        private void Import()
        {
            using (OpenFileDialog d = new OpenFileDialog())
            {
                d.Title = L.T("importTitle");
                d.Filter = L.T("settingsFiles") + "|*.json;*.xml|" + L.T("allFiles") + "|*.*";
                if (d.ShowDialog(this) != DialogResult.OK) return;
                AppConfig c;
                try { c = AppConfig.LoadFrom(d.FileName); }
                catch (Exception ex)
                {
                    Log.Error("Import: " + ex.Message);
                    Dialogs.Info(this, L.T("importTitle"), L.F("fileError", ex.Message));
                    return;
                }
                if (!Dialogs.Confirm(this, L.T("importTitle"), L.F("importAsk", c.Items.Count), L.T("import"), false)) return;
                Save(c);
                L.Lang = c.Language;
                Theme.Apply(c.Theme);
                Log.Info("Settings imported from " + d.FileName);
                Rebuild();
            }
        }

        private void Uninstall()
        {
            if (!Dialogs.Confirm(this, L.T("uninstallTitle"), L.T("uninstallAsk"), L.T("uninstall"), true)) return;
            Install.Uninstall();
            Dialogs.Info(this, L.T("uninstallTitle"), L.T("uninstallDone"));
            app.ExitApp();
        }

        private void InstallNow()
        {
            string installed;
            DialogResult r;
            using (WelcomeForm w = new WelcomeForm(Cfg))
            {
                w.StartPosition = FormStartPosition.CenterParent;
                r = w.ShowDialog(this);
                installed = w.InstalledScript;
            }
            if (r != DialogResult.OK) return;
            if (installed != null)
            {
                Install.Launch(installed);
                app.ExitApp();
            }
            else Rebuild();
        }

        private void BuildAbout()
        {
            Palette p = Theme.P;
            int width = content.Width;
            ImageBox icon = new ImageBox(sc, Icons.App(D(88), IconState.Running));
            icon.Location = new Point((width - icon.Width) / 2, D(48));
            content.Controls.Add(icon);
            Label name = Ui.Centered("ScreenCycle", Fonts.Head(26f * sc), p.Text, p.Bg, width, icon.Bottom + D(16));
            content.Controls.Add(name);
            Label version = Ui.Centered(L.F("versionLabel", Program.Version), Fonts.Body(13.5f * sc), p.Muted, p.Bg, width, name.Bottom + D(2));
            content.Controls.Add(version);
            int inner = D(520);
            Label about = Ui.Centered(L.T("about"), Fonts.Body(15f * sc), p.Text, p.Bg, inner, version.Bottom + D(20));
            about.Left = (width - inner) / 2;
            content.Controls.Add(about);
            NovaLink nova = new NovaLink(sc, "NovaFox", L.T("novaSub"));
            nova.Location = new Point((width - nova.Width) / 2, content.Height - D(36) - nova.Height);
            content.Controls.Add(nova);
        }

        private static void OpenLogs()
        {
            try
            {
                Directory.CreateDirectory(Program.LogsDir);
                Process.Start("explorer.exe", "\"" + Program.LogsDir + "\"");
            }
            catch (Exception ex) { Log.Error("Could not open logs folder: " + ex.Message); }
        }

        protected override void Dispose(bool disposing)
        {
            if (disposing && logo != null) logo.Dispose();
            base.Dispose(disposing);
        }
    }

    internal sealed class ScreenRow : HoverRow
    {
        private readonly RotationItem item;
        private readonly bool divider;
        private readonly Toggle toggle;
        private readonly IconButton more;
        private bool dragging;
        private Point downAt;
        public event Action<bool> Toggled;
        public event Action<Control> MoreClicked;
        public event Action<Point> DragMove;
        public event Action<bool> DragEnd;

        public ScreenRow(float sc, RotationItem item, bool divider) : base(sc)
        {
            this.item = item;
            this.divider = divider;
            toggle = new Toggle(sc, item.Enabled);
            toggle.Changed += delegate { Action<bool> h = Toggled; if (h != null) BeginInvoke(h, toggle.Checked); };
            more = new IconButton(sc, Glyphs.More, L.T("rMore"), null);
            more.Click += delegate { Action<Control> h = MoreClicked; if (h != null) h(more); };
            Controls.Add(toggle);
            Controls.Add(more);
        }

        private Rectangle Grip { get { return new Rectangle(0, 0, D(38), Height); } }

        protected override void OnResize(EventArgs e)
        {
            base.OnResize(e);
            toggle.Location = new Point(D(38), (Height - toggle.Height) / 2);
            more.Location = new Point(Width - D(10) - more.Width, (Height - more.Height) / 2);
        }

        protected override void OnMouseMove(MouseEventArgs e)
        {
            base.OnMouseMove(e);
            Cursor = dragging || Grip.Contains(e.Location) ? Cursors.SizeAll : Cursors.Default;
            if (e.Button == MouseButtons.Left && downAt != Point.Empty)
            {
                if (!dragging && Math.Abs(e.Y - downAt.Y) > D(4)) dragging = true;
                if (dragging)
                {
                    Action<Point> h = DragMove;
                    if (h != null) h(PointToScreen(e.Location));
                }
            }
        }

        protected override void OnMouseDown(MouseEventArgs e)
        {
            base.OnMouseDown(e);
            if (e.Button == MouseButtons.Left && Grip.Contains(e.Location)) downAt = e.Location;
            else downAt = Point.Empty;
        }

        protected override void OnMouseUp(MouseEventArgs e)
        {
            base.OnMouseUp(e);
            bool was = dragging;
            dragging = false;
            downAt = Point.Empty;
            if (was)
            {
                Action<bool> h = DragEnd;
                if (h != null) BeginInvoke(h, true);
            }
        }

        protected override void OnMouseCaptureChanged(EventArgs e)
        {
            base.OnMouseCaptureChanged(e);
            if (dragging && !Capture)
            {
                dragging = false;
                downAt = Point.Empty;
                Action<bool> h = DragEnd;
                if (h != null) h(false);
            }
        }

        protected override void OnPaint(PaintEventArgs e)
        {
            Graphics g = e.Graphics;
            PaintBase(g);
            Palette p = Theme.P;
            bool on = item.Enabled;
            if (divider && !Hot)
                using (Pen pen = new Pen(p.Border, Math.Max(1f, (float)Math.Floor(Sc))))
                    g.DrawLine(pen, D(14), Height - 1, Width - D(14), Height - 1);
            Icons.Draw(g, Glyphs.Drag, new RectangleF(D(10), (Height - D(20)) / 2f, D(20), D(20)), Hot ? p.Muted : p.Faint, 1.6f * Sc);

            float cs = D(40);
            RectangleF circle = new RectangleF(D(104), (Height - cs) / 2f, cs, cs);
            using (System.Drawing.Drawing2D.GraphicsPath path = Icons.Rounded(circle, D(10)))
            using (SolidBrush br = new SolidBrush(on ? p.OrangeSoft : p.Surface2))
                g.FillPath(br, path);
            float gs = D(22);
            Icons.Draw(g, Icons.KindGlyph(item.Kind), new RectangleF(circle.X + (cs - gs) / 2, circle.Y + (cs - gs) / 2, gs, gs), on ? p.Orange : p.Faint, 1.7f * Sc);

            string right = MainForm.Duration(item.DurationSeconds) + "  ·  " + ModeName(item.Mode);
            Font rf = Fonts.Body(13f * Sc);
            int rw = TextRenderer.MeasureText(right, rf, Size.Empty, TextFormatFlags.NoPadding).Width;
            int rx = Width - D(56) - rw;
            TextRenderer.DrawText(g, right, rf, new Rectangle(rx, 0, rw + D(4), Height), on ? p.Muted : p.Faint,
                TextFormatFlags.VerticalCenter | TextFormatFlags.NoPadding | TextFormatFlags.SingleLine);

            int tx = (int)circle.Right + D(14);
            int tw = rx - tx - D(20);
            string target = item.TargetDescription;
            if (string.IsNullOrEmpty(target) || target == item.DisplayName) target = KindName(item.Kind);
            TextRenderer.DrawText(g, item.DisplayName, Fonts.Strong(14.5f * Sc), new Rectangle(tx, D(13), tw, D(24)), on ? p.Text : p.Muted,
                TextFormatFlags.NoPadding | TextFormatFlags.SingleLine | TextFormatFlags.EndEllipsis | TextFormatFlags.VerticalCenter);
            TextRenderer.DrawText(g, target, Fonts.Body(12.5f * Sc), new Rectangle(tx, D(37), tw, D(20)), on ? p.Muted : p.Faint,
                TextFormatFlags.NoPadding | TextFormatFlags.SingleLine | TextFormatFlags.PathEllipsis | TextFormatFlags.VerticalCenter);
        }

        private static string ModeName(WindowMode m)
        {
            return L.T(m == WindowMode.Fullscreen ? "modeFull" : m == WindowMode.Maximized ? "modeMax" : "modeAsIs");
        }

        private static string KindName(ItemKind k)
        {
            return L.T(k == ItemKind.Website ? "kindWebsite" : k == ItemKind.Application ? "kindApp" : "kindWindow");
        }
    }
}
