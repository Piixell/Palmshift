using System;
using System.Drawing.Imaging;
using System.IO;
partial class Palmshift
{
    static void CheckNativeLaunches()
    {
        string original = profile;
        Stream originalOutput = output;
        profile = Path.GetTempFileName();
        try
        {
            var app = new Palmshift();
            using (var stream = new MemoryStream())
            {
                output = stream;
                Action<string, bool, int> poll = delegate(string json, bool snapshot, int expected)
                {
                    File.WriteAllText(profile, json);
                    app.CheckLaunch(snapshot);
                    if (stream.Length != expected || Array.Exists(stream.ToArray(), b => b != 3))
                        throw new Exception("Unexpected native launch count for " + json);
                };
                poll(@"{""palmshift_epoch"":4,""palmshift_launch"":""4-9""}", true, 0);
                poll(@"{""palmshift_epoch"":5,""palmshift_launch"":""4-10""}", false, 0);
                poll(@"{""palmshift_launch"":""5-0""}", false, 0);
                poll(@"{""palmshift_launch"":""5-1""}", false, 1);
                poll(@"{""palmshift_launch"":""5-1""}", false, 1);
                // Close with an extra event written during the open session.
                poll(@"{""palmshift_launch"":""5-2""}", true, 1);
                poll(@"{""palmshift_launch"":""5-1""}", false, 1);
                poll(@"{""palmshift_launch"":""5-2""}", false, 1);
                poll(@"{""palmshift_launch"":""5-3""}", false, 2);
                poll("{", true, 2);
                poll(@"{""palmshift_launch"":""broken""}", false, 2);
                poll(@"{""palmshift_launch"":""5-4""}", false, 2);
                poll(@"{""palmshift_launch"":""6-1""}", false, 3);
                poll(@"{""palmshift_launch"":""5-5""}", false, 3);
            }
        }
        finally
        {
            string temp = profile;
            profile = original;
            output = originalOutput;
            File.Delete(temp);
        }
    }
    static void RunTests(Palmshift m)
    {
        CheckNativeLaunches();
        for (int i = 0; i < ids.Length; i++)
        {
            var photo = GetPhoto(i);
            if ((photo != null && photo.Width < 32) || cache.Count > 16)
                throw new Exception("foto");
        }
        if (languages.Count < 6 || ResolveLanguage("it-CH")!="it-IT" || ResolveLanguage("zz-ZZ")!="en-US")
            throw new Exception("language discovery");
        m.demo = m.valid = true;
        m.cash = 75000;
        for(int i=1;i<languages.Count;i++)
        {
            ApplyLanguage(i);
            if (Array.IndexOf(new[]{"en-US","it-IT","de-DE","fr-FR","es-ES"}, languages[i])>=0)
            foreach(string k in fallback.Keys)
                if(!strings.ContainsKey(k)) throw new Exception(languages[i]+" missing "+k);
            m.Key(1);
            using(var b=m.Render()) b.Save("grid-"+languages[i]+".png",ImageFormat.Png);
            m.Key(2); m.Key(6); m.Key(2);
            if(m.cursor!=8 || m.Options().Length!=9)throw new Exception("language menu");
            using(var b=m.Render()) b.Save("language-"+languages[i]+".png",ImageFormat.Png);
            m.Key(5);
            if(choice!=(i+1)%languages.Count) throw new Exception("change language");
            m.Key(4);
            m.Key(7);m.Key(6);
            using(var b=m.Render()) b.Save("car-"+languages[i]+".png",ImageFormat.Png);
        }
        ApplyLanguage(languages.IndexOf("it-IT"));
        if(money(12500)!="$12.500" || !Details("g:6 / t:3.24").Contains("3,24"))throw new Exception("numbers");
        strings["remaining"]="No placeholder";
        if(!T("remaining","$42").Contains("$42"))throw new Exception("placeholder");
        strings["catalog"]=new string('W',200);
        strings["all"]="車両 Привет";
        m.Key(1);
        using(var b=m.Render())b.Save("unicode.png",ImageFormat.Png);
        ApplyLanguage(1);
        strings.Remove("catalog");
        if(T("catalog")!="Catalog")throw new Exception("fallback");
        ApplyLanguage(languages.IndexOf("it-IT"));
        m.demo = m.valid = true;
        m.Key(1);
        foreach (int k in new[] { 6, 6, 6, 3, 6 })
            m.Key(k);
        if (m.cash != 51000 || m.owned[0] != 0)
            throw new Exception("buy");
        if (m.page != "purchased")
            throw new Exception("receipt");
        foreach (int k in new[] { 6, 7, 3, 6, 3, 6 })
            m.Key(k);
        if (m.cash != 75000 || m.owned[0] != -1)
            throw new Exception("sell");
        m.Key(6);
        using (var b = m.Render()) b.Save("Catalogo.png", ImageFormat.Png);
        m.Key(2);
        m.Key(6);
        if (m.page != "filters")
            throw new Exception("filtri");
        using (var b = m.Render()) b.Save("Filtri.png", ImageFormat.Png);
        m.Key(7);
        m.Key(4);
        if (m.cursor != ids.Length - 1)
            throw new Exception("wrap");
        m.Key(5);
        m.Key(6);
        m.Key(3);
        m.Key(6);
        m.Key(7);
        m.onlyFav = true;
        if (m.Grid().Length != 1)
            throw new Exception("preferiti");
        m.onlyFav = false;
        for (int cat = 1; cat < types.Length; cat++)
        {
            m.filter = cat;
            m.Catalog();
            if (m.Grid().Length == 0)
                throw new Exception(types[cat]);
            foreach (int n in m.Grid())
                if (classes[n] != types[cat])
                    throw new Exception("classe");
            using (var b = m.Render()) b.Save(types[cat] + ".png", ImageFormat.Png);
        }
        m.Key(1);
        m.Key(2);
        m.Key(6);
        for (int j = 0; j < 5; j++)
            m.Key(3);
        m.Key(6);
        m.Key(5);
        m.Key(6);
        m.Key(2);
        m.Key(4);
        m.Key(6);
        if (m.search != "B" || m.Grid().Length == 0)
            throw new Exception("cerca");
        m.Reset();
        m.search = "ZZZZZZZZZZ";
        m.Catalog();
        using (var b = m.Render())
        {
        }
        m.Key(7);
        if (m.Grid().Length != ids.Length)
            throw new Exception("reset");
        m.onlyFav = true;
        m.Catalog();
        m.Key(6);
        m.Key(8);
        m.Key(7);
        if (m.Grid().Length != 0 || m.focus != -1)
            throw new Exception("fav empty");
        m.Key(1);
        m.sort = 2;
        int prev = 0;
        foreach (int i in m.Grid())
        {
            if (prices[i] < prev)
                throw new Exception("ordine");
            prev = prices[i];
        }
        m.Key(1);
        m.Key(6);
        using (var b = m.Render()) b.Save("Scheda.png", ImageFormat.Png);
        m.Key(1);
        for (int j = 0; j < 6; j++)
            m.Key(3);
        using (var b = m.Render()) b.Save("Novita.png", ImageFormat.Png);

        for (int i = 0; i < ids.Length; i++)
        {
            m.Key(1);
            for (int j = 0; j < i / 2; j++)
                m.Key(3);
            if (i % 2 == 1)
                m.Key(5);
            m.Key(6);
            using (var b = m.Render())
            {
            }
            if (m.car != i)
                throw new Exception("grid");
            if (ids[i] == "futo" || ids[i] == "coquette4" || ids[i] == "bison4")
                using (var b = m.Render()) b.Save(ids[i] + ".png", ImageFormat.Png);
            foreach (int k in new[] { 6, 6, 3, 6 })
                m.Key(k);
            if (m.page != "purchased" || m.cash != 75000 - prices[i])
                throw new Exception("buy " + i);
            m.Key(7);
            m.Key(6);
            if (m.page != "vehicle")
                throw new Exception("owned");
            foreach (int k in new[] { 3, 6, 3, 6 })
                m.Key(k);
            if (m.cash != 75000 || m.owned[0] != -1)
                throw new Exception("sell " + i);
        }
    }
}
