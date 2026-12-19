using System;
using System.Collections.Generic;
using System.Drawing;
using System.IO;
using System.Windows.Forms;

namespace ScreenCycle
{
    internal sealed class ItemEditorForm : DialogShell
    {
        public RotationItem Result { get; private set; }
        private readonly RotationItem item;
        private readonly bool isNew;
        private readonly float sc;
        private const int W = 640;
        private static readonly BrowserKind[] BrowserOrder = { BrowserKind.Auto, BrowserKind.Edge, BrowserKind.Chrome, BrowserKind.Firefox, BrowserKind.Brave, BrowserKind.Default };

        private Segmented kind;
        private TextField name, url, path, args, appTitle, winTitle, winProc;
        private Choice browser, profile, mode, crop;
        private NumberField duration, cropPx;
        private Toggle refresh, enabled;
        private Label match;
        private readonly List<string> profileIds = new List<string>();
        private bool collecting;

        public ItemEditorForm(RotationItem source, bool isNew)
        {
            item = source.Clone();
            this.isNew = isNew;
            sc = Native.ScaleAtCursor();
            Text = "ScreenCycle";
            Icon = Icons.MakeIcon(Math.Max(32, D(32)), IconState.Running);
            StartPosition = FormStartPosition.CenterParent;
            Build();
        }

        private int D(float v) { return (int)Math.Round(v * sc); }

        private void Rebuild()
        {
            if (collecting) return;
            Collect();
            BeginInvoke((Action)Build);
        }

