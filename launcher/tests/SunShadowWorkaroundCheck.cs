using System;
using System.IO;
using System.Text;
using DaruLauncher;

static class SunShadowWorkaroundCheck
{
    static void Main()
    {
        string dir = Path.Combine(Path.GetTempPath(), "daru-shadow-check-" + Guid.NewGuid().ToString("N"));
        Directory.CreateDirectory(dir);
        try
        {
            string ini = Path.Combine(dir, "settings.ini");
            string original = "; preserve this comment\r\n[picture]\r\nresolution = 1920x1080\r\n[untested]\r\n"
                + "rt_directional_shadows = high ; keep note\r\nshadow_soft_shadows = medium\r\n";
            File.WriteAllText(ini, original, new UTF8Encoding(false));
            string backup = SunShadowWorkaround.Apply(ini);
            if (File.ReadAllText(backup) != original) throw new Exception("Backup differs");
            string result = File.ReadAllText(ini);
            foreach (string expected in new[] { "; preserve this comment", "resolution = 1920x1080",
                "rt_directional_shadows = low ; keep note", "shadow_soft_shadows = low",
                "directional_screen_space_shadow_quality = 0" })
                if (!result.Contains(expected)) throw new Exception("Missing: " + expected);
            bool missingRejected = false;
            try { SunShadowWorkaround.Apply(Path.Combine(dir, "missing.ini")); }
            catch (FileNotFoundException) { missingRejected = true; }
            if (!missingRejected) throw new Exception("Missing file was not rejected");
            Console.WriteLine("Shadow workaround and backup checks passed.");
        }
        finally { Directory.Delete(dir, true); }
    }
}
