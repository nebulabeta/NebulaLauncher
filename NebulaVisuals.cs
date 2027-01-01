using System;
using System.Collections.Generic;
using Path = System.Windows.Shapes.Path;
using System.Threading;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Input;
using System.Windows.Media;
using System.Windows.Media.Animation;
using System.Windows.Media.Effects;
using System.Windows.Media.Imaging;
using System.Windows.Media.Media3D;
using System.Windows.Shapes;
using System.Windows.Threading;

/// <summary>Endless movements of the interface. They are paused (not only hidden) whenever nobody looks at them.</summary>
public static class NebulaMotion
{
    private static readonly Dictionary<string, AnimationClock> clocks = new Dictionary<string, AnimationClock>();
    private static bool running = true;
    public static bool Enabled = true;

    /// <summary>Loops a value; the same name replaces the earlier movement, whose element is gone.</summary>
    public static void Loop(string name, IAnimatable target, DependencyProperty property, double from, double to, double seconds, bool back)
    {
        AnimationClock old;
        if (clocks.TryGetValue(name, out old)) { old.Controller.Remove(); clocks.Remove(name); }
        if (!Enabled) return;
        DoubleAnimation move = new DoubleAnimation(from, to, new Duration(TimeSpan.FromSeconds(seconds)));
        move.RepeatBehavior = RepeatBehavior.Forever;
        if (back) { move.AutoReverse = true; SineEase ease = new SineEase(); ease.EasingMode = EasingMode.EaseInOut; move.EasingFunction = ease; }
        Timeline.SetDesiredFrameRate(move, 24);
        AnimationClock clock = move.CreateClock();
        target.ApplyAnimationClock(property, clock);
        if (!running) clock.Controller.Pause();
        clocks[name] = clock;
    }

    public static void Run(bool on)
    {
        if (running == on) return;
        running = on;
        foreach (AnimationClock clock in clocks.Values) { if (on) clock.Controller.Resume(); else clock.Controller.Pause(); }
    }
    public static bool Running { get { return running; } }
    public static int Count { get { return clocks.Count; } }
}

/// <summary>The Nebula « N » in real 3D: soft, rounded, violet jelly. It bends from its foot, like a flan.</summary>
public sealed class NebulaGel : Decorator
{
    public static readonly DependencyProperty SwayProperty = DependencyProperty.Register("Sway", typeof(double), typeof(NebulaGel), new PropertyMetadata(0.0, Moved));
    public static readonly DependencyProperty SquashProperty = DependencyProperty.Register("Squash", typeof(double), typeof(NebulaGel), new PropertyMetadata(0.0, Moved));
    public static readonly DependencyProperty SizeProperty = DependencyProperty.Register("Size", typeof(double), typeof(NebulaGel), new PropertyMetadata(1.0, Sized));
    public double Sway { get { return (double)GetValue(SwayProperty); } set { SetValue(SwayProperty, value); } }
    public double Squash { get { return (double)GetValue(SquashProperty); } set { SetValue(SquashProperty, value); } }
    public double Size { get { return (double)GetValue(SizeProperty); } set { SetValue(SizeProperty, value); } }

    public readonly Viewport3D View = new Viewport3D();
    public readonly PerspectiveCamera Camera;
    public readonly AxisAngleRotation3D Turn = new AxisAngleRotation3D(new Vector3D(0, 1, 0), -16);
    public readonly TranslateTransform3D Place = new TranslateTransform3D();
    private readonly ScaleTransform3D scale = new ScaleTransform3D(1, 1, 1);
    private readonly MeshGeometry3D mesh = new MeshGeometry3D();
    private static Point3DCollection rest;
    private static Vector3DCollection normals;
    private static PointCollection paint;
    private static Int32Collection faces;
    private static readonly object building = new object();

    public NebulaGel(double distance)
    {
        lock (building) { if (rest == null) Build(); }
        mesh.Positions = rest; mesh.Normals = normals; mesh.TextureCoordinates = paint; mesh.TriangleIndices = faces;
        Camera = new PerspectiveCamera(new Point3D(0, 0, distance), new Vector3D(0, 0, -1), new Vector3D(0, 1, 0), 40);
        View.Camera = Camera; View.IsHitTestVisible = false; Child = View;

        MaterialGroup jelly = new MaterialGroup();
        ImageBrush skin = new ImageBrush(Skin()); skin.ViewportUnits = BrushMappingMode.Absolute; skin.Freeze();
        jelly.Children.Add(new DiffuseMaterial(skin));
        ImageBrush within = skin.Clone(); within.Opacity = 0.24; within.Freeze();
        jelly.Children.Add(new EmissiveMaterial(within));
        jelly.Children.Add(new SpecularMaterial(new SolidColorBrush(Color.FromArgb(255,244,237,255)), 70));
        jelly.Children.Add(new SpecularMaterial(new SolidColorBrush(Color.FromArgb(110,194,158,255)), 9));
        Model3DGroup scene = new Model3DGroup();
        scene.Children.Add(new AmbientLight(Color.FromRgb(103,97,112)));
        scene.Children.Add(new DirectionalLight(Color.FromRgb(203,197,210), new Vector3D(0.55, -0.95, -0.9)));
        scene.Children.Add(new DirectionalLight(Color.FromRgb(85,62,127), new Vector3D(-0.9, 0.7, -0.5)));
        GeometryModel3D body = new GeometryModel3D(mesh, jelly);
        Transform3DGroup pose = new Transform3DGroup();
        pose.Children.Add(new RotateTransform3D(Turn));
        pose.Children.Add(new RotateTransform3D(new AxisAngleRotation3D(new Vector3D(1, 0, 0), 7)));
        pose.Children.Add(scale); pose.Children.Add(Place);
        body.Transform = pose; scene.Children.Add(body);
        ModelVisual3D visual = new ModelVisual3D(); visual.Content = scene; View.Children.Add(visual);
    }

    /// <summary>One short shake, then rest: nothing moves, so nothing is drawn, the remaining time.</summary>
    public void Wobble(double strength)
    {
        ElasticEase loose = new ElasticEase(); loose.Oscillations = 5; loose.Springiness = 4.5; loose.EasingMode = EasingMode.EaseOut;
        DoubleAnimation sway = new DoubleAnimation(0.34 * strength, 0, new Duration(TimeSpan.FromSeconds(1.7))); sway.EasingFunction = loose; sway.FillBehavior = FillBehavior.Stop;
        DoubleAnimation squash = new DoubleAnimation(0.24 * strength, 0, new Duration(TimeSpan.FromSeconds(1.4))); squash.EasingFunction = loose; squash.FillBehavior = FillBehavior.Stop;
        BeginAnimation(SwayProperty, sway); BeginAnimation(SquashProperty, squash);
    }

