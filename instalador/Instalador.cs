// Guia Forever - Instalador.
// Um programa so, sem PowerShell: a tela (emblema, titulo e um botao), acha o WoW Forever sozinho,
// instala o addon e liga a atualizacao invisivel (addon e precos do Leilao).
// Os arquivos vem dentro do proprio programa (recurso pacote.zip): pasta GuiaForever, fundo.jpg,
// GuiaForever.ico e GuiaForeverAtualizar.exe.
// Testes: -TesteTela <arquivo de resultado>
//         -TesteInstalar <pasta _forever_> <pasta do programa> <arquivo de resultado>
using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Text;
using System.IO;
using System.IO.Compression;
using System.Reflection;
using System.Runtime.InteropServices;
using System.Text;
using System.Text.RegularExpressions;
using System.Threading;
using System.Windows.Forms;
using Microsoft.Win32;

[assembly: AssemblyTitle("Guia Forever - Instalador")]
[assembly: AssemblyProduct("Guia Forever para WoW Forever")]
[assembly: AssemblyCompany("Guia Forever")]
[assembly: AssemblyDescription("Instalador do Guia Forever")]
[assembly: AssemblyVersion("2.0.0.0")]

static class Programa {
    [DllImport("user32.dll")] static extern bool SetProcessDPIAware();

    static string ArquivoErro() {
        return Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), @"GuiaForever\instalador-erro.txt");
    }

    public static void GravarErro(object registro) {
        try {
            string f = ArquivoErro();
            Directory.CreateDirectory(Path.GetDirectoryName(f));
            File.AppendAllText(f, DateTime.Now.ToString("dd/MM/yyyy HH:mm:ss") + "\r\n" + registro + "\r\n\r\n", Encoding.UTF8);
        } catch { }
    }

    static bool jaAvisou;
    public static void AvisarFalha() {
        if (jaAvisou) return;
        jaAvisou = true;
        try {
            MessageBox.Show("Algo deu errado no instalador do Guia Forever. Feche e abra o instalador de novo. Se repetir, avise quem te mandou o Guia.",
                "Guia Forever", MessageBoxButtons.OK, MessageBoxIcon.Information);
        } catch { }
    }

    [STAThread]
    static int Main(string[] args) {
        // Nenhum erro pode virar a janela feia do .NET: vai para um arquivo e a pessoa ve uma frase curta.
        Application.SetUnhandledExceptionMode(UnhandledExceptionMode.CatchException);
        Application.ThreadException += delegate(object s, ThreadExceptionEventArgs e) { GravarErro(e.Exception); AvisarFalha(); };
        AppDomain.CurrentDomain.UnhandledException += delegate(object s, UnhandledExceptionEventArgs e) { GravarErro(e.ExceptionObject); AvisarFalha(); };
        try {
            Pacote pacote = new Pacote();
            if (args.Length >= 4 && args[0] == "-TesteInstalar") {
                string res;
                try {
                    bool auto = !(args.Length >= 5 && args[4] == "sem-auto");
                    Instalacao.Instalar(pacote, args[1], args[2], false, auto, delegate(string t, double a) { });
                    res = "ok";
                } catch (Exception e) { res = "ERRO: " + e.Message; }
                File.WriteAllText(args[3], res, Encoding.UTF8);
                File.WriteAllText(args[3] + ".reload", Instalacao.SoReload ? "sim" : "nao", Encoding.ASCII);
                return res == "ok" ? 0 : 1;
            }
            try { SetProcessDPIAware(); } catch { }
            Application.EnableVisualStyles();
            Tela tela = new Tela(pacote);
            if (args.Length >= 2 && args[0] == "-TesteTela") tela.Testar(args[1]);
            Application.Run(tela);
            return 0;
        } catch (Exception e) {
            GravarErro(e);
            AvisarFalha();
            return 3;
        }
    }
}

// ------------------------------------------------------------------ Arquivos dentro do programa
class Pacote {
    readonly byte[] zip;
    public string Versao = "1.0";

    public Pacote() {
        using (Stream s = Assembly.GetExecutingAssembly().GetManifestResourceStream("pacote.zip"))
        using (MemoryStream m = new MemoryStream()) { s.CopyTo(m); zip = m.ToArray(); }
        byte[] toc = Ler("GuiaForever/GuiaForever.toc");
        if (toc != null) {
            Match mv = Regex.Match(Encoding.UTF8.GetString(toc), @"(?m)^## Version:\s*(\S+)");
            if (mv.Success) Versao = mv.Groups[1].Value;
        }
    }

    ZipArchive Abrir() { return new ZipArchive(new MemoryStream(zip), ZipArchiveMode.Read); }

    static string Nome(ZipArchiveEntry e) { return e.FullName.Replace('\\', '/'); }

    public byte[] Ler(string nome) {
        using (ZipArchive z = Abrir()) {
            foreach (ZipArchiveEntry e in z.Entries) {
                if (!Nome(e).Equals(nome, StringComparison.OrdinalIgnoreCase)) continue;
                using (Stream s = e.Open()) using (MemoryStream m = new MemoryStream()) { s.CopyTo(m); return m.ToArray(); }
            }
        }
        return null;
    }

    // Copia a pasta GuiaForever do pacote para o destino (so arquivos, sem subir de pasta).
    public void ExtrairAddon(string destino) {
        Directory.CreateDirectory(destino);
        string raiz = Path.GetFullPath(destino).TrimEnd('\\') + "\\";
        using (ZipArchive z = Abrir()) {
            foreach (ZipArchiveEntry e in z.Entries) {
                string n = Nome(e);
                if (!n.StartsWith("GuiaForever/", StringComparison.OrdinalIgnoreCase) || string.IsNullOrEmpty(e.Name)) continue;
                string alvo = Path.GetFullPath(Path.Combine(destino, n.Substring("GuiaForever/".Length)));
                if (!alvo.StartsWith(raiz, StringComparison.OrdinalIgnoreCase)) continue;
                Directory.CreateDirectory(Path.GetDirectoryName(alvo));
                e.ExtractToFile(alvo, true);
            }
        }
    }
}

