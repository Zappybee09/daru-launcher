using System;
using DaruLauncher;

static class DisplayOptionsCheck
{
    static void Check(string input, string expected)
    {
        string actual = DisplayOptions.NormalizeResolution(input);
        if (actual != expected)
            throw new Exception("Unexpected resolution: " + input);
    }

    [STAThread]
    static void Main()
    {
        Check(" 3440 × 1440 ", "3440x1440");
        Check("1920X1080", "1920x1080");
        Check("000800x0600", "800x600");
        Check("0x720", null);
        Check("65536x1", null);
        Check("1920x", null);
        Check("1920x1080 --extra", null);
        Check(null, null);
        Console.WriteLine("Resolution validation checks passed.");
    }
}
