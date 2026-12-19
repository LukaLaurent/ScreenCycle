using System;
using System.Collections.Generic;
using System.Drawing;
using System.Threading.Tasks;
using System.Windows.Forms;
using Microsoft.Win32;

namespace ScreenCycle
{
    internal sealed class TrayApp : ApplicationContext
    {
        private AppConfig cfg;
        private readonly bool preview;
        private readonly Rotator rotator;
        private readonly HotkeyManager hotkeys;
        private readonly NotifyIcon tray;
        private readonly Control invoker;
        private MainForm window;
        private List<string> hotkeyFailures = new List<string>();
        private IconState iconState = (IconState)(-1);
        private readonly Dictionary<IconState, Icon> icons = new Dictionary<IconState, Icon>();
        private bool exiting;
        private bool resumeAfterWindow;
        private string resumeAt;

        public bool StartRequested;
        public bool StopRequested;
        public string StartAtItemId;

        public TrayApp(AppConfig config, bool autostart, bool openWindow, bool noStart, bool preview)
        {
            cfg = config;
            this.preview = preview;
            invoker = new Control();
            invoker.CreateControl();
            if (preview) return;

            rotator = new Rotator(cfg);
            rotator.StateChanged += delegate { UpdateUi(); };

            hotkeys = new HotkeyManager();
            hotkeys.Pressed += OnHotkey;
            hotkeyFailures = hotkeys.Apply(cfg.Hotkeys);

            tray = new NotifyIcon();
            tray.Text = "ScreenCycle";
            tray.MouseClick += delegate(object s, MouseEventArgs e)
            {
                if (e.Button == MouseButtons.Left) OpenWindow();
            };
            tray.ContextMenuStrip = new ContextMenuStrip();
            tray.ContextMenuStrip.Opening += delegate(object s, System.ComponentModel.CancelEventArgs e)
            {
                e.Cancel = true;
                ShowMenu();
            };
            UpdateUi();
            tray.Visible = true;

            SystemEvents.DisplaySettingsChanged += OnDisplayChanged;
            SystemEvents.SessionEnding += delegate { ExitApp(); };

            if (cfg.StartWithWindows != Startup.IsSet()) Startup.Set(cfg.StartWithWindows);

            if (cfg.Items.Count == 0 || openWindow || (!autostart && (!cfg.StartRotationOnLaunch || noStart)))
            {
                invoker.BeginInvoke((Action)delegate { OpenWindow(); });
            }
            else if (cfg.StartRotationOnLaunch && !noStart)
            {
                int delay = autostart ? cfg.StartupDelaySeconds * 1000 : 300;
                DelayedStart(delay);
            }
            if (hotkeyFailures.Count > 0)
                tray.ShowBalloonTip(6000, L.T("hkBusyTitle"), L.F("hkBusyText", string.Join(", ", hotkeyFailures.ToArray())), ToolTipIcon.Warning);
        }

        public AppConfig Cfg { get { return cfg; } }
        public List<string> HotkeyFailures { get { return hotkeyFailures; } }
        public bool WasRunning { get { return resumeAfterWindow; } }
        public bool Preview { get { return preview; } }

        private async void DelayedStart(int ms)
        {
            if (ms > 0)
            {
                tray.Text = L.F("startingIn", ms / 1000);
                await Task.Delay(ms);
            }
            if (exiting || window != null) return;
            rotator.Start(null);
        }

        private static string Hint(HotkeySpec h)
        {
            return h == null || h.IsEmpty ? null : h.Display();
        }

