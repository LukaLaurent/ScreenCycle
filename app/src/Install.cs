using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Drawing;
using System.Drawing.Imaging;
using System.IO;
using System.Management;
using System.Reflection;
using System.Runtime.InteropServices;
using System.Text;
using System.Windows.Forms;
using Microsoft.Win32;

namespace ScreenCycle
{
    internal static class Install
    {
        private static string KeyName { get { return Program.Test ? "ScreenCycle-Test" : "ScreenCycle"; } }
        private static string UninstallKey { get { return @"Software\Microsoft\Windows\CurrentVersion\Uninstall\" + KeyName; } }

        public static string DefaultTarget
        {
            get
            {
                string env = Environment.GetEnvironmentVariable("SCREENCYCLE_INSTALL");
                if (!string.IsNullOrEmpty(env)) return env;
                return Path.Combine(Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "Programs"), "ScreenCycle");
            }
        }

        private static string FlagPath { get { return Path.Combine(Program.LocalDir, "install.ini"); } }
        public static string IconPath { get { return Path.Combine(Program.LocalDir, "ScreenCycle.ico"); } }

        private static string Folder(Environment.SpecialFolder f, string test)
        {
            if (!Program.Test) return Environment.GetFolderPath(f);
            string dir = Path.Combine(Program.DataDir, test);
            Directory.CreateDirectory(dir);
            return dir;
        }

        public static string DesktopPath { get { return Path.Combine(Folder(Environment.SpecialFolder.DesktopDirectory, "test-desktop"), "ScreenCycle.lnk"); } }
        public static string StartMenuPath { get { return Path.Combine(Folder(Environment.SpecialFolder.Programs, "test-menu"), "ScreenCycle.lnk"); } }

        public static string InstalledFolder
        {
            get
            {
                try
                {
                    using (RegistryKey k = Registry.CurrentUser.OpenSubKey(UninstallKey))
                    {
                        string loc = k == null ? null : k.GetValue("InstallLocation") as string;
                        if (!string.IsNullOrEmpty(loc) && Directory.Exists(loc)) return loc;
                    }
                }
                catch { }
                return null;
            }
        }

        private static bool Same(string a, string b)
        {
            if (a == null || b == null) return false;
            try { return string.Equals(Path.GetFullPath(a).TrimEnd('\\'), Path.GetFullPath(b).TrimEnd('\\'), StringComparison.OrdinalIgnoreCase); }
            catch { return false; }
        }

        public static bool IsInstalledCopy { get { return Same(Program.AppRoot, InstalledFolder); } }

        public static bool NeedsWelcome { get { return !IsInstalledCopy && !File.Exists(FlagPath); } }

        public static void MarkAsked()
        {
            try
            {
                Directory.CreateDirectory(Program.LocalDir);
                File.WriteAllText(FlagPath, "asked=" + DateTime.Now.ToString("o") + Environment.NewLine + "script=" + (Program.Script ?? "") + Environment.NewLine);
            }
            catch (Exception ex) { Log.Warn("Install flag: " + ex.Message); }
        }

        public static string CopyTo(string target)
        {
            if (Same(target, Program.AppRoot)) return Program.Script;
            string src = Program.AppRoot;
            Directory.CreateDirectory(Path.Combine(target, "app"));
            File.Copy(Path.Combine(src, "ScreenCycle.cmd"), Path.Combine(target, "ScreenCycle.cmd"), true);
            File.Copy(Program.Script, Path.Combine(Path.Combine(target, "app"), "ScreenCycle.ps1"), true);
            CopyDir(Path.Combine(src, "assets"), Path.Combine(target, "assets"), true);
            Directory.CreateDirectory(Path.Combine(target, "data"));
            string dst = Path.Combine(Path.Combine(target, "data"), "settings.json");
            if (File.Exists(AppConfig.FilePath) && !File.Exists(dst)) File.Copy(AppConfig.FilePath, dst);
            ClearWebMark(target);
            Log.Info("Installed to " + target);
            return Path.Combine(Path.Combine(target, "app"), "ScreenCycle.ps1");
        }

        [DllImport("kernel32.dll", CharSet = CharSet.Unicode)] private static extern bool DeleteFileW(string path);

        private static void ClearWebMark(string dir)
        {
            try
            {
                foreach (string f in Directory.GetFiles(dir, "*", SearchOption.AllDirectories)) DeleteFileW(f + ":Zone.Identifier");
            }
            catch (Exception ex) { Log.Warn("Web mark: " + ex.Message); }
        }

        private static void CopyDir(string from, string to, bool overwrite)
        {
            if (!Directory.Exists(from)) return;
            Directory.CreateDirectory(to);
            foreach (string f in Directory.GetFiles(from))
            {
                string name = Path.GetFileName(f);
                if (name.EndsWith(".tmp")) continue;
                string d = Path.Combine(to, name);
                if (overwrite || !File.Exists(d)) File.Copy(f, d, true);
            }
            foreach (string d in Directory.GetDirectories(from)) CopyDir(d, Path.Combine(to, Path.GetFileName(d)), overwrite);
        }

        public static void Register(string target, string script)
        {
            try
            {
                RefreshIcon();
                string ico = Path.Combine(Path.Combine(target, "assets"), "icon.ico");
                using (RegistryKey k = Registry.CurrentUser.CreateSubKey(UninstallKey))
                {
                    k.SetValue("DisplayName", Program.Test ? "ScreenCycle (test)" : "ScreenCycle");
                    k.SetValue("DisplayVersion", Program.Version);
                    k.SetValue("Publisher", "NovaFox");
                    k.SetValue("DisplayIcon", File.Exists(ico) ? ico : IconPath);
                    k.SetValue("InstallLocation", target);
                    k.SetValue("UninstallString", "\"" + Program.LauncherExe + "\" " + Program.ArgsFor(script) + " --uninstall");
                    k.SetValue("NoModify", 1, RegistryValueKind.DWord);
                    k.SetValue("NoRepair", 1, RegistryValueKind.DWord);
                    k.SetValue("EstimatedSize", 1024, RegistryValueKind.DWord);
                }
                Log.Info("Registered in Apps");
            }
            catch (Exception ex) { Log.Warn("Register: " + ex.Message); }
        }

        public static void Shortcuts(bool desktop, bool startMenu, string script, string root)
        {
            if (desktop) Create(DesktopPath, script, root); else Remove(DesktopPath);
            if (startMenu) Create(StartMenuPath, script, root); else Remove(StartMenuPath);
        }

        public static void SetShortcut(bool desktop, bool on)
        {
            string lnk = desktop ? DesktopPath : StartMenuPath;
            try
            {
                if (on) Create(lnk, Program.Script, Program.AppRoot);
                else Remove(lnk);
            }
            catch (Exception ex) { Log.Error("Shortcut " + lnk + ": " + ex.Message); }
        }

        public static void RefreshIcon()
        {
            try { Icons.WriteIco(IconPath); }
            catch (Exception ex) { Log.Warn("Icon: " + ex.Message); }
        }

        public static void Launch(string script)
        {
            Spawn("\"" + Program.LauncherExe + "\" " + Program.ArgsFor(script) + " --wait --settings", Path.GetDirectoryName(Path.GetDirectoryName(script)));
            Log.Info("Started installed copy: " + script);
        }

        private static void Spawn(string commandLine, string dir)
        {
            try
            {
                using (ManagementClass mc = new ManagementClass("Win32_Process"))
                {
                    object[] a = { commandLine, dir, null, null };
                    mc.InvokeMethod("Create", a);
                    return;
                }
            }
            catch (Exception ex) { Log.Warn("WMI start: " + ex.Message); }
            ProcessStartInfo psi = new ProcessStartInfo("cmd.exe", "/c start \"\" " + commandLine);
            psi.UseShellExecute = false;
            psi.CreateNoWindow = true;
            psi.WorkingDirectory = dir;
            Process.Start(psi);
        }

        public static void Uninstall()
        {
            string folder = InstalledFolder;
            try { Remove(DesktopPath); } catch (Exception ex) { Log.Warn(ex.Message); }
            try { Remove(StartMenuPath); } catch (Exception ex) { Log.Warn(ex.Message); }
            Startup.Remove();
            try { Registry.CurrentUser.DeleteSubKeyTree(UninstallKey, false); } catch (Exception ex) { Log.Warn(ex.Message); }
            Log.Info("Uninstalled" + (folder != null ? " from " + folder : ""));
            List<string> targets = new List<string>();
            if (folder != null) targets.Add(folder);
            targets.Add(Program.LocalDir);
            StringBuilder list = new StringBuilder();
            foreach (string t in targets) list.Append(list.Length > 0 ? "," : "").Append("'").Append(t.Replace("'", "''")).Append("'");
            string cmd = "$p = " + Process.GetCurrentProcess().Id + "; try { Wait-Process -Id $p -Timeout 60 -ErrorAction SilentlyContinue } catch { }; Start-Sleep -Milliseconds 800; " +
                         "foreach ($f in @(" + list + ")) { for ($i = 0; $i -lt 20 -and (Test-Path -LiteralPath $f); $i++) { Remove-Item -LiteralPath $f -Recurse -Force -ErrorAction SilentlyContinue; Start-Sleep -Milliseconds 500 } }";
            string encoded = Convert.ToBase64String(Encoding.Unicode.GetBytes(cmd));
            Spawn("\"" + Program.LauncherExe + "\" --headless \"" + Path.Combine(Environment.SystemDirectory, @"WindowsPowerShell\v1.0\powershell.exe") +
                  "\" -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -EncodedCommand " + encoded, Path.GetTempPath());
        }

        private static void Remove(string lnk)
        {
            if (!File.Exists(lnk)) return;
            File.Delete(lnk);
            Log.Info("Shortcut removed: " + lnk);
        }

        private static void Create(string lnk, string script, string root)
        {
            Directory.CreateDirectory(Program.LocalDir);
            RefreshIcon();
            Directory.CreateDirectory(Path.GetDirectoryName(lnk));
            Type t = Type.GetTypeFromProgID("WScript.Shell");
            object shell = Activator.CreateInstance(t);
            try
            {
                object sc = t.InvokeMember("CreateShortcut", BindingFlags.InvokeMethod, null, shell, new object[] { lnk });
                Type st = sc.GetType();
                st.InvokeMember("TargetPath", BindingFlags.SetProperty, null, sc, new object[] { Program.Packaged ? Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.Windows), "explorer.exe") : Program.LauncherExe });
                st.InvokeMember("Arguments", BindingFlags.SetProperty, null, sc, new object[] { Program.Packaged ? "shell:AppsFolder\\" + Program.PackageFamily + "!ScreenCycle" : Program.ArgsFor(script) });
                st.InvokeMember("WorkingDirectory", BindingFlags.SetProperty, null, sc, new object[] { Program.Packaged ? Program.DataDir : root });
                st.InvokeMember("Description", BindingFlags.SetProperty, null, sc, new object[] { "ScreenCycle" });
                st.InvokeMember("WindowStyle", BindingFlags.SetProperty, null, sc, new object[] { Program.Packaged ? 1 : 7 });
                st.InvokeMember("IconLocation", BindingFlags.SetProperty, null, sc, new object[] { IconPath + ",0" });
                st.InvokeMember("Save", BindingFlags.InvokeMethod, null, sc, null);
                Marshal.FinalReleaseComObject(sc);
            }
            finally { Marshal.FinalReleaseComObject(shell); }
            Log.Info("Shortcut created: " + lnk);
        }