    private static void Sized(DependencyObject o, DependencyPropertyChangedEventArgs e) { NebulaGel g = (NebulaGel)o; g.scale.ScaleX = g.scale.ScaleY = g.scale.ScaleZ = Math.Max(0.001, g.Size); }

    /// <summary>The foot stays, the top follows late; squashed, the jelly bulges at its foot.</summary>
    private static void Moved(DependencyObject o, DependencyPropertyChangedEventArgs e)
    {
        NebulaGel g = (NebulaGel)o; double sway = g.Sway, squash = g.Squash;
        if (Math.Abs(sway) < 0.0004 && Math.Abs(squash) < 0.0004) { g.mesh.Positions = rest; return; }
        Point3DCollection bent = new Point3DCollection(rest.Count);
        for (int i = 0; i < rest.Count; i++)
        {
            Point3D p = rest[i]; double up = (p.Y + 1.2) / 2.4, wide = 1 + squash * (0.95 - 0.6 * up);
            bent.Add(new Point3D(p.X * wide + sway * up * up * 1.25, (p.Y + 1.2) * (1 - squash) - 1.2 - Math.Abs(sway) * up * 0.12, p.Z * wide + sway * up * up * 0.2));
        }
        bent.Freeze(); g.mesh.Positions = bent;
    }

    private static double Bar(double x, double y, double z, double cx, double cy, double sin, double cos, double w, double h, double d, double round)
    {
        double dx = x - cx, dy = y - cy, u = Math.Abs(dx * cos + dy * sin) - (w - round), v = Math.Abs(-dx * sin + dy * cos) - (h - round), t = Math.Abs(z) - (d - round);
        double a = Math.Max(u, 0), b = Math.Max(v, 0), c = Math.Max(t, 0);
        return Math.Sqrt(a * a + b * b + c * c) + Math.Min(Math.Max(u, Math.Max(v, t)), 0) - round;
    }
    private static double Melt(double a, double b, double k) { double h = Math.Max(k - Math.Abs(a - b), 0) / k; return Math.Min(a, b) - h * h * k * 0.25; }
    /// <summary>Distance to the letter: two posts and a slope, melted together.</summary>
    private static double Letter(double x, double y, double z)
    {
        const double lean = 0.62;
        double left = Bar(x, y, z, -0.78, 0, 0, 1, 0.31, 1.16, 0.40, 0.27), right = Bar(x, y, z, 0.78, 0, 0, 1, 0.31, 1.16, 0.40, 0.27);
        double slope = Bar(x, y, z, 0, 0, Math.Sin(lean), Math.Cos(lean), 0.29, 1.27, 0.38, 0.26);
        return Melt(Melt(left, slope, 0.26), right, 0.26);
    }

    /// <summary>The surface, by « surface nets » over a grid: one point per crossed cell, slid onto the letter.</summary>
    private static void Build()
    {
        const int nx = 72, ny = 78, nz = 30; const double step = 0.0355;
        double[] f = new double[(nx + 1) * (ny + 1) * (nz + 1)]; int[] id = new int[nx * ny * nz];
        Func<int, int, int, int> at = delegate(int x, int y, int z) { return x + (nx + 1) * (y + (ny + 1) * z); };
        Func<int, int, int, int> cell = delegate(int x, int y, int z) { return x + nx * (y + ny * z); };
        for (int z = 0; z <= nz; z++) for (int y = 0; y <= ny; y++) for (int x = 0; x <= nx; x++) f[at(x, y, z)] = Letter((x - nx / 2.0) * step, (y - ny / 2.0) * step, (z - nz / 2.0) * step);
        rest = new Point3DCollection(); normals = new Vector3DCollection(); paint = new PointCollection(); faces = new Int32Collection();
        for (int z = 0; z < nz; z++) for (int y = 0; y < ny; y++) for (int x = 0; x < nx; x++)
        {
            int inside = 0; for (int k = 0; k < 8; k++) if (f[at(x + (k & 1), y + ((k >> 1) & 1), z + (k >> 2))] < 0) inside++;
            if (inside == 0 || inside == 8) { id[cell(x, y, z)] = -1; continue; }
            double px = (x + 0.5 - nx / 2.0) * step, py = (y + 0.5 - ny / 2.0) * step, pz = (z + 0.5 - nz / 2.0) * step; Vector3D n = new Vector3D();
            for (int again = 0; again < 4; again++)
            {
                const double e = 0.004;
                n = new Vector3D(Letter(px + e, py, pz) - Letter(px - e, py, pz), Letter(px, py + e, pz) - Letter(px, py - e, pz), Letter(px, py, pz + e) - Letter(px, py, pz - e)); n.Normalize();
                double off = Letter(px, py, pz); px -= n.X * off; py -= n.Y * off; pz -= n.Z * off;
            }
            id[cell(x, y, z)] = rest.Count; rest.Add(new Point3D(px, py, pz)); normals.Add(n);
            paint.Add(new Point(Math.Max(0.01, Math.Min(0.99, n.Z * 0.5 + 0.5)), Math.Max(0.01, Math.Min(0.99, 0.5 - py / 2.5))));
        }
        for (int z = 1; z < nz; z++) for (int y = 1; y < ny; y++) for (int x = 1; x < nx; x++)
        {
            bool here = f[at(x, y, z)] < 0;
            if (here != (f[at(x + 1, y, z)] < 0)) Quad(id[cell(x, y - 1, z - 1)], id[cell(x, y, z - 1)], id[cell(x, y, z)], id[cell(x, y - 1, z)], here);
            if (here != (f[at(x, y + 1, z)] < 0)) Quad(id[cell(x - 1, y, z - 1)], id[cell(x - 1, y, z)], id[cell(x, y, z)], id[cell(x, y, z - 1)], here);
            if (here != (f[at(x, y, z + 1)] < 0)) Quad(id[cell(x - 1, y - 1, z)], id[cell(x, y - 1, z)], id[cell(x, y, z)], id[cell(x - 1, y, z)], here);
        }
        rest.Freeze(); normals.Freeze(); paint.Freeze(); faces.Freeze();
    }
    private static void Quad(int a, int b, int c, int d, bool outward)
    {
        int[] order = outward ? new[] { a, b, c, a, c, d } : new[] { a, c, b, a, d, c };
        foreach (int i in order) faces.Add(i);
    }