        private void ShowMenu()
        {
            if (exiting) return;
            float sc = Native.ScaleAtCursor();
            ContextMenuStrip m = Ui.Menu(sc);
            RotatorState st = rotator.State;
            bool running = st != RotatorState.Stopped;
            bool free = window == null;

            ToolStripMenuItem status = Ui.Item(m, sc, rotator.StatusText, false, null);
            status.Font = Fonts.Strong(14f * sc);
            m.Items.Add(new ToolStripSeparator());
            ToolStripMenuItem pause = Ui.Item(m, sc, L.T(rotator.IsPaused ? "mResume" : "mPause"), free && st == RotatorState.Running, delegate { rotator.TogglePause(); });
            pause.ShortcutKeyDisplayString = Hint(cfg.Hotkeys.PauseResume);
            ToolStripMenuItem startStop = Ui.Item(m, sc, L.T(running ? "mStop" : "mStart"), free, delegate
            {
                if (rotator.State == RotatorState.Stopped) rotator.Start(null); else rotator.Stop();
            });
            startStop.ShortcutKeyDisplayString = Hint(cfg.Hotkeys.StartStop);
            ToolStripMenuItem next = Ui.Item(m, sc, L.T("mNext"), free && st == RotatorState.Running, delegate { rotator.Next(); });
            next.ShortcutKeyDisplayString = Hint(cfg.Hotkeys.Next);
            ToolStripMenuItem prev = Ui.Item(m, sc, L.T("mPrev"), free && st == RotatorState.Running, delegate { rotator.Previous(); });
            prev.ShortcutKeyDisplayString = Hint(cfg.Hotkeys.Previous);

            ToolStripMenuItem show = Ui.Item(m, sc, L.T("mShow"), false, null);
            RotationItem cur = rotator.CurrentItem;
            foreach (RotationItem item in rotator.ActiveItems)
            {
                string id = item.Id;
                ToolStripMenuItem mi = new ToolStripMenuItem(item.DisplayName, null, delegate { rotator.JumpTo(id); });
                int px = (int)Math.Round(6 * sc), py = (int)Math.Round(5 * sc);
                mi.Padding = new Padding(px, py, px, py);
                mi.Checked = cur != null && cur.Id == id && st == RotatorState.Running;
                show.DropDownItems.Add(mi);
            }
            if (show.DropDownItems.Count > 0)
            {
                show.Enabled = free;
                ToolStripDropDownMenu dd = (ToolStripDropDownMenu)show.DropDown;
                dd.Renderer = new MenuRenderer();
                dd.BackColor = Theme.P.Surface;
                dd.Font = Fonts.Body(14f * sc);
                dd.ShowImageMargin = false;
                dd.ShowCheckMargin = true;
            }
            m.Items.Add(new ToolStripSeparator());
            ToolStripMenuItem open = Ui.Item(m, sc, L.T("mOpen"), true, delegate { OpenWindow(); });
            open.Font = Fonts.Strong(14f * sc);
            open.ShortcutKeyDisplayString = Hint(cfg.Hotkeys.Settings);
            ToolStripMenuItem quit = Ui.Item(m, sc, L.T("mQuit"), true, delegate { ExitApp(); });
            quit.ShortcutKeyDisplayString = Hint(cfg.Hotkeys.Exit);
            m.ShowCheckMargin = false;
            Native.SetForegroundWindow(m.Handle);
            m.Show(Cursor.Position);
        }

        private void UpdateUi()
        {
            if (exiting || preview) return;
            bool running = rotator.State != RotatorState.Stopped;
            IconState want = !running ? IconState.Stopped : (rotator.IsPaused ? IconState.Paused : IconState.Running);
            if (want != iconState)
            {
                iconState = want;
                Icon ic;
                if (!icons.TryGetValue(want, out ic))
                {
                    int size = SystemInformation.SmallIconSize.Width;
                    ic = Icons.MakeIcon(Math.Max(16, size), want);
                    icons[want] = ic;
                }
                tray.Icon = ic;
            }
            string tip = "ScreenCycle: " + rotator.StatusText;
            tray.Text = tip.Length > 63 ? tip.Substring(0, 60) + "..." : tip;
            if (window != null) window.RefreshStatus();
        }

