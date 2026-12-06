@echo off
setlocal

:: url-check.cmd <url | list.txt> [...] [--watch seconds]
:: Hits each URL and prints the status code, response time and where
:: it redirects to. Give it a text file with one URL per line to check
:: a whole list. --watch keeps going and only shouts when something
:: is down - a tiny uptime monitor for your sites and APIs.
::
::   url-check mysite.com
::   url-check https://api.mysite.com/health https://mysite.com
::   url-check sites.txt --watch 60
::
:: Exit code 1 if any URL failed (single run).

if "%~1"=="" (
    echo usage: %~n0 ^<url ^| list.txt^> [...] [--watch seconds]
    exit /b 1
)
set "LIST="
:collect
if "%~1"=="" goto run
set "LIST=%LIST%|%~1"
shift
goto collect

:run
powershell -NoProfile -Command ^
  "[Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor 3072;" ^
  "$a = @($env:LIST -split '\|' | Where-Object { $_ }); $watch = 0; $urls = @();" ^
  "for ($i = 0; $i -lt $a.Count; $i++) { $x = $a[$i]; if ($x -eq '--watch') { $watch = [int]$a[$i+1]; $i++ } elseif (Test-Path -LiteralPath $x -PathType Leaf) { $urls += @(Get-Content -LiteralPath $x | ForEach-Object { $_.Trim() } | Where-Object { $_ -and -not $_.StartsWith('#') }) } else { $urls += $x } };" ^
  "function Check($u) { if ($u -notmatch '^https?://') { $u = 'https://' + $u }; $sw = [Diagnostics.Stopwatch]::StartNew();" ^
  "  try { $r = [Net.WebRequest]::Create($u); $r.Timeout = 10000; $r.UserAgent = 'url-check'; $resp = $r.GetResponse(); $code = [int]$resp.StatusCode; $final = $resp.ResponseUri.AbsoluteUri; $resp.Close() }" ^
  "  catch { $ex = $_.Exception; while ($ex.InnerException -and -not $ex.Response) { $ex = $ex.InnerException }; if ($ex.Response) { $code = [int]$ex.Response.StatusCode; $final = $u } else { $code = 0; $final = [string]$ex.Status } };" ^
  "  $sw.Stop(); [pscustomobject]@{ Url = $u; Code = $code; Ms = $sw.ElapsedMilliseconds; Final = $final } };" ^
  "function Show($r) { $col = if ($r.Code -ge 200 -and $r.Code -lt 300) { 'Green' } elseif ($r.Code -ge 300 -and $r.Code -lt 400) { 'Cyan' } else { 'Red' };" ^
  "  $c = if ($r.Code) { $r.Code } else { 'ERR' }; $extra = if ($r.Final -and $r.Final -ne $r.Url -and $r.Final -ne ($r.Url + '/')) { '  -> ' + $r.Final } else { '' };" ^
  "  Write-Host ('  {0,-4} {1,6} ms  {2}{3}' -f $c, $r.Ms, $r.Url, $extra) -ForegroundColor $col };" ^
  "function Failed($res) { @($res | Where-Object { $_.Code -lt 200 -or $_.Code -ge 400 }) };" ^
  "if (-not $urls.Count) { Write-Host '  no urls given'; exit 1 };" ^
  "if (-not $watch) { $res = @($urls | ForEach-Object { Check $_ }); $res | ForEach-Object { Show $_ }; exit [int]((Failed $res).Count -gt 0) };" ^
  "Write-Host ('  checking {0} url(s) every {1}s - ctrl+c to stop' -f $urls.Count, $watch);" ^
  "while ($true) { $res = @($urls | ForEach-Object { Check $_ }); $fail = Failed $res; $t = Get-Date -Format 'yyyy-MM-dd HH:mm:ss';" ^
  "  if ($fail.Count) { Write-Host ('[{0}] {1} down' -f $t, $fail.Count) -ForegroundColor Red; $fail | ForEach-Object { Show $_ } } else { Write-Host ('[{0}] all {1} up, avg {2:N0} ms' -f $t, $res.Count, ($res | Measure-Object Ms -Average).Average) -ForegroundColor Green };" ^
  "  Start-Sleep -Seconds $watch }"
exit /b %errorlevel%