    /// <summary>Jelly lets light through where it is thin: bright on its sides, deep in its middle. Across: how much it faces us; down: height.</summary>
    private static BitmapSource Skin()
    {
        const int w = 128, h = 128; byte[] o = new byte[w * h * 4];
        for (int y = 0; y < h; y++) for (int x = 0; x < w; x++)
        {
            double face = Math.Max(0, (x / (w - 1.0)) * 2 - 1), down = y / (h - 1.0), edge = Math.Pow(1 - face, 1.5);
            double r = 104 - 36 * down + 96 * edge, g = 44 - 26 * down + 104 * edge, b = 214 - 60 * down + 60 * edge; int i = (y * w + x) * 4;
            o[i] = (byte)Math.Min(255, b); o[i + 1] = (byte)Math.Min(255, g); o[i + 2] = (byte)Math.Min(255, r); o[i + 3] = 255;
        }
        BitmapSource s = BitmapSource.Create(w, h, 96, 96, PixelFormats.Bgra32, null, o, w * 4); s.Freeze(); return s;
    }
}

/// <summary>Liquid glass: see-through sheets with a lit upper edge and a rim that follows the pointer, over slow lights.</summary>
public static class NebulaGlass
{
    private static Brush fill, rim, sheet;
    private static GradientStop At(byte a, byte r, byte g, byte b, double where) { return new GradientStop(Color.FromArgb(a, r, g, b), where); }

    /// <summary>The body: the light falls in at the top, over the same depth whatever the height.</summary>
    public static Brush Fill()
    {
        if (fill != null) return fill;
        LinearGradientBrush b = new LinearGradientBrush(); b.MappingMode = BrushMappingMode.Absolute; b.StartPoint = new Point(0, 0); b.EndPoint = new Point(36, 150);
        b.GradientStops.Add(At(74, 255, 255, 255, 0)); b.GradientStops.Add(At(44, 226, 208, 255, 0.16)); b.GradientStops.Add(At(27, 200, 172, 255, 0.55)); b.GradientStops.Add(At(20, 190, 160, 255, 1));
        b.Freeze(); return fill = b;
    }
    /// <summary>The same for a sheet that lies on the picture: dense enough to read on.</summary>
    public static Brush Sheet()
    {
        if (sheet != null) return sheet;
        LinearGradientBrush b = new LinearGradientBrush(); b.StartPoint = new Point(0, 0); b.EndPoint = new Point(0.15, 1);
        b.GradientStops.Add(At(232, 98, 62, 176, 0)); b.GradientStops.Add(At(226, 62, 34, 128, 0.35)); b.GradientStops.Add(At(232, 47, 23, 104, 1));
        b.Freeze(); return sheet = b;
    }
    /// <summary>The cut edge: bright where the light comes in and where it leaves.</summary>
    public static Brush Rim()
    {
        if (rim != null) return rim;
        LinearGradientBrush b = new LinearGradientBrush(); b.StartPoint = new Point(0, 0); b.EndPoint = new Point(1, 1);
        b.GradientStops.Add(At(205, 255, 255, 255, 0)); b.GradientStops.Add(At(78, 214, 190, 255, 0.22)); b.GradientStops.Add(At(38, 190, 160, 255, 0.6)); b.GradientStops.Add(At(140, 240, 226, 255, 1));
        b.Freeze(); return rim = b;
    }
    /// <summary>The sheet's edge lights up where the pointer is.</summary>
    public static void Follow(Border sheet)
    {
        sheet.MouseEnter += delegate(object o, MouseEventArgs e)
        {
            RadialGradientBrush glint = new RadialGradientBrush(); glint.MappingMode = BrushMappingMode.Absolute; glint.RadiusX = 420; glint.RadiusY = 260;
            glint.GradientStops.Add(At(255, 255, 255, 255, 0)); glint.GradientStops.Add(At(170, 226, 206, 255, 0.35)); glint.GradientStops.Add(At(62, 200, 172, 255, 1));
            glint.Center = glint.GradientOrigin = e.GetPosition(sheet); sheet.BorderBrush = glint;
        };
        sheet.MouseMove += delegate(object o, MouseEventArgs e) { RadialGradientBrush glint = sheet.BorderBrush as RadialGradientBrush; if (glint != null && !glint.IsFrozen) glint.Center = glint.GradientOrigin = e.GetPosition(sheet); };
        sheet.MouseLeave += delegate { sheet.BorderBrush = Rim(); };
    }
    /// <summary>What shines through: soft lights and two slow swells at the foot of the window.</summary>
    public static void Lights(Canvas host)
    {
        host.Children.Clear(); host.Opacity = 1; host.Visibility = Visibility.Visible;
        double[][] all = {
            new double[] { 900, 760, -260, -240, 150, 90, 15, 150, 150, 92, 255 },
            new double[] { 820, 720, 760, 120, -190, 120, 19, 120, 214, 84, 232 },
            new double[] { 900, 700, 240, 470, 170, -130, 23, 135, 82, 84, 246 },
            new double[] { 620, 560, 1240, 380, -240, -150, 17, 105, 128, 112, 255 } };
        for (int i = 0; i < all.Length; i++)
        {
            double[] v = all[i]; Color c = Color.FromRgb((byte)v[8], (byte)v[9], (byte)v[10]);
            RadialGradientBrush soft = new RadialGradientBrush();
            soft.GradientStops.Add(At((byte)v[7], c.R, c.G, c.B, 0)); soft.GradientStops.Add(At((byte)(v[7] * 0.42), c.R, c.G, c.B, 0.5)); soft.GradientStops.Add(At(0, c.R, c.G, c.B, 1)); soft.Freeze();
            Ellipse light = new Ellipse(); light.Width = v[0]; light.Height = v[1]; light.Fill = soft; Canvas.SetLeft(light, v[2]); Canvas.SetTop(light, v[3]);
            TranslateTransform drift = new TranslateTransform(); light.RenderTransform = drift; host.Children.Add(light);
            NebulaMotion.Loop("verre-x" + i, drift, TranslateTransform.XProperty, 0, v[4], v[6], true); NebulaMotion.Loop("verre-y" + i, drift, TranslateTransform.YProperty, 0, v[5], v[6] * 0.77, true);
        }
        for (int i = 0; i < 2; i++)
        {
            double period = i == 0 ? 1100 : 760;
            Path swell = new Path(); swell.Data = NebulaVisuals.Wave(4200 + period, 300, 40, i == 0 ? 26 : 18, period, i * 1.9);
            swell.Fill = i == 0 ? NebulaVisuals.Down(Color.FromArgb(58,176,130,255), Color.FromArgb(10,120,70,220)) : NebulaVisuals.Down(Color.FromArgb(70,142,84,246), Color.FromArgb(16,84,36,180));
            Canvas.SetBottom(swell, i == 0 ? -30 : -90); TranslateTransform flow = new TranslateTransform(); swell.RenderTransform = flow; host.Children.Add(swell);
            NebulaMotion.Loop("houle" + i, flow, TranslateTransform.XProperty, 0, -period, i == 0 ? 26 : 17, false);
        }
    }
    /// <summary>A page comes up like something let go under water.</summary>
    public static void Arrive(FrameworkElement page)
    {
        if (!NebulaMotion.Enabled) return;
        TranslateTransform rise = new TranslateTransform(); page.RenderTransform = rise;
        QuinticEase soft = new QuinticEase(); soft.EasingMode = EasingMode.EaseOut;
        DoubleAnimation up = new DoubleAnimation(22, 0, new Duration(TimeSpan.FromMilliseconds(420))); up.EasingFunction = soft;
        DoubleAnimation show = new DoubleAnimation(0, 1, new Duration(TimeSpan.FromMilliseconds(260))); show.FillBehavior = FillBehavior.Stop;
        rise.BeginAnimation(TranslateTransform.YProperty, up); page.BeginAnimation(UIElement.OpacityProperty, show);
    }
}

