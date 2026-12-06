# url-check

Status code, response time and redirects for a list of URLs. --watch turns it into a tiny uptime monitor.

Requests each URL and prints the status code, response time and where it redirects to. Give it a text file with one URL per line to check a whole list. `--watch` keeps running and prints one line per round while everything is up, and the details when something goes down.

## Usage

```
url-check mysite.com
url-check https://api.mysite.com/health https://mysite.com
url-check sites.txt --watch 60
```

## Notes

- Lines starting with `#` in the list file are ignored.
- URLs without a scheme get `https://`.
- Exit code 1 if any URL failed (single run).

## Install

Download `url-check.cmd` (or clone the repo) and run it from a terminal. Put it in a folder that is on your PATH to call it from anywhere. Windows 10 and 11, nothing else to install.

---

Part of a set of small Windows tools. More on [my profile](https://github.com/VwcDev). MIT licensed.