        public static void WriteStoreImages(string dir)
        {
            Directory.CreateDirectory(dir);
            Tile(dir, "StoreLogo.png", 50, 50, 1f);
            Tile(dir, "Square44x44Logo.png", 44, 44, 1f);
            foreach (int s in new[] { 16, 20, 24, 30, 32, 36, 40, 48, 60, 64, 72, 80, 96, 256 })
            {
                Tile(dir, "Square44x44Logo.targetsize-" + s + ".png", s, s, 1f);
                Tile(dir, "Square44x44Logo.targetsize-" + s + "_altform-unplated.png", s, s, 1f);
                Tile(dir, "Square44x44Logo.targetsize-" + s + "_altform-lightunplated.png", s, s, 1f);
            }
            Tile(dir, "SmallTile.png", 71, 71, 0.8f);
            Tile(dir, "Square150x150Logo.png", 150, 150, 0.66f);
            Tile(dir, "Wide310x150Logo.png", 310, 150, 0.66f);
            Tile(dir, "LargeTile.png", 310, 310, 0.66f);
            Tile(dir, "SplashScreen.png", 620, 300, 0.5f);
        }

        private static void Tile(string dir, string name, int w, int h, float part)
        {
            int s = (int)Math.Round(Math.Min(w, h) * part);
            using (Bitmap b = new Bitmap(w, h, PixelFormat.Format32bppArgb))
            using (Graphics g = Graphics.FromImage(b))
            using (Bitmap icon = Icons.App(s, IconState.Running))
            {
                g.Clear(Color.Transparent);
                Icons.Smooth(g);
                g.DrawImage(icon, (w - s) / 2, (h - s) / 2, s, s);
                b.Save(Path.Combine(dir, name), ImageFormat.Png);
            }
        }

