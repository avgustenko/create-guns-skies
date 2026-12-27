# Общие функции установщика Create • Guns • Skies
$ErrorActionPreference = 'Stop'
try { [Console]::OutputEncoding = [System.Text.Encoding]::UTF8 } catch {}
try { $ProgressPreference = 'SilentlyContinue' } catch {}

$script:RepoRoot = Split-Path -Parent $PSScriptRoot

function Get-PackManifest {
    $path = Join-Path $script:RepoRoot 'manifest\pack.json'
    if (-not (Test-Path -LiteralPath $path)) { throw "Не найден manifest\pack.json рядом со скриптами. Распакуйте архив целиком." }
    return (Get-Content -LiteralPath $path -Raw -Encoding UTF8 | ConvertFrom-Json)
}

function Get-CacheDir {
    $dir = Join-Path $env:TEMP 'CreateGunsSkies\cache'
    if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Force -Path $dir | Out-Null }
    return $dir
}

function Write-Step([string]$Text) {
    Write-Host ""
    Write-Host "==> $Text" -ForegroundColor Cyan
}

if (-not ('CgsDownloader' -as [type])) {
    Add-Type -ReferencedAssemblies 'System.Net.Http' -TypeDefinition @"
using System;
using System.IO;
using System.Net;
using System.Net.Http;
using System.Security.Cryptography;
using System.Threading.Tasks;

public static class CgsDownloader
{
    public static string Sha1(string path)
    {
        using (var sha = SHA1.Create())
        using (var fs = File.OpenRead(path))
        {
            var hash = sha.ComputeHash(fs);
            return BitConverter.ToString(hash).Replace("-", "").ToLowerInvariant();
        }
    }

    public static void Download(string url, string dest, long size, string sha1)
    {
        sha1 = sha1.ToLowerInvariant();
        if (File.Exists(dest) && new FileInfo(dest).Length == size && Sha1(dest) == sha1) return;
        Directory.CreateDirectory(Path.GetDirectoryName(dest));
        Exception last = null;
        for (int attempt = 0; attempt < 4; attempt++)
        {
            try { DownloadOnce(url, dest, size, sha1).GetAwaiter().GetResult(); return; }
            catch (Exception e) { last = e; System.Threading.Thread.Sleep(1500); }
        }
        throw new Exception("Не удалось скачать " + url + ": " + last.Message, last);
    }

    private static async Task DownloadOnce(string url, string dest, long size, string sha1)
    {
        string tmp = dest + ".part";
        using (var client = new HttpClient())
        {
            client.Timeout = TimeSpan.FromMinutes(15);
            client.DefaultRequestHeaders.UserAgent.ParseAdd("CreateGunsSkies/1.0");
            int threads = (size >= 4L * 1024 * 1024) ? 8 : 1;
            if (threads == 1)
            {
                using (var resp = await client.GetAsync(url, HttpCompletionOption.ResponseHeadersRead))
                {
                    resp.EnsureSuccessStatusCode();
                    using (var fs = new FileStream(tmp, FileMode.Create, FileAccess.Write, FileShare.None))
                        await resp.Content.CopyToAsync(fs);
                }
            }
            else
            {
                long chunk = (size + threads - 1) / threads;
                string[] parts = new string[threads];
                var tasks = new Task[threads];
                for (int i = 0; i < threads; i++)
                {
                    int idx = i;
                    long start = idx * chunk;
                    long end = Math.Min(size, (idx + 1) * chunk) - 1;
                    parts[idx] = tmp + "." + idx;
                    tasks[idx] = Task.Run(async () =>
                    {
                        Exception last = null;
                        for (int a = 0; a < 4; a++)
                        {
                            try
                            {
                                using (var req = new HttpRequestMessage(HttpMethod.Get, url))
                                {
                                    req.Headers.Range = new System.Net.Http.Headers.RangeHeaderValue(start, end);
                                    using (var resp = await client.SendAsync(req, HttpCompletionOption.ResponseHeadersRead))
                                    {
                                        if (resp.StatusCode != HttpStatusCode.PartialContent && resp.StatusCode != HttpStatusCode.OK)
                                            throw new Exception("HTTP " + (int)resp.StatusCode);
                                        byte[] data = await resp.Content.ReadAsByteArrayAsync();
                                        long expected = end - start + 1;
                                        if (data.Length != expected) throw new Exception("short read " + data.Length + " != " + expected);
                                        File.WriteAllBytes(parts[idx], data);
                                        return;
                                    }
                                }
                            }
                            catch (Exception e) { last = e; }
                            await Task.Delay(1200);
                        }
                        throw new Exception("Range download failed: " + last.Message, last);
                    });
                }
                await Task.WhenAll(tasks);
                using (var outFs = new FileStream(tmp, FileMode.Create, FileAccess.Write, FileShare.None))
                {
                    for (int i = 0; i < threads; i++)
                    {
                        byte[] b = File.ReadAllBytes(parts[i]);
                        await outFs.WriteAsync(b, 0, b.Length);
                        File.Delete(parts[i]);
                    }
                }
            }
        }
        if (new FileInfo(tmp).Length != size || Sha1(tmp) != sha1)
        {
            try { File.Delete(tmp); } catch {}
            throw new Exception("Проверка SHA1/размера не пройдена");
        }
        if (File.Exists(dest)) File.Delete(dest);
        File.Move(tmp, dest);
    }
}
"@
}

function Get-CachedFile {
    param([Parameter(Mandatory=$true)]$Item, [Parameter(Mandatory=$true)][string]$CacheDir)
    $dest = Join-Path $CacheDir $Item.filename
    [CgsDownloader]::Download([string]$Item.url, $dest, [int64]$Item.size, [string]$Item.sha1)
    return $dest
}

function Copy-PackConfigs {
    param([Parameter(Mandatory=$true)][string]$GameDir)
    $src = Join-Path $script:RepoRoot 'config'
    $dst = Join-Path $GameDir 'config'
    if (-not (Test-Path -LiteralPath $dst)) { New-Item -ItemType Directory -Force -Path $dst | Out-Null }
    Copy-Item -Path (Join-Path $src '*') -Destination $dst -Recurse -Force
}