public static class NebulaVisuals
{
    /// <summary>A liquid surface: filled from its crest down to the height given. It repeats every « period ».</summary>
    public static Geometry Wave(double width, double height, double crest, double swell, double period, double phase)
    {
        StreamGeometry shape = new StreamGeometry();
        using (StreamGeometryContext draw = shape.Open())
        {
            draw.BeginFigure(new Point(0, height), true, true);
            for (double x = 0; x <= width; x += 6)
            {
                double t = 2 * Math.PI * x / period + phase;
                draw.LineTo(new Point(x, crest + swell * (0.75 * Math.Sin(t) + 0.25 * Math.Sin(2 * t + 1.1))), false, true);
            }
            draw.LineTo(new Point(width, height), false, false);
        }
        shape.Freeze();
        return shape;
    }

    public static LinearGradientBrush Down(Color top, Color bottom)
    {
        LinearGradientBrush b = new LinearGradientBrush(top, bottom, new Point(0, 0), new Point(0, 1));
        b.Freeze();
        return b;
    }

    /// <summary>Violet liquid with a wave on it; it repeats along X, so moving its RelativeTransform by one makes it flow.</summary>
    public static DrawingBrush LiquidBrush()
    {
        DrawingGroup d = new DrawingGroup(); Rect all = new Rect(0, 0, 250, 62);
        d.Children.Add(new GeometryDrawing(Down(Color.FromRgb(202,168,255), Color.FromRgb(139,83,236)), null, new RectangleGeometry(all)));
        d.Children.Add(new GeometryDrawing(Down(Color.FromArgb(170,113,55,222), Color.FromArgb(200,89,34,196)), null, Wave(252, 62, 24, 6, 250, 0)));
        d.Children.Add(new GeometryDrawing(Down(Color.FromArgb(215,93,37,204), Color.FromArgb(255,69,22,164)), null, Wave(252, 62, 36, 5, 125, 1.7)));
        d.ClipGeometry = new RectangleGeometry(all); d.Freeze();
        DrawingBrush b = new DrawingBrush(d); b.Viewbox = all; b.ViewboxUnits = BrushMappingMode.Absolute; b.Stretch = Stretch.Fill; b.TileMode = TileMode.Tile;
        b.RelativeTransform = new TranslateTransform();
        return b;
    }

    /// <summary>The page behind everything: green, lit from the upper left.</summary>
    public static Brush Backdrop()
    {
        LinearGradientBrush b = new LinearGradientBrush();
        b.StartPoint = new Point(0, 0); b.EndPoint = new Point(0.75, 1);
        b.GradientStops.Add(new GradientStop(Color.FromRgb(63,33,127), 0));
        b.GradientStops.Add(new GradientStop(Color.FromRgb(40,19,88), 0.5));
        b.GradientStops.Add(new GradientStop(Color.FromRgb(27,13,63), 1));
        b.Freeze();
        return b;
    }

    public static BitmapSource Load(string path, int width)
    {
        if (!System.IO.File.Exists(path)) return null;
        BitmapImage image = new BitmapImage();
        image.BeginInit(); image.CacheOption = BitmapCacheOption.OnLoad; if (width > 0) image.DecodePixelWidth = width;
        image.UriSource = new Uri(path, UriKind.Absolute); image.EndInit(); image.Freeze();
        return image;
    }
}

/// <summary>A new player's first question: the language. Asked before anything else is shown, and only once.</summary>
public static class NebulaLanguage
{
    private static readonly string[][] All = { new string[] { "en", "English" }, new string[] { "fr", "Fran\u00e7ais" }, new string[] { "es", "Espa\u00f1ol" }, new string[] { "ru", "\u0420\u0443\u0441\u0441\u043a\u0438\u0439" } };

    /// <summary>Only on a PC where Nebula has never run: no language kept, and no settings from this or the first launcher.</summary>
    public static bool Needed(string appRoot, string roaming)
    {
        return !System.IO.File.Exists(System.IO.Path.Combine(appRoot, "ui-language.txt"))
            && !System.IO.File.Exists(System.IO.Path.Combine(appRoot, "runtime-config.json"))
            && !System.IO.File.Exists(System.IO.Path.Combine(roaming, "app.skuza.vodka", "launcher-config.json"));
    }

    /// <summary>The PC's own language when Nebula speaks it, English otherwise.</summary>
    public static string Suggest(string code)
    {
        foreach (string[] one in All) if (one[0] == code) return code;
        return "en";
    }

    /// <summary>Shows the question and gives the answer. Closing the window or Escape keeps the suggested language.</summary>
    public static string Ask(string suggested, BitmapSource logo)
    {
        Window window = Build(suggested, logo);
        NebulaCurtain.Hold(window);
        window.ShowDialog();
        return (string)window.Tag;
    }