// ------------------------------------------------------------------ A instalacao em si
static class Instalacao {
    const string TAREFA = "Guia Forever - Atualizacao";
    static readonly string[] TAREFAS_ANTIGAS = { "Guia Forever - Atualizacao", "MagoGuia - Atualizacao", "MagoGuia - Precos do Leilao" };
    const string RUN = @"Software\Microsoft\Windows\CurrentVersion\Run";
    const string DESINSTALAR = @"Software\Microsoft\Windows\CurrentVersion\Uninstall\";

    public static string PastaDoPrograma() {
        return Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "GuiaForever");
    }

    public static bool PastaValida(string p) {
        return !string.IsNullOrEmpty(p) && File.Exists(Path.Combine(p, "Wow.exe"));
    }

    public static string AcharForever() {
        List<string> cand = new List<string>();
        foreach (string chave in new string[] {
            @"SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\World of Warcraft",
            @"SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\World of Warcraft" }) {
            try {
                using (RegistryKey k = Registry.LocalMachine.OpenSubKey(chave)) {
                    string loc = k == null ? null : k.GetValue("InstallLocation") as string;
                    if (!string.IsNullOrEmpty(loc)) {
                        cand.Add(Path.Combine(loc, "_forever_"));
                        string pai = Path.GetDirectoryName(loc.TrimEnd('\\'));
                        if (pai != null) cand.Add(Path.Combine(pai, "_forever_"));
                    }
                }
            } catch { }
        }
        foreach (DriveInfo d in DriveInfo.GetDrives()) {
            try {
                if (d.DriveType != DriveType.Fixed) continue;
                string r = d.RootDirectory.FullName;
                cand.Add(Path.Combine(r, @"World of Warcraft\_forever_"));
                cand.Add(Path.Combine(r, @"Program Files (x86)\World of Warcraft\_forever_"));
                cand.Add(Path.Combine(r, @"Games\World of Warcraft\_forever_"));
            } catch { }
        }
        foreach (string c in cand) if (PastaValida(c)) return c;
        return "";
    }

    // Mesma regra do atualizador: "Wow", "WowClassic"... mas nao o WowVoiceProxy.
    public static bool JogoAberto() {
        foreach (Process p in Process.GetProcesses()) {
            try {
                string n = p.ProcessName;
                if (!n.StartsWith("Wow", StringComparison.OrdinalIgnoreCase)) continue;
                string m = n.ToLowerInvariant();
                if (!m.Contains("voice") && !m.Contains("proxy") && !m.Contains("helper")) return true;
            } catch { }
        }
        return false;
    }

    static void ApagarPasta(string p) { if (Directory.Exists(p)) Directory.Delete(p, true); }

    // Escreve um arquivo que pode estar preso por um instante (programa que acabou de fechar).
    static void Gravar(string arquivo, byte[] dados) {
        for (int i = 0; ; i++) {
            try { File.WriteAllBytes(arquivo, dados); return; }
            catch (IOException) { if (i >= 20) throw; Thread.Sleep(250); }
            catch (UnauthorizedAccessException) { if (i >= 20) throw; Thread.Sleep(250); }
        }
    }

    static string Json(string s) { return s.Replace("\\", "\\\\").Replace("\"", "\\\""); }

    // Tarefas do Agendador antigas (o Guia agora liga junto com o Windows).
    public static void ApagarTarefas() {
        try {
            Type t = Type.GetTypeFromProgID("Schedule.Service");
            if (t == null) return;
            object servico = Activator.CreateInstance(t);
            t.InvokeMember("Connect", BindingFlags.InvokeMethod, null, servico, null);
            object raiz = t.InvokeMember("GetFolder", BindingFlags.InvokeMethod, null, servico, new object[] { "\\" });
            foreach (string nome in TAREFAS_ANTIGAS) {
                try { raiz.GetType().InvokeMember("DeleteTask", BindingFlags.InvokeMethod, null, raiz, new object[] { nome, 0 }); } catch { }
            }
        } catch { }
    }

    // Para o atualizador que estiver ligado (o novo e o antigo, que rodava em PowerShell).
    static void PararAtualizadores() {
        foreach (Process p in Process.GetProcessesByName("GuiaForeverAtualizar")) {
            try { p.Kill(); p.WaitForExit(3000); } catch { }
        }
        try {
            Type wmi = Type.GetTypeFromProgID("WbemScripting.SWbemLocator");
            if (wmi == null) return;
            object loc = Activator.CreateInstance(wmi);
            object svc = wmi.InvokeMember("ConnectServer", BindingFlags.InvokeMethod, null, loc, new object[] { ".", "root\\cimv2" });
            object lista = svc.GetType().InvokeMember("ExecQuery", BindingFlags.InvokeMethod, null, svc,
                new object[] { "SELECT ProcessId, CommandLine FROM Win32_Process WHERE Name = 'powershell.exe'" });
            foreach (object pr in (System.Collections.IEnumerable)lista) {
                string cmd = pr.GetType().InvokeMember("CommandLine", BindingFlags.GetProperty, null, pr, null) as string;
                if (cmd == null) continue;
                if (cmd.IndexOf("GuiaForeverAtualizar.ps1", StringComparison.OrdinalIgnoreCase) < 0 &&
                    cmd.IndexOf("MagoGuiaAtualizar.ps1", StringComparison.OrdinalIgnoreCase) < 0) continue;
                int id = Convert.ToInt32(pr.GetType().InvokeMember("ProcessId", BindingFlags.GetProperty, null, pr, null));
                try { Process.GetProcessById(id).Kill(); } catch { }
            }
        } catch { }
    }

    // real = false nos testes: so mexe nas pastas dadas (nada de registro, processos ou tarefas).
    // true quando o jogo ja conhecia todos os arquivos do addon: um /reload basta (sem fechar o jogo).
    public static bool SoReload;

    static HashSet<string> NomesDoAddon(string pasta) {
        HashSet<string> h = new HashSet<string>(StringComparer.OrdinalIgnoreCase);
        if (!Directory.Exists(pasta)) return h;
        foreach (string f in Directory.GetFiles(pasta)) {
            string ext = Path.GetExtension(f).ToLowerInvariant();
            if (ext == ".lua" || ext == ".toc") h.Add(Path.GetFileName(f));
        }
        return h;
    }

    // auto = false: nada fica ligado no Windows (a pessoa atualiza rodando o instalador de novo).
    public static void Instalar(Pacote pacote, string pasta, string app, bool real, bool auto, Action<string, double> etapa) {
        string addons = Path.Combine(pasta, @"Interface\AddOns");

        // 0. Para o atualizador antes de mexer na pasta do addon (ele pode estar baixando precos nela).
        if (real) PararAtualizadores();

        // 1. Addon: substitui os arquivos, mantendo os precos ja baixados.
        etapa("Copiando o addon para o jogo…", 0.2);
        Directory.CreateDirectory(addons);
        string alvo = Path.Combine(addons, "GuiaForever");
        string precos = Path.Combine(alvo, "PrecosBlizzard.lua");
        byte[] guardado = File.Exists(precos) ? File.ReadAllBytes(precos) : null;
        // Copia primeiro para GuiaForever.novo: se a copia falhar, o addon antigo continua inteiro.
        string novo = alvo + ".novo";
        ApagarPasta(novo);
        pacote.ExtrairAddon(novo);
        HashSet<string> antes = NomesDoAddon(alvo), depois = NomesDoAddon(novo);
        // Os precos ja estao no .toc: se o arquivo faltava, um /reload carrega o novo (nao conta).
        antes.Remove("PrecosBlizzard.lua"); depois.Remove("PrecosBlizzard.lua");
        SoReload = antes.Count > 0 && antes.SetEquals(depois);
        string precosNovo = Path.Combine(novo, "PrecosBlizzard.lua");
        if (guardado != null) File.WriteAllBytes(precosNovo, guardado);
        else {
            if (!File.Exists(precosNovo)) File.WriteAllText(precosNovo, "-- Sem precos ainda.", Encoding.ASCII);
            // Sem precos na pasta: esquece a marca da ultima foto baixada, para o atualizador baixar de novo agora.
            try { File.Delete(Path.Combine(app, "precos-tempo.txt")); } catch { }
        }
        // Troca segura: a pasta antiga vai para o lado e so e apagada depois que a nova entrou.
        string antiga = alvo + ".antigo";
        ApagarPasta(antiga);
        if (Directory.Exists(alvo)) Directory.Move(alvo, antiga);
        try { Directory.Move(novo, alvo); }
        catch { if (Directory.Exists(antiga) && !Directory.Exists(alvo)) Directory.Move(antiga, alvo); throw; }
        try { ApagarPasta(antiga); } catch { }
        // Quem tinha o nome antigo (MagoGuia): leva os precos e as configuracoes e remove a versao velha.
        string velho = Path.Combine(addons, "MagoGuia");
        if (Directory.Exists(velho)) {
            string pv = Path.Combine(velho, "PrecosBlizzard.lua");
            if (guardado == null && File.Exists(pv)) File.Copy(pv, precos, true);
            try { ApagarPasta(velho); } catch { }
        }
        string wtf = Path.Combine(pasta, @"WTF\Account");
        if (Directory.Exists(wtf)) {
            foreach (string f in Directory.GetFiles(wtf, "MagoGuia.lua", SearchOption.AllDirectories)) {
                if (!Path.GetFileName(Path.GetDirectoryName(f)).Equals("SavedVariables", StringComparison.OrdinalIgnoreCase)) continue;
                string n = Path.Combine(Path.GetDirectoryName(f), "GuiaForever.lua");
                if (!File.Exists(n)) File.Copy(f, n);
            }
        }

        // 2. Programa de atualizacao e configuracao.
        etapa("Preparando as atualizações automáticas…", 0.45);
        Directory.CreateDirectory(app);
        foreach (string velhoArq in new string[] { "GuiaForeverAtualizar.ps1", "Desinstalar.ps1", "rodar-escondido.vbs", "rodar-sempre.vbs" }) {
            try { File.Delete(Path.Combine(app, velhoArq)); } catch { }
        }
        string atualizador = Path.Combine(app, "GuiaForeverAtualizar.exe");
        Gravar(atualizador, pacote.Ler("GuiaForeverAtualizar.exe"));
        File.WriteAllText(Path.Combine(app, "config.json"), "{\r\n    \"wow\":  \"" + Json(pasta) + "\",\r\n    \"auto\":  " + (auto ? "true" : "false") + "\r\n}", new UTF8Encoding(false));
        File.WriteAllText(Path.Combine(app, "versao.txt"), pacote.Versao, Encoding.ASCII);
        byte[] ico = pacote.Ler("GuiaForever.ico");
        if (ico != null) File.WriteAllBytes(Path.Combine(app, "GuiaForever.ico"), ico);
        if (!real) return;

        try { Registry.CurrentUser.DeleteSubKeyTree(DESINSTALAR + "MagoGuia", false); } catch { }
        try { using (RegistryKey r = Registry.CurrentUser.OpenSubKey(RUN, true)) { if (r != null) r.DeleteValue("MagoGuia", false); } } catch { }
        string appVelho = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "MagoGuia");
        try { ApagarPasta(appVelho); } catch { }
        // Aparece em Configuracoes > Aplicativos, com opcao de desinstalar (sem atalho na Area de Trabalho).
        using (RegistryKey k = Registry.CurrentUser.CreateSubKey(DESINSTALAR + "GuiaForever")) {
            k.SetValue("DisplayName", "Guia Forever para WoW Forever");
            k.SetValue("DisplayVersion", pacote.Versao);
            k.SetValue("Publisher", "Guia Forever");
            k.SetValue("UninstallString", "\"" + atualizador + "\" -Desinstalar");
            k.SetValue("DisplayIcon", Path.Combine(app, "GuiaForever.ico"));
            k.SetValue("InstallLocation", app);
            k.SetValue("NoModify", 1, RegistryValueKind.DWord);
            k.SetValue("NoRepair", 1, RegistryValueKind.DWord);
        }

        ApagarTarefas();
        if (!auto) {
            // 3. Sem atualizacao automatica: nada liga com o Windows. Busca os precos uma vez, agora, e termina.
            etapa("Buscando os preços do Leilão…", 0.7);
            using (RegistryKey r = Registry.CurrentUser.OpenSubKey(RUN, true)) { if (r != null) r.DeleteValue("GuiaForever", false); }
            ProcessStartInfo uma = new ProcessStartInfo(atualizador);
            uma.UseShellExecute = false;
            uma.WorkingDirectory = app;
            using (Process p = Process.Start(uma)) { if (!p.WaitForExit(45000)) { try { p.Kill(); } catch { } } }
            return;
        }

        // 3. Atualizacao invisivel: liga junto com o Windows; so confere o GitHub com o WoW aberto (a cada 15 min).
        etapa("Ligando a atualização invisível…", 0.65);
        using (RegistryKey r = Registry.CurrentUser.CreateSubKey(RUN)) r.SetValue("GuiaForever", "\"" + atualizador + "\" -Repetir");
        ProcessStartInfo psi = new ProcessStartInfo(atualizador, "-Repetir");
        psi.UseShellExecute = false;
        psi.WorkingDirectory = app;
        using (Process.Start(psi)) { }

        // 4. Primeira busca de precos (o atualizador faz sozinho; espera no maximo 45 s).
        etapa("Buscando os preços do Leilão…", 0.8);
        string marca = Path.Combine(app, "precos-tempo.txt");
        DateTime limite = DateTime.Now.AddSeconds(45);
        while (!File.Exists(marca) && DateTime.Now < limite) Thread.Sleep(200);
    }
}

