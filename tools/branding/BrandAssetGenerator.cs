// Copyright (c) 2026 Mahmoud Fouda. All rights reserved.
// First-party portions: root LICENSE.md; third-party notices retained.
// Native Windows resizing/padding only: no image generation, cropping or recoloring.
using System;
using System.IO;
using System.Text;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Imaging;
using System.Collections;
using System.Collections.Generic;
using System.Globalization;
using System.Security.Cryptography;
using System.Web.Script.Serialization;

public static class BrandAssetGenerator {
    static string Hash(string path) {
        using (var hash = SHA256.Create()) using (var input = File.OpenRead(path)) {
            return BitConverter.ToString(hash.ComputeHash(input)).Replace("-", "").ToLowerInvariant();
        }
    }
    static void Export(string root, string relative, Image source, int width, int height,
                       double padding, bool opaque, List<object> results) {
        string target = Path.GetFullPath(Path.Combine(root, relative));
        if (!target.StartsWith(root + Path.DirectorySeparatorChar, StringComparison.OrdinalIgnoreCase))
            throw new InvalidOperationException("Output outside repository");
        Directory.CreateDirectory(Path.GetDirectoryName(target));
        using (var bitmap = new Bitmap(width, height, opaque ? PixelFormat.Format24bppRgb : PixelFormat.Format32bppArgb))
        using (var graphics = Graphics.FromImage(bitmap)) {
            graphics.Clear(opaque ? Color.FromArgb(9, 4, 18) : Color.Transparent);
            graphics.InterpolationMode = InterpolationMode.HighQualityBicubic;
            graphics.PixelOffsetMode = PixelOffsetMode.HighQuality;
            double factor = Math.Min((double)width / source.Width, (double)height / source.Height) * (1 - padding * 2);
            int w = (int)Math.Round(source.Width * factor), h = (int)Math.Round(source.Height * factor);
            graphics.DrawImage(source, new Rectangle((width-w)/2, (height-h)/2, w, h),
                               0, 0, source.Width, source.Height, GraphicsUnit.Pixel);
            bitmap.Save(target, ImageFormat.Png);
        }
        results.Add(new {path=relative, width=width, height=height, opaque=opaque,
                        padding_fraction=padding, sha256=Hash(target)});
    }
    public static int Generate(string directory) {
        string root = Path.GetFullPath(directory).TrimEnd(Path.DirectorySeparatorChar);
        string iconPath = Path.Combine(root, "assets/branding/dramamei/source/app-icon.png");
        string lockupPath = Path.Combine(root, "assets/branding/dramamei/source/brand-lockup.png");
        var results = new List<object>(); var json = new JavaScriptSerializer();
        using (var icon = Image.FromFile(iconPath)) using (var lockup = Image.FromFile(lockupPath)) {
            Export(root,"assets/branding/dramamei/logos/app-icon.png",icon,512,512,0,true,results);
            Export(root,"assets/branding/dramamei/logos/brand-lockup.png",lockup,640,800,0,false,results);
            string[] density = {"mdpi","hdpi","xhdpi","xxhdpi","xxxhdpi"};
            double[] scales = {1,1.5,2,3,4};
            for(int i=0;i<density.Length;i++) {
                int size=(int)(48*scales[i]), canvas=(int)(108*scales[i]);
                Export(root,"android/app/src/main/res/mipmap-"+density[i]+"/ic_launcher.png",icon,size,size,0,true,results);
                // Full approved image inside 66dp of a 108dp adaptive canvas.
                // Platform masks affect the outer frame; central M/play stays safe.
                Export(root,"android/app/src/main/res/drawable-"+density[i]+"/ic_launcher_foreground.png",icon,canvas,canvas,21.0/108,false,results);
            }
            Export(root,"android/app/src/main/res/drawable-nodpi/launch_logo.png",icon,384,384,0,true,results);
            Export(root,"android/app/src/main/res/drawable-nodpi/splash_icon.png",icon,864,864,48.0/288,false,results);
            var catalog=json.Deserialize<Dictionary<string,object>>(File.ReadAllText(Path.Combine(root,"ios/Runner/Assets.xcassets/AppIcon.appiconset/Contents.json")));
            foreach(Dictionary<string,object> entry in (ArrayList)catalog["images"]) {
                if(!entry.ContainsKey("filename")) continue;
                double size=double.Parse(((string)entry["size"]).Split('x')[0],CultureInfo.InvariantCulture);
                double scale=double.Parse(((string)entry["scale"]).Replace("x",""),CultureInfo.InvariantCulture);
                int pixels=(int)(size*scale);
                Export(root,"ios/Runner/Assets.xcassets/AppIcon.appiconset/"+(string)entry["filename"],icon,pixels,pixels,0,true,results);
            }
            for(int scale=1;scale<=3;scale++) Export(root,"ios/Runner/Assets.xcassets/LaunchLogo.imageset/logo@"+scale+"x.png",icon,132*scale,132*scale,0,true,results);

        }
        var manifest=new {brand="DramaMei",arabic_name="دراما مي",approved=true,
            operation="Contained resizing and native safe padding only; no crop, recoloring or invented artwork",
            sources=new[]{new{path="source/app-icon.png",sha256=Hash(iconPath)},new{path="source/brand-lockup.png",sha256=Hash(lockupPath)}},
            exports=results};
        File.WriteAllText(Path.Combine(root,"assets/branding/dramamei/production-assets.json"),json.Serialize(manifest)+Environment.NewLine,new UTF8Encoding(false));
        return results.Count;
    }
}
