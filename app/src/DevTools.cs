using System;
using System.Collections.Generic;
using System.Drawing;
using System.Drawing.Imaging;
using System.IO;
using System.Windows.Forms;

namespace ScreenCycle
{
    internal static class DevTools
    {
        public static int InstallTest()
        {
            string target = Install.DefaultTarget;
            string script = Install.CopyTo(target);
            Install.Register(target, script);
            Install.Shortcuts(true, true, script, target);
            Startup.Set(true);
            Console.WriteLine("Script: " + script + " exists " + File.Exists(script));
            Console.WriteLine("Cmd: " + File.Exists(Path.Combine(target, "ScreenCycle.cmd")) + " assets: " + Directory.Exists(Path.Combine(target, "assets")) + " settings: " + File.Exists(Path.Combine(Path.Combine(target, "data"), "settings.json")));
            Console.WriteLine("Registered: " + Install.InstalledFolder);
            Console.WriteLine("Desktop: " + File.Exists(Install.DesktopPath) + " Menu: " + File.Exists(Install.StartMenuPath) + " Startup: " + Startup.IsSet());
            Install.Uninstall();
            Console.WriteLine("After uninstall registered: " + (Install.InstalledFolder ?? "none") + " Desktop: " + File.Exists(Install.DesktopPath) + " Menu: " + File.Exists(Install.StartMenuPath) + " Startup: " + Startup.IsSet());
            return 0;
        }

        private static AppConfig Sample()
        {
            AppConfig c = new AppConfig();
            string[][] rows =
            {
                new[] { "Website", "Sales dashboard", "https://example.com/dashboard", "45" },
                new[] { "Website", "", "https://novafox.fr", "30" },
                new[] { "Application", "Weekly slides", @"C:\Users\Public\Documents\Weekly update with a very long file name for testing.pptx", "120" },
                new[] { "Window", "Support queue", "", "60" },
                new[] { "Website", "Weather", "https://example.com/weather", "20" },
                new[] { "Application", "Calculator", @"C:\Windows\System32\calc.exe", "15" },
            };
            for (int i = 0; i < rows.Length; i++)
            {
                RotationItem it = new RotationItem();
                it.Kind = (ItemKind)Enum.Parse(typeof(ItemKind), rows[i][0]);
                it.Name = rows[i][1];
                if (it.Kind == ItemKind.Website) it.Url = rows[i][2];
                else if (it.Kind == ItemKind.Application) it.Path = rows[i][2];
                else { it.TitleContains = "Support"; it.ProcessName = "chrome"; }
                it.DurationSeconds = int.Parse(rows[i][3]);
                it.Enabled = i != 4;
                if (i == 2) it.Mode = WindowMode.Maximized;
                c.Items.Add(it);
            }
            c.Normalize();
            return c;
        }

        public static void RenderUi(string dir)
        {
            Directory.CreateDirectory(dir);
            try { Application.EnableVisualStyles(); } catch { }
            AppConfig full = Sample();
            AppConfig empty = new AppConfig();
            string[] themes = { "light", "dark" };
            string[] langs = { "en", "fr" };
            string[] tabs = { "screens", "behavior", "shortcuts", "settings", "about" };
            foreach (string theme in themes)
            {
                Theme.Apply(theme);
                foreach (string lang in langs)
                {
                    L.Lang = lang;
                    full.Language = empty.Language = lang;
                    string pre = Path.Combine(dir, theme + "-" + lang + "-");
                    TrayApp app = new TrayApp(full.Clone(), false, false, true, true);
                    for (int t = 0; t < tabs.Length; t++)
                    {
                        Shot(app, t, pre + tabs[t] + ".png", 0);
                        if (t == 1 || t == 3) Shot(app, t, pre + tabs[t] + "-end.png", 100000);
                    }
                    app.ExitApp();
                    TrayApp none = new TrayApp(empty.Clone(), false, false, true, true);
                    Shot(none, 0, pre + "empty.png", 0);
                    none.ExitApp();
                    foreach (ItemKind k in new[] { ItemKind.Website, ItemKind.Application, ItemKind.Window })
                    {
                        RotationItem it = full.Items[k == ItemKind.Website ? 0 : k == ItemKind.Application ? 2 : 3].Clone();
                        using (ItemEditorForm e = new ItemEditorForm(it, k == ItemKind.Window)) Snap(e, pre + "editor-" + k.ToString().ToLower() + ".png");
                    }
                    RotationItem own = full.Items[0].Clone();
                    own.Browser = BrowserKind.Default;
                    own.Mode = WindowMode.Fullscreen;
                    own.TitleBarCrop = 60;
                    using (ItemEditorForm e = new ItemEditorForm(own, false)) Snap(e, pre + "editor-default.png");
                    using (WindowPickerForm w = new WindowPickerForm()) Snap(w, pre + "picker.png");
                    using (WelcomeForm w = new WelcomeForm(full)) Snap(w, pre + "welcome.png");
                    using (Form d = Dialogs.Build(null, L.T("removeTitle"), L.F("removeAsk", "Sales dashboard"), L.T("remove"), L.T("cancel"), true)) Snap(d, pre + "dialog.png");
                }
            }
            using (Bitmap sheet = new Bitmap(520, 3 * 140))
            using (Graphics g = Graphics.FromImage(sheet))
            {
                g.Clear(Color.FromArgb(200, 200, 200));
                int[] sizes = { 16, 20, 24, 32, 48, 64, 128, 160 };
                IconState[] states = { IconState.Running, IconState.Paused, IconState.Stopped };
                for (int m = 0; m < states.Length; m++)
                {
                    int x = 4;
                    foreach (int s in sizes)
                    {
                        using (Bitmap b = Icons.App(s, states[m])) g.DrawImage(b, x, m * 140 + 4, s, s);
                        x += s + 4;
                    }
                }
                sheet.Save(Path.Combine(dir, "icons.png"), ImageFormat.Png);
            }
            Theme.Apply("light");
            using (Bitmap glyphs = new Bitmap(18 * 44 + 8, 52))
            using (Graphics g = Graphics.FromImage(glyphs))
            {
                g.Clear(Theme.P.Surface);
                Icons.Smooth(g);
                int i = 0;
                foreach (Glyphs gl in Enum.GetValues(typeof(Glyphs)))
                {
                    Icons.Draw(g, gl, new RectangleF(8 + i * 44, 10, 32, 32), Theme.P.Text, 2.4f);
                    i++;
                }
                glyphs.Save(Path.Combine(dir, "glyphs.png"), ImageFormat.Png);
            }
        }

        private static void Shot(TrayApp app, int tab, string path, int scroll)
        {
            using (MainForm f = new MainForm(app, tab))
            {
                f.StartPosition = FormStartPosition.Manual;
                f.Location = new Point(-30000, -30000);
                f.Show();
                Application.DoEvents();
                if (scroll > 0) { f.ScrollTo(scroll); Application.DoEvents(); }
                Save(f, path);
                f.Close();
            }
        }

        private static void Snap(Form f, string path)
        {
            f.StartPosition = FormStartPosition.Manual;
            f.Location = new Point(-30000, -30000);
            f.Show();
            Application.DoEvents();
            Save(f, path);
            f.Close();
        }

        private static void Save(Form f, string path)
        {
            using (Bitmap b = new Bitmap(f.Width, f.Height))
            {
                f.DrawToBitmap(b, new Rectangle(0, 0, f.Width, f.Height));
                b.Save(path, ImageFormat.Png);
            }
        }
    }
}