    public static Window Build(string suggested, BitmapSource logo)
    {
        Window window = new Window();
        window.Title = "Nebula Launcher"; window.WindowStyle = WindowStyle.None; window.ResizeMode = ResizeMode.NoResize; window.WindowStartupLocation = WindowStartupLocation.CenterScreen;
        window.Width = 620; window.Height = 470; window.Background = NebulaVisuals.Backdrop(); window.FontFamily = new FontFamily("Segoe UI Variable Display, Segoe UI"); window.Tag = suggested;
        window.MouseLeftButtonDown += delegate(object o, MouseButtonEventArgs e) { if (e.LeftButton == MouseButtonState.Pressed) try { window.DragMove(); } catch { } };
        window.KeyDown += delegate(object o, KeyEventArgs e) { if (e.Key == Key.Escape) { e.Handled = true; window.Close(); } };

        StackPanel page = new StackPanel(); page.VerticalAlignment = VerticalAlignment.Center; page.Margin = new Thickness(44, 0, 44, 0);
        if (logo != null)
        {
            Image mark = new Image(); mark.Source = logo; mark.Height = 84; mark.Margin = new Thickness(0, 0, 0, 16);
            RenderOptions.SetBitmapScalingMode(mark, BitmapScalingMode.HighQuality); page.Children.Add(mark);
        }
        page.Children.Add(Line("Choose your language", 30, Color.FromRgb(255,255,255), FontWeights.SemiBold, 6));
        page.Children.Add(Line("Choisis ta langue  \u2022  Elige tu idioma  \u2022  \u0412\u044b\u0431\u0435\u0440\u0438 \u044f\u0437\u044b\u043a", 14, Color.FromRgb(206,190,240), FontWeights.Normal, 26));
        System.Windows.Controls.Primitives.UniformGrid grid = new System.Windows.Controls.Primitives.UniformGrid(); grid.Columns = 2;
        foreach (string[] one in All)
        {
            string code = one[0]; bool first = code == suggested;
            Button choice = new Button(); choice.Content = one[1]; choice.Name = "Lang_" + code; choice.Height = 62; choice.Margin = new Thickness(7); choice.FontSize = 18; choice.FontWeight = FontWeights.SemiBold;
            choice.Foreground = Brushes.White; choice.Cursor = Cursors.Hand; choice.Template = Glass(first); choice.IsDefault = first; choice.FocusVisualStyle = null;
            System.Windows.Automation.AutomationProperties.SetName(choice, one[1]);
            choice.Click += delegate { window.Tag = code; window.Close(); };
            if (first) window.Loaded += delegate { choice.Focus(); };
            grid.Children.Add(choice);
        }
        page.Children.Add(grid);
        Border edge = new Border(); edge.BorderThickness = new Thickness(1); edge.BorderBrush = NebulaGlass.Rim(); edge.Child = page;
        window.Content = edge;
        return window;
    }

    private static TextBlock Line(string text, double size, Color color, FontWeight weight, double below)
    {
        TextBlock line = new TextBlock(); line.Text = text; line.FontSize = size; line.FontWeight = weight; line.Foreground = new SolidColorBrush(color);
        line.HorizontalAlignment = HorizontalAlignment.Center; line.TextAlignment = TextAlignment.Center; line.Margin = new Thickness(0, 0, 0, below);
        return line;
    }

    private static ControlTemplate Glass(bool strong)
    {
        FrameworkElementFactory body = new FrameworkElementFactory(typeof(Border), "Body");
        body.SetValue(Border.CornerRadiusProperty, new CornerRadius(20)); body.SetValue(Border.BorderThicknessProperty, new Thickness(1)); body.SetValue(Border.BorderBrushProperty, NebulaGlass.Rim());
        body.SetValue(Border.BackgroundProperty, strong ? NebulaVisuals.Down(Color.FromRgb(160,106,246), Color.FromRgb(97,39,208)) : NebulaGlass.Fill());
        FrameworkElementFactory text = new FrameworkElementFactory(typeof(ContentPresenter));
        text.SetValue(FrameworkElement.HorizontalAlignmentProperty, HorizontalAlignment.Center); text.SetValue(FrameworkElement.VerticalAlignmentProperty, VerticalAlignment.Center);
        body.AppendChild(text);
        ControlTemplate shape = new ControlTemplate(typeof(Button)); shape.VisualTree = body;
        foreach (DependencyProperty when in new DependencyProperty[] { UIElement.IsMouseOverProperty, UIElement.IsKeyboardFocusedProperty })
        {
            Trigger lit = new Trigger(); lit.Property = when; lit.Value = true; lit.Setters.Add(new Setter(Border.BorderBrushProperty, Brushes.White, "Body")); shape.Triggers.Add(lit);
        }
        return shape;
    }
}

/// <summary>The opening: a drop falls, the jelly « N » springs out of it, the name rises, then the view flies through.
/// It runs on a thread of its own, so it stays smooth while the launcher loads behind it.</summary>
/// <summary>Windows shows a new window before its first picture is drawn: an empty one, for a moment. This one stays hidden until then.</summary>
public static class NebulaCurtain
{
    [System.Runtime.InteropServices.DllImport("dwmapi.dll")] private static extern int DwmSetWindowAttribute(IntPtr window, int attribute, ref int value, int size);
    private static void Set(Window window, int value)
    {
        try { IntPtr h = new System.Windows.Interop.WindowInteropHelper(window).Handle; if (h != IntPtr.Zero) DwmSetWindowAttribute(h, 13, ref value, 4); } catch { }
    }
    public static void Hold(Window window)
    {
        window.SourceInitialized += delegate
        {
            Set(window, 1);
            // Never left hidden, whatever happens to its first picture.
            DispatcherTimer late = new DispatcherTimer(); late.Interval = TimeSpan.FromMilliseconds(1500);
            late.Tick += delegate { late.Stop(); Set(window, 0); }; late.Start();
        };
        window.ContentRendered += delegate { Set(window, 0); };
    }
}

public static class NebulaIntro
{
    private static Thread thread;
    private static Window window;
    private static volatile bool skipped, leaving;
    private static readonly ManualResetEvent left = new ManualResetEvent(false);
    private static DateTime shownAt;
    private static readonly ManualResetEvent ready = new ManualResetEvent(false);
    private const double Shortest = 2.5;

    public static bool Active { get { return thread != null; } }

    public static void Start(string skipText, string waitText)
    {
        if (thread != null) return;
        thread = new Thread(delegate()
        {
            try
            {
                Scene scene = new Scene(skipText, waitText);
                Rect area = SystemParameters.WorkArea;
                window = new Window();
                window.Title = "Nebula Launcher"; window.WindowStyle = WindowStyle.None; window.ResizeMode = ResizeMode.NoResize;
                window.WindowStartupLocation = WindowStartupLocation.CenterScreen;
                window.Width = Math.Min(1320.0, area.Width); window.Height = Math.Min(860.0, area.Height);
                window.Background = NebulaVisuals.Backdrop(); window.Content = scene.Root; window.Tag = scene;
                NebulaCurtain.Hold(window);
                scene.Skip.Click += delegate { Skip(); };
                window.KeyDown += delegate(object o, KeyEventArgs e) { if (e.Key == Key.Escape || e.Key == Key.Space || e.Key == Key.Enter) { e.Handled = true; Skip(); } };
                window.ContentRendered += delegate { shownAt = DateTime.UtcNow; scene.Play(); ready.Set(); };
                window.Closed += delegate { ready.Set(); Dispatcher.CurrentDispatcher.BeginInvokeShutdown(DispatcherPriority.Background); };
                window.Show();
                Dispatcher.Run();
            }
            catch { }
            finally { ready.Set(); }
        });
        thread.SetApartmentState(ApartmentState.STA);
        thread.IsBackground = true;
        thread.Start();
    }

