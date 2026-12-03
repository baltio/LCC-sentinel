"""Test rapide de l'appli avant une version (TESTER_APPLI.bat).

Ouvre LCC sentinel 4.html (puis LCC OSC.html et LCC Sentinel Mustering.html) dans Chrome ou Edge
sans fenêtre, passe sur chaque page, relève les erreurs JavaScript et fait une capture de chaque
page. Quelques contrôles de fonctions clés sont faits en plus (LOG, filtre, équipes, rapport).

    python lanceur/smoke_test.py            -> rapport dans la console, captures dans %TEMP%
    python lanceur/smoke_test.py --keep     -> garde le profil navigateur de test

Code de sortie 0 = OK, 1 = erreurs JavaScript ou contrôle en échec, 2 = test impossible.
Besoin : Python 3, module websockets (pip install websockets), Chrome ou Edge.
Aucune donnée réelle n'est touchée : profil navigateur temporaire, mode Standalone (pas de serveur).
"""
import asyncio, base64, functools, http.server, json, os, shutil, socket, subprocess, sys, tempfile, threading, time, urllib.request
from datetime import datetime

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MAIN = 'LCC sentinel 4.html'
OTHERS = ['LCC OSC.html', 'LCC Sentinel Mustering.html']
# Messages console sans rapport avec l'appli testée (pas de serveur pendant le test, etc.).
IGNORE = ('WebSocket', 'ERR_CONNECTION_REFUSED', 'favicon', 'net::ERR_', 'Failed to load resource',
          'serviceWorker', 'ServiceWorker', 'service worker', 'wss://', 'ws://')

try:
    sys.stdout.reconfigure(encoding='utf-8', errors='replace')
except Exception:
    pass

try:
    import websockets
except ImportError:
    print('[X] Module Python "websockets" absent : pip install websockets')
    sys.exit(2)


def free_port():
    with socket.socket() as s:
        s.bind(('127.0.0.1', 0))
        return s.getsockname()[1]


def find_browser():
    cands = [
        os.path.expandvars(r'%ProgramFiles%\Google\Chrome\Application\chrome.exe'),
        os.path.expandvars(r'%ProgramFiles(x86)%\Google\Chrome\Application\chrome.exe'),
        os.path.expandvars(r'%LocalAppData%\Google\Chrome\Application\chrome.exe'),
        os.path.expandvars(r'%ProgramFiles(x86)%\Microsoft\Edge\Application\msedge.exe'),
        os.path.expandvars(r'%ProgramFiles%\Microsoft\Edge\Application\msedge.exe'),
        '/usr/bin/google-chrome', '/usr/bin/chromium',
    ]
    return next((c for c in cands if os.path.exists(c)), None)


class Quiet(http.server.SimpleHTTPRequestHandler):
    def log_message(self, *a):
        pass


class CDP:
    def __init__(self, ws):
        self.ws, self.n, self.pending, self.events = ws, 0, {}, []

    async def pump(self):
        async for raw in self.ws:
            m = json.loads(raw)
            if 'id' in m and m['id'] in self.pending:
                self.pending.pop(m['id']).set_result(m)
            else:
                self.events.append(m)

    async def call(self, method, params=None, timeout=60):
        self.n += 1
        fut = asyncio.get_event_loop().create_future()
        self.pending[self.n] = fut
        await self.ws.send(json.dumps({'id': self.n, 'method': method, 'params': params or {}}))
        return await asyncio.wait_for(fut, timeout)

    async def js(self, expr, timeout=60):
        r = await self.call('Runtime.evaluate', {'expression': expr, 'awaitPromise': True, 'returnByValue': True}, timeout)
        res = r.get('result', {})
        if 'exceptionDetails' in res:
            d = res['exceptionDetails']
            raise RuntimeError((d.get('exception') or {}).get('description') or d.get('text'))
        return (res.get('result') or {}).get('value')

    async def shot(self, path):
        r = await self.call('Page.captureScreenshot', {'format': 'png'})
        with open(path, 'wb') as f:
            f.write(base64.b64decode(r['result']['data']))

    def errors(self, since=0):
        out = []
        for m in self.events[since:]:
            p = m.get('params', {})
            if m.get('method') == 'Runtime.exceptionThrown':
                d = p.get('exceptionDetails', {})
                out.append('EXCEPTION ' + ((d.get('exception') or {}).get('description') or d.get('text') or '?').split('\n')[0]
                           + f" (ligne {d.get('lineNumber', '?')})")
            elif m.get('method') == 'Runtime.consoleAPICalled' and p.get('type') == 'error':
                txt = ' '.join(str(a.get('value', a.get('description', ''))) for a in p.get('args', []))
                out.append('console.error ' + txt[:300])
            elif m.get('method') == 'Log.entryAdded' and p.get('entry', {}).get('level') == 'error':
                out.append('log ' + p['entry'].get('text', '')[:300])
        return [e for e in out if not any(k in e for k in IGNORE)]