        private void Build()
        {
            SuspendLayout();
            Control[] old = new Control[Controls.Count];
            Controls.CopyTo(old, 0);
            Controls.Clear();
            foreach (Control c in old) c.Dispose();
            name = url = path = args = appTitle = winTitle = winProc = null;
            browser = profile = mode = crop = null;
            cropPx = null;
            match = null;

            Palette p = Theme.P;
            BackColor = p.Bg;
            int w = D(W), pad = D(28), cw = w - 2 * pad, gap = D(16), half = (cw - gap) / 2;

            Label title = Ui.Text(L.T(isNew ? "edAdd" : "edEdit"), Fonts.Head(20f * sc), p.Text, p.Bg);
            title.Location = new Point(pad, D(24));
            Controls.Add(title);
            WinButton close = new WinButton(sc, false);
            close.Location = new Point(w - D(15) - close.Width, D(15));
            close.Click += delegate { DialogResult = DialogResult.Cancel; Close(); };
            Controls.Add(close);
            int y = title.Bottom + D(20);

            kind = new Segmented(sc, new[] { L.T("kindWebsite"), L.T("kindApp"), L.T("kindWindow") }, (int)item.Kind);
            kind.Location = new Point(pad, y);
            kind.Changed += delegate { Rebuild(); };
            Controls.Add(kind);
            y = kind.Bottom + D(18);

            name = new TextField(sc, item.Name, cw);
            y = Field(L.T("fName"), L.T("fNameHint"), name, pad, y);

            if (item.Kind == ItemKind.Website)
            {
                url = new TextField(sc, item.Url, cw);
                y = Field(L.T("fUrl"), null, url, pad, y);
                string[] names = new string[BrowserOrder.Length];
                for (int i = 0; i < names.Length; i++) names[i] = Browsers.Describe(BrowserOrder[i]);
                bool showProfile = item.Browser != BrowserKind.Default;
                browser = new Choice(sc, names, Math.Max(0, Array.IndexOf(BrowserOrder, item.Browser)), showProfile ? half : cw);
                browser.Changed += delegate { Rebuild(); };
                int y1 = Field(L.T("fBrowser"), null, browser, pad, y);
                if (showProfile)
                {
                    profile = new Choice(sc, Profiles(), Math.Max(0, profileIds.IndexOf(item.BrowserProfile ?? "")), half);
                    profile.Changed += delegate { Rebuild(); };
                    Field(L.T("fProfile"), null, profile, pad + half + gap, y);
                }
                y = y1 - D(6);
                y = Hint(BrowserHint(), pad, y, cw) + D(16);
            }
            else if (item.Kind == ItemKind.Application)
            {
                PillButton fromWin = new PillButton(sc, L.T("fFromApp"), false, delegate { PickRunning(true); });
                PillButton browse = new PillButton(sc, L.T("browse"), false, delegate { BrowseProgram(); });
                path = new TextField(sc, item.Path, cw - browse.Width - fromWin.Width - D(16));
                int top = y;
                y = Field(L.T("fPath"), null, path, pad, y);
                browse.Location = new Point(path.Right + D(8), path.Top);
                fromWin.Location = new Point(browse.Right + D(8), path.Top);
                Controls.Add(browse);
                Controls.Add(fromWin);
                args = new TextField(sc, item.Arguments, half);
                appTitle = new TextField(sc, item.TitleContains, half);
                top = y;
                y = Field(L.T("fArgs"), null, args, pad, top);
                Field(L.T("fTitleHas"), null, appTitle, pad + half + gap, top);
                y = Hint(L.T("fAppHint"), pad, y - D(6), cw) + D(16);
            }
            else
            {
                winTitle = new TextField(sc, item.TitleContains, half);
                winProc = new TextField(sc, item.ProcessName, half);
                int top = y;
                y = Field(L.T("fTitleHas"), null, winTitle, pad, top);
                Field(L.T("fProcess"), null, winProc, pad + half + gap, top);
                winTitle.Changed += delegate { UpdateMatch(); };
                winProc.Changed += delegate { UpdateMatch(); };
                PillButton pick = new PillButton(sc, L.T("fPick"), false, delegate { PickRunning(false); }, 34, Glyphs.Window);
                pick.Location = new Point(pad, y - D(4));
                Controls.Add(pick);
                match = Ui.Text("", Fonts.Body(13f * sc), p.Muted, p.Bg);
                match.AutoSize = false;
                match.AutoEllipsis = true;
                match.Bounds = new Rectangle(pick.Right + D(14), pick.Top, cw - pick.Width - D(14), pick.Height);
                match.TextAlign = ContentAlignment.MiddleLeft;
                Controls.Add(match);
                UpdateMatch();
                y = pick.Bottom + D(20);
            }

            Divider(pad, y, cw);
            y += D(20);

            duration = new NumberField(sc, 1, 86400, item.DurationSeconds, L.T("unitSeconds"), D(140));
            int dy = Field(L.T("fShowFor"), null, duration, pad, y);
            mode = new Choice(sc, new[] { L.T("modeFull"), L.T("modeMax"), L.T("modeAsIs") }, (int)item.Mode, D(190));
            mode.Changed += delegate { Rebuild(); };
            Field(L.T("fDisplay"), null, mode, duration.Right + gap, y);
            if (item.Mode == WindowMode.Fullscreen)
            {
                int ci = item.TitleBarCrop < 0 ? 1 : item.TitleBarCrop == 0 ? 0 : 2;
                int left = mode.Right + gap;
                int rest = pad + cw - left;
                cropPx = ci == 2 ? new NumberField(sc, 1, 400, item.TitleBarCrop > 0 ? item.TitleBarCrop : 40, "px", D(96)) : null;
                crop = new Choice(sc, new[] { L.T("cropAuto"), L.T("cropKeep"), L.T("cropCut") }, ci, cropPx == null ? rest : rest - cropPx.Width - D(8));
                crop.Changed += delegate { Rebuild(); };
                Field(L.T("fTitleBar"), null, crop, left, y);
                if (cropPx != null)
                {
                    cropPx.Location = new Point(crop.Right + D(8), crop.Top);
                    Controls.Add(cropPx);
                }
            }
            y = dy + D(2);

            refresh = new Toggle(sc, item.RefreshOnShow);
            enabled = new Toggle(sc, item.Enabled);
            ToggleLine(refresh, L.T("fRefresh"), pad, y);
            ToggleLine(enabled, L.T("fInclude"), pad + half + gap, y);
            y += refresh.Height + D(26);

            PillButton save = new PillButton(sc, L.T("save"), true, delegate { Accept(); });
            save.Location = new Point(pad + cw - save.Width, y);
            Controls.Add(save);
            PillButton cancel = new PillButton(sc, L.T("cancel"), false, delegate { DialogResult = DialogResult.Cancel; Close(); });
            cancel.Location = new Point(save.Left - D(10) - cancel.Width, y);
            Controls.Add(cancel);
            ClientSize = new Size(w, save.Bottom + D(24));
            ResumeLayout();
            if (IsHandleCreated) Frame.Apply(Handle);
            ActiveControl = null;
        }