        public static void WriteAssets(string dir)
        {
            Directory.CreateDirectory(dir);
            using (Bitmap b = Icons.App(512, IconState.Running)) b.Save(Path.Combine(dir, "logo.png"), ImageFormat.Png);
            Icons.WriteIco(Path.Combine(dir, "icon.ico"));
            File.WriteAllText(Path.Combine(dir, "icon.svg"), Svg(), new UTF8Encoding(false));
        }

        private static string Svg()
        {
            StringBuilder sb = new StringBuilder();
            sb.Append("<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"512\" height=\"512\" viewBox=\"0 0 512 512\">");
            sb.Append("<rect width=\"512\" height=\"512\" rx=\"112.64\" fill=\"#F28C28\"/>");
            double cx = 256, cy = 256, r = 128, w = 48.64;
            Func<double, double> X = delegate(double a) { return cx + r * Math.Cos(a * Math.PI / 180); };
            Func<double, double> Y = delegate(double a) { return cy + r * Math.Sin(a * Math.PI / 180); };
            string f = "0.##";
            System.Globalization.CultureInfo ci = System.Globalization.CultureInfo.InvariantCulture;
            foreach (double start in new double[] { 200, 20 })
            {
                double end = start + 125;
                sb.Append("<path d=\"M" + X(start).ToString(f, ci) + " " + Y(start).ToString(f, ci) + " A" + r + " " + r + " 0 0 1 " + X(end).ToString(f, ci) + " " + Y(end).ToString(f, ci) +
                          "\" fill=\"none\" stroke=\"#20252B\" stroke-width=\"" + w.ToString(f, ci) + "\" stroke-linecap=\"round\"/>");
                double a = end * Math.PI / 180;
                double tx = -Math.Sin(a), ty = Math.Cos(a), nx = Math.Cos(a), ny = Math.Sin(a);
                double len = 512 * 0.16, half = 512 * 0.13;
                double px = X(end), py = Y(end);
                double fx = px + tx * len * 0.75, fy = py + ty * len * 0.75;
                double lx = px + nx * half - tx * len * 0.25, ly = py + ny * half - ty * len * 0.25;
                double rx = px - nx * half - tx * len * 0.25, ry = py - ny * half - ty * len * 0.25;
                sb.Append("<path d=\"M" + fx.ToString(f, ci) + " " + fy.ToString(f, ci) + " L" + lx.ToString(f, ci) + " " + ly.ToString(f, ci) + " L" + rx.ToString(f, ci) + " " + ry.ToString(f, ci) + " Z\" fill=\"#20252B\"/>");
            }
            sb.Append("</svg>");
            return sb.ToString();
        }
    }

    internal sealed class WelcomeForm : DialogShell
    {
        private readonly AppConfig cfg;
        private readonly float sc;
        private OptionRow installRow, hereRow;
        private Label pathLabel;
        private PillButton change, go;
        private Toggle desktop, startMenu, startup;
        private string target = Install.DefaultTarget;
        private bool install = true;
        public string InstalledScript;

        public static DialogResult Ask(AppConfig cfg, out string installed)
        {
            using (WelcomeForm f = new WelcomeForm(cfg))
            {
                f.StartPosition = FormStartPosition.CenterScreen;
                f.ShowInTaskbar = true;
                DialogResult r = f.ShowDialog();
                installed = f.InstalledScript;
                return r;
            }
        }

        public WelcomeForm(AppConfig cfg)
        {
            this.cfg = cfg;
            sc = Native.ScaleAtCursor();
            Text = "ScreenCycle";
            Icon = Icons.MakeIcon(Math.Max(32, D(32)), IconState.Running);
            BackColor = Theme.P.Bg;
            Build();
        }

        private int D(float v) { return (int)Math.Round(v * sc); }

        private void Build()
        {
            Palette p = Theme.P;
            int w = D(560), pad = D(28), cw = w - 2 * pad;
            ImageBox logo = new ImageBox(sc, Icons.App(D(60), IconState.Running));
            logo.Location = new Point(pad, D(28));
            Controls.Add(logo);
            WinButton close = new WinButton(sc, false);
            close.Location = new Point(w - D(15) - close.Width, D(15));
            close.Click += delegate { DialogResult = DialogResult.Cancel; Close(); };
            Controls.Add(close);
            Label title = Ui.Text(L.T("wTitle"), Fonts.Head(22f * sc), p.Text, p.Bg);
            Label sub = Ui.Text(L.T("wSub"), Fonts.Body(14f * sc), p.Muted, p.Bg);
            int tx = logo.Right + D(18);
            int block = title.PreferredHeight + D(2) + sub.PreferredHeight;
            title.Location = new Point(tx, logo.Top + (logo.Height - block) / 2);
            sub.Location = new Point(tx + D(1), title.Top + title.PreferredHeight + D(2));
            Controls.Add(title);
            Controls.Add(sub);

            installRow = new OptionRow(sc, L.T("wInstall"), L.T("wInstallText"), true);
            installRow.Bounds = new Rectangle(pad, logo.Bottom + D(26), cw, D(122));
            installRow.Click += delegate { Pick(true); };
            Controls.Add(installRow);
            pathLabel = Ui.Text(target, Fonts.Body(12.5f * sc), p.Text, p.Surface);
            pathLabel.AutoSize = false;
            pathLabel.AutoEllipsis = true;
            change = new PillButton(sc, L.T("change"), false, delegate { ChangeTarget(); }, 34);
            change.Location = new Point(cw - D(16) - change.Width, D(74));
            pathLabel.Bounds = new Rectangle(D(50), change.Top + (change.Height - D(20)) / 2, change.Left - D(62), D(20));
            pathLabel.Click += delegate { Pick(true); };
            installRow.Controls.Add(pathLabel);
            installRow.Controls.Add(change);

            hereRow = new OptionRow(sc, L.T("wHere"), L.T("wHereText"), false);
            hereRow.Bounds = new Rectangle(pad, installRow.Bottom + D(10), cw, D(74));
            hereRow.Click += delegate { Pick(false); };
            Controls.Add(hereRow);

            Card card = new Card(sc);
            int row = D(54);
            card.Bounds = new Rectangle(pad, hereRow.Bottom + D(18), cw, row * 3);
            desktop = new Toggle(sc, true);
            startMenu = new Toggle(sc, true);
            startup = new Toggle(sc, cfg.StartWithWindows);
            string[] keys = { "wDesktop", "wStartMenu", "startup" };
            Toggle[] toggles = { desktop, startMenu, startup };
            for (int i = 0; i < 3; i++)
            {
                if (i > 0) card.Dividers.Add(row * i);
                Label t = Ui.Text(L.T(keys[i]), Fonts.Strong(14f * sc), p.Text, p.Surface);
                t.Location = new Point(D(20), row * i + (row - t.PreferredHeight) / 2);
                toggles[i].Location = new Point(cw - D(20) - toggles[i].Width, row * i + (row - toggles[i].Height) / 2);
                card.Controls.Add(t);
                card.Controls.Add(toggles[i]);
            }
            Controls.Add(card);

            go = new PillButton(sc, L.T("wContinue"), true, delegate { Confirm(); }, 44);
            go.Location = new Point(pad + cw - go.Width, card.Bottom + D(24));
            Controls.Add(go);
            Label version = Ui.Text(L.F("versionLabel", Program.Version), Fonts.Body(13f * sc), p.Muted, p.Bg);
            version.Location = new Point(pad + D(2), go.Top + (go.Height - version.PreferredHeight) / 2);
            Controls.Add(version);
            ClientSize = new Size(w, go.Bottom + D(26));
            ActiveControl = go;
        }

        private void Pick(bool inst)
        {
            install = inst;
            installRow.Selected = inst;
            hereRow.Selected = !inst;
            installRow.Sync();
            hereRow.Sync();
            change.Enabled = inst;
            change.Invalidate();
            pathLabel.ForeColor = inst ? Theme.P.Text : Theme.P.Faint;
            string text = L.T(inst ? "wContinue" : "wStart");
            if (go.Text != text)
            {
                int right = go.Right;
                Control parent = go.Parent;
                PillButton n = new PillButton(sc, text, true, delegate { Confirm(); }, 44);
                n.Location = new Point(right - n.Width, go.Top);
                parent.Controls.Remove(go);
                go.Dispose();
                go = n;
                parent.Controls.Add(go);
                ActiveControl = go;
            }
        }

        protected override void OnShown(EventArgs e)
        {
            base.OnShown(e);
            Pick(true);
            Activate();
        }

        private void ChangeTarget()
        {
            using (FolderBrowserDialog d = new FolderBrowserDialog())
            {
                d.Description = L.T("pickInstall");
                d.SelectedPath = Directory.Exists(Path.GetDirectoryName(target)) ? Path.GetDirectoryName(target) : "";
                if (d.ShowDialog(this) != DialogResult.OK) return;
                target = Path.GetFileName(d.SelectedPath).Equals("ScreenCycle", StringComparison.OrdinalIgnoreCase) ? d.SelectedPath : Path.Combine(d.SelectedPath, "ScreenCycle");
                pathLabel.Text = target;
                Pick(true);
            }
        }

        private void Confirm()
        {
            try
            {
                cfg.StartWithWindows = startup.Checked;
                cfg.Save();
                if (install)
                {
                    string script = Install.CopyTo(target);
                    Install.Register(target, script);
                    Install.Shortcuts(desktop.Checked, startMenu.Checked, script, target);
                    InstalledScript = Same(script, Program.Script) ? null : script;
                }
                else Install.Shortcuts(desktop.Checked, startMenu.Checked, Program.Script, Program.AppRoot);
                Install.MarkAsked();
                DialogResult = DialogResult.OK;
                Close();
            }
            catch (Exception ex)
            {
                Log.Error("Install: " + ex);
                Dialogs.Info(this, L.T("installTitle"), L.T("wError"));
            }
        }

        private static bool Same(string a, string b)
        {
            try { return string.Equals(Path.GetFullPath(a), Path.GetFullPath(b), StringComparison.OrdinalIgnoreCase); }
            catch { return false; }
        }
    }
}