    /// <summary>Skipped: the way out plays at once, also when the launcher still loads; its page then waits with a word.</summary>
    private static void Skip()
    {
        if (skipped) return;
        skipped = true; Depart(true);
    }
    /// <summary>On the opening's own thread. The way out plays once.</summary>
    private static void Depart(bool early)
    {
        if (leaving) return;
        leaving = true; Scene scene = (Scene)window.Tag; scene.Skip.Visibility = Visibility.Collapsed;
        scene.Leave(delegate { if (early) scene.Wait(); left.Set(); });
    }

    /// <summary>The launcher is ready: lets the opening end, flies through the letter and leaves a plain green window.</summary>
    public static void Finish()
    {
        if (thread == null) return;
        try
        {
            if (!ready.WaitOne(1500) || window == null) return;
            while (!skipped && (DateTime.UtcNow - shownAt).TotalSeconds < Shortest) Thread.Sleep(15);
            if (!thread.IsAlive) return;
            window.Dispatcher.BeginInvoke(new Action(delegate { Depart(false); }));
            left.WaitOne(1500);
        }
        catch { }
    }

    public static void Close()
    {
        Thread mine = thread; thread = null;
        if (mine == null || !mine.IsAlive || window == null) return;
        // A moment later, so that the launcher's window is on the screen before this one goes.
        try { window.Dispatcher.BeginInvoke(new Action(delegate { DispatcherTimer end = new DispatcherTimer(); end.Interval = TimeSpan.FromMilliseconds(120); end.Tick += delegate { end.Stop(); window.Close(); }; end.Start(); })); } catch { }
    }

    /// <summary>The picture itself; public so that it can be drawn without a window.</summary>
    public sealed class Scene
    {
        public readonly Grid Root = new Grid();
        private readonly Canvas stage = new Canvas();
        private readonly NebulaGel gel;
        public readonly Button Skip = new Button();
        private readonly Storyboard story = new Storyboard();
        private readonly Storyboard exit = new Storyboard();
        private readonly Grid streaks = new Grid();
        private readonly Border veil = new Border();
        private readonly StackPanel waiting = new StackPanel();
        private const double W = 1320, H = 860, CX = 660, CY = 385;

