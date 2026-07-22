// FrameGrab Setup - Self-extracting installer
using System;
using System.Diagnostics;
using System.IO;
using System.IO.Compression;
using System.Security.Principal;
using System.Text;
using System.Windows.Forms;

class FrameGrabSetup
{
    static readonly byte[] MARKER = Encoding.ASCII.GetBytes("__ZIP_START__");

    [STAThread]
    static void Main()
    {
        // Auto-elevate to admin
        if (!IsAdministrator())
        {
            try
            {
                var psi = new ProcessStartInfo
                {
                    FileName = Application.ExecutablePath,
                    UseShellExecute = true,
                    Verb = "runas"
                };
                Process.Start(psi);
            }
            catch
            {
                // User declined UAC
                MessageBox.Show("Administrator permission is required to install FrameGrab.\n\n需要管理员权限才能安装。",
                    "FrameGrab Setup", MessageBoxButtons.OK, MessageBoxIcon.Warning);
            }
            return;
        }

        try
        {
            string exePath = Application.ExecutablePath;
            byte[] allBytes = File.ReadAllBytes(exePath);

            int zipStart = FindMarker(allBytes, MARKER);
            if (zipStart < 0)
            {
                MessageBox.Show("Installer is corrupted.", "FrameGrab", MessageBoxButtons.OK, MessageBoxIcon.Error);
                return;
            }

            int zipOffset = zipStart + MARKER.Length;
            int zipLength = allBytes.Length - zipOffset;

            string tempDir = Path.Combine(Path.GetTempPath(), "FrameGrab_" + Guid.NewGuid().ToString("N").Substring(0, 8));
            Directory.CreateDirectory(tempDir);

            string zipFile = Path.Combine(tempDir, "payload.zip");
            using (var fs = new FileStream(zipFile, FileMode.Create))
            {
                fs.Write(allBytes, zipOffset, zipLength);
            }

            ZipFile.ExtractToDirectory(zipFile, tempDir);
            File.Delete(zipFile);

            string setupPs1 = Path.Combine(tempDir, "setup.ps1");
            if (!File.Exists(setupPs1))
            {
                MessageBox.Show("setup.ps1 not found.", "FrameGrab", MessageBoxButtons.OK, MessageBoxIcon.Error);
                return;
            }

            // Already admin, run PS1 directly (no nested elevation needed)
            var psi2 = new ProcessStartInfo
            {
                FileName = "powershell.exe",
                Arguments = "-NoProfile -ExecutionPolicy Bypass -File \"" + setupPs1 + "\"",
                UseShellExecute = true,
                WindowStyle = ProcessWindowStyle.Normal
            };

            var proc = Process.Start(psi2);
            proc.WaitForExit();

            try { Directory.Delete(tempDir, true); } catch { }
        }
        catch (Exception ex)
        {
            MessageBox.Show("Installation failed:\n" + ex.Message, "FrameGrab", MessageBoxButtons.OK, MessageBoxIcon.Error);
        }
    }

    static bool IsAdministrator()
    {
        using (var identity = WindowsIdentity.GetCurrent())
        {
            var principal = new WindowsPrincipal(identity);
            return principal.IsInRole(WindowsBuiltInRole.Administrator);
        }
    }

    static int FindMarker(byte[] data, byte[] marker)
    {
        for (int i = 0; i <= data.Length - marker.Length; i++)
        {
            bool found = true;
            for (int j = 0; j < marker.Length; j++)
            {
                if (data[i + j] != marker[j]) { found = false; break; }
            }
            if (found) return i;
        }
        return -1;
    }
}
