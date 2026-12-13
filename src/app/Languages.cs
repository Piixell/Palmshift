using System;
using System.IO;
using System.Drawing;
using System.Globalization;
using System.Collections.Generic;
using System.Text;
using System.Web.Script.Serialization;

partial class Palmshift
{
    static CultureInfo culture = CultureInfo.GetCultureInfo("en-US");
    static readonly List<string> languages = new List<string>{"auto"};
    static Dictionary<string,string> fallback, strings;
    static int choice;
    static string localePath, preference;
    static string chars = "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789";

    static Dictionary<string,string> ParseLocale(string json)
    {
        return new JavaScriptSerializer().Deserialize<Dictionary<string,string>>(json);
    }
    static void InitLanguages()
    {
        localePath = Path.Combine(AppDomain.CurrentDomain.BaseDirectory,"locales");
        preference = Path.Combine(root,@"scripts\.data\palmshift-language.txt");
        using (var stream = typeof(Palmshift).Assembly.GetManifestResourceStream("Palmshift.English"))
        using (var reader = new StreamReader(stream))
            fallback = ParseLocale(reader.ReadToEnd());
        languages.Add("en-US");
        try {
            var files = Directory.GetFiles(localePath,"*.json");
            Array.Sort(files,StringComparer.OrdinalIgnoreCase);
            foreach (var file in files)
            {
                try {
                    var tag = CultureInfo.GetCultureInfo(Path.GetFileNameWithoutExtension(file)).Name;
                    if (tag!="" && !languages.Contains(tag) && new FileInfo(file).Length <= 131072 &&
                        ParseLocale(File.ReadAllText(file))!=null) languages.Add(tag);
                } catch (Exception) { }
            }
            if (File.Exists(preference)) choice = Math.Max(0,languages.IndexOf(File.ReadAllText(preference).Trim()));
        } catch (Exception) { }
        ApplyLanguage(choice);
    }
    static string ResolveLanguage(string tag)
    {
        if (languages.Contains(tag) && tag!="auto") return tag;
        foreach (var lang in languages)
            if (lang.StartsWith(tag.Split('-')[0]+"-", StringComparison.OrdinalIgnoreCase)) return lang;
        return "en-US";
    }
    static void ApplyLanguage(int index)
    {
        choice=index;
        string tag=ResolveLanguage(index==0 ? CultureInfo.CurrentUICulture.Name : languages[index]);
        culture=CultureInfo.GetCultureInfo(tag);
        strings = new Dictionary<string,string>();
        try {
            string file=Path.Combine(localePath,tag+".json");
            if (new FileInfo(file).Length<=131072)
                strings=ParseLocale(File.ReadAllText(file)) ?? strings;
        } catch(Exception) { }
        chars="ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789";
        string layout;
        if(strings.TryGetValue("keyboard",out layout) && layout!=null && layout.Length==36 &&
           !Array.Exists(layout.ToCharArray(),c=>Char.IsSurrogate(c)||Char.IsControl(c))) chars=layout;
    }
    static string LanguageName()
    {
        return (choice==0 ? T("auto")+" / " : "")+T("name");
    }
    static void SwitchLanguage(int delta)
    {
        ApplyLanguage((choice+delta+languages.Count)%languages.Count);
#if !TESTS
        try {
            Directory.CreateDirectory(Path.GetDirectoryName(preference));
            File.WriteAllText(preference,languages[choice],Encoding.UTF8);
        } catch (Exception) { }
#endif
    }
    static string T(string key,params object[] args)
    {
        string value, english;
        if (!fallback.TryGetValue(key,out english)) return key;
        if (strings.TryGetValue(key,out value) && !String.IsNullOrWhiteSpace(value) && value.Length<=256 &&
            value.IndexOfAny(new[]{'\n','\r','\t'})<0)
        {
            bool valid=true;
            for(int i=0;i<args.Length;i++)
                if(!value.Contains("{"+i+"}")) valid=false;
            if(valid && System.Text.RegularExpressions.Regex.Replace(value,@"\{[01]\}","").IndexOfAny(new[]{'{','}'})<0)
                try {return String.Format(culture,value,args);} catch (FormatException) { }
        }
        return String.Format(culture,english,args);
    }
    static string Details(string spec)
    {
        var pieces=new List<string>();
        foreach(string part in spec.Split('/')) {
            var pair=part.Trim().Split(':');
            if(pair.Length!=2)continue;
            decimal n;
            if(!decimal.TryParse(pair[1],NumberStyles.Number,CultureInfo.InvariantCulture,out n))continue;
            pieces.Add(T(pair[0]=="m"?"mass":pair[0]=="g"?"gears":"time",n.ToString(culture)));
        }
        return String.Join("   /   ",pieces);
    }
    static void Fit(Graphics g,string s,int x,int y,int max,int size,string col)
    {
        Text(g,s,x,y,size,col,true,false,max);
    }
    static void Text(Graphics g,string s,int x,int y,int size,string col,bool bold=false,bool right=false,int max=452)
    {
        if(String.IsNullOrEmpty(s))return;
        max=Math.Min(max,right?x:512-x);
        if(max<=0)return;
        using(var brush=new SolidBrush(C(col)))
        using(var format=new StringFormat(StringFormatFlags.NoWrap)){
            format.Trimming=StringTrimming.EllipsisCharacter;
            format.Alignment=right?StringAlignment.Far:StringAlignment.Near;
            for(int n=size;n>=11;n--){
                using(var font=new Font("Segoe UI",n,bold?FontStyle.Bold:FontStyle.Regular,GraphicsUnit.Pixel)){
                    if(n>11 && g.MeasureString(s,font).Width>max)continue;
                    g.DrawString(s,font,brush,new RectangleF(right?x-max:x,y+(size-n)/2,max,size*1.6f),format);
                    break;
                }
            }
        }
    }
}