        public Scene(string skipText, string waitText)
        {
            NameScope.SetNameScope(Root, new NameScope());
            Root.ClipToBounds = true;
            Root.Background = NebulaVisuals.Backdrop();
            Viewbox fit = new Viewbox(); fit.Stretch = Stretch.UniformToFill;
            stage.Width = W; stage.Height = H; stage.ClipToBounds = true; fit.Child = stage;
            Root.Children.Add(fit);

            Ellipse halo = new Ellipse(); halo.Width = 1100; halo.Height = 1100;
            RadialGradientBrush light = new RadialGradientBrush(Color.FromArgb(150,147,85,255), Color.FromArgb(0,147,85,255)); light.Freeze();
            halo.Fill = light; Put(halo, CX - 550, CY - 550);
            ScaleTransform haloSize = Grow(halo); Name("Halo", haloSize);
            Move(story, "Halo", ScaleTransform.ScaleXProperty, 0.1, 1, 0.42, 1.1, Out(new CubicEase())); Move(story, "Halo", ScaleTransform.ScaleYProperty, 0.1, 1, 0.42, 1.1, Out(new CubicEase()));

            // The drop.
            Path drop = new Path(); drop.Data = Geometry.Parse("M 17,0 C 21,18 34,30 34,45 A 17,17 0 1 1 0,45 C 0,30 13,18 17,0 Z");
            drop.Fill = NebulaVisuals.Down(Color.FromRgb(225,204,255), Color.FromRgb(97,39,208));
            Put(drop, CX - 17, -80); TranslateTransform fall = new TranslateTransform(); drop.RenderTransform = fall; Name("Fall", fall); Name("Drop", drop);
            QuadraticEase heavy = new QuadraticEase(); heavy.EasingMode = EasingMode.EaseIn;
            Move(story, "Fall", TranslateTransform.YProperty, 0, CY + 40, 0, 0.42, heavy);
            Move(story, "Drop", UIElement.OpacityProperty, 1, 0, 0.42, 0.02, null);

            // Its splash.
            for (int i = 0; i < 3; i++)
            {
                Ellipse ripple = new Ellipse(); ripple.Width = 640; ripple.Height = 640; ripple.StrokeThickness = 5 - i; ripple.Opacity = 0;
                ripple.Stroke = new SolidColorBrush(Color.FromRgb(194,158,255)); Put(ripple, CX - 320, CY - 320);
                Name("RippleSize" + i, Grow(ripple)); Name("Ripple" + i, ripple);
                double at = 0.42 + i * 0.12;
                Move(story, "RippleSize" + i, ScaleTransform.ScaleXProperty, 0.02, 1.5, at, 0.95, Out(new CubicEase())); Move(story, "RippleSize" + i, ScaleTransform.ScaleYProperty, 0.02, 1.5, at, 0.95, Out(new CubicEase()));
                Move(story, "Ripple" + i, UIElement.OpacityProperty, 0.9, 0, at, 0.95, null);
            }
            for (int i = 0; i < 14; i++)
            {
                double turn = Math.PI * 2 * i / 14 + 0.2, far = 230 + 90 * ((i * 37) % 10) / 10.0, big = 9 + (i * 13) % 14;
                Ellipse bead = new Ellipse(); bead.Width = big; bead.Height = big; bead.Opacity = 0;
                bead.Fill = NebulaVisuals.Down(Color.FromRgb(233,217,255), Color.FromRgb(95,40,200)); Put(bead, CX - big / 2, CY - big / 2);
                TranslateTransform fly = new TranslateTransform(); bead.RenderTransform = fly; Name("Fly" + i, fly); Name("Bead" + i, bead);
                Move(story, "Fly" + i, TranslateTransform.XProperty, 0, Math.Cos(turn) * far, 0.42, 0.8, Out(new CubicEase()));
                Move(story, "Fly" + i, TranslateTransform.YProperty, 0, Math.Sin(turn) * far + 60, 0.42, 0.8, Out(new QuadraticEase()));
                Move(story, "Bead" + i, UIElement.OpacityProperty, 1, 0, 0.42, 0.8, heavy);
            }

            // The letter, over the whole window so that flying through it is never cut.
            gel = new NebulaGel(9.6); gel.View.Width = W; gel.View.Height = H; Put(gel, 0, 0); gel.Place.OffsetY = 0.26; gel.Size = 0.001; haloSize.ScaleX = haloSize.ScaleY = 0;
            Name("Gel", gel); Name("Turn", gel.Turn); Name("Camera", gel.Camera); Name("Place", gel.Place);
            BackEase plop = new BackEase(); plop.Amplitude = 0.55; Move(story, "Gel", NebulaGel.SizeProperty, 0.05, 1, 0.42, 0.5, Out(plop));
            Move(story, "Turn", AxisAngleRotation3D.AngleProperty, 70, -16, 0.42, 1.1, Out(new CubicEase()));
            Shake("Gel", NebulaGel.SquashProperty, new double[] { 0.55, -0.22, 0.24, -0.13, 0.12, -0.07, 0.05, -0.02, 0 }, 0.42, 0.17);
            Shake("Gel", NebulaGel.SwayProperty, new double[] { 0, 0.42, -0.36, 0.28, -0.21, 0.15, -0.10, 0.06, -0.03, 0 }, 0.5, 0.21);

            // The name, letter by letter.
            StackPanel word = new StackPanel(); word.Orientation = Orientation.Horizontal;
            for (int i = 0; i < 6; i++)
            {
                TextBlock letter = new TextBlock(); letter.Text = "NEBULA".Substring(i, 1); letter.FontSize = 78; letter.FontWeight = FontWeights.Bold;
                letter.FontFamily = new FontFamily("Segoe UI Variable Display, Segoe UI"); letter.Margin = new Thickness(11, -8, 11, 0);
                letter.Foreground = NebulaVisuals.Down(Colors.White, Color.FromRgb(172,130,246));
                TranslateTransform rise = new TranslateTransform(0, 110); letter.RenderTransform = rise; Name("Letter" + i, rise);
                Border box = new Border(); box.ClipToBounds = true; box.Child = letter; word.Children.Add(box);
                BackEase settle = new BackEase(); settle.Amplitude = 0.35;
                Move(story, "Letter" + i, TranslateTransform.YProperty, 110, 0, 1.0 + i * 0.075, 0.55, Out(settle));
            }
            Grid line = new Grid(); line.Width = W; word.HorizontalAlignment = HorizontalAlignment.Center; line.Children.Add(word); Put(line, 0, 648); Name("Word", line);

            // The liquid that fills while the launcher loads.
            for (int i = 0; i < 2; i++)
            {
                double period = i == 0 ? 660 : 440;
                Path sea = new Path(); sea.Data = NebulaVisuals.Wave(W + period, 260, 30, i == 0 ? 15 : 11, period, i * 2.1);
                sea.Fill = i == 0 ? NebulaVisuals.Down(Color.FromArgb(120,154,98,255), Color.FromArgb(60,63,21,150)) : NebulaVisuals.Down(Color.FromArgb(215,119,60,226), Color.FromArgb(235,61,21,149));
                TranslateTransform drift = new TranslateTransform(0, 230); sea.RenderTransform = drift; Name("Sea" + i, drift); Put(sea, 0, H - 200 + i * 26);
                Move(story, "Sea" + i, TranslateTransform.YProperty, 230, 60, 0.5, 5.5, Out(new CubicEase()));
                DoubleAnimation flow = new DoubleAnimation(0, -period, new Duration(TimeSpan.FromSeconds(i == 0 ? 6 : 3.6))); flow.RepeatBehavior = RepeatBehavior.Forever;
                Storyboard.SetTargetName(flow, "Sea" + i); Storyboard.SetTargetProperty(flow, new PropertyPath(TranslateTransform.XProperty)); story.Children.Add(flow);
            }

            // « Skip », always there.
            Skip.Content = skipText + "   \u203A"; Skip.HorizontalAlignment = HorizontalAlignment.Right; Skip.VerticalAlignment = VerticalAlignment.Bottom; Skip.Margin = new Thickness(0, 0, 30, 28);
            Skip.Padding = new Thickness(24, 11, 22, 12); Skip.FontSize = 15; Skip.FontWeight = FontWeights.SemiBold; Skip.FontFamily = new FontFamily("Segoe UI Variable Text, Segoe UI"); Skip.Cursor = Cursors.Hand;
            Skip.Foreground = Brushes.White; Skip.Background = new SolidColorBrush(Color.FromArgb(120,28,10,73)); Skip.BorderBrush = new SolidColorBrush(Color.FromArgb(150,206,177,255)); Skip.BorderThickness = new Thickness(1);
            FrameworkElementFactory pill = new FrameworkElementFactory(typeof(Border)); pill.SetValue(Border.CornerRadiusProperty, new CornerRadius(22));
            pill.SetValue(Border.BackgroundProperty, new TemplateBindingExtension(Control.BackgroundProperty)); pill.SetValue(Border.BorderBrushProperty, new TemplateBindingExtension(Control.BorderBrushProperty)); pill.SetValue(Border.BorderThicknessProperty, new TemplateBindingExtension(Control.BorderThicknessProperty));
            FrameworkElementFactory inner = new FrameworkElementFactory(typeof(ContentPresenter)); inner.SetValue(FrameworkElement.MarginProperty, new TemplateBindingExtension(Control.PaddingProperty)); pill.AppendChild(inner);
            ControlTemplate look = new ControlTemplate(typeof(Button)); look.VisualTree = pill; Skip.Template = look;
            Skip.MouseEnter += delegate { Skip.Background = new SolidColorBrush(Color.FromArgb(230,64,25,150)); }; Skip.MouseLeave += delegate { Skip.Background = new SolidColorBrush(Color.FromArgb(120,28,10,73)); };

            // The way out: through the letter, through streaks of light, to the launcher's own green.
            streaks.Width = W; streaks.Height = H; streaks.IsHitTestVisible = false; Put(streaks, 0, 0);
            Color[] greens = { Color.FromRgb(248,131,255), Color.FromRgb(154,98,255), Color.FromRgb(95,36,214), Color.FromRgb(231,217,255), Color.FromRgb(62,23,150) };
            Random dice = new Random(6);
            for (int i = 0; i < 34; i++)
            {
                Rectangle ray = new Rectangle(); ray.Width = 5 + dice.Next(38); ray.HorizontalAlignment = HorizontalAlignment.Left; ray.Margin = new Thickness(dice.Next((int)W), 0, 0, 0);
                Color c = greens[dice.Next(greens.Length)]; LinearGradientBrush fade = new LinearGradientBrush(); fade.EndPoint = new Point(0, 1);
                fade.GradientStops.Add(new GradientStop(Color.FromArgb(0, c.R, c.G, c.B), 0)); fade.GradientStops.Add(new GradientStop(c, 0.5)); fade.GradientStops.Add(new GradientStop(Color.FromArgb(0, c.R, c.G, c.B), 1)); fade.Freeze();
                ray.Fill = fade; ray.Opacity = 0; ScaleTransform wide = Grow(ray); Name("Ray" + i, ray); Name("Wide" + i, wide);
                double at = 0.16 + dice.NextDouble() * 0.16;
                Move(exit, "Wide" + i, ScaleTransform.ScaleYProperty, 0.2, 2.2, at, 0.42, null); Move(exit, "Wide" + i, ScaleTransform.ScaleXProperty, 0.2, 2.4, at, 0.42, null);
                Move(exit, "Ray" + i, UIElement.OpacityProperty, 0, 0.85, at, 0.14, null);
                streaks.Children.Add(ray);
            }
            veil.Background = NebulaVisuals.Backdrop(); veil.Opacity = 0; veil.IsHitTestVisible = false; Root.Children.Add(Skip); Root.Children.Add(veil); Name("Veil", veil);
            // After « Skip », while the launcher still loads: a word and three beads.
            waiting.HorizontalAlignment = HorizontalAlignment.Center; waiting.VerticalAlignment = VerticalAlignment.Center; waiting.Opacity = 0; waiting.IsHitTestVisible = false;
            TextBlock said = new TextBlock(); said.Text = waitText; said.FontSize = 20; said.FontWeight = FontWeights.SemiBold; said.FontFamily = new FontFamily("Segoe UI Variable Display, Segoe UI"); said.Foreground = Brushes.White; said.HorizontalAlignment = HorizontalAlignment.Center;
            StackPanel beads = new StackPanel(); beads.Orientation = Orientation.Horizontal; beads.HorizontalAlignment = HorizontalAlignment.Center; beads.Margin = new Thickness(0, 20, 0, 0);
            for (int i = 0; i < 3; i++) { Ellipse bead = new Ellipse(); bead.Width = 13; bead.Height = 13; bead.Margin = new Thickness(6, 0, 6, 0); bead.Fill = NebulaVisuals.Down(Color.FromRgb(233,217,255), Color.FromRgb(125,72,232)); bead.RenderTransform = new TranslateTransform(); beads.Children.Add(bead); }
            waiting.Children.Add(said); waiting.Children.Add(beads); Root.Children.Add(waiting);
            QuinticEase dive = new QuinticEase(); dive.EasingMode = EasingMode.EaseIn;
            Point3DAnimation zoom = new Point3DAnimation(new Point3D(0, 0, 1.25), new Duration(TimeSpan.FromSeconds(0.55))); zoom.EasingFunction = dive;
            Storyboard.SetTargetName(zoom, "Camera"); Storyboard.SetTargetProperty(zoom, new PropertyPath(ProjectionCamera.PositionProperty)); exit.Children.Add(zoom);
            Move(exit, "Place", TranslateTransform3D.OffsetYProperty, 0.26, 0, 0, 0.4, null);
            Move(exit, "Word", UIElement.OpacityProperty, 1, 0, 0, 0.2, null);
            Move(exit, "Veil", UIElement.OpacityProperty, 0, 1, 0.42, 0.28, null);
        }

