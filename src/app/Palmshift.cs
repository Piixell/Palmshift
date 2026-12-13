using System;
using System.IO;
using System.Text;
using System.Drawing;
using System.Drawing.Imaging;
using System.Drawing.Drawing2D;
using System.Windows.Forms;
using System.Threading;
using System.Collections.Generic;
using System.Web.Script.Serialization;
using System.Runtime.InteropServices;
using System.Globalization;
partial class Palmshift
{
    static string root = Path.GetFullPath(Path.Combine(AppDomain.CurrentDomain.BaseDirectory, @"..\.."));
    static string profile = Path.Combine(root, @"scripts\.data\palmshift.json");
    static string command =
        Path.Combine(Environment.GetEnvironmentVariable("LOCALAPPDATA"), @"VISE\custom_menu_cmd.json");
    static string[] places { get { return new[] {T("center"),T("marina")}; } }

    int filter, focus, lastItem, sort, brand;
    bool onlyFav, affordable;
    string search = "", draft = "";
    static string[] brands;
    static string[] orders { get { return new[] {T("featured"), T("az"), T("asc"), T("desc"), T("speed"), T("accel"), T("grip"), T("brake")}; } }
    HashSet<string> fav = new HashSet<string>();
    string favfile
    {
        get {
            return Path.Combine(root, @"scripts\.data\palmshift-favorites.txt");
        }
    }
    string warning = "";
    void Toggle()
    {
        bool was = fav.Contains(ids[car]);
        if (was)
            fav.Remove(ids[car]);
        else
            fav.Add(ids[car]);
        warning = "";
        if (demo)
            return;
        try
        {
            Directory.CreateDirectory(Path.GetDirectoryName(favfile));
            string tmp = favfile + "." + Guid.NewGuid().ToString("N");
            File.WriteAllLines(tmp, fav);
            if (File.Exists(favfile))
                File.Replace(tmp, favfile, null);
            else
                File.Move(tmp, favfile);
        }
        catch
        {
            warning = T("favWarning");
        }
    }
    int[] Grid()
    {
        var list = new List<int>();
        for (int i = 0; i < ids.Length; i++)
            if ((filter == 0 || classes[i] == types[filter]) && (brand == 0 || makes[i] == brands[brand]) &&
                (!onlyFav || fav.Contains(ids[i])) && (!affordable || prices[i] <= cash) &&
                (search == "" ||
                 (makes[i] + " " + names[i] + " " + ids[i]).IndexOf(search, StringComparison.OrdinalIgnoreCase) >= 0))
                list.Add(i);
        if (sort != 0)
            list.Sort(delegate(int a, int b) {
                int d = sort == 1   ? 0
                        : sort == 2 ? prices[a] - prices[b]
                        : sort == 3 ? prices[b] - prices[a]
                                    : scores[b, sort - 4] - scores[a, sort - 4];
                return d != 0 ? d : String.Compare(names[a], names[b], StringComparison.OrdinalIgnoreCase);
            });
        return list.ToArray();
    }

    void Reset()
    {
        lastItem = filter = sort = brand = 0;
        onlyFav = affordable = false;
        search = "";
    }
    string[] Options()
    {
        return new[] { T("category"), T("make"), T("sort"), T("favorites"), T("budget"), T("search"), T("reset"), T("results"), T("language") };
    }
    void FilterKey(int k)
    {
        if (k == 7)
        {
            Catalog();
            return;
        }
        if (k == 2 || k == 3)
        {
            cursor = (cursor + (k == 2 ? 8 : 1)) % 9;
            return;
        }
        if (k < 4 || k > 6)
            return;
        int d = k == 4 ? -1 : 1;
        lastItem = 0;
        switch (cursor)
        {
        case 0:
            filter = (filter + d + types.Length) % types.Length;
            break;
        case 1:
            brand = (brand + d + brands.Length) % brands.Length;
            break;
        case 2:
            sort = (sort + d + orders.Length) % orders.Length;
            break;
        case 3:
            onlyFav = !onlyFav;
            break;
        case 4:
            affordable = !affordable;
            break;
        case 5:
            if (k == 6)
            {
                draft = search;
                Go("search");
            }
            else
                search = "";
            break;
        case 6:
            if (k == 6)
                Reset();
            break;
        case 8:
            SwitchLanguage(d);
            break;
        case 7:
            if (k == 6)
                Catalog();
            break;
        }
    }
    void SearchKey(int k)
    {
        if (k == 7)
        {
            Go("filters", 5);
            return;
        }
        if (k == 2)
            cursor = cursor >= 36 ? 30 + (cursor - 36) * 2 : cursor < 6 ? 36 + cursor / 2 : cursor - 6;
        if (k == 3)
            cursor = cursor >= 36 ? (cursor - 36) * 2 : cursor >= 30 ? 36 + (cursor - 30) / 2 : cursor + 6;
        if (k == 4 || k == 5)
        {
            int n = cursor < 36 ? 6 : 3;
            cursor = cursor / n * n + (cursor % n + (k == 4 ? n - 1 : 1)) % n;
        }
        if (k != 6)
            return;
        if (cursor == 38)
        {
            search = draft;
            lastItem = 0;
            Catalog();
        }
        else if (cursor == 37)
        {
            if (draft.Length > 0)
                draft = draft.Substring(0, draft.Length - 1);
        }
        else if (draft.Length < 20)
            draft += cursor == 36 ? " " : chars[cursor].ToString();
    }