// ------------------------------------------------------------------ Tela
class Tela : Form {
    const float L = 640, A = 440;   // tamanho logico (multiplicado pela escala da tela)
    readonly float ESC;
    readonly Pacote pacote;
    readonly Image fundo;
    readonly Dictionary<string, Font> F = new Dictionary<string, Font>();
    readonly System.Windows.Forms.Timer relogio = new System.Windows.Forms.Timer();

    // Estado (lido pela tela; a instalacao roda em outra linha e so muda estes campos).
    volatile string estado = "inicio";   // inicio | pasta | instalando | pronto | erro
    string pasta = "", mensagem = "", etapaTexto = "";
    double progresso, alvo;
    DateTime mudou = DateTime.MinValue;
    string estadoVisto = "inicio";
    bool sobreBotao, sobreFechar, sobreCaixa, wowAberto;
    bool auto = true;   // caixinha "Atualizar sozinho"
    double t;
    Point? arrasto;
    int passo;

    static readonly RectangleF BOTAO = new RectangleF((L - 260) / 2, 340, 260, 46);
    static readonly RectangleF FECHAR = new RectangleF(L - 44, 10, 32, 32);
    static readonly RectangleF CAIXA = new RectangleF((L - 360) / 2, 402, 360, 24);
    bool CaixaVisivel() { return estado == "inicio"; }

