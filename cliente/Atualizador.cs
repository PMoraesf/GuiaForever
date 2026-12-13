// Guia Forever - Atualizador.
// Um programa so, sem PowerShell e sem janela. Com -Repetir liga junto com o Windows e:
//   - confere uma vez ao ligar (precos prontos antes de abrir o jogo);
//   - com o WoW aberto, confere 3 minutos depois de abrir (o jogo ja carregou) e a cada 15 minutos;
//   - confere uma vez quando o WoW fecha (aplica versao que esperava o jogo fechar);
//   - com o WoW fechado, so olha a cada minuto se o jogo abriu (sem internet).
// O que ele faz:
//   1. Se houver versao nova do addon no GitHub, troca os arquivos .lua e .toc do addon.
//   2. Baixa o arquivo de precos do Leilao (gerado pelo robo do Guia Forever).
// O que ele NAO faz: nunca baixa nem roda programa, nunca troca a si mesmo, nao mexe fora
// da pasta do addon e da propria pasta (%LOCALAPPDATA%\GuiaForever).
// Baixa so arquivos de texto, um por um, direto para a memoria: nada de pacote .zip nem arquivo
// na pasta temporaria (antivirus como o Kaspersky confundem isso com programa que instala virus).
// Com -Desinstalar: remove o Guia (addon, atualizacao invisivel e configuracao), depois de perguntar.
// Testes: -Pasta <pasta de configuracao> -Base <pasta que imita o GitHub>; -Sim responde a pergunta.
using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.IO;
using System.Net;
using System.Reflection;
using System.Runtime.InteropServices;
using System.Text;
using System.Text.RegularExpressions;
using System.Threading;
using Microsoft.Win32;

[assembly: AssemblyTitle("Guia Forever - Atualizador")]
[assembly: AssemblyProduct("Guia Forever para WoW Forever")]
[assembly: AssemblyCompany("Guia Forever")]
[assembly: AssemblyDescription("Mantem o addon Guia Forever e os precos do Leilao atualizados")]
[assembly: AssemblyVersion("2.0.0.0")]

static class Atualizador {
    const string REPO = "PMoraesf/GuiaForever";
    static string DIR, LOG;
    static string JOGO_TESTE;   // testes: "aberto" ou "fechado" no lugar de olhar o jogo de verdade
    static string URL_RAW = "https://raw.githubusercontent.com/" + REPO;
    static string URL_DADOS = "https://github.com/" + REPO + "/releases/download/dados";

    static int Main(string[] args) {
        bool repetir = false, desinstalar = false, sim = false;
        string pasta = null, baseTeste = null;
        for (int i = 0; i < args.Length; i++) {
            string a = args[i].Trim();
            if (a.Equals("-Repetir", StringComparison.OrdinalIgnoreCase)) repetir = true;
            else if (a.Equals("-Desinstalar", StringComparison.OrdinalIgnoreCase)) desinstalar = true;
            else if (a.Equals("-Sim", StringComparison.OrdinalIgnoreCase)) sim = true;
            else if (a.Equals("-Pasta", StringComparison.OrdinalIgnoreCase) && i + 1 < args.Length) pasta = args[++i];
            else if (a.Equals("-Base", StringComparison.OrdinalIgnoreCase) && i + 1 < args.Length) baseTeste = args[++i];
            else if (a.Equals("-Jogo", StringComparison.OrdinalIgnoreCase) && i + 1 < args.Length) JOGO_TESTE = args[++i];
            else if (a.Equals("-TesteRitmo", StringComparison.OrdinalIgnoreCase) && i + 1 < args.Length) return TesteRitmo(args[++i]);
        }
        DIR = pasta ?? Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "GuiaForever");
        LOG = Path.Combine(DIR, "registro.txt");
        if (baseTeste != null) {
            URL_RAW = new Uri(Path.Combine(baseTeste, "raw")).AbsoluteUri;
            URL_DADOS = new Uri(Path.Combine(baseTeste, "dados")).AbsoluteUri;
        }
        try { ServicePointManager.SecurityProtocol = SecurityProtocolType.Tls12; } catch { }
        if (desinstalar) return Desinstalar(sim, pasta == null);

