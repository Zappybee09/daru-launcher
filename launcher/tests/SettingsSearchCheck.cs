using System;
using System.Diagnostics;
using System.Globalization;
using DaruLauncher;

// Compile with LarpUniversalLauncher.cs and /main:SettingsSearchCheck.
static class SettingsSearchCheck
{
    static readonly string[] Queries = { "shadow", "texture", "gpu", "light", "zz-no-match", "render", "quality", "", " İ ", "É" };

    static bool Original(SettingRowPanel row, string query)
    {
        return query.Length == 0 || row.TitleText.ToLowerInvariant().Contains(query)
            || row.SettingKey.ToLowerInvariant().Contains(query)
            || row.DescText.ToLowerInvariant().Contains(query);
    }

    static void Check(SettingRowPanel row)
    {
        foreach (string input in Queries)
        {
            string query = input.Trim().ToLowerInvariant();
            if (Original(row, query) != row.MatchesNormalizedSearch(query))
                throw new Exception("Search mismatch for " + row.SettingKey + " / " + input);
        }
    }

    [STAThread]
    static void Main(string[] args)
    {
        var definitions = SettingsCatalog.AdvancedGraphicsDefs;
        var rows = new SettingRowPanel[definitions.Length];
        try
        {
            for (int i = 0; i < definitions.Length; i++)
            {
                var def = definitions[i];
                rows[i] = new SettingRowPanel(def.Key, def.Category, def.Label, def.About, 1);
                Check(rows[i]);
            }
            using (var row = new SettingRowPanel("old", "category", "old", "old", 1))
            {
                row.SettingKey = "GPU";
                row.TitleText = "Éclairage";
                row.DescText = "Texture quality";
                Check(row);
                row.SettingKey = row.TitleText = row.DescText = "changed";
                Check(row);
            }
            Console.WriteLine("Equivalence and mutation checks passed; rows=" + rows.Length);
            if (args.Length == 0 || args[0] != "--benchmark") return;
            int matches = 0;
            for (int sample = -2; sample < 15; sample++)
                for (int order = 0; order < 2; order++)
                {
                    bool cached = ((sample + 2 + order) % 2) == 1;
                    var sw = Stopwatch.StartNew();
                    int count = 0;
                    for (int repeat = 0; repeat < 300; repeat++)
                        foreach (string input in Queries)
                        {
                            string query = input.Trim().ToLowerInvariant();
                            foreach (var row in rows)
                                if (cached ? row.MatchesNormalizedSearch(query) : Original(row, query)) count++;
                        }
                    sw.Stop();
                    if (order == 0) matches = count;
                    else if (count != matches) throw new Exception("Benchmark result mismatch");
                    if (sample >= 0) Console.WriteLine("sample=" + sample + " mode=" + (cached ? "cached" : "original")
                        + " elapsed_ms=" + sw.Elapsed.TotalMilliseconds.ToString("F3", CultureInfo.InvariantCulture) + " matches=" + count);
                }
        }
        finally { foreach (var row in rows) if (row != null) row.Dispose(); }
    }
}