    struct Lume { public double x, y, r, v, f; }
    readonly Lume[] lumes = new Lume[18];

    public Tela(Pacote p) {
        pacote = p;
        using (Graphics g0 = Graphics.FromHwnd(IntPtr.Zero)) ESC = g0.DpiX / 96f;
        Text = "Guia Forever - Instalador";
        FormBorderStyle = FormBorderStyle.None;
        StartPosition = FormStartPosition.CenterScreen;
        ClientSize = new Size((int)(L * ESC), (int)(A * ESC));
        BackColor = Cor("#07080C");
        KeyPreview = true;
        DoubleBuffered = true;
        byte[] ico = pacote.Ler("GuiaForever.ico");
        if (ico != null) Icon = new Icon(new MemoryStream(ico));
        byte[] jpg = pacote.Ler("fundo.jpg");
        if (jpg != null) fundo = Image.FromStream(new MemoryStream(jpg));
        using (GraphicsPath forma = Arredondado(0, 0, L * ESC, A * ESC, 10 * ESC)) Region = new Region(forma);

        F["titulo"] = FonteDe(new string[] { "Constantia", "Cambria", "Georgia" }, 46, FontStyle.Regular);
        F["rotulo"] = FonteDe(new string[] { "Segoe UI Semibold", "Segoe UI" }, 11, FontStyle.Regular);
        F["corpo"] = FonteDe(new string[] { "Segoe UI" }, 14, FontStyle.Regular);
        F["botao"] = FonteDe(new string[] { "Segoe UI Semibold", "Segoe UI" }, 15, FontStyle.Regular);
        F["peq"] = FonteDe(new string[] { "Segoe UI" }, 12, FontStyle.Regular);

        // Vaga-lumes azuis, da mesma cor da magia da arvore.
        Random rand = new Random(7);
        for (int i = 0; i < lumes.Length; i++) {
            lumes[i].x = 120 + rand.NextDouble() * 400; lumes[i].y = 120 + rand.NextDouble() * 200;
            lumes[i].r = 1.2 + rand.NextDouble() * 1.8; lumes[i].v = 4 + rand.NextDouble() * 8; lumes[i].f = rand.NextDouble() * 6.28;
        }

        relogio.Interval = 33;
        relogio.Tick += delegate {
            t += 0.033;
            string e = estado;
            if (e != estadoVisto) { estadoVisto = e; mudou = DateTime.Now; }
            if (progresso < alvo) progresso = Math.Min(alvo, progresso + Math.Max(0.004, (alvo - progresso) * 0.12));
            Invalidate();
        };
        relogio.Start();
        Shown += delegate { Activate(); };
    }

    // ------------------------------------------------------------ Ajudantes
    static Color Cor(string hex, int opacidade = 255) {
        Color c = ColorTranslator.FromHtml(hex);
        return Color.FromArgb(Math.Max(0, Math.Min(255, opacidade)), c.R, c.G, c.B);
    }

    static Font FonteDe(string[] nomes, float px, FontStyle estilo) {
        using (InstalledFontCollection inst = new InstalledFontCollection()) {
            foreach (string n in nomes)
                foreach (FontFamily f in inst.Families)
                    if (f.Name == n) return new Font(n, px, estilo, GraphicsUnit.Pixel);
        }
        return new Font("Segoe UI", px, estilo, GraphicsUnit.Pixel);
    }

    static GraphicsPath Arredondado(float x, float y, float w, float h, float r) {
        GraphicsPath p = new GraphicsPath();
        float d = r * 2;
        p.AddArc(x, y, d, d, 180, 90); p.AddArc(x + w - d, y, d, d, 270, 90);
        p.AddArc(x + w - d, y + h - d, d, d, 0, 90); p.AddArc(x, y + h - d, d, d, 90, 90);
        p.CloseFigure();
        return p;
    }

