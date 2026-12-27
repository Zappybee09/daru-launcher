using System;
using System.IO;
using System.Linq;
using System.Text;
using DaruLauncher;

static class SunShadowWorkaroundCheck
{
    static void Require(bool condition, string message)
    {
        if (!condition) throw new Exception(message);
    }

    static void CheckPreservation(string dir)
    {
        string ini = Path.Combine(dir, "preserve.ini");
        string original = "; café\r\n[picture]\nresolution = 1920x1080\r\n[untested]\r\n"
            + "  RT_Directional_Shadows = high  ; note\r\n"
            + "shadow_soft_shadows=medium\n"
            + "directional_screen_space_shadow_quality\t=\t3";
        byte[] bytes = new UTF8Encoding(true).GetPreamble()
            .Concat(new UTF8Encoding(false).GetBytes(original)).ToArray();
        File.WriteAllBytes(ini, bytes);
        string backup = SunShadowWorkaround.Apply(ini);
        Require(File.ReadAllBytes(backup).SequenceEqual(bytes), "Backup bytes differ");
        string expected = original.Replace("= high  ;", "= low  ;")
            .Replace("shadows=medium", "shadows=low").Replace("=\t3", "=\t0");
        byte[] expectedBytes = new UTF8Encoding(true).GetPreamble()
            .Concat(new UTF8Encoding(false).GetBytes(expected)).ToArray();
        Require(File.ReadAllBytes(ini).SequenceEqual(expectedBytes), "Unrelated bytes changed");
        string secondBackup = SunShadowWorkaround.Apply(ini);
        Require(secondBackup != backup && File.ReadAllBytes(ini).SequenceEqual(expectedBytes), "Repeat application changed bytes");
    }

    static void CheckUnsupportedEncoding(string dir)
    {
        string ini = Path.Combine(dir, "unsupported.ini");
        byte[] bytes = new byte[] { 0xff, 0xfe, 0x61, 0x00 };
        File.WriteAllBytes(ini, bytes);
        bool rejected = false;
        try { SunShadowWorkaround.Apply(ini); }
        catch (DecoderFallbackException) { rejected = true; }
        catch (IOException) { rejected = true; }
        Require(rejected && File.ReadAllBytes(ini).SequenceEqual(bytes), "Unsupported encoding was modified");
    }

    static void CheckLockedFile(string dir)
    {
        string ini = Path.Combine(dir, "locked.ini");
        byte[] original = Encoding.UTF8.GetBytes("rt_directional_shadows = high\n");
        File.WriteAllBytes(ini, original);
        bool rejected = false;
        using (var held = new FileStream(ini, FileMode.Open, FileAccess.Read, FileShare.Read))
        {
            try { SunShadowWorkaround.Apply(ini); }
            catch (IOException) { rejected = true; }
        }
        Require(rejected && File.ReadAllBytes(ini).SequenceEqual(original), "Locked file was modified");
        Require(Directory.GetFiles(dir, "*.tmp").Length == 0, "Temporary file was left behind");
    }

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
            CheckPreservation(dir);
            CheckUnsupportedEncoding(dir);
            CheckLockedFile(dir);
            Console.WriteLine("Shadow workaround and backup checks passed.");
        }
        finally { Directory.Delete(dir, true); }
    }
}