    void Catalog()
    {
        int n = Grid().Length;
        lastItem = Math.Max(0, Math.Min(n - 1, lastItem));
        Go("catalog", lastItem);
        focus = n == 0 ? -1 : 0;
    }
    void GridKey(int k)
    {
        int[] items = Grid();
        if (k == 7)
        {
            if (focus != 0 && items.Length > 0)
                Catalog();
            else if (filter + brand + sort != 0 || onlyFav || affordable || search != "")
            {
                Reset();
                Catalog();
            }
            else
                active = false;
            return;
        }
        if (k == 8)
        {
            Go("garage");
            return;
        }
        if (focus == -1)
        {
            if (k == 6)
            {
                Go("filters");
                return;
            }
            if (k == 4 || k == 5)
            {
                filter = (filter + (k == 4 ? types.Length - 1 : 1)) % types.Length;
                lastItem = cursor = 0;
            }
            if (k == 3)
                Catalog();
            return;
        }
        if (focus == 1)
        {
            if (k == 2)
                Catalog();
            else if (k == 6)
                Go("garage");
            else if (k == 4 || k == 5)
            {
                cursor = ((cursor / 6 + (k == 4 ? (items.Length + 5) / 6 - 1 : 1)) % ((items.Length + 5) / 6)) * 6;
                lastItem = cursor;
                focus = 0;
            }
            return;
        }
        if (k == 2)
        {
            if (cursor % 6 < 2)
                focus = -1;
            else
                cursor -= 2;
        }
        if (k == 3)
        {
            if (cursor / 2 == (items.Length - 1) / 2)
                focus = 1;
            else
                cursor = Math.Min(cursor + 2, items.Length - 1);
        }
        if (k == 4)
            cursor = (cursor + items.Length - 1) % items.Length;
        if (k == 5)
            cursor = (cursor + 1) % items.Length;

        lastItem = cursor;
        if (k == 6)
        {
            car = items[cursor];
            slot = Array.IndexOf(owned, car);
            Go(slot >= 0 ? "vehicle" : "details");
        }
    }

    long cash;
    int[] paid = new int[2];