    static void TextoCentro(Graphics g, string texto, Font fonte, Color cor, float cy) {
        SizeF tam = g.MeasureString(texto, fonte);
        using (SolidBrush b = new SolidBrush(cor)) g.DrawString(texto, fonte, b, (L - tam.Width) / 2, cy - tam.Height / 2);
    }

    static void TextoQuebrado(Graphics g, string texto, Font fonte, Color cor, float cy) {
        // Ate duas linhas, centralizadas, sem cortar nas pontas.
        RectangleF caixa = new RectangleF(40, cy - 22, L - 80, 44);
        using (StringFormat fmt = new StringFormat())
        using (SolidBrush b = new SolidBrush(cor)) {
            fmt.Alignment = StringAlignment.Center; fmt.LineAlignment = StringAlignment.Center;
            fmt.Trimming = StringTrimming.EllipsisWord;
            g.DrawString(texto, fonte, b, caixa, fmt);
        }
    }

    static void TextoEspacado(Graphics g, string texto, Font fonte, Color cor, float cy, float espaco) {
        float[] larg = new float[texto.Length]; float total = 0;
        for (int i = 0; i < texto.Length; i++) {
            float w = g.MeasureString(texto[i].ToString(), fonte, 1000, StringFormat.GenericTypographic).Width;
            if (texto[i] == ' ') w = fonte.Size * 0.3f;
            larg[i] = w; total += w + espaco;
        }
        total -= espaco;
        float x = (L - total) / 2;
        using (SolidBrush b = new SolidBrush(cor)) {
            for (int i = 0; i < texto.Length; i++) {
                g.DrawString(texto[i].ToString(), fonte, b, x, cy - fonte.Height / 2f, StringFormat.GenericTypographic);
                x += larg[i] + espaco;
            }
        }
    }

    static void Losango(Graphics g, float cx, float cy, float r, Brush pincel) {
        g.FillPolygon(pincel, new PointF[] { new PointF(cx, cy - r), new PointF(cx + r, cy), new PointF(cx, cy + r), new PointF(cx - r, cy) });
    }

    string TextoBotao() {
        switch (estado) {
            case "inicio": return "Instalar";
            case "pasta": return "Escolher a pasta do jogo";
            case "pronto": return "Concluir";
            case "erro": return "Tentar de novo";
        }
        return "";
    }

    // ------------------------------------------------------------ Desenho
    protected override void OnPaint(PaintEventArgs e) { Desenhar(e.Graphics); }

