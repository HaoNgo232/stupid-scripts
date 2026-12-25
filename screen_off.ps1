param(
    [int]$ThresholdPx = 150,
    [int]$HoldMs = 1000
)

Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
using System.Threading;

public static class ScreenGuard
{
    [StructLayout(LayoutKind.Sequential)]
    struct POINT { public int X; public int Y; }

    [StructLayout(LayoutKind.Sequential)]
    struct LASTINPUTINFO { public uint cbSize; public uint dwTime; }

    [DllImport("user32.dll")]
    static extern IntPtr SendMessage(IntPtr hWnd, uint Msg, IntPtr wParam, IntPtr lParam);
    [DllImport("user32.dll")]
    static extern bool GetCursorPos(out POINT p);
    [DllImport("user32.dll")]
    static extern short GetAsyncKeyState(int vKey);
    [DllImport("user32.dll")]
    static extern bool GetLastInputInfo(ref LASTINPUTINFO plii);

    static void MonitorOff()
    {
        SendMessage((IntPtr)0xffff, 0x0112, (IntPtr)0xF170, (IntPtr)2);
    }

    static bool AnyKeyDown()
    {
        for (int vk = 0x08; vk <= 0xFE; vk++)
        {
            if ((GetAsyncKeyState(vk) & 0x8000) != 0) return true;
        }
        return false;
    }

    public static void Run(int thresholdPx, int holdMs)
    {
        MonitorOff();
        POINT anchor;
        GetCursorPos(out anchor);

        LASTINPUTINFO lii = new LASTINPUTINFO();
        lii.cbSize = (uint)Marshal.SizeOf(typeof(LASTINPUTINFO));
        uint lastTick = 0;
        bool hasTick = false;
        bool pendingOff = false;
        DateTime lastInputAt = DateTime.Now;
        DateTime keyDownAt = DateTime.MinValue;
        int th2 = thresholdPx * thresholdPx;

        while (true)
        {
            Thread.Sleep(25);

            POINT cur;
            GetCursorPos(out cur);
            int dx = cur.X - anchor.X;
            int dy = cur.Y - anchor.Y;
            if (dx * dx + dy * dy >= th2) return;

            if (AnyKeyDown())
            {
                if (keyDownAt == DateTime.MinValue) keyDownAt = DateTime.Now;
                else if ((DateTime.Now - keyDownAt).TotalMilliseconds >= holdMs) return;
            }
            else
            {
                keyDownAt = DateTime.MinValue;
            }

            GetLastInputInfo(ref lii);
            uint tick = lii.dwTime;
            if (!hasTick) { lastTick = tick; hasTick = true; }
            else if (tick != lastTick)
            {
                lastTick = tick;
                lastInputAt = DateTime.Now;
                pendingOff = true;
            }

            if (pendingOff && (DateTime.Now - lastInputAt).TotalMilliseconds >= 100)
            {
                MonitorOff();
                pendingOff = false;
                GetCursorPos(out anchor);
            }
            else if (!pendingOff && (DateTime.Now - lastInputAt).TotalMilliseconds >= 500)
            {
                anchor = cur;
            }
        }
    }
}
'@

[ScreenGuard]::Run($ThresholdPx, $HoldMs)