        /// <summary>Shown once the way out has played and the launcher is not there yet.</summary>
        public void Wait()
        {
            DoubleAnimation show = new DoubleAnimation(0, 1, new Duration(TimeSpan.FromSeconds(0.25))); waiting.BeginAnimation(UIElement.OpacityProperty, show);
            Panel beads = (Panel)waiting.Children[1];
            for (int i = 0; i < beads.Children.Count; i++)
            {
                DoubleAnimation hop = new DoubleAnimation(0, -12, new Duration(TimeSpan.FromSeconds(0.45))); hop.AutoReverse = true; hop.RepeatBehavior = RepeatBehavior.Forever; hop.BeginTime = TimeSpan.FromSeconds(i * 0.15);
                SineEase soft = new SineEase(); soft.EasingMode = EasingMode.EaseInOut; hop.EasingFunction = soft;
                ((TranslateTransform)beads.Children[i].RenderTransform).BeginAnimation(TranslateTransform.YProperty, hop);
            }
        }
        public void Play() { story.Begin(Root, true); }
        /// <summary>For tests: the picture as it is at that moment.</summary>
        public void Show(double seconds, double leaving)
        {
            story.Begin(Root, true); story.Pause(Root); story.SeekAlignedToLastTick(Root, TimeSpan.FromSeconds(seconds), TimeSeekOrigin.BeginTime);
            if (leaving > 0) { exit.Begin(Root, HandoffBehavior.SnapshotAndReplace, true); exit.Pause(Root); exit.SeekAlignedToLastTick(Root, TimeSpan.FromSeconds(leaving), TimeSeekOrigin.BeginTime); }
        }
        public void Leave(Action done) { exit.Completed += delegate { story.Stop(Root); done(); }; exit.Begin(Root, HandoffBehavior.SnapshotAndReplace, true); }

        /// <summary>Jelly at rest again after swinging through these values, one every « beat ».</summary>
        private void Shake(string name, DependencyProperty property, double[] through, double begin, double beat)
        {
            DoubleAnimationUsingKeyFrames shake = new DoubleAnimationUsingKeyFrames(); shake.BeginTime = TimeSpan.FromSeconds(begin);
            for (int i = 0; i < through.Length; i++) { SineEase soft = new SineEase(); soft.EasingMode = EasingMode.EaseInOut; shake.KeyFrames.Add(new EasingDoubleKeyFrame(through[i], KeyTime.FromTimeSpan(TimeSpan.FromSeconds(i * beat)), soft)); }
            Storyboard.SetTargetName(shake, name); Storyboard.SetTargetProperty(shake, new PropertyPath(property)); story.Children.Add(shake);
        }
        private static EasingFunctionBase Out(EasingFunctionBase ease) { ease.EasingMode = EasingMode.EaseOut; return ease; }
        private void Name(string name, object target) { Root.RegisterName(name, target); }
        private void Put(UIElement element, double x, double y) { Canvas.SetLeft(element, x); Canvas.SetTop(element, y); stage.Children.Add(element); }
        private static ScaleTransform Grow(FrameworkElement element) { ScaleTransform s = new ScaleTransform(1, 1); element.RenderTransformOrigin = new Point(0.5, 0.5); element.RenderTransform = s; return s; }
        private static void Move(Storyboard board, string name, DependencyProperty property, double from, double to, double begin, double seconds, IEasingFunction ease)
        {
            DoubleAnimation move = new DoubleAnimation(from, to, new Duration(TimeSpan.FromSeconds(seconds)));
            move.BeginTime = TimeSpan.FromSeconds(begin); move.EasingFunction = ease;
            Storyboard.SetTargetName(move, name); Storyboard.SetTargetProperty(move, new PropertyPath(property));
            board.Children.Add(move);
        }
    }
}