    public void Desenhar(Graphics g) {
        g.SmoothingMode = SmoothingMode.AntiAlias; g.TextRenderingHint = TextRenderingHint.AntiAliasGridFit;
        g.InterpolationMode = InterpolationMode.HighQualityBicubic;
        g.ScaleTransform(ESC, ESC);
        string est = estado;

        // Arte do WoW Forever, com um zoom lento (efeito "respirando").
        if (fundo != null) {
            float z = (float)(1.04 + 0.02 * Math.Sin(t * 0.25));
            float w = L * z, h = A * z;
            g.DrawImage(fundo, (L - w) / 2, (A - h) / 2 - 6, w, h);
        } else {
            using (SolidBrush fb = new SolidBrush(Cor("#07080C"))) g.FillRectangle(fb, 0, 0, L, A);
        }

        foreach (Lume l in lumes) {
            double yy = l.y - ((t * l.v) % 200); if (yy < 100) yy += 200;
            double xx = l.x + 6 * Math.Sin(t * 0.8 + l.f);
            int al = (int)(120 + 100 * Math.Sin(t * 2 + l.f));
            using (SolidBrush b = new SolidBrush(Cor("#6FB8FF", al / 4))) g.FillEllipse(b, (float)(xx - l.r * 2), (float)(yy - l.r * 2), (float)(l.r * 4), (float)(l.r * 4));
            using (SolidBrush b = new SolidBrush(Cor("#CFE8FF", al))) g.FillEllipse(b, (float)(xx - l.r / 2), (float)(yy - l.r / 2), (float)l.r, (float)l.r);
        }

        // Escurece de baixo para cima, para o texto ficar legivel.
        using (LinearGradientBrush sombra = new LinearGradientBrush(new RectangleF(0, 150, L, 291), Cor("#05060A", 0), Cor("#05060A", 250), 90f)) {
            ColorBlend bl = new ColorBlend(4);
            bl.Colors = new Color[] { Cor("#05060A", 0), Cor("#05060A", 150), Cor("#05060A", 225), Cor("#05060A", 245) };
            bl.Positions = new float[] { 0, 0.4f, 0.7f, 1 };
            sombra.InterpolationColors = bl;
            g.FillRectangle(sombra, 0, 150, L, 291);
        }
        using (LinearGradientBrush topo = new LinearGradientBrush(new RectangleF(0, 0, L, 70), Cor("#05060A", 150), Cor("#05060A", 0), 90f))
            g.FillRectangle(topo, 0, 0, L, 70);

        // Selo pequeno no alto.
        using (SolidBrush sl = new SolidBrush(Cor("#D9B26A", 230))) Losango(g, 27, 29, 5, sl);
        using (SolidBrush bt = new SolidBrush(Cor("#EFE8DA", 200))) g.DrawString("GUIA FOREVER", F["rotulo"], bt, 38, 22);
        using (SolidBrush bv = new SolidBrush(Cor("#EFE8DA", 110))) g.DrawString("v" + pacote.Versao, F["rotulo"], bv, 38 + g.MeasureString("GUIA FOREVER", F["rotulo"]).Width + 4, 22);

        // Titulo com brilho dourado por tras.
        float ty = 222;
        using (GraphicsPath caminho = new GraphicsPath())
        using (StringFormat fmt = new StringFormat()) {
            fmt.Alignment = StringAlignment.Center;
            caminho.AddString("Guia Forever", F["titulo"].FontFamily, (int)FontStyle.Regular, F["titulo"].Size, new RectangleF(0, ty, L, 70), fmt);
            for (int k = 6; k >= 1; k--) {
                using (Pen pg = new Pen(Cor("#E8B85A", 7 + (6 - k) * 3), k * 2.4f)) { pg.LineJoin = LineJoin.Round; g.DrawPath(pg, caminho); }
            }
            using (GraphicsPath st = (GraphicsPath)caminho.Clone())
            using (Matrix m = new Matrix()) {
                m.Translate(0, 2); st.Transform(m);
                using (SolidBrush bs = new SolidBrush(Cor("#000000", 160))) g.FillPath(bs, st);
            }
            using (LinearGradientBrush gt = new LinearGradientBrush(new RectangleF(0, ty + 6, L, 52), Cor("#FFF1C8"), Cor("#C08A3A"), 90f))
                g.FillPath(gt, caminho);
        }

        TextoEspacado(g, "PARA WORLD OF WARCRAFT FOREVER", F["rotulo"], Cor("#C9C1B0"), 292, 2.8f);

        switch (est) {
            case "inicio": TextoCentro(g, "Guia de classe  ·  Mercado  ·  Leilão  ·  Recordes de preço", F["corpo"], Cor("#A8A296"), 318); break;
            case "pasta": TextoCentro(g, "Não encontrei o WoW Forever neste computador.", F["corpo"], Cor("#EFE8DA"), 318); break;
            case "instalando": TextoCentro(g, etapaTexto, F["corpo"], Cor("#EFE8DA"), 318); break;
            case "pronto": TextoCentro(g, !wowAberto ? "Instalado. Abra o WoW Forever e divirta-se." : (Instalacao.SoReload ? "Instalado. No jogo, digite /reload." : "Instalado. Feche e abra o WoW Forever (só desta vez)."), F["corpo"], Cor("#7FD69A"), 318); break;
            case "erro": TextoQuebrado(g, mensagem, F["corpo"], Cor("#E8907E"), 314); break;
        }

        if (est == "instalando") {
            float tx = (L - 320) / 2, ty2 = 360;
            using (GraphicsPath trilho = Arredondado(tx, ty2, 320, 4, 2))
            using (SolidBrush b = new SolidBrush(Cor("#FFFFFF", 22))) g.FillPath(b, trilho);
            float w = (float)Math.Max(4, 320 * progresso);
            using (GraphicsPath cheio = Arredondado(tx, ty2, w, 4, 2))
            using (LinearGradientBrush bc = new LinearGradientBrush(new RectangleF(tx, ty2, 320, 4), Cor("#9A7334"), Cor("#F6DFA2"), 0f))
                g.FillPath(bc, cheio);
            for (int k = 3; k >= 1; k--)
                using (SolidBrush gl = new SolidBrush(Cor("#FFE2A0", 30 * (4 - k) / 2)))
                    g.FillEllipse(gl, tx + w - 4 * k, ty2 + 2 - 4 * k, 8 * k, 8 * k);
            TextoCentro(g, string.Format("{0:0}%", progresso * 100), F["peq"], Cor("#8A857C"), 382);
        } else {
            RectangleF b = BOTAO;
            // Halo dourado que pulsa (mais forte com o mouse em cima).
            double pulso = 0.5 + 0.5 * Math.Sin(t * 2.2);
            double forca = sobreBotao ? 1.0 : 0.45 + 0.25 * pulso;
            for (int k = 5; k >= 1; k--) {
                using (GraphicsPath h = Arredondado(b.X - k * 3, b.Y - k * 3, b.Width + k * 6, b.Height + k * 6, 6 + k * 3))
                using (SolidBrush bh = new SolidBrush(Cor("#F0B850", (int)((26 - k * 4) * forca)))) g.FillPath(bh, h);
            }
            using (GraphicsPath forma = Arredondado(b.X, b.Y, b.Width, b.Height, 6)) {
                Color c1 = sobreBotao ? Cor("#FFE9B0") : Cor("#F3D48C");
                Color c2 = sobreBotao ? Cor("#C38D3C") : Cor("#A8752E");
                using (LinearGradientBrush gb = new LinearGradientBrush(b, c1, c2, 90f)) g.FillPath(gb, forma);
                // Faixa de luz que atravessa o botao a cada 3 segundos.
                double ciclo = (t % 3.0) / 1.1;
                if (ciclo < 1 || sobreBotao) {
                    if (sobreBotao && ciclo >= 1) ciclo = ((t * 1.6) % 1.4) - 0.2;
                    GraphicsState salvo = g.Save();
                    g.SetClip(forma, CombineMode.Intersect);
                    float bx = (float)(b.X - 60 + (b.Width + 120) * ciclo);
                    using (GraphicsPath faixa = new GraphicsPath())
                    using (LinearGradientBrush lg = new LinearGradientBrush(new RectangleF(bx - 20, b.Y, 54, b.Height), Cor("#FFFFFF", 0), Cor("#FFFFFF", 0), 0f)) {
                        faixa.AddPolygon(new PointF[] { new PointF(bx, b.Y), new PointF(bx + 34, b.Y), new PointF(bx + 14, b.Y + b.Height), new PointF(bx - 20, b.Y + b.Height) });
                        ColorBlend cb = new ColorBlend(3);
                        cb.Colors = new Color[] { Cor("#FFFFFF", 0), Cor("#FFFFFF", 150), Cor("#FFFFFF", 0) };
                        cb.Positions = new float[] { 0, 0.5f, 1 };
                        lg.InterpolationColors = cb;
                        g.FillPath(lg, faixa);
                    }
                    g.Restore(salvo);
                }
                using (Pen lb = new Pen(Cor("#FFF6D8", 170), 1))
                using (GraphicsPath brilho = Arredondado(b.X + 1, b.Y + 1, b.Width - 2, b.Height - 2, 5)) g.DrawPath(lb, brilho);
                using (Pen lo = new Pen(Cor("#5A3A10", 200), 1)) g.DrawPath(lo, forma);
            }
            string tt = TextoBotao().ToUpper();
            SizeF tam = g.MeasureString(tt, F["botao"]);
            float tx2 = b.X + (b.Width - tam.Width) / 2, ty3 = b.Y + (b.Height - tam.Height) / 2;
            using (SolidBrush bb = new SolidBrush(Cor("#FFF2CC", 90))) g.DrawString(tt, F["botao"], bb, tx2, ty3 + 1);
            using (SolidBrush bb = new SolidBrush(Cor("#2A1A06"))) g.DrawString(tt, F["botao"], bb, tx2, ty3);
        }

        if (est == "inicio") DesenharCaixa(g);
        else {
            string rodape;
            if (est == "pasta") rodape = "A pasta certa se chama _forever_ e fica dentro de World of Warcraft.";
            else if (est == "pronto" && !auto) rodape = "Para atualizar o Guia, rode este instalador de novo quando sair versão nova.";
            else if (est == "pronto") rodape = "No jogo:  /guia  mostra a caixinha   ·   /guia opcoes  liga e desliga funções";
            else rodape = auto ? "atualiza sozinho   ·   nada na Área de Trabalho" : "sem atualização automática   ·   nada na Área de Trabalho";
            TextoCentro(g, rodape, F["peq"], Cor("#77726A"), 414);
        }

        if (est != "instalando") {
            using (Pen px = new Pen(sobreFechar ? Cor("#F6DFA2") : Cor("#EFE8DA", 170), 1.6f)) {
                float fx = FECHAR.X + 11, fy = FECHAR.Y + 11;
                g.DrawLine(px, fx, fy, fx + 10, fy + 10); g.DrawLine(px, fx + 10, fy, fx, fy + 10);
            }
        }

        using (GraphicsPath mold = Arredondado(0.5f, 0.5f, L - 1, A - 1, 10))
        using (Pen pm = new Pen(Cor("#D9B26A", 70), 1)) g.DrawPath(pm, mold);
    }