CHECKS = r"""
(async () => {
  const res = {};
  const ok = (k, v) => { res[k] = v ? 'OK' : 'ECHEC'; };
  const n0 = CharcotSentinel.logEntries.length;
  CharcotSentinel.log('TEST', 'Smoke test A', 'FIRE');
  CharcotSentinel.log('TEST', 'Smoke test B', 'FLOOD');
  const ids = CharcotSentinel.logEntries.slice(-2).map(e => e.id);
  ok('log: 2 entrées ajoutées', CharcotSentinel.logEntries.length === n0 + 2);
  ok('log: identifiants uniques', ids[0] !== ids[1]);
  CharcotSentinel.navigateTo('log');
  LogModule.setCategorySelection(false);
  ok('LOG: tout décocher (types) -> 0 ligne', LogModule.getFilteredEntries().length === 0);
  LogModule.toggleCategory('FLOOD', true);
  ok('LOG: filtre FLOOD', LogModule.getFilteredEntries().every(e => e.category === 'FLOOD') && LogModule.getFilteredEntries().length >= 1);
  LogModule.setCategorySelection(true);
  ok('LOG: tout cocher (types)', LogModule.getFilteredEntries().length === CharcotSentinel.logEntries.length);
  LogModule.toggleSelectAllVisible(true);
  ok('LOG: cocher toutes les lignes', LogModule.getSelectedEntries().length === CharcotSentinel.logEntries.length);
  LogModule.clearSelection();
  ok('LOG: décocher toutes les lignes', LogModule.getSelectedEntries().length === 0);
  const csv = 'Timestamp,Time,User,Action,Category,Emergency\n2026-01-01T10:00:00.000Z,10:00:00,"X","Ligne \x22\x22importée\x22\x22",FIRE,NONE';
  const parsed = LogModule.parseLogFile(csv, 'x.csv');
  ok('LOG: import CSV', parsed.entries.length === 1 && parsed.entries[0].action === 'Ligne "importée"');
  const arch = LogArchiveModule.buildArchive('DRILL', { withSnapshot: false });
  const back = LogModule.parseLogFile(JSON.stringify(arch), 'a.json');
  ok('LOG: export archive -> réimport', back.entries.length === CharcotSentinel.logEntries.length);
  if (typeof FireModule !== 'undefined' && FireModule.fireTeams && FireModule.fireTeams[0]) {
    const t = FireModule.fireTeams[0];
    const before = (t.notes || []).length;
    FireModule.updateLoc(t.id, 'Smoke test zone');
    ok('FIRE: déplacement noté dans la card', (t.notes || []).length === before + 1);
  }
  try { CharcotSentinel.navigateTo('report'); ReportModule.render(); ok('RAPPORT: affichage', true); }
  catch (e) { res['RAPPORT: affichage'] = 'ECHEC ' + e; }
  return res;
})()
"""


