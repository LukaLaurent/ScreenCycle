using System;
using System.Collections.Generic;
using System.Windows.Forms;
using Microsoft.Win32;

namespace ScreenCycle
{
    internal enum HotkeyAction { PauseResume = 1, Next, Previous, StartStop, Settings, Exit }

    internal sealed class HotkeyManager : NativeWindow, IDisposable
    {
        private readonly List<int> registered = new List<int>();
        public event Action<HotkeyAction> Pressed;

        public HotkeyManager()
        {
            CreateHandle(new CreateParams());
        }

        public List<string> Apply(HotkeySet set)
        {
            UnregisterAll();
            List<string> failed = new List<string>();
            TryRegister(HotkeyAction.PauseResume, set.PauseResume, L.T("hkPause"), failed);
            TryRegister(HotkeyAction.Next, set.Next, L.T("hkNext"), failed);
            TryRegister(HotkeyAction.Previous, set.Previous, L.T("hkPrev"), failed);
            TryRegister(HotkeyAction.StartStop, set.StartStop, L.T("hkStartStop"), failed);
            TryRegister(HotkeyAction.Settings, set.Settings, L.T("hkOpen"), failed);
            TryRegister(HotkeyAction.Exit, set.Exit, L.T("hkQuit"), failed);
            return failed;
        }

        private void TryRegister(HotkeyAction action, HotkeySpec spec, string label, List<string> failed)
        {
            if (spec == null || spec.IsEmpty) return;
            uint mods = Native.MOD_NOREPEAT;
            if (spec.Ctrl) mods |= Native.MOD_CONTROL;
            if (spec.Alt) mods |= Native.MOD_ALT;
            if (spec.Shift) mods |= Native.MOD_SHIFT;
            if (spec.Win) mods |= Native.MOD_WIN;
            int id = (int)action;
            if (Native.RegisterHotKey(Handle, id, mods, (uint)spec.Key)) registered.Add(id);
            else
            {
                failed.Add(label + " (" + spec.Display() + ")");
                Log.Warn("Shortcut " + spec + " for " + label + " is already in use by another program");
            }
        }

        public void Suspend() { UnregisterAll(); }

        private void UnregisterAll()
        {
            foreach (int id in registered) Native.UnregisterHotKey(Handle, id);
            registered.Clear();
        }

        protected override void WndProc(ref Message m)
        {
            if (m.Msg == Native.WM_HOTKEY)
            {
                SyntheticInput.Mark();
                Action<HotkeyAction> h = Pressed;
                if (h != null)
                {
                    try { h((HotkeyAction)m.WParam.ToInt32()); }
                    catch (Exception ex) { Log.Error("Hotkey handler: " + ex); }
                }
                return;
            }
            base.WndProc(ref m);
        }

        public void Dispose()
        {
            UnregisterAll();
            DestroyHandle();
        }
    }
}