    // Caixinha "Atualizar sozinho": marcada = atualiza o addon e os precos enquanto o WoW esta aberto.
    void DesenharCaixa(Graphics g) {
        string texto = "Atualizar sozinho (addon e preços do Leilão)";
        SizeF tam = g.MeasureString(texto, F["peq"]);
        float lado = 13, total = lado + 8 + tam.Width;
        float x = (L - total) / 2, cy = 414;
        Color borda = sobreCaixa ? Cor("#F6DFA2") : Cor("#D9B26A", 200);
        using (GraphicsPath q = Arredondado(x, cy - lado / 2, lado, lado, 2.5f)) {
            using (SolidBrush f = new SolidBrush(auto ? Cor("#D9B26A", 230) : Cor("#000000", 90))) g.FillPath(f, q);
            using (Pen pb = new Pen(borda, 1.2f)) g.DrawPath(pb, q);
        }
        if (auto) {
            using (Pen v = new Pen(Cor("#1A1206"), 2f)) {
                v.StartCap = LineCap.Round; v.EndCap = LineCap.Round; v.LineJoin = LineJoin.Round;
                g.DrawLines(v, new PointF[] { new PointF(x + 3, cy), new PointF(x + 5.6f, cy + 2.8f), new PointF(x + 10, cy - 3) });
            }
        }
        using (SolidBrush b = new SolidBrush(sobreCaixa ? Cor("#EFE8DA") : Cor("#A8A296"))) g.DrawString(texto, F["peq"], b, x + lado + 8, cy - tam.Height / 2);
    }

    void AlternarAuto() { auto = !auto; Invalidate(); }

    // ------------------------------------------------------------ Mouse e teclado
    PointF Ponto(MouseEventArgs e) { return new PointF(e.X / ESC, e.Y / ESC); }

    protected override void OnMouseMove(MouseEventArgs e) {
        base.OnMouseMove(e);
        if (arrasto.HasValue) {
            Location = new Point(Location.X + e.X - arrasto.Value.X, Location.Y + e.Y - arrasto.Value.Y);
            return;
        }
        PointF p = Ponto(e);
        bool sb = estado != "instalando" && BOTAO.Contains(p);
        bool sf = estado != "instalando" && FECHAR.Contains(p);
        bool sc = CaixaVisivel() && CAIXA.Contains(p);
        if (sb != sobreBotao || sf != sobreFechar || sc != sobreCaixa) { sobreBotao = sb; sobreFechar = sf; sobreCaixa = sc; Invalidate(); }
        Cursor = (sb || sf || sc) ? Cursors.Hand : Cursors.Default;
    }

    protected override void OnMouseDown(MouseEventArgs e) {
        base.OnMouseDown(e);
        if (e.Button != MouseButtons.Left) return;
        PointF p = Ponto(e);
        if (estado != "instalando" && FECHAR.Contains(p)) { Close(); return; }
        if (estado != "instalando" && BOTAO.Contains(p)) { Clicar(); return; }
        if (CaixaVisivel() && CAIXA.Contains(p)) { AlternarAuto(); return; }
        arrasto = e.Location;
    }

    protected override void OnMouseUp(MouseEventArgs e) { base.OnMouseUp(e); arrasto = null; }

    protected override void OnMouseLeave(EventArgs e) {
        base.OnMouseLeave(e);
        if (sobreBotao || sobreFechar || sobreCaixa) { sobreBotao = false; sobreFechar = false; sobreCaixa = false; Invalidate(); }
    }

    protected override void OnKeyDown(KeyEventArgs e) {
        base.OnKeyDown(e);
        if (e.KeyCode == Keys.Escape && estado != "instalando") Close();
        if (e.KeyCode == Keys.Space && CaixaVisivel()) AlternarAuto();
        // Enter logo depois de a tela mudar (tecla segurada) nao conta: a pessoa precisa ler a tela nova.
        if (e.KeyCode == Keys.Return && estado != "instalando" && (DateTime.Now - mudou).TotalMilliseconds > 700) Clicar();
    }

    // Alt+F4 durante a instalacao nao some com a janela no meio do caminho.
    protected override void OnFormClosing(FormClosingEventArgs e) {
        if (estado == "instalando") e.Cancel = true;
        base.OnFormClosing(e);
    }

    // ------------------------------------------------------------ Acoes
    void MudarEstado(string novo) { estado = novo; mudou = DateTime.Now; Invalidate(); }

    void Clicar() {
        switch (estado) {
            case "inicio":
                pasta = Instalacao.AcharForever();
                if (Instalacao.PastaValida(pasta)) Instalar(); else MudarEstado("pasta");
                break;
            case "pasta":
                using (FolderBrowserDialog d = new FolderBrowserDialog()) {
                    d.Description = "Escolha a pasta _forever_ dentro de World of Warcraft";
                    if (d.ShowDialog(this) != DialogResult.OK) return;
                    string p = d.SelectedPath.TrimEnd('\\');
                    if (!Instalacao.PastaValida(p) && Instalacao.PastaValida(Path.Combine(p, "_forever_"))) p = Path.Combine(p, "_forever_");
                    if (Instalacao.PastaValida(p)) { pasta = p; Instalar(); }
                    else MessageBox.Show(this, "Essa pasta não tem o Wow.exe. Escolha a pasta _forever_.", "Guia Forever", MessageBoxButtons.OK, MessageBoxIcon.Information);
                }
                break;
            case "erro":
                // Tentar de novo usa a pasta que ja foi achada ou escolhida.
                if (Instalacao.PastaValida(pasta)) Instalar();
                else { estado = "inicio"; progresso = 0; alvo = 0; Clicar(); }
                break;
            case "pronto":
                Close();
                break;
        }
    }