async def run_page(browser_port, url, outdir, prefix, full):
    tabs = json.loads(urllib.request.urlopen(f'http://127.0.0.1:{browser_port}/json').read())
    page = next(t for t in tabs if t.get('type') == 'page')
    async with websockets.connect(page['webSocketDebuggerUrl'], max_size=100_000_000) as ws:
        cdp = CDP(ws)
        pump = asyncio.ensure_future(cdp.pump())
        for d in ('Runtime.enable', 'Log.enable', 'Page.enable'):
            await cdp.call(d)
        await cdp.call('Emulation.setDeviceMetricsOverride', {'width': 1600, 'height': 900, 'deviceScaleFactor': 1, 'mobile': False})
        await cdp.call('Page.navigate', {'url': url})
        report = {'pages': [], 'checks': {}, 'errors': []}
        # Attendre le démarrage (écran d'accueil ~10-15 s)
        t0 = time.time()
        ready_expr = "typeof CharcotSentinel !== 'undefined' && !!CharcotSentinel.state" if full else "document.readyState === 'complete'"
        while time.time() - t0 < 60:
            try:
                if await cdp.js(ready_expr):
                    break
            except Exception:
                pass
            await asyncio.sleep(0.5)
        else:
            report['errors'].append('Appli non démarrée après 60 s')
        await asyncio.sleep(16 if full else 6)
        hide = """document.querySelectorAll('#login-overlay, .modal-overlay, [id*="splash"]').forEach(n => n.style.display = 'none'); true"""
        try:
            await cdp.js(hide)
        except Exception:
            pass
        if full:
            pages = await cdp.js("Array.from(document.querySelectorAll('.page[id^=\"page-\"]')).map(p => p.id.slice(5))") or []
            for p in pages:
                n = len(cdp.events)
                try:
                    await cdp.js(f"CharcotSentinel.navigateTo({json.dumps(p)}); true")
                    await asyncio.sleep(1.5)
                    await cdp.js(hide)
                    active = await cdp.js(f"document.getElementById('page-{p}').classList.contains('active')")
                except Exception as e:
                    active = False
                    report['errors'].append(f'page {p}: {e}')
                await cdp.shot(os.path.join(outdir, f'{prefix}_{p}.png'))
                errs = cdp.errors(n)
                report['pages'].append((p, bool(active), errs))
            try:
                report['checks'] = await cdp.js(CHECKS, timeout=90) or {}
            except Exception as e:
                report['checks'] = {'contrôles': f'ECHEC {e}'}
            await asyncio.sleep(1)
            await cdp.shot(os.path.join(outdir, f'{prefix}_zz_after_checks.png'))
        else:
            await cdp.shot(os.path.join(outdir, f'{prefix}.png'))
        report['errors'] += cdp.errors(0) if not full else [e for p in report['pages'] for e in p[2]] + cdp.errors(0)
        report['errors'] = list(dict.fromkeys(report['errors']))
        pump.cancel()
        return report


def main():
    keep = '--keep' in sys.argv
    browser = find_browser()
    if not browser:
        print('[X] Chrome / Edge introuvable')
        return 2
    stamp = datetime.now().strftime('%Y%m%d_%H%M%S')
    outdir = os.path.join(tempfile.gettempdir(), 'sentinel_smoke', stamp)
    os.makedirs(outdir, exist_ok=True)
    http_port = free_port()
    srv = http.server.ThreadingHTTPServer(('127.0.0.1', http_port), functools.partial(Quiet, directory=ROOT))
    threading.Thread(target=srv.serve_forever, daemon=True).start()

    failed = False
    results = []
    for name in [MAIN] + OTHERS:
        if not os.path.exists(os.path.join(ROOT, name)):
            continue
        prof = tempfile.mkdtemp(prefix='sentinel_smoke_prof_')
        cdp_port = free_port()
        proc = subprocess.Popen([browser, '--headless=new', f'--user-data-dir={prof}', f'--remote-debugging-port={cdp_port}',
                                 '--no-first-run', '--no-default-browser-check', '--window-size=1600,900', 'about:blank'],
                                stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        try:
            for _ in range(60):
                try:
                    urllib.request.urlopen(f'http://127.0.0.1:{cdp_port}/json', timeout=1)
                    break
                except Exception:
                    time.sleep(0.5)
            url = f'http://127.0.0.1:{http_port}/' + urllib.request.pathname2url(name)
            prefix = os.path.splitext(name)[0].replace(' ', '_')
            print(f'… {name}')
            rep = asyncio.run(run_page(cdp_port, url, outdir, prefix, name == MAIN))
            results.append((name, rep))
        except Exception as e:
            results.append((name, {'pages': [], 'checks': {}, 'errors': [f'test interrompu : {e}']}))
        finally:
            proc.terminate()
            try:
                proc.wait(10)
            except Exception:
                proc.kill()
            if not keep:
                shutil.rmtree(prof, ignore_errors=True)
    srv.shutdown()

    print('\n================ RÉSULTAT ================')
    for name, rep in results:
        print(f'\n■ {name}')
        for p, active, errs in rep['pages']:
            flag = 'OK ' if active and not errs else 'XX '
            if not active or errs:
                failed = True
            print(f'  {flag} page {p}' + ('' if active else '  (page non affichée)'))
        for k, v in (rep['checks'] or {}).items():
            if v != 'OK':
                failed = True
            print(f"  {'OK ' if v == 'OK' else 'XX '} {k}" + ('' if v == 'OK' else f' -> {v}'))
        if rep['errors']:
            failed = True
            print('  Erreurs JavaScript :')
            for e in rep['errors'][:30]:
                print('    - ' + e)
        elif not rep['pages']:
            print('  OK  aucune erreur JavaScript')
    print(f'\nCaptures : {outdir}')
    print('\n>>> ' + ('ÉCHEC — ne pas publier cette version avant correction' if failed else 'TOUT EST OK'))
    return 1 if failed else 0


if __name__ == '__main__':
    sys.exit(main())