        private int Field(string label, string hint, Control c, int x, int y)
        {
            Palette p = Theme.P;
            Label l = Ui.Text(label, Fonts.Strong(13.5f * sc), p.Text, p.Bg);
            l.Location = new Point(x, y);
            Controls.Add(l);
            if (hint != null)
            {
                Label h = Ui.Text(hint, Fonts.Body(12.5f * sc), p.Faint, p.Bg);
                h.Location = new Point(l.Right + D(8), y + l.PreferredHeight - h.PreferredHeight);
                Controls.Add(h);
            }
            c.Location = new Point(x, y + l.PreferredHeight + D(6));
            Controls.Add(c);
            return c.Bottom + D(16);
        }

        private int Hint(string text, int x, int y, int width)
        {
            Label h = Ui.Wrap(text, Fonts.Body(13f * sc), Theme.P.Muted, Theme.P.Bg, width);
            h.Location = new Point(x, y);
            Controls.Add(h);
            return h.Top + h.PreferredHeight;
        }

        private void Divider(int x, int y, int width)
        {
            Panel line = new Panel();
            line.BackColor = Theme.P.Border;
            line.Bounds = new Rectangle(x, y, width, Math.Max(1, (int)Math.Floor(sc)));
            Controls.Add(line);
        }

        private void ToggleLine(Toggle t, string text, int x, int y)
        {
            t.Location = new Point(x - D(3), y);
            Controls.Add(t);
            Label l = Ui.Text(text, Fonts.Body(14f * sc), Theme.P.Text, Theme.P.Bg);
            l.Location = new Point(t.Right + D(8), y + (t.Height - l.PreferredHeight) / 2);
            l.Cursor = Cursors.Hand;
            l.Click += delegate { t.Checked = !t.Checked; };
            Controls.Add(l);
        }

        private string[] Profiles()
        {
            profileIds.Clear();
            List<string> names = new List<string>();
            names.Add(L.T("profSeparate"));
            profileIds.Add("");
            BrowserKind real = Browsers.Resolve(item.Browser);
            if (real != BrowserKind.Default)
            {
                foreach (BrowserProfileInfo bp in Browsers.ListProfiles(real))
                {
                    names.Add(L.F("profMine", bp.Label));
                    profileIds.Add(bp.Id);
                }
            }
            string want = item.BrowserProfile ?? "";
            if (want.Length > 0 && profileIds.IndexOf(want) < 0)
            {
                names.Add(L.F("profMissing", want));
                profileIds.Add(want);
            }
            return names.ToArray();
        }

        private string BrowserHint()
        {
            BrowserKind b = item.Browser;
            BrowserKind real = Browsers.Resolve(b);
            if (b != BrowserKind.Default && !string.IsNullOrEmpty(item.BrowserProfile)) return L.F("brHintProfile", Browsers.Pretty(real));
            if (b == BrowserKind.Default) return L.T("brHintDefault");
            if (Browsers.Find(b) == null && b != BrowserKind.Auto) return L.T("brHintMissing");
            return L.T("brHintKiosk");
        }

        private void Collect()
        {
            collecting = true;
            try
            {
                item.Kind = (ItemKind)kind.SelectedIndex;
                item.Name = name.Value;
                if (url != null) item.Url = url.Value;
                if (browser != null)
                {
                    BrowserKind b = BrowserOrder[browser.SelectedIndex];
                    if (b != item.Browser) item.BrowserProfile = "";
                    else if (profile != null && profile.SelectedIndex < profileIds.Count) item.BrowserProfile = profileIds[profile.SelectedIndex];
                    item.Browser = b;
                }
                if (path != null) item.Path = path.Value;
                if (args != null) item.Arguments = args.Value;
                if (appTitle != null) item.TitleContains = appTitle.Value;
                if (winTitle != null) item.TitleContains = winTitle.Value;
                if (winProc != null) item.ProcessName = winProc.Value;
                item.DurationSeconds = duration.Number;
                item.Mode = (WindowMode)mode.SelectedIndex;
                if (crop != null)
                {
                    int ci = crop.SelectedIndex;
                    item.TitleBarCrop = ci == 1 ? -1 : ci == 0 ? 0 : (cropPx != null ? cropPx.Number : 40);
                }
                item.RefreshOnShow = refresh.Checked;
                item.Enabled = enabled.Checked;
            }
            finally { collecting = false; }
        }

