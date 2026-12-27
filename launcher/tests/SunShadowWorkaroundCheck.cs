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

    static void CheckRoundTrip(string dir)
    {
        string ini = Path.Combine(dir, "settings.ini");
        string original = "; café\r\n[picture]\nresolution = 1920x1080\r\n[untested]\r\n"
            + "  RT_Directional_Shadows = high  ; note\r\n"
            + "shadow_soft_shadows=medium\n"
            + "directional_screen_space_shadow_quality\t=\t3";
        byte[] bytes = new UTF8Encoding(true).GetPreamble()
            .Concat(new UTF8Encoding(false).GetBytes(original)).ToArray();
        File.WriteAllBytes(ini, bytes);
        string backup = SunShadowWorkaround.Apply(ini);
        Require(backup != null && File.ReadAllBytes(backup).SequenceEqual(bytes), "Backup differs");
        string expected = original.Replace("RT_Directional_Shadows", "rt_directional_shadows")
            .Replace("= high  ;", "= low  ;").Replace("shadows=medium", "shadows=low").Replace("=\t3", "=\t0");
        byte[] expectedBytes = new UTF8Encoding(true).GetPreamble()
            .Concat(new UTF8Encoding(false).GetBytes(expected)).ToArray();
        Require(File.ReadAllBytes(ini).SequenceEqual(expectedBytes), "Canonicalization or preservation failed");
        Require(SunShadowWorkaround.Apply(ini) == null, "Repeated application created a backup");

        // Simulate a later launcher save and unrelated user edits.
        GameSettingsIni.Save(ini, new System.Collections.Generic.Dictionary<string, string>
        {
            { "resolution", "1280x720" }, { "rt_directional_shadows", "ultra" }
        });
        string beforeUndo = File.ReadAllText(ini);
        Require(SunShadowWorkaround.DescribeBackup(backup).Contains("RT_Directional_Shadows = high"), "Backup preview differs");
        string undoBackup = SunShadowWorkaround.Restore(ini, backup);
        Require(undoBackup != null && File.ReadAllText(undoBackup) == beforeUndo, "Undo backup differs");
        string restored = File.ReadAllText(ini);
        Require(restored.Contains("resolution = 1280x720"), "Undo lost an unrelated edit");
        Require(restored.Contains("  RT_Directional_Shadows = high  ; note"), "Undo lost original spelling or value");
        Require(restored.Contains("shadow_soft_shadows=medium") && restored.Contains("directional_screen_space_shadow_quality\t=\t3"), "Undo lost original values");
        Require(SunShadowWorkaround.Restore(ini, backup) == null, "Repeated undo changed settings");
        SunShadowWorkaround.Restore(ini, undoBackup);
        Require(File.ReadAllText(ini).Contains("rt_directional_shadows = ultra"), "Undo of restore lost the later shadow edit");
        SunShadowWorkaround.Restore(ini, backup);
        GameSettingsIni.Save(ini, new System.Collections.Generic.Dictionary<string, string> { { "rt_directional_shadows", "medium" } });
        restored = File.ReadAllText(ini);
        Require(restored.Contains("rt_directional_shadows = medium") && !restored.Contains("RT_Directional_Shadows"), "Later save kept non-canonical spelling");
        bool rejected = false;
        try { SunShadowWorkaround.Restore(ini, ini + ".launcher.bak"); } catch (IOException) { rejected = true; }
        Require(rejected, "Unrelated backup was accepted");
    }

    static void CheckSuccessiveApplies(string dir)
    {
        string ini = Path.Combine(dir, "successive.ini");
        File.WriteAllText(ini, "rt_directional_shadows = high\n");
        string first = SunShadowWorkaround.Apply(ini);
        GameSettingsIni.Save(ini, new System.Collections.Generic.Dictionary<string, string> { { "rt_directional_shadows", "medium" } });
        string second = SunShadowWorkaround.Apply(ini);
        Require(first != second && SunShadowWorkaround.DescribeBackup(second).Contains("rt_directional_shadows = medium"), "Second backup did not capture the later edit");
        SunShadowWorkaround.Restore(ini, second);
        Require(File.ReadAllText(ini).Contains("rt_directional_shadows = medium"), "Wrong backup restored");
        SunShadowWorkaround.Restore(ini, first);
        Require(File.ReadAllText(ini).Contains("rt_directional_shadows = high"), "First backup not restored");
    }

    static void CheckMissingKeys(string dir)
    {
        string ini = Path.Combine(dir, "missing-keys.ini");
        File.WriteAllText(ini, "[picture]\nresolution = 1920x1080\n", new UTF8Encoding(false));
        string backup = SunShadowWorkaround.Apply(ini);
        string applied = File.ReadAllText(ini);
        Require(applied.Contains("directional_screen_space_shadow_quality = 0")
            && applied.Contains("rt_directional_shadows = low") && applied.Contains("shadow_soft_shadows = low"), "Missing keys not added");
        File.AppendAllText(ini, "; later change\n");
        SunShadowWorkaround.Restore(ini, backup);
        string restored = File.ReadAllText(ini);
        Require(restored.Contains("; later change") && restored.Contains("resolution = 1920x1080")
            && !restored.Contains("rt_directional_shadows") && !restored.Contains("shadow_soft_shadows")
            && !restored.Contains("directional_screen_space_shadow_quality"), "Undo did not remove added keys");
    }

    static void CheckUtf16(string dir, bool bigEndian)
    {
        string ini = Path.Combine(dir, bigEndian ? "big.ini" : "little.ini");
        var encoding = new UnicodeEncoding(bigEndian, true, true);
        string text = "; café\r\nrt_directional_shadows = high\r\n";
        byte[] original = encoding.GetPreamble().Concat(encoding.GetBytes(text)).ToArray();
        File.WriteAllBytes(ini, original);
        string backup = SunShadowWorkaround.Apply(ini);
        byte[] expected = encoding.GetPreamble().Concat(encoding.GetBytes(text.Replace("high", "low"))).ToArray();
        // Missing settings are appended, so check the preamble and decoded content.
        byte[] actual = File.ReadAllBytes(ini);
        Require(actual.Take(2).SequenceEqual(expected.Take(2))
            && encoding.GetString(actual, 2, actual.Length - 2).Contains("rt_directional_shadows = low"), "UTF-16 apply failed");
        SunShadowWorkaround.Restore(ini, backup);
        actual = File.ReadAllBytes(ini);
        Require(actual.Take(2).SequenceEqual(original.Take(2))
            && encoding.GetString(actual, 2, actual.Length - 2).Contains("rt_directional_shadows = high"), "UTF-16 undo failed");
    }

    static void CheckRejectedFiles(string dir)
    {
        string ini = Path.Combine(dir, "invalid.ini");
        byte[] bytes = new byte[] { 0x3b, 0x20, 0xe9, 0x0a };
        File.WriteAllBytes(ini, bytes);
        bool rejected = false;
        try { SunShadowWorkaround.Apply(ini); } catch (IOException ex) { rejected = ex.Message.Contains("UTF-8"); }
        Require(rejected && File.ReadAllBytes(ini).SequenceEqual(bytes), "Unsupported encoding was modified");
        rejected = false;
        try { SunShadowWorkaround.Apply(Path.Combine(dir, "absent.ini")); } catch (FileNotFoundException) { rejected = true; }
        Require(rejected, "Missing file was not rejected");

        ini = Path.Combine(dir, "locked.ini");
        bytes = Encoding.UTF8.GetBytes("rt_directional_shadows = high\n");
        File.WriteAllBytes(ini, bytes);
        rejected = false;
        using (var held = new FileStream(ini, FileMode.Open, FileAccess.Read, FileShare.Read))
        {
            try { SunShadowWorkaround.Apply(ini); } catch (IOException) { rejected = true; }
        }
        Require(rejected && File.ReadAllBytes(ini).SequenceEqual(bytes), "Locked file was modified");
        Require(Directory.GetFiles(dir, "*.tmp").Length == 0, "Temporary file was left behind");
    }

    static void Main()
    {
        string dir = Path.Combine(Path.GetTempPath(), "daru-shadow-check-" + Guid.NewGuid().ToString("N"));
        Directory.CreateDirectory(dir);
        try
        {
            CheckRoundTrip(dir);
            CheckSuccessiveApplies(dir);
            CheckMissingKeys(dir);
            CheckUtf16(dir, false);
            CheckUtf16(dir, true);
            CheckRejectedFiles(dir);
            Console.WriteLine("Shadow workaround and undo checks passed.");
        }
        finally { Directory.Delete(dir, true); }
    }
}