        private void OnHotkey(HotkeyAction a)
        {
            if (window != null && a != HotkeyAction.Settings && a != HotkeyAction.Exit)
            {
                OpenWindow();
                return;
            }
            switch (a)
            {
                case HotkeyAction.PauseResume: rotator.TogglePause(); break;
                case HotkeyAction.Next: rotator.Next(); break;
                case HotkeyAction.Previous: rotator.Previous(); break;
                case HotkeyAction.StartStop:
                    if (rotator.State == RotatorState.Stopped) rotator.Start(null);
                    else { rotator.Stop(); rotator.Notify("", L.T("nStopped")); }
                    break;
                case HotkeyAction.Settings: OpenWindow(); break;
                case HotkeyAction.Exit: ExitApp(); break;
            }
        }

        private void OnDisplayChanged(object sender, EventArgs e)
        {
            Log.Info("Display settings changed");
        }

        public void OpenWindow()
        {
            OpenWindow(-1);
        }

        public void OpenWindow(int tab)
        {
            if (exiting) return;
            if (window != null)
            {
                if (tab >= 0) window.ShowTab(tab);
                if (window.WindowState == FormWindowState.Minimized) window.WindowState = FormWindowState.Normal;
                window.Activate();
                WindowTools.Activate(window.Handle);
                return;
            }
            resumeAfterWindow = rotator.State != RotatorState.Stopped;
            resumeAt = rotator.CurrentItem != null ? rotator.CurrentItem.Id : null;
            if (resumeAfterWindow) rotator.Stop();
            StartRequested = StopRequested = false;
            StartAtItemId = null;

            window = new MainForm(this, tab < 0 ? 0 : tab);
            window.FormClosed += delegate
            {
                bool startNow = StartRequested || (resumeAfterWindow && !StopRequested);
                string startAt = StartAtItemId ?? resumeAt;
                window = null;
                if (exiting) return;
                if (startNow && cfg.Items.Exists(delegate(RotationItem i) { return i.Enabled; }))
                    rotator.Start(startAt);
                UpdateUi();
            };
            window.Show();
            WindowTools.Activate(window.Handle);
            UpdateUi();
        }

        public bool Apply(AppConfig newCfg)
        {
            bool startupChanged = newCfg.StartWithWindows != cfg.StartWithWindows;
            bool keysChanged = !SameKeys(newCfg.Hotkeys, cfg.Hotkeys);
            cfg = newCfg;
            try { cfg.Save(); }
            catch (Exception ex)
            {
                Log.Error("Save settings: " + ex.Message);
                Dialogs.Info(window, L.T("saveErrorTitle"), L.F("saveError", ex.Message));
                return false;
            }
            if (preview) return true;
            if (startupChanged) Startup.Set(cfg.StartWithWindows);
            if (keysChanged) hotkeyFailures = hotkeys.Apply(cfg.Hotkeys);
            rotator.ApplyConfig(cfg);
            UpdateUi();
            return true;
        }

        private static bool SameKeys(HotkeySet a, HotkeySet b)
        {
            HotkeySpec[] x = a.All, y = b.All;
            for (int i = 0; i < x.Length; i++) if (x[i].Serialize() != y[i].Serialize()) return false;
            return true;
        }

        public void SuspendHotkeys(bool on)
        {
            if (preview) return;
            if (on) hotkeys.Suspend();
            else hotkeyFailures = hotkeys.Apply(cfg.Hotkeys);
        }

        public void ExitApp()
        {
            if (exiting) return;
            exiting = true;
            Log.Info("Exiting");
            try { if (window != null) window.Close(); } catch { }
            if (!preview)
            {
                try { rotator.Shutdown(); } catch (Exception ex) { Log.Error("Shutdown: " + ex); }
                try { hotkeys.Dispose(); } catch { }
                SystemEvents.DisplaySettingsChanged -= OnDisplayChanged;
                tray.Visible = false;
                tray.Dispose();
                rotator.Dispose();
            }
            ExitThread();
        }

        public void InvokeOnUi(Action a)
        {
            if (invoker.IsHandleCreated) invoker.BeginInvoke(a);
        }
    }
}