    void Instalar() {
        progresso = 0; alvo = 0; sobreBotao = false; Cursor = Cursors.Default; passo = 1;
        MudarEstado("instalando");
        string p = pasta;
        bool comAuto = auto;
        Thread linha = new Thread(delegate() {
            try {
                Instalacao.Instalar(pacote, p, Instalacao.PastaDoPrograma(), true, comAuto, delegate(string texto, double a) {
                    etapaTexto = texto; alvo = a;
                    if (a > 0.3) passo = 2;
                    Thread.Sleep(260);
                });
                etapaTexto = "Pronto.";
                alvo = 1.0;
                DateTime fim = DateTime.Now.AddSeconds(2);
                while (progresso < 0.999 && DateTime.Now < fim) Thread.Sleep(15);
                wowAberto = Instalacao.JogoAberto();
                BeginInvoke((MethodInvoker)delegate { MudarEstado("pronto"); });
            } catch (Exception ex) {
                Programa.GravarErro(ex);
                bool deArquivo = ex is IOException || ex is UnauthorizedAccessException;
                bool wow = Instalacao.JogoAberto();
                string msg;
                if (deArquivo && passo == 1 && wow) msg = "O WoW está aberto e segurando os arquivos. Feche o WoW e clique em Tentar de novo.";
                else if (deArquivo) msg = "O Windows não deixou gravar os arquivos. Feche o WoW, se estiver aberto, e clique em Tentar de novo.";
                else msg = "Algo deu errado na instalação. Clique em Tentar de novo.";
                BeginInvoke((MethodInvoker)delegate { mensagem = msg; MudarEstado("erro"); });
            }
        });
        linha.IsBackground = true;
        linha.Start();
    }

    // ------------------------------------------------------------ Teste da tela (sem instalar nada)
    // Passa o mouse no botao e no X, sai da janela, aperta tecla, desenha todas as telas,
    // tenta fechar no meio da instalacao, Enter segurado e por fim clica no X.
    public void Testar(string arquivo) {
        System.Windows.Forms.Timer tt = new System.Windows.Forms.Timer();
        tt.Interval = 700;
        tt.Tick += delegate {
            tt.Stop();
            string res = "ok";
            try {
                int cx = (int)((BOTAO.X + 50) * ESC), cy = (int)((BOTAO.Y + 20) * ESC);
                OnMouseMove(new MouseEventArgs(MouseButtons.None, 0, cx, cy, 0));
                if (!sobreBotao) throw new Exception("mouse sobre o botao nao acendeu");
                int fx = (int)((FECHAR.X + 10) * ESC), fy = (int)((FECHAR.Y + 10) * ESC);
                OnMouseMove(new MouseEventArgs(MouseButtons.None, 0, fx, fy, 0));
                if (!sobreFechar) throw new Exception("mouse sobre o X nao acendeu");
                OnMouseLeave(EventArgs.Empty);
                if (sobreBotao || sobreFechar) throw new Exception("sair da janela nao apagou");
                OnKeyDown(new KeyEventArgs(Keys.A));
                int kx = (int)((CAIXA.X + CAIXA.Width / 2) * ESC), ky = (int)((CAIXA.Y + CAIXA.Height / 2) * ESC);
                OnMouseMove(new MouseEventArgs(MouseButtons.None, 0, kx, ky, 0));
                if (!sobreCaixa) throw new Exception("mouse sobre a caixinha nao acendeu");
                OnMouseDown(new MouseEventArgs(MouseButtons.Left, 1, kx, ky, 0));
                if (auto) throw new Exception("clicar na caixinha nao desmarcou");
                using (Bitmap bmp = new Bitmap(ClientSize.Width, ClientSize.Height)) {
                    using (Graphics g = Graphics.FromImage(bmp)) Desenhar(g);
                    bmp.Save(Path.Combine(Path.GetDirectoryName(Path.GetFullPath(arquivo)), "tela-sem-auto.png"));
                }
                OnKeyDown(new KeyEventArgs(Keys.Space));
                if (!auto) throw new Exception("Espaco nao marcou de novo");
                OnMouseLeave(EventArgs.Empty);
                mensagem = "O Windows não deixou gravar os arquivos. Feche o WoW, se estiver aberto, e clique em Tentar de novo.";
                etapaTexto = "Copiando o addon para o jogo…";
                foreach (string tela in new string[] { "inicio", "pasta", "instalando", "pronto", "erro" }) {
                    estado = tela;
                    using (Bitmap bmp = new Bitmap(ClientSize.Width, ClientSize.Height)) {
                        using (Graphics g = Graphics.FromImage(bmp)) Desenhar(g);
                        bmp.Save(Path.Combine(Path.GetDirectoryName(Path.GetFullPath(arquivo)), "tela-" + tela + ".png"));
                    }
                }
                estado = "instalando";
                FormClosingEventArgs ev = new FormClosingEventArgs(CloseReason.UserClosing, false);
                OnFormClosing(ev);
                if (!ev.Cancel) throw new Exception("fechar durante a instalacao nao foi impedido");
                estado = "pronto"; mudou = DateTime.Now;
                OnKeyDown(new KeyEventArgs(Keys.Return));
                if (!Visible) throw new Exception("Enter segurado fechou a tela final");
                estado = "inicio";
                OnMouseDown(new MouseEventArgs(MouseButtons.Left, 1, fx, fy, 0));
                if (Visible) throw new Exception("clicar no X nao fechou");
            } catch (Exception e) {
                res = "ERRO: " + e.Message;
                estado = "inicio";
                Close();
            }
            File.WriteAllText(arquivo, res, Encoding.UTF8);
        };
        tt.Start();
    }
}
