// Guia Forever - lancador invisivel do atualizador.
// Substitui os antigos .vbs: abre o GuiaForeverAtualizar.ps1 sem janela nenhuma.
// Se o atualizador nao existir, sai em silencio (nunca mostra erro na tela).
using System;
using System.Diagnostics;
using System.IO;

class Lancador {
    static void Main(string[] a) {
        try {
            string pasta = AppDomain.CurrentDomain.BaseDirectory;
            string ps1 = Path.Combine(pasta, "GuiaForeverAtualizar.ps1");
            if (!File.Exists(ps1)) return;
            string args = "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File \"" + ps1 + "\"";
            foreach (string x in a) {
                string v = x.Replace("\"", "");
                args += v.IndexOf(' ') >= 0 ? " \"" + v + "\"" : " " + v;
            }
            string exe = Path.Combine(Environment.SystemDirectory, @"WindowsPowerShell\v1.0\powershell.exe");
            ProcessStartInfo si = new ProcessStartInfo(exe, args);
            si.UseShellExecute = false;
            si.CreateNoWindow = true;
            si.WindowStyle = ProcessWindowStyle.Hidden;
            si.WorkingDirectory = pasta;
            Process.Start(si);
        } catch { }
    }
}