        private void UpdateMatch()
        {
            if (match == null) return;
            Palette p = Theme.P;
            RotationItem probe = new RotationItem();
            probe.Kind = ItemKind.Window;
            probe.TitleContains = winTitle.Value;
            probe.ProcessName = winProc.Value;
            if (string.IsNullOrWhiteSpace(probe.TitleContains) && string.IsNullOrWhiteSpace(probe.ProcessName))
            {
                match.ForeColor = p.Muted;
                match.Text = L.T("matchEmpty");
                return;
            }
            int count = 0;
            WindowInfo first = null;
            foreach (WindowInfo w in WindowTools.ListAppWindows(true))
                if (ItemRuntime.MatchesWindowItem(probe, w)) { count++; if (first == null) first = w; }
            if (count == 0)
            {
                match.ForeColor = p.Muted;
                match.Text = L.T("matchNone");
            }
            else
            {
                match.ForeColor = p.Text;
                match.Text = count > 1 ? L.F("matchMany", Trim(first.Title, 50), count - 1) : L.F("matchOne", Trim(first.Title, 60));
            }
        }

        private static string Trim(string s, int n)
        {
            return s.Length <= n ? s : s.Substring(0, n - 3) + "...";
        }

        private void BrowseProgram()
        {
            using (OpenFileDialog d = new OpenFileDialog())
            {
                d.Title = L.T("browseTitle");
                d.Filter = L.T("browseFilter") + "|*.exe;*.lnk;*.bat;*.cmd|" + L.T("allFiles") + "|*.*";
                d.DereferenceLinks = false;
                try { if (File.Exists(path.Value)) d.InitialDirectory = Path.GetDirectoryName(path.Value); } catch { }
                if (d.ShowDialog(this) != DialogResult.OK) return;
                path.Value = d.FileName;
                if (name.Value.Trim().Length == 0) name.Value = Path.GetFileNameWithoutExtension(d.FileName);
            }
        }

        private void PickRunning(bool forApp)
        {
            using (WindowPickerForm p = new WindowPickerForm())
            {
                if (p.ShowDialog(this) != DialogResult.OK || p.Selected == null) return;
                WindowInfo w = p.Selected;
                if (forApp)
                {
                    if (!string.IsNullOrEmpty(w.ProcessPath)) path.Value = w.ProcessPath;
                    if (name.Value.Trim().Length == 0) name.Value = w.Title.Length > 0 ? Trim(w.Title, 40) : w.ProcessName;
                }
                else
                {
                    winTitle.Value = w.Title;
                    winProc.Value = w.ProcessName;
                    if (name.Value.Trim().Length == 0) name.Value = Trim(w.Title, 40);
                }
            }
        }

        private void Accept()
        {
            Collect();
            ItemKind k = item.Kind;
            if (k == ItemKind.Website && item.Url.Trim().Length == 0) { Complain(url, L.T("needUrl")); return; }
            if (k == ItemKind.Application && item.Path.Trim().Length == 0) { Complain(path, L.T("needPath")); return; }
            if (k == ItemKind.Window && item.TitleContains.Trim().Length == 0 && item.ProcessName.Trim().Length == 0) { Complain(winTitle, L.T("needWindow")); return; }
            if (k == ItemKind.Application)
            {
                string pth = Environment.ExpandEnvironmentVariables(item.Path.Trim().Trim('"'));
                bool looksLikePath = pth.Contains("\\") || pth.Contains("/");
                if (looksLikePath && !pth.StartsWith("shell:", StringComparison.OrdinalIgnoreCase) && !File.Exists(pth) && !Directory.Exists(pth))
                    if (!Dialogs.Confirm(this, L.T("missingTitle"), L.F("missingText", pth), L.T("keepIt"), false)) return;
            }
            item.Name = item.Name.Trim();
            item.Url = item.Url.Trim();
            if (item.Browser == BrowserKind.Default) item.BrowserProfile = "";
            item.Path = item.Path.Trim().Trim('"');
            item.Arguments = item.Arguments.Trim();
            item.TitleContains = k == ItemKind.Website ? "" : item.TitleContains.Trim();
            item.ProcessName = k == ItemKind.Window ? item.ProcessName.Trim() : "";
            if (k == ItemKind.Website) item.Url = Browsers.NormalizeUrl(item.Url);
            Result = item;
            DialogResult = DialogResult.OK;
            Close();
        }

        private void Complain(TextField f, string msg)
        {
            Dialogs.Info(this, L.T("missingInfo"), msg);
            if (f != null) f.FocusBox();
        }
    }

    internal sealed class WindowPickerForm : DialogShell
    {
        private readonly float sc;
        private Panel list;
        public WindowInfo Selected { get; private set; }

        public WindowPickerForm()
        {
            sc = Native.ScaleAtCursor();
            Text = "ScreenCycle";
            StartPosition = FormStartPosition.CenterParent;
            Build();
        }