        if (!repetir) return Rodar() ? 0 : 1;
        // Um so ligado por vez. Confere agora e depois segue o ritmo do jogo (ver Conferir).
        bool criado;
        using (Mutex unico = new Mutex(false, @"Local\GuiaForeverAtualizar", out criado)) {
            bool minha = false;
            try { minha = unico.WaitOne(0); } catch (AbandonedMutexException) { minha = true; }
            if (!minha) return 0;
            Rodar();
            DateTime ultima = DateTime.UtcNow, abertoDesde = DateTime.UtcNow;
            bool estavaAberto = JogoAberto();
            while (true) {
                Thread.Sleep(TimeSpan.FromMinutes(1));
                bool aberto = JogoAberto();
                if (aberto && !estavaAberto) abertoDesde = DateTime.UtcNow;
                DateTime agora = DateTime.UtcNow;
                if (Conferir(aberto, estavaAberto, (agora - ultima).TotalMinutes, (agora - abertoDesde).TotalMinutes)) {
                    Rodar();
                    ultima = DateTime.UtcNow;
                }
                estavaAberto = aberto;
            }
        }
    }

    static bool Rodar() {
        try {
            string wow = PastaDoJogo();
            if (wow == null || !Directory.Exists(wow)) throw new Exception("Pasta do jogo nao encontrada.");
            try { AtualizarAddon(wow); } catch (Exception e) { Registrar("Atualizacao do addon falhou: " + e.Message); }
            string faccao = Faccao(wow);
            if (AtualizarPrecos(wow, faccao)) Registrar("Precos atualizados (" + faccao + ").");
            return true;
        } catch (Exception e) {
            Registrar("ERRO: " + e.Message);
            return false;
        }
    }

    // ------------------------------------------------------------ Apoio
    static void Registrar(string t) {
        try {
            Directory.CreateDirectory(DIR);
            if (File.Exists(LOG) && new FileInfo(LOG).Length > 200 * 1024) {
                string[] linhas = File.ReadAllLines(LOG, Encoding.UTF8);
                int de = Math.Max(0, linhas.Length - 300);
                string[] fim = new string[linhas.Length - de];
                Array.Copy(linhas, de, fim, 0, fim.Length);
                File.WriteAllLines(LOG, fim, Encoding.UTF8);
            }
            File.AppendAllText(LOG, DateTime.Now.ToString("dd/MM/yyyy HH:mm:ss") + "  " + t + Environment.NewLine, Encoding.UTF8);
        } catch { }
    }

    // Baixa para a memoria (nunca para a pasta temporaria).
    static byte[] Bytes(string url) {
        if (url.StartsWith("http", StringComparison.OrdinalIgnoreCase))
            url += (url.Contains("?") ? "&" : "?") + "t=" + DateTime.UtcNow.Ticks;
        using (WebClient wc = new WebClient()) {
            wc.Headers.Add("User-Agent", "GuiaForever");
            return wc.DownloadData(url);
        }
    }

    static string Texto(string url) {
        return LerTexto(Bytes(url)).Trim();
    }

    static string LerTexto(byte[] b) {
        using (StreamReader r = new StreamReader(new MemoryStream(b), Encoding.UTF8, true)) return r.ReadToEnd();
    }

    static string LerMarca(string f) {
        try { return File.Exists(f) ? File.ReadAllText(f).Trim() : ""; } catch { return ""; }
    }

    // Troca um arquivo pelo outro (o destino pode existir).
    static void Trocar(string de, string para) {
        if (File.Exists(para)) File.Delete(para);
        File.Move(de, para);
    }

    // config.json: { "wow": "D:\\World of Warcraft\\_forever_" }
    static string PastaDoJogo() {
        string cfg = Path.Combine(DIR, "config.json");
        if (!File.Exists(cfg)) return null;
        Match m = Regex.Match(File.ReadAllText(cfg), "\"wow\"\\s*:\\s*\"((?:[^\"\\\\]|\\\\.)*)\"");
        return m.Success ? Regex.Unescape(m.Groups[1].Value) : null;
    }

    // Faccao salva pelo addon (o arquivo mais novo entre as contas).
    static string Faccao(string wow) {
        string conta = Path.Combine(wow, @"WTF\Account");
        if (!Directory.Exists(conta)) return "Alliance";
        string melhor = null; DateTime quando = DateTime.MinValue;
        foreach (string d in Directory.GetDirectories(conta)) {
            string f = Path.Combine(d, @"SavedVariables\GuiaForever.lua");
            if (File.Exists(f) && File.GetLastWriteTime(f) > quando) { melhor = f; quando = File.GetLastWriteTime(f); }
        }
        if (melhor == null) return "Alliance";
        Match m = Regex.Match(File.ReadAllText(melhor, Encoding.UTF8), "\\[\"faccao\"\\] = \"(\\w+)\"");
        return (m.Success && m.Groups[1].Value == "Horde") ? "Horde" : "Alliance";
    }

    static bool ArquivoDoAddon(string nome) {
        string ext = Path.GetExtension(nome).ToLowerInvariant();
        return ext == ".lua" || ext == ".toc";
    }

    // Decide se confere o GitHub agora. Jogo fechado: so na hora que fecha. Aberto: ao abrir e a cada 15 min.
    // minutos = desde a ultima conferida; aberto_ha = ha quanto tempo o jogo esta aberto.
    // Ao abrir, espera 3 minutos: o jogo le os arquivos do addon logo no comeco, e trocar nessa hora
    // poderia misturar arquivo velho com novo.
    static bool Conferir(bool aberto, bool estavaAberto, double minutos, double abertoHa) {
        if (!aberto) return estavaAberto;
        if (abertoHa < 3) return false;
        return minutos >= 15 || minutos > abertoHa;   // primeira conferida desta vez que o jogo abriu
    }

    static int TesteRitmo(string arquivo) {
        bool ok =
            !Conferir(false, false, 600, 0) &&   // jogo fechado ha horas: nao confere
            !Conferir(true, false, 60, 0) &&     // jogo acabou de abrir: espera carregar
            !Conferir(true, true, 61, 2) &&      // aberto ha 2 min: ainda espera
             Conferir(true, true, 63, 3) &&      // aberto ha 3 min: primeira conferida
            !Conferir(true, true, 5, 8) &&       // conferiu ha 5 min: espera
             Conferir(true, true, 15, 18) &&     // 15 min depois: confere de novo
             Conferir(false, true, 3, 0);        // jogo acabou de fechar: confere
        File.WriteAllText(arquivo, ok ? "ok" : "falhou");
        return ok ? 0 : 1;
    }

    // "Wow", "WowClassic", "Wow-64"... mas nao programas de apoio como o WowVoiceProxy.
    static bool EhOJogo(string nome) {
        if (nome == null || !nome.StartsWith("Wow", StringComparison.OrdinalIgnoreCase)) return false;
        string n = nome.ToLowerInvariant();
        return !n.Contains("voice") && !n.Contains("proxy") && !n.Contains("helper");
    }

    static bool JogoAberto() {
        if (JOGO_TESTE != null) return JOGO_TESTE.Equals("aberto", StringComparison.OrdinalIgnoreCase);
        foreach (Process p in Process.GetProcesses()) {
            try { if (EhOJogo(p.ProcessName)) return true; } catch { }
        }
        return false;
    }

    // ------------------------------------------------------------ Desinstalar
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern int MessageBoxW(IntPtr janela, string texto, string titulo, uint tipo);
    const uint PERGUNTA = 0x4 | 0x20 | 0x40000, AVISO = 0x40 | 0x40000;   // Sim/Nao + ?, i; sempre na frente
    const string RUN = @"Software\Microsoft\Windows\CurrentVersion\Run";
    const string DESINST = @"Software\Microsoft\Windows\CurrentVersion\Uninstall\GuiaForever";

    // real = false nos testes: so mexe nas pastas (nada de registro, tarefas ou outros programas).
    static int Desinstalar(bool sim, bool real) {
        if (!sim && MessageBoxW(IntPtr.Zero, "Remover o Guia Forever do jogo e do computador?", "Guia Forever", PERGUNTA) != 6) return 0;
        if (real) {
            try {
                Type t = Type.GetTypeFromProgID("Schedule.Service");
                object servico = Activator.CreateInstance(t);
                t.InvokeMember("Connect", BindingFlags.InvokeMethod, null, servico, null);
                object raiz = t.InvokeMember("GetFolder", BindingFlags.InvokeMethod, null, servico, new object[] { "\\" });
                foreach (string nome in new string[] { "Guia Forever - Atualizacao", "MagoGuia - Atualizacao", "MagoGuia - Precos do Leilao" }) {
                    try { raiz.GetType().InvokeMember("DeleteTask", BindingFlags.InvokeMethod, null, raiz, new object[] { nome, 0 }); } catch { }
                }
            } catch { }
            try { using (RegistryKey r = Registry.CurrentUser.OpenSubKey(RUN, true)) { if (r != null) r.DeleteValue("GuiaForever", false); } } catch { }
            int eu = Process.GetCurrentProcess().Id;
            foreach (Process p in Process.GetProcessesByName("GuiaForeverAtualizar")) {
                try { if (p.Id != eu) { p.Kill(); p.WaitForExit(3000); } } catch { }
            }
        }
        string wow = PastaDoJogo();
        if (wow != null) {
            try { string addon = Path.Combine(wow, @"Interface\AddOns\GuiaForever"); if (Directory.Exists(addon)) Directory.Delete(addon, true); } catch { }
        }
        if (real) { try { Registry.CurrentUser.DeleteSubKeyTree(DESINST, false); } catch { } }
        // O proprio programa esta rodando de dentro da pasta: sai dela (vai para a pasta temporaria) e apaga o resto.
        try {
            string eu = Assembly.GetExecutingAssembly().Location;
            if (Path.GetDirectoryName(eu).Equals(Path.GetFullPath(DIR).TrimEnd('\\'), StringComparison.OrdinalIgnoreCase))
                File.Move(eu, Path.Combine(Path.GetTempPath(), "GuiaForever-removido-" + Guid.NewGuid().ToString("N").Substring(0, 6) + ".exe"));
        } catch { }
        try { if (Directory.Exists(DIR)) Directory.Delete(DIR, true); } catch { }
        if (!sim) MessageBoxW(IntPtr.Zero, "Guia Forever removido.", "Guia Forever", AVISO);
        return 0;
    }

    // ------------------------------------------------------------ 1. Addon
    static void AtualizarAddon(string wow) {
        string nova = Texto(URL_RAW + "/main/versao.txt");
        if (!Regex.IsMatch(nova, @"^\d+(\.\d+)+$")) return;
        string arqVersao = Path.Combine(DIR, "versao.txt");
        string atual = LerMarca(arqVersao);
        Version vNova, vAtual;
        if (!Version.TryParse(nova, out vNova)) return;
        if (Version.TryParse(atual, out vAtual) && vNova <= vAtual) return;

        string alvo = Path.Combine(wow, @"Interface\AddOns\GuiaForever");
        // Se a pessoa apagou o addon, respeita: nao instala de novo.
        if (!Directory.Exists(alvo)) return;
        // Esta versao ja foi baixada e espera o jogo fechar: nao baixa de novo a cada 15 minutos.
        string pendente = Path.Combine(DIR, "pendente.txt");
        if (JogoAberto() && LerMarca(pendente) == nova) return;

        // A lista de arquivos vem do proprio .toc (so .lua com nome simples; nunca programa).
        string urlAddon = URL_RAW + "/main/addon/GuiaForever/";
        byte[] toc = Bytes(urlAddon + "GuiaForever.toc");
        string tocTexto = LerTexto(toc);
        // O GitHub pode demorar uns minutos para servir todos os arquivos novos: so troca quando o .toc ja e da versao nova.
        if (!Regex.IsMatch(tocTexto, @"(?m)^##\s*Version:\s*" + Regex.Escape(nova) + @"\s*$")) {
            Registrar("Versao " + nova + " ainda chegando no GitHub; tenta de novo depois.");
            return;
        }
        Dictionary<string, byte[]> arquivos = new Dictionary<string, byte[]>(StringComparer.OrdinalIgnoreCase);
        arquivos["GuiaForever.toc"] = toc;
        foreach (string linha in tocTexto.Split('\n')) {
            string n = linha.Trim();
            if (n.Length == 0 || n.StartsWith("#")) continue;
            if (!Regex.IsMatch(n, @"^[A-Za-z0-9_]+\.lua$") || n.Equals("PrecosBlizzard.lua", StringComparison.OrdinalIgnoreCase)) continue;
            arquivos[n] = Bytes(urlAddon + n);
        }
        if (arquivos.Count < 2) throw new Exception("Pacote do addon incompleto.");
        {
            List<string> novos = new List<string>(arquivos.Keys);

            // Com o jogo aberto: so troca se os nomes dos arquivos sao os mesmos (a pessoa recebe no /reload).
            // Se entrou ou saiu arquivo, o jogo so ve isso abrindo de novo: espera fechar.
            if (JogoAberto()) {
                List<string> nn = new List<string>(), na = new List<string>();
                foreach (string f in novos) nn.Add(f.ToLowerInvariant());
                foreach (string f in Directory.GetFiles(alvo)) {
                    string n = Path.GetFileName(f);
                    if (ArquivoDoAddon(n) && !n.Equals("PrecosBlizzard.lua", StringComparison.OrdinalIgnoreCase)) na.Add(n.ToLowerInvariant());
                }
                nn.Sort(StringComparer.Ordinal); na.Sort(StringComparer.Ordinal);
                if (string.Join("|", nn) != string.Join("|", na)) {
                    File.WriteAllText(pendente, nova, Encoding.ASCII);
                    return;
                }
            }

            // Duas fases: copia tudo como .novo e so depois troca (se algo falhar, nada fica pela metade).
            foreach (string n in novos) File.WriteAllBytes(Path.Combine(alvo, n + ".novo"), arquivos[n]);
            foreach (string n in novos) Trocar(Path.Combine(alvo, n + ".novo"), Path.Combine(alvo, n));
            // Arquivos do addon que sairam da versao nova (menos os precos, que sao gerados aqui).
            HashSet<string> ficam = new HashSet<string>(StringComparer.OrdinalIgnoreCase);
            foreach (string n in novos) ficam.Add(n);
            ficam.Add("PrecosBlizzard.lua");
            foreach (string f in Directory.GetFiles(alvo)) {
                string n = Path.GetFileName(f);
                if (ArquivoDoAddon(n) && !ficam.Contains(n)) File.Delete(f);
            }
            File.WriteAllText(arqVersao, nova, Encoding.ASCII);
            try { File.Delete(pendente); } catch { }
            Registrar("Addon atualizado: " + (atual == "" ? "0" : atual) + " -> " + nova + ".");
        }
    }

    // ------------------------------------------------------------ 2. Precos
    static bool AtualizarPrecos(string wow, string faccao) {
        string destino = Path.Combine(wow, @"Interface\AddOns\GuiaForever\PrecosBlizzard.lua");
        if (!Directory.Exists(Path.GetDirectoryName(destino))) return false;
        // So baixa o arquivo grande quando a Blizzard soltou foto nova (ou trocou de faccao).
        string marca = Path.Combine(DIR, "precos-tempo.txt");
        string tempo = Texto(URL_DADOS + "/tempo.txt");
        string assinatura = tempo + " " + faccao;
        if (File.Exists(destino) && LerMarca(marca) == assinatura) return false;
        byte[] dados = Bytes(URL_DADOS + "/precos-" + faccao + ".lua");
        string lua = LerTexto(dados);
        if (!lua.StartsWith("-- Precos") || lua.Length < 1000 || !lua.TrimEnd().EndsWith("}"))
            throw new Exception("Arquivo de precos invalido.");
        string tmp = destino + ".novo";
        File.WriteAllBytes(tmp, dados);
        Trocar(tmp, destino);
        Directory.CreateDirectory(DIR);
        File.WriteAllText(marca, assinatura, Encoding.ASCII);
        return true;
    }
}
