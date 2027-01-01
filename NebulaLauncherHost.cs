using System;
using System.Diagnostics;
using System.IO;
using System.Management.Automation;
using System.Management.Automation.Host;
using System.Management.Automation.Runspaces;
using System.Reflection;
using System.Runtime.InteropServices;
using System.Security.Cryptography;
using System.Net;
using System.Text;
using System.Threading;
using System.Windows.Forms;
using System.Web.Script.Serialization;

[assembly: AssemblyTitle("Nebula Launcher")]
[assembly: AssemblyProduct("Nebula Launcher")]
[assembly: AssemblyVersion("__VERSION__.0")]
[assembly: AssemblyFileVersion("__VERSION__.0")]

internal static class NebulaLauncherHost
{
    private const string DefaultManifestUrl = "__MANIFEST_URL__";
    private const string OldManifestUrl = "https://github.com/lvblight/NebulaLauncher/releases/latest/download/NebulaUpdate.json";
    private const string ExpectedZenixPackageSha256 = "__ZENIX_PACKAGE_SHA256__";

    [STAThread]
    private static int Main()
    {
        string folder = AppDomain.CurrentDomain.BaseDirectory;
        string localRoot = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "NebulaLauncher", "runtime");
        string appRoot = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "NebulaLauncher");
        string updateDir = Path.Combine(localRoot, "update-" + Process.GetCurrentProcess().Id);
        try
        {
            // One name for the taskbar, whatever folder the program is in.
            try { SetCurrentProcessExplicitAppUserModelID("Nebula.Launcher"); } catch { }
            Directory.CreateDirectory(localRoot);
            AppendLog(appRoot, "Démarrage EXE " + Assembly.GetExecutingAssembly().GetName().Version.ToString());
            AskLanguage(appRoot);
            StartIntro(appRoot);
            ExtractEmbeddedArt(appRoot, "NebulaHeroArt", "jason-lucia-robbery.jpg");
            ExtractEmbeddedArt(appRoot, "NebulaSpaceArt", "nebula-space.jpg");
            ExtractEmbeddedArt(appRoot, "NebulaEmblem", "nebula-logo.png");
            ExtractEmbeddedZenixPackage(appRoot);

            byte[] scriptBytes;
            using (Stream resource = Assembly.GetExecutingAssembly().GetManifestResourceStream("NebulaLauncherScript"))
            {
                if (resource == null) throw new InvalidDataException("Le script intégré de Nebula est absent.");
                using (MemoryStream buffer = new MemoryStream())
                {
                    resource.CopyTo(buffer);
                    scriptBytes = buffer.ToArray();
                }
            }

            // The home page offers the update and shows its progress; this process looks for it, downloads it
            // and puts it in place once the window is closed.
            CleanUpdateFolders(localRoot);
            Directory.CreateDirectory(updateDir);
            Environment.SetEnvironmentVariable("NEBULA_UPDATE_DIR", updateDir);
            Thread updater = new Thread(delegate() { ServeUpdate(appRoot, updateDir); });
            updater.IsBackground = true;
            updater.Start();
            // The interface runs in this very process, on this thread: its window is NebulaLauncher.exe's own, with
            // Nebula's icon in the taskbar, and no other program is started for it.
            {
                string scriptText;
                using (StreamReader reader = new StreamReader(new MemoryStream(scriptBytes), Encoding.UTF8, true)) scriptText = reader.ReadToEnd();
                NebulaHost host = new NebulaHost();
                int exitCode;
                try { exitCode = RunInterface(host, scriptText, appRoot); } finally { NebulaIntro.Close(); }
                if (File.Exists(Path.Combine(updateDir, "restart")) && stagedUpdate != null)
                {
                    AppendLog(appRoot, "Mise à jour téléchargée; application après fermeture du processus.");
                    ApplyUpdate(appRoot, stagedUpdate);
                    return 0;
                }
                if (exitCode != 0)
                    MessageBox.Show((InFrench(appRoot) ? "Nebula s’est arrêté avant d’afficher son interface (code " + exitCode + ").\nJournal : " : "Nebula stopped before showing its window (code " + exitCode + ").\nLog: ") + Path.Combine(appRoot, "startup-errors.log"), "Nebula Launcher", MessageBoxButtons.OK, MessageBoxIcon.Error);
                return exitCode;
            }
        }
        catch (Exception ex)
        {
            NebulaIntro.Close();
            AppendLog(appRoot, "Erreur de l’hôte : " + ex.ToString());
            MessageBox.Show((InFrench(appRoot) ? "Impossible de démarrer Nebula : " : "Nebula could not start: ") + ex.Message, "Nebula Launcher", MessageBoxButtons.OK, MessageBoxIcon.Error);
            return 1;
        }
        finally
        {
            try { if (Directory.Exists(updateDir)) Directory.Delete(updateDir, true); } catch { }
        }
    }

    /// <summary>A new player picks a language before the opening, which then already speaks it. Nobody else is asked.</summary>
    private static void AskLanguage(string appRoot)
    {
        try
        {
            if (!NebulaLanguage.Needed(appRoot, Environment.GetFolderPath(Environment.SpecialFolder.ApplicationData))) return;
            System.Windows.Media.Imaging.BitmapSource logo = null;
            using (Stream mark = Assembly.GetExecutingAssembly().GetManifestResourceStream("NebulaEmblem"))
                if (mark != null) logo = System.Windows.Media.Imaging.BitmapFrame.Create(mark, System.Windows.Media.Imaging.BitmapCreateOptions.None, System.Windows.Media.Imaging.BitmapCacheOption.OnLoad);
            string said = NebulaLanguage.Ask(NebulaLanguage.Suggest(System.Globalization.CultureInfo.CurrentUICulture.TwoLetterISOLanguageName), logo);
            File.WriteAllText(Path.Combine(appRoot, "ui-language.txt"), said, new UTF8Encoding(false));
            AppendLog(appRoot, "Langue choisie : " + said);
        }
        catch (Exception ex) { AppendLog(appRoot, "Choix de la langue ignoré : " + ex.Message); }
    }

    private static bool InFrench(string appRoot)
    {
        try { string language = Path.Combine(appRoot, "ui-language.txt"); return !File.Exists(language) || File.ReadAllText(language).Trim() == "fr"; } catch { return true; }
    }

    /// <summary>The opening, unless the player turned it off, Windows' animations are off or the PC draws without its card.</summary>
    private static void StartIntro(string appRoot)
    {
        try
        {
            string choice = Path.Combine(appRoot, "ui-intro.txt");
            if (File.Exists(choice) && File.ReadAllText(choice).Trim() == "off") return;
            if (Environment.GetEnvironmentVariable("NEBULA_LIGHT_UI") == "1" || !System.Windows.SystemParameters.ClientAreaAnimation || (System.Windows.Media.RenderCapability.Tier >> 16) < 2) return;
            string language = Path.Combine(appRoot, "ui-language.txt"), said = File.Exists(language) ? File.ReadAllText(language).Trim() : "fr";
            NebulaIntro.Start(said == "en" ? "Skip" : said == "es" ? "Saltar" : said == "ru" ? "\u041f\u0440\u043e\u043f\u0443\u0441\u0442\u0438\u0442\u044c" : "Passer",
                said == "en" ? "Nebula is opening" : said == "es" ? "Nebula se abre" : said == "ru" ? "Nebula \u043e\u0442\u043a\u0440\u044b\u0432\u0430\u0435\u0442\u0441\u044f" : "Nebula s\u2019ouvre");
        }
        catch (Exception ex) { AppendLog(appRoot, "Animation de démarrage ignorée : " + ex.Message); }
    }

    [DllImport("shell32.dll", CharSet = CharSet.Unicode, PreserveSig = false)]
    private static extern void SetCurrentProcessExplicitAppUserModelID(string id);

    private static int RunInterface(NebulaHost host, string scriptText, string appRoot)
    {
        InitialSessionState state = InitialSessionState.CreateDefault();
        state.ExecutionPolicy = Microsoft.PowerShell.ExecutionPolicy.Bypass;
        using (Runspace runspace = RunspaceFactory.CreateRunspace(host, state))
        {
            runspace.ApartmentState = ApartmentState.STA;
            runspace.ThreadOptions = PSThreadOptions.UseCurrentThread;
            runspace.Open();
            Runspace.DefaultRunspace = runspace;
            using (PowerShell shell = PowerShell.Create())
            {
                shell.Runspace = runspace;
                shell.AddScript(scriptText, false);
                int code = 0;
                try { shell.Invoke(); code = host.ExitCode; }
                catch (Exception ex)
                {
                    AppendLog(appRoot, "Interface arrêtée : " + ex.ToString());
                    code = 1;
                }
                StringBuilder errors = new StringBuilder();
                foreach (ErrorRecord error in shell.Streams.Error) errors.AppendLine(error.ToString() + " " + error.InvocationInfo.PositionMessage);
                AppendLog(appRoot, "Interface fermée; code=" + code + (errors.Length > 0 ? Environment.NewLine + errors.ToString() : ""));
                return code;
            }
        }
    }

    private static void AppendLog(string appRoot, string message)
    {
        try
        {
            Directory.CreateDirectory(appRoot);
            File.AppendAllText(Path.Combine(appRoot, "startup-errors.log"), DateTime.Now.ToString("yyyy-MM-dd HH:mm:ss") + Environment.NewLine + message + Environment.NewLine + Environment.NewLine, new UTF8Encoding(false));
        }
        catch { }
    }

    private static void ExtractEmbeddedArt(string appRoot, string resourceName, string fileName)
    {
        using (Stream resource = Assembly.GetExecutingAssembly().GetManifestResourceStream(resourceName))
        {
            if (resource == null) return;
            using (MemoryStream buffer = new MemoryStream())
            {
                resource.CopyTo(buffer);
                byte[] art = buffer.ToArray();
                string assetDir = Path.Combine(appRoot, "assets");
                string assetPath = Path.Combine(assetDir, fileName);
                bool write = !File.Exists(assetPath);
                if (!write)
                {
                    byte[] current = File.ReadAllBytes(assetPath);
                    write = current.Length != art.Length;
                    if (!write)
                    {
                        for (int i = 0; i < art.Length; i++)
                        {
                            if (art[i] != current[i]) { write = true; break; }
                        }
                    }
                }
                if (write)
                {
                    Directory.CreateDirectory(assetDir);
                    File.WriteAllBytes(assetPath, art);
                }
            }
        }
    }

    private static void ExtractEmbeddedZenixPackage(string appRoot)
    {
        try
        {
            using (Stream resource = Assembly.GetExecutingAssembly().GetManifestResourceStream("NebulaZenixPackage"))
            {
                if (resource == null) return;
                using (MemoryStream buffer = new MemoryStream())
                {
                    resource.CopyTo(buffer);
                    byte[] package = buffer.ToArray();
                    string actualHash;
                    using (SHA256 sha = SHA256.Create())
                        actualHash = BitConverter.ToString(sha.ComputeHash(package)).Replace("-", "").ToLowerInvariant();
                    if (package.Length < 4096 || !String.Equals(actualHash, ExpectedZenixPackageSha256, StringComparison.OrdinalIgnoreCase))
                        throw new InvalidDataException("Le contrôle SHA-256 du paquet Zenix intégré a échoué.");

                    string assetDir = Path.Combine(appRoot, "mods");
                    string assetPath = Path.Combine(assetDir, "ZenixPackage.zip");
                    string hashPath = Path.Combine(assetDir, "ZenixPackage.sha256");
                    bool write = !File.Exists(assetPath);
                    if (!write)
                    {
                        using (FileStream current = File.OpenRead(assetPath))
                        using (SHA256 sha = SHA256.Create())
                        {
                            string currentHash = BitConverter.ToString(sha.ComputeHash(current)).Replace("-", "");
                            write = !String.Equals(currentHash, actualHash, StringComparison.OrdinalIgnoreCase);
                        }
                    }
                    if (write)
                    {
                        Directory.CreateDirectory(assetDir);
                        string staged = assetPath + ".new";
                        File.WriteAllBytes(staged, package);
                        if (File.Exists(assetPath)) File.Replace(staged, assetPath, null);
                        else File.Move(staged, assetPath);
                    }
                    File.WriteAllText(hashPath, actualHash + Environment.NewLine, new UTF8Encoding(false));
                }
            }
        }
        catch (Exception ex)
        {
            AppendLog(appRoot, "Extraction locale du paquet Zenix ignorée : " + ex.Message);
        }
    }
    /// <summary>The checked download, once it is whole; the window has closed before it is put in place.</summary>
    private static volatile string stagedUpdate;

    private sealed class UpdateOffer { public string Version; public string ExeUrl; public string Sha256; }

    /// <summary>What an interrupted run left: only folders of ours whose process is gone.</summary>
    private static void CleanUpdateFolders(string localRoot)
    {
        try
        {
            foreach (string old in Directory.GetDirectories(localRoot, "update-*"))
            {
                int id;
                if (!Int32.TryParse(Path.GetFileName(old).Substring(7), out id)) continue;
                try { using (Process.GetProcessById(id)) { } }
                catch (ArgumentException) { try { Directory.Delete(old, true); } catch { } }
            }
        }
        catch { }
    }

    /// <summary>
    /// Beside the window: writes offer.txt (the version) when a newer one is published, waits for the page's
    /// "yes" file, then says in status.txt how far the download is (0 to 100), "ready" or "error".
    /// </summary>
    private static void ServeUpdate(string appRoot, string updateDir)
    {
        try
        {
            UpdateOffer offer = FindUpdate(appRoot);
            if (offer == null) return;
            WriteWhole(updateDir, "offer.txt", offer.Version);
            string yes = Path.Combine(updateDir, "yes");
            while (true)
            {
                while (!File.Exists(yes)) { if (!Directory.Exists(updateDir)) return; Thread.Sleep(200); }
                File.Delete(yes);
                string staged = Process.GetCurrentProcess().MainModule.FileName + ".download";
                try
                {
                    WriteWhole(updateDir, "status.txt", "0");
                    int said = 0;
                    DownloadHttpsFile(offer.ExeUrl, staged, delegate(int percent)
                    {
                        if (percent <= said) return;
                        said = percent; WriteWhole(updateDir, "status.txt", percent.ToString());
                    });
                    string actualHash;
                    using (SHA256 sha = SHA256.Create())
                    using (FileStream stream = File.OpenRead(staged))
                        actualHash = BitConverter.ToString(sha.ComputeHash(stream)).Replace("-", "");
                    if (!String.Equals(offer.Sha256, actualHash, StringComparison.OrdinalIgnoreCase))
                        throw new InvalidDataException("Le contrôle SHA-256 de la mise à jour a échoué.");
                    stagedUpdate = staged;
                    WriteWhole(updateDir, "status.txt", "ready");
                    return;
                }
                catch (Exception ex)
                {
                    AppendLog(appRoot, "Mise à jour non installée : " + ex.Message);
                    try { File.Delete(staged); } catch { }
                    WriteWhole(updateDir, "status.txt", "error");
                }
            }
        }
        catch (Exception ex) { if (Directory.Exists(updateDir)) AppendLog(appRoot, "Vérification de mise à jour ignorée : " + ex.Message); }
    }

    /// <summary>Never leaves a half-written file for the page to read.</summary>
    private static void WriteWhole(string dir, string name, string text)
    {
        string path = Path.Combine(dir, name), next = path + ".new";
        for (int attempt = 0; ; attempt++)
        {
            try
            {
                File.WriteAllText(next, text, new UTF8Encoding(false));
                if (File.Exists(path)) File.Replace(next, path, null); else File.Move(next, path);
                return;
            }
            catch (IOException) { if (attempt == 20 || !Directory.Exists(dir)) throw; Thread.Sleep(25); }
        }
    }

    private static UpdateOffer FindUpdate(string localRoot)
    {
        string feedFile = Path.Combine(localRoot, "update-feed.json");
        if (!File.Exists(feedFile))
            File.WriteAllText(feedFile, "{\"manifestUrl\":\"" + DefaultManifestUrl + "\"}" + Environment.NewLine, new UTF8Encoding(false));
        // Nebula moved to another GitHub account in 1.42.3: a feed still on the old default follows. Any other address is the user's own.
        else if (File.ReadAllText(feedFile, Encoding.UTF8).IndexOf("\"" + OldManifestUrl + "\"", StringComparison.OrdinalIgnoreCase) >= 0)
            File.WriteAllText(feedFile, "{\"manifestUrl\":\"" + DefaultManifestUrl + "\"}" + Environment.NewLine, new UTF8Encoding(false));
        JavaScriptSerializer serializer = new JavaScriptSerializer();
        var feed = serializer.DeserializeObject(File.ReadAllText(feedFile, Encoding.UTF8)) as System.Collections.Generic.Dictionary<string, object>;
        if (feed == null || !feed.ContainsKey("manifestUrl")) return null;
        string manifestUrl = Convert.ToString(feed["manifestUrl"]);
        if (String.IsNullOrWhiteSpace(manifestUrl)) manifestUrl = DefaultManifestUrl;
        if (String.IsNullOrWhiteSpace(manifestUrl) || !manifestUrl.StartsWith("https://", StringComparison.OrdinalIgnoreCase)) return null;
        ServicePointManager.SecurityProtocol |= (SecurityProtocolType)3072;
        string manifestText = ReadHttpsText(manifestUrl);
        if (String.IsNullOrWhiteSpace(manifestText)) return null;
        var manifest = serializer.DeserializeObject(manifestText) as System.Collections.Generic.Dictionary<string, object>;
        if (manifest == null || !manifest.ContainsKey("version") || !manifest.ContainsKey("exeUrl") || !manifest.ContainsKey("sha256")) return null;
        Version latest, current = Assembly.GetExecutingAssembly().GetName().Version;
        if (!Version.TryParse(Convert.ToString(manifest["version"]), out latest)) return null;
        // 1.41.0 and 1.41.0.0 are the same version: a missing number counts as zero.
        latest = new Version(latest.Major, latest.Minor, Math.Max(latest.Build, 0), Math.Max(latest.Revision, 0));
        if (latest <= current) return null;
        UpdateOffer offer = new UpdateOffer();
        offer.Version = latest.Revision > 0 ? latest.ToString() : latest.ToString(3);
        offer.ExeUrl = Convert.ToString(manifest["exeUrl"]);
        offer.Sha256 = Convert.ToString(manifest["sha256"]).Trim();
        if (!offer.ExeUrl.StartsWith("https://", StringComparison.OrdinalIgnoreCase) || offer.Sha256.Length != 64) return null;
        return offer;
    }

    private static void ApplyUpdate(string localRoot, string stagedExe)
    {
        string targetExe = Process.GetCurrentProcess().MainModule.FileName;
        string helper = Path.Combine(localRoot, "apply-update.ps1");
        string helperText = "param([int]$ParentPid,[string]$TargetExe,[string]$StagedExe)\r\n" +
            "$deadline=(Get-Date).AddSeconds(120)\r\n" +
            "while((Get-Process -Id $ParentPid -ErrorAction SilentlyContinue) -and (Get-Date) -lt $deadline){Start-Sleep -Milliseconds 250}\r\n" +
            "$backup=$TargetExe+'.previous';$next=$TargetExe+'.new'\r\n" +
            "try{Copy-Item -LiteralPath $StagedExe -Destination $next -Force;if(Test-Path -LiteralPath $TargetExe){Move-Item -LiteralPath $TargetExe -Destination $backup -Force};Move-Item -LiteralPath $next -Destination $TargetExe -Force;Remove-Item -LiteralPath $StagedExe -Force -ErrorAction SilentlyContinue;Start-Process -FilePath $TargetExe -WorkingDirectory (Split-Path -Parent $TargetExe);Remove-Item -LiteralPath $backup -Force -ErrorAction SilentlyContinue}catch{if((Test-Path -LiteralPath $backup) -and -not (Test-Path -LiteralPath $TargetExe)){Move-Item -LiteralPath $backup -Destination $TargetExe -Force}}\r\n";
        File.WriteAllText(helper, helperText, new UTF8Encoding(false));
        string powershell = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.Windows), "System32", "WindowsPowerShell", "v1.0", "powershell.exe");
        if (!File.Exists(powershell)) powershell = "powershell.exe";
        ProcessStartInfo apply = new ProcessStartInfo();
        apply.FileName = powershell;
        apply.Arguments = "-NoLogo -NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File " + Quote(helper) + " -ParentPid " + Process.GetCurrentProcess().Id + " -TargetExe " + Quote(targetExe) + " -StagedExe " + Quote(stagedExe);
        apply.WorkingDirectory = localRoot; apply.UseShellExecute = false; apply.CreateNoWindow = true; apply.WindowStyle = ProcessWindowStyle.Hidden;
        Process.Start(apply);
    }

    private static string ReadHttpsText(string url)
    {
        HttpWebRequest request = (HttpWebRequest)WebRequest.Create(url);
        request.Method = "GET"; request.Timeout = 5000; request.ReadWriteTimeout = 5000; request.UserAgent = "NebulaLauncher/" + Assembly.GetExecutingAssembly().GetName().Version.ToString();
        using (HttpWebResponse response = (HttpWebResponse)request.GetResponse())
        using (Stream stream = response.GetResponseStream())
        using (StreamReader reader = new StreamReader(stream, Encoding.UTF8)) return reader.ReadToEnd();
    }

    private static bool DownloadHttpsFile(string url, string path, Action<int> progress)
    {
        HttpWebRequest request = (HttpWebRequest)WebRequest.Create(url);
        request.Method = "GET"; request.Timeout = 20000; request.ReadWriteTimeout = 20000; request.UserAgent = "NebulaLauncher/" + Assembly.GetExecutingAssembly().GetName().Version.ToString();
        using (HttpWebResponse response = (HttpWebResponse)request.GetResponse())
        using (Stream input = response.GetResponseStream())
        using (FileStream output = new FileStream(path, FileMode.Create, FileAccess.Write, FileShare.None))
        {
            byte[] buffer = new byte[65536]; int read; long total = 0, length = response.ContentLength;
            while ((read = input.Read(buffer, 0, buffer.Length)) > 0) { total += read; if (total > 150L * 1024L * 1024L) throw new InvalidDataException("Update package is too large."); output.Write(buffer, 0, read); if (length > 0) progress((int)Math.Min(99, total * 100 / length)); }
            if (length > 0 && total != length) throw new InvalidDataException("Le téléchargement est incomplet.");
        }
        return File.Exists(path) && new FileInfo(path).Length > 0;
    }

    private static string Quote(string value) { return "\"" + value.Replace("\"", "\\\"") + "\""; }
}

// What the interface's script asks of its host: nothing but to keep an exit code. There is no console to write to.
internal sealed class NebulaHost : PSHost
{
    private readonly Guid id = Guid.NewGuid();
    internal int ExitCode;
    public override string Name { get { return "NebulaLauncher"; } }
    public override Version Version { get { return Assembly.GetExecutingAssembly().GetName().Version; } }
    public override Guid InstanceId { get { return id; } }
    public override PSHostUserInterface UI { get { return null; } }
    public override System.Globalization.CultureInfo CurrentCulture { get { return Thread.CurrentThread.CurrentCulture; } }
    public override System.Globalization.CultureInfo CurrentUICulture { get { return Thread.CurrentThread.CurrentUICulture; } }
    public override void SetShouldExit(int exitCode) { ExitCode = exitCode; }
    public override void EnterNestedPrompt() { }
    public override void ExitNestedPrompt() { }
    public override void NotifyBeginApplication() { }
    public override void NotifyEndApplication() { }
}