        private int D(float v) { return (int)Math.Round(v * sc); }

        private void Build()
        {
            Palette p = Theme.P;
            BackColor = p.Bg;
            int w = D(600), pad = D(28), cw = w - 2 * pad;
            Label title = Ui.Text(L.T("pickTitle"), Fonts.Head(20f * sc), p.Text, p.Bg);
            title.Location = new Point(pad, D(24));
            Controls.Add(title);
            WinButton close = new WinButton(sc, false);
            close.Location = new Point(w - D(15) - close.Width, D(15));
            close.Click += delegate { DialogResult = DialogResult.Cancel; Close(); };
            Controls.Add(close);
            Label hint = Ui.Wrap(L.T("pickHint"), Fonts.Body(13.5f * sc), p.Muted, p.Bg, cw);
            hint.Location = new Point(pad, title.Bottom + D(8));
            Controls.Add(hint);

            Card card = new Card(sc);
            card.Bounds = new Rectangle(pad, hint.Top + hint.PreferredHeight + D(16), cw, 6 * D(56) + D(12));
            list = Ui.Scroller(new Rectangle(D(6), D(6), cw - D(12), card.Height - D(12)));
            list.BackColor = p.Surface;
            card.Controls.Add(list);
            Controls.Add(card);

            int y = card.Bottom + D(20);
            PillButton cancel = new PillButton(sc, L.T("cancel"), false, delegate { DialogResult = DialogResult.Cancel; Close(); });
            cancel.Location = new Point(pad + cw - cancel.Width, y);
            Controls.Add(cancel);
            PillButton again = new PillButton(sc, L.T("refresh"), false, delegate { Fill(); });
            again.Location = new Point(pad, y);
            Controls.Add(again);
            ClientSize = new Size(w, cancel.Bottom + D(24));
            Fill();
        }

        private void Fill()
        {
            list.SuspendLayout();
            Control[] old = new Control[list.Controls.Count];
            list.Controls.CopyTo(old, 0);
            list.Controls.Clear();
            foreach (Control c in old) c.Dispose();
            List<WindowInfo> wins = WindowTools.ListAppWindows(true);
            wins.Sort(delegate(WindowInfo a, WindowInfo b) { return string.Compare(a.Title, b.Title, StringComparison.CurrentCultureIgnoreCase); });
            int rowH = D(56);
            int width = list.Width - SystemInformation.VerticalScrollBarWidth - D(2);
            if (wins.Count == 0)
            {
                Label none = Ui.Centered(L.T("pickNone"), Fonts.Body(14f * sc), Theme.P.Muted, Theme.P.Surface, list.Width, D(140));
                list.Controls.Add(none);
            }
            for (int i = 0; i < wins.Count; i++)
            {
                WindowInfo info = wins[i];
                PickRow r = new PickRow(sc, info.Title, info.ProcessName);
                r.Bounds = new Rectangle(0, i * rowH, width, rowH);
                r.Click += delegate { Selected = info; DialogResult = DialogResult.OK; Close(); };
                list.Controls.Add(r);
            }
            list.ResumeLayout();
        }

        private sealed class PickRow : HoverRow
        {
            private readonly string title, process;

            public PickRow(float sc, string title, string process) : base(sc)
            {
                this.title = title;
                this.process = process;
                Cursor = Cursors.Hand;
            }

            protected override void OnPaint(PaintEventArgs e)
            {
                Graphics g = e.Graphics;
                PaintBase(g);
                Palette p = Theme.P;
                Icons.Draw(g, Glyphs.Window, new RectangleF(D(14), (Height - D(22)) / 2f, D(22), D(22)), Hot ? p.Orange : p.Muted, 1.7f * Sc);
                TextRenderer.DrawText(g, title, Fonts.Strong(14f * Sc), new Rectangle(D(50), D(8), Width - D(64), D(22)), p.Text,
                    TextFormatFlags.NoPadding | TextFormatFlags.SingleLine | TextFormatFlags.EndEllipsis | TextFormatFlags.VerticalCenter);
                TextRenderer.DrawText(g, process, Fonts.Body(12.5f * Sc), new Rectangle(D(50), D(30), Width - D(64), D(18)), p.Muted,
                    TextFormatFlags.NoPadding | TextFormatFlags.SingleLine | TextFormatFlags.EndEllipsis | TextFormatFlags.VerticalCenter);
            }
        }
    }
}