    DateTime refresh;
    int car, slot, cursor;
    int[] owned = { -1, -1 };
    string page = "catalog", token = "", message = "", pending = "", sent = "", status = "";
    bool demo, active, valid;
    DateTime deadline;
    static string money(long n)
    {
        return "$" + n.ToString("N0", culture);
    }
    static string Get(Dictionary<string, object> d, string key, string def)
    {
        return d.ContainsKey(key) ? Convert.ToString(d[key]) : def;
    }
    static string Explain(string s)
    {
        switch (s)
        {
        case "bank": return T("bank");
        case "review": return T("review");
        case "changed": return T("changed");
        case "declined": return T("declined");
        case "funds": return T("funds");
        case "limit": return T("limit");
        case "removed": return T("removed");
        case "buy":
            return T("buy");
        case "sell":
            return T("sell");
        case "loading":
            return T("loading");
        case "queued":
            return T("queued");
        case "onfoot":
            return T("onfoot");
        case "ground":
            return T("ground");
        case "timeout":
            return T("timeout");
        case "busy":
            return T("busy");
        case "closed":
            return T("closed");
        case "refused":
            return T("refused");
        case "invalid":
            return T("invalid");
        default:
            return T("error");
        }
    }
    void Clean()
    {
        try
        {
            if (sent != "" && File.Exists(command) && File.ReadAllText(command) == sent)
                File.Delete(command);
        }
        catch (IOException)
        {
        }
        sent = "";
    }
    void Load()
    {
        if (demo)
            return;
        try
        {
            if (File.Exists(favfile))
                fav = new HashSet<string>(File.ReadAllLines(favfile));
        }
        catch
        {
        }
        valid = false;
        try
        {
            var d = ReadProfile();
            if (d == null) return;
            var r = Get(d, "palmshift_reply", "").Split(':');
            if (r.Length < 3 || !System.Text.RegularExpressions.Regex.IsMatch(r[0], @"^\d+-\d+$"))
                return;
            if (r[2] == "offline")
            {
                status = r[1];
                token = r[0];
                cash = 0;
                owned = new[] { -1, -1 };
                if (pending != "") { Clean(); pending = ""; message = Explain(status); }
                return;
            }
            int amount;
            if (r.Length != 8 || !int.TryParse(r[2], out amount) || amount < 0)
                return;
            var g = new int[2];
            var costs = new int[2];
            for (int i = 0; i < 2; i++)
            {
                g[i] = Array.IndexOf(ids, r[i+3]);
                if (g[i] < 0 && r[i+3] != "empty") return;
                if (!int.TryParse(r[i+5], out costs[i]) || costs[i] < 0) return;
            }
            owned = g;
            paid = costs;
            cash = amount;
            valid = true;
            if (token != r[0] && pending != "")
            {
                Clean();
                if (r[1] == "buy" && pending == "buy" && slot >= 0 && owned[slot] == car)
                    Go("purchased");
                message = Explain(r[1]);
                if (r[1] != "loading")
                    pending = "";
            }
            token = r[0];
            status = r[1];
        }
        catch (Exception)
        {
            return;
        }
    }
    void Go(string s, int i = 0)
    {
        page = s;
        cursor = i;
    }
    void Send(string op)
    {
        Go("receipt");
        if (demo)
        {
            if (op == "buy")
            {
                owned[slot] = car;
                cash -= prices[car];
                Go("purchased");
            }
            if (op == "sell")
            {
                owned[slot] = -1;
                cash += prices[car];
            }
            message = op == "call" ? T("liveOnly") : T("simulation");
            return;
        }
        string previous = token;
        Load();
        if (!valid || previous != token)
        {
            message = T("retry");
            return;
        }
        string temp = command + "." + Guid.NewGuid().ToString("N");
        try
        {
            Directory.CreateDirectory(Path.GetDirectoryName(command));
            string payload = "{\"palmshift_v2\":\"" + token + ":" + op + ":" + ids[car] + ":" + (slot + 1) + "\"}";
            File.WriteAllText(temp, payload, new UTF8Encoding(false));
            File.Move(temp, command);
            sent = payload;
            pending = op;
            deadline = DateTime.UtcNow.AddSeconds(15);
            message = T("wait");
        }
        catch (Exception)
        {
            message = T("channel");
        }
        finally
        {
            if (File.Exists(temp))
                File.Delete(temp);
        }
    }
    void Tick()
    {
        if (demo || (!active && pending == "")) return;
        if (pending == "" && DateTime.UtcNow < refresh) return;
        refresh = DateTime.UtcNow.AddMilliseconds(600);
        string previous = token;
        bool waiting = pending != "";
        Load();
        if (!waiting && previous != token)
        {
            if (page == "catalog")
            {
                lastItem = cursor;
                Catalog();
            }
            else if (page != "filters" && page != "search" && page != "receipt")
            {
                Go("receipt");
                message = valid ? Explain("changed") : Explain(status);
            }
        }
        if (pending != "" && DateTime.UtcNow > deadline)
        {
            Clean();
            pending = "";
            message = T("check");
        }
    }
    bool CanBuy()
    {
        return valid && cash >= prices[car] && Array.IndexOf(owned, -1) >= 0;
    }
    string[] Rows()
    {
        switch (page)
        {

        case "purchased":
            return new[] { T("request"), T("return") };
        case "garage":
        case "destination":
            return new[] { places[0],places[1], T("back") };
        case "details":
            string mark = fav.Contains(ids[car]) ? T("removeFav") : T("addFav");
            return CanBuy() ? new[] { T("choose"), mark, T("back") } : new[] { mark, T("back") };
        case "vehicle":
            return new[] { T("request"), demo || paid[slot] > 0 ? T("resell") : T("release"), T("back") };
        case "purchase":
        case "sale":
        case "delivery":
            return new[] { T("cancel"), page == "purchase"  ? T("confirmBuy")
                                      : page == "sale" ? (demo || paid[slot] > 0 ? T("confirmSell") : T("noCredit"))
                                                          : T("now") };
        default:
            return new[] { T("return") };
        }
    }
    void Back()
    {
        switch (page)
        {
        case "catalog":
            active = false;
            break;
        case "destination":
            Go("details");
            break;
        case "purchase":
            Go("destination", slot);
            break;
        case "sale":
        case "delivery":
            Go("vehicle");
            break;
        case "vehicle":
            Go("garage", slot);
            break;
        case "garage":
            Catalog();
            break;
        default:
            Catalog();
            break;
        }
    }
    void Key(int k)
    {
        if (k == 0)
        {
            active = false;
            return;
        }
        if (k == 1)
        {
            warning = "";
            Load();
            active = true;
            Reset();
            Catalog();
            if (pending != "")
                Go("receipt");
            return;
        }
        if (!active || pending != "")
            return;
        if ((page == "vehicle" || page == "details") && k == 8)
        {
            Toggle();
            return;
        }
        if (page == "filters")
        {
            FilterKey(k);
            return;
        }
        if (page == "search")
        {
            SearchKey(k);
            return;
        }
        if (page == "catalog")
        {
            GridKey(k);
            return;
        }
        int count = Rows().Length;
        if (k == 7)
        {
            Back();
            return;
        }
        if (k >= 2 && k <= 5)
        {
            cursor = (cursor + count + ((k == 2 || k == 4) ? -1 : 1)) % count;
            return;
        }
        if (k != 6)
            return;
        switch (page)
        {

        case "purchased":
            if (cursor == 0)
                Go("delivery");
            else
                Catalog();
            break;
        case "details":
            if (cursor == count - 2)
                Toggle();
            else if (cursor == 0 && CanBuy())
                Go("destination", Array.IndexOf(owned, -1));
            else
                Back();
            break;
        case "garage":
            if (cursor == 2)
                Back();
            else if (owned[cursor] >= 0)
            {
                slot = cursor;
                car = owned[slot];
                Go("vehicle");
            }
            break;
        case "destination":
            if (cursor == 2)
                Back();
            else if (owned[cursor] < 0)
            {
                slot = cursor;
                Go("purchase");
            }
            break;
        case "vehicle":
            if (cursor == 2)
                Back();
            else
                Go(cursor == 0 ? "delivery" : "sale");
            break;
        case "purchase":
        case "sale":
        case "delivery":
            if (cursor == 0)
                Back();
            else
                Send(page == "purchase" ? "buy" : page == "sale" ? "sell" : "call");
            break;
        default:
            Back();
            break;
        }
    }
    const string mint = "#86FFD0", white = "#F6FAFF", faint = "#A4BAC3", amber = "#FFB169", dark = "#0C1920";
    static Color C(string s)
    {
        return ColorTranslator.FromHtml(s);
    }
    static void Box(Graphics g, int x, int y, int w, int h, string col)
    {
        using (var path = new GraphicsPath()) using (var b = new SolidBrush(C(col)))
        {
            path.AddArc(x, y, 28, 28, 180, 90);
            path.AddArc(x + w - 28, y, 28, 28, 270, 90);
            path.AddArc(x + w - 28, y + h - 28, 28, 28, 0, 90);
            path.AddArc(x, y + h - 28, 28, 28, 90, 90);
            path.CloseFigure();
            g.FillPath(b, path);
        }
    }
    static void Ratings(Graphics g, int id, int top)
    {
        string[] keys = { T("speed"), T("accel"), T("grip"), T("brake") };
        for (int r = 0; r < 4; r++)
        {
            int y = top + r * 32;
            if (scores[id, r] < 0)
                continue;
            Fit(g,keys[r],26,y,146,19,faint);
            using (var track = new SolidBrush(C("#29414C"))) g.FillRectangle(track, 178, y + 11, 244, 7);
            using (var bar = new SolidBrush(C(mint))) g.FillRectangle(bar, 178, y + 11, (int)(2.44 * scores[id, r]), 7);
            Text(g, scores[id, r].ToString("0", culture), 483, y, 19, white, true, true);
        }
    }
    void Gallery(Graphics g)
    {
        int[] items = Grid();
        bool bar = focus == -1;
        Box(g, 22, 131, 468, 49, bar ? mint : "#1C3039");
        Fit(g, "<  " + T(types[filter]) + "  >", 34, 141, 180, 21, bar ? dark : mint);
        Fit(g, T("count",items.Length), 222, 143, 125, 18, bar ? dark : faint);
        Text(g, bar ? T("openFilters") : T("filters")+" \u2191", 473, 142, 19, bar ? dark : white, true, true,122);
        if (items.Length == 0)
        {
            Text(g, T("noResults"), 24, 245, 32, white, true);
            Text(g, T("resetHint"), 25, 306, 22, faint);
            return;
        }

        int start = (cursor / 6) * 6;
        int count = Math.Min(items.Length - start, 6);
        for (int j = 0; j < count; j++)
        {
            int i = items[start + j], x = 22 + 239 * (j % 2), y = 195 + 222 * (j / 2);
            bool on = focus == 0 && start + j == cursor;
            Box(g, x, y, 229, 212, on ? mint : "#1C3039");
            Photo(g, i, x + 4, y + 4, 221, 124);
            Fit(g, (makes[i] == "" ? T(classes[i]) : makes[i]).ToUpperInvariant(), x + 9, y + 130, 210, 14,
                on ? dark : faint);
            Fit(g, names[i], x + 9, y + 148, 213, 22, on ? dark : white);
            Text(g, money(prices[i]), x + 9, y + 176, 20, on ? dark : mint, true);
            if (fav.Contains(ids[i]))
            {
                Box(g, x + 10, y + 10, 38, 34, dark);
                Text(g, "★", x + 16, y + 11, 21, amber, true);
            }
            if (Array.IndexOf(owned, i) >= 0)
                Text(g, T("mine"), x + 217, y + 179, 17, on ? dark : faint, true, true,91);
        }

        int footer = 195 + 222 * ((count + 1) / 2);
        Box(g, 22, footer, 468, 55, focus == 1 ? mint : "#1C3039");
        Text(g, T("cars"), 36, footer + 11, 23, focus == 1 ? dark : white, true);
        Text(g, (2 - Array.FindAll(owned, x => x < 0).Length) + " / 2", 474, footer + 11, 23, focus == 1 ? dark : mint,
             true, true);
        if (count < 5)
        {
            int i = items[cursor];

            Text(g, (makes[i] == "" ? T(classes[i]) : makes[i]).ToUpperInvariant(), 26, footer + 89, 18, faint, true);
            Text(g, names[i], 24, footer + 115, 32, white, true);
            Text(g,
                 !valid                         ? status == "review" ? T("review") : T("bank")
                 : Array.IndexOf(owned, i) >= 0 ? T("owned")
                 : Array.IndexOf(owned, -1) < 0 ? T("full")
                 : cash < prices[i]             ? T("short", money(prices[i] - cash))
                                                : T("available"),
                 26, footer + 168, 22, mint);
        }
        if (items.Length > 6)
            Text(g,T("page",1+start/6,(items.Length+5)/6),485,932,18,mint,true,true,142);
        Fit(g, focus == -1 ? T("filterHint") : T("browseHint"),23,931,314,20,faint);

        Fit(g, demo ? T("keys") : T("pad"),23,962,466,21,white);

    }
    Bitmap Render()
    {
        var bmp = new Bitmap(512, 1024, PixelFormat.Format32bppArgb);
        using (var g = Graphics.FromImage(bmp))
        {
            g.SmoothingMode = SmoothingMode.AntiAlias;
            g.TextRenderingHint = System.Drawing.Text.TextRenderingHint.AntiAliasGridFit;
            g.InterpolationMode = InterpolationMode.HighQualityBicubic;
            g.Clear(C(dark));
            Box(g, 22, 20, 58, 39, mint);
            Text(g, "PS", 30, 25, 21, dark, true);
            Text(g, "PALMSHIFT", 87, 25, 19, mint, true);
            Text(g, demo ? T("demo") : "BuckMe", 490, 27, 16, faint, true, true);
            Fit(g, T(page),20,61,243,38,white);
            Text(g, valid ? money(cash) : status == "review" ? T("verify") : T("offline"), 490, 73, 27, white, true, true,218);
            if (page == "filters" || page == "search")
            {
                Filters(g);
                return bmp;
            }
            if (page == "catalog")
            {
                Gallery(g);
                return bmp;
            }
            int hero = page == "garage" ? (cursor < 2 ? owned[cursor] : -1) : car;

            Box(g, 23, 130, 466, 346, "#172C35");
            if (hero >= 0)
            {
                Photo(g, hero, 28, 135, 456, 257);
                Fit(g,
                    T(classes[hero]).ToUpper(culture) + "   /   " +
                        (makes[hero] == "" ? ids[hero] : makes[hero].ToUpperInvariant()),
                    32, 401, 438, 17, faint);
                Fit(g, names[hero], 31, 425, 318, 29, white);
                Text(g, money(prices[hero]), 478, 432, 22, mint, true, true);
            }
            else
            {
                Text(g, cursor < 2 ? T("empty") : T("cars"), 43, 244, 34, white, true);
                Text(g, T("capacity"), 44, 300, 21, faint);
            }
            string title = T("model");
            switch (page)
            {
            case "purchased":
                title = T("saved",places[slot]);
                break;
            case "details":
                title = !valid               ? status == "review" ? T("review") : T("bank")
                        : cash < prices[car] ? T("short", money(prices[car] - cash))
                        : !CanBuy()          ? T("full")
                                             : T("remaining",money(cash-prices[car]));
                break;
            case "destination":
                title = T("slot");
                break;
            case "garage":
                title = T("slots");
                break;
            case "vehicle":
                title =
                    T(fav.Contains(ids[car]) ? "favOff" : "favOn",places[slot]);
                break;
            case "delivery":
                title = T("clearance");
                break;
            case "purchase":
                title = places[slot] + "   /   − " + money(prices[car]);
                break;
            case "sale":
                title = "BuckMe   /   + " + money(demo ? prices[car] : paid[slot]);
                break;
            case "receipt":
                title = message;
                break;
            }
            Fit(g, title, 25, 486, 460, 23, white);
            string[] rows = Rows();
            for (int i = 0; i < rows.Length; i++)
            {
                int y = 532 + i * 85;
                bool on = i == cursor;
                string note = "";

                if ((page == "garage" || page == "destination") && i < 2)
                    note = owned[i] < 0 ? T("free") : names[owned[i]];
                Box(g, 28, y, 456, 75, on ? mint : "#192E37");
                Fit(g, rows[i], 44, y + 20, note=="" ? 424 : 201, 23, on ? dark : white);
                Fit(g, note, 255, y + 24, 214, 18, on ? dark : faint);
            }
            if (page == "details" || page == "vehicle")
            {
                Ratings(g, car, 797);
                Fit(g, warning != "" ? warning : Details(details[car]) + (details[car] == "" ? "" : "   ·   ") + ids[car], 28,
                    963, 455, 17, faint);
            }

            Fit(g,demo ? T("selectKeys") : T("selectPad"),29,930,450,21,faint);

            if (page != "details" && page != "vehicle")
                Text(g, demo ? T("temp") : T("balance"), 29, 966, 17, faint);
        }
        return bmp;
    }
    static Stream output;
    void Frame()
    {
        using (var image = Render())
        {
            var d = image.LockBits(new Rectangle(0, 0, 512, 1024), ImageLockMode.ReadOnly, PixelFormat.Format32bppArgb);
            byte[] bytes = new byte[512 * 1024 * 4];
            Marshal.Copy(d.Scan0, bytes, 0, bytes.Length);
            image.UnlockBits(d);
            for (int i = 0; i < bytes.Length; i += 4)
            {
                byte b = bytes[i];
                bytes[i] = bytes[i + 2];
                bytes[i + 2] = b;
            }
            output.WriteByte(1);
            output.Write(bytes, 0, bytes.Length);
            output.Flush();
        }
    }
    static Dictionary<string,object> ReadProfile()
    {
        using (var file = File.Open(profile,FileMode.Open,FileAccess.Read,FileShare.ReadWrite | FileShare.Delete))
        using (var reader = new StreamReader(file))
            return new JavaScriptSerializer().Deserialize<Dictionary<string,object>>(reader.ReadToEnd());
    }
    // The profile persists across sessions. A snapshot is not a tile press.
    long launchEpoch = -1, launchCounter;
    bool needBaseline = true;
    bool ObserveLaunch(Dictionary<string,object> data)
    {
        if (data == null) return false;
        var parts = Get(data, "palmshift_launch", "").Split('-');
        long epoch, count;
        if (parts.Length != 2 ||
            !long.TryParse(parts[0], NumberStyles.None, CultureInfo.InvariantCulture, out epoch) ||
            !long.TryParse(parts[1], NumberStyles.None, CultureInfo.InvariantCulture, out count))
            return false;
        // Luau writes the session ID before resetting the counter. Older hosts
        // may only expose the combined launch token.
        if (data.ContainsKey("palmshift_epoch") && Get(data, "palmshift_epoch", "") != parts[0])
            return false;
        if (epoch < launchEpoch) return false;
        bool newer = epoch > launchEpoch || count > launchCounter;
        if (newer)
        {
            launchEpoch = epoch;
            launchCounter = count;
        }
        bool open = !needBaseline && newer && count > 0 && !active;
        needBaseline = false;
        return open;
    }
    void CheckLaunch(bool snapshot)
    {
        // On close, drain presses recorded while active before acknowledging
        // the close. Retry a torn read without replaying it on the next poll.
        if (snapshot) needBaseline = true;
        try {
            if (!ObserveLaunch(ReadProfile())) return;
            output.WriteByte(3);
            output.Flush();
        } catch (IOException) { }
          catch (ArgumentException) { }
          catch (InvalidOperationException) { }
          catch (UnauthorizedAccessException) { }
    }
    void Pipe(bool nativeHome)
    {
        output = Console.OpenStandardOutput();
        if (nativeHome) CheckLaunch(true);
        var q = new System.Collections.Concurrent.BlockingCollection<int>();
        var reader = new Thread(delegate() { using (var input = Console.OpenStandardInput()) {
            int k; while ((k = input.ReadByte()) >= 0) q.Add(k); q.CompleteAdding();
        } });
        reader.IsBackground = true;
        reader.Start();
        while (!q.IsCompleted)
        {
            int k;
            bool changed = q.TryTake(out k, 120);
            if (nativeHome && !active && !changed) CheckLaunch(false);
            if (changed)
            {
                bool open = active;
                Key(k);
                if (nativeHome && !active && (open || k == 0)) CheckLaunch(true);
                if (!active && open && k != 0)
                {
                    output.WriteByte(2);
                    output.Flush();
                }
            }
            string old = message, oldToken = token;
            bool wasValid = valid;
            Tick();
            if (active && (changed || old != message || oldToken != token || wasValid != valid))
                Frame();
        }
        Clean();
    }
    void Preview()
    {
        cash = 75000;
        demo = valid = true;
        Key(1);
        using (var form = new Form())
        {
            form.Text = T("preview");
            form.ClientSize = new Size(400, 800);
            form.BackgroundImageLayout = ImageLayout.Stretch;
            form.BackgroundImage = Render();
            form.KeyDown += delegate(object sender, KeyEventArgs e)
            {
                int k = e.KeyCode == Keys.Up       ? 2
                        : e.KeyCode == Keys.Down   ? 3
                        : e.KeyCode == Keys.Left   ? 4
                        : e.KeyCode == Keys.Right  ? 5
                        : e.KeyCode == Keys.X      ? 8
                        : e.KeyCode == Keys.Enter  ? 6
                        : e.KeyCode == Keys.Escape ? 7
                                                   : 0;
                if (k == 0)
                    return;
                Key(k);
                if (!active)
                {
                    form.Close();
                    return;
                }
                var prev = form.BackgroundImage;
                form.BackgroundImage = Render();
                prev.Dispose();
            };
            Application.Run(form);
        }
    }
    [STAThread]
    static void Main(string[] args)
    {
        InitLanguages();
        LoadPhotos();
        var m = new Palmshift();
        if (args.Length == 0)
            m.Preview();

#if TESTS
        else if (args[0] == "test")
        {
            RunTests(m);
        }
#endif
        else
            m.Pipe(args.Length>1 && args[1]=="native-home");
    }
}
