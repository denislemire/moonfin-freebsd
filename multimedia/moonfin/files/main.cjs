const { app, BrowserWindow, net, session, shell } = require('electron')
const { randomUUID } = require('node:crypto')
const http = require('node:http')
const path = require('node:path')
const { Readable } = require('node:stream')
const { pathToFileURL } = require('node:url')

const root = path.join(__dirname, 'web')
const smoke = process.env.MOONFIN_SMOKE === '1'
app.setName('Moonfin')
app.setPath('userData', path.join(app.getPath('appData'), 'Moonfin'))

// Keep a stable HTTP origin for Flutter's browser storage. Only this session
// can fetch assets, even on a shared host. Never proxy media server requests.
const key = randomUUID()
let origin
const server = http.createServer(async (req, res) => {
  if (req.method !== 'GET' || req.headers['x-moonfin-local'] !== key ||
      'http://' + req.headers.host !== origin) return res.writeHead(403).end()
  try {
    const url = new URL(req.url, origin)
    const file = path.resolve(root, decodeURIComponent(url.pathname.slice(1)) || 'index.html')
    if (!file.startsWith(root + path.sep)) return res.writeHead(403).end()
    const response = await net.fetch(pathToFileURL(file).href)
    const mime = { '.mjs': 'text/javascript', '.wasm': 'application/wasm' }
    res.writeHead(200, {
      'Content-Type': mime[path.extname(file)] || response.headers.get('content-type') || 'application/octet-stream',
      'Cache-Control': 'no-store'
    })
    const stream = Readable.fromWeb(response.body)
    res.on('close', () => stream.destroy())
    stream.on('error', () => res.destroy()).pipe(res)
  } catch {
    res.writeHead(404).end()
  }
})

async function test(page) {
  let last = ''
  for (let i = 0; i < 120; i++) {
    await new Promise(resolve => setTimeout(resolve, 500))
    const text = await page.executeJavaScript(`
      if (!document.getElementById('moonfin-loader')) {
        document.querySelector('flt-semantics-placeholder')?.click()
      }
      document.body.innerText
    `)
    if (text !== last) {
      console.log('Setup screen', text.slice(0, 300))
      last = text
    }
    if (text.includes('Add Server') && text.includes(require('./web/version.json').version)) {
      console.log('PASS Moonfin Add Server and release version')
      return app.quit()
    }
  }
  throw new Error('Moonfin did not reach server setup with the expected version')
}

let win
async function start() {
  origin = 'http://127.0.0.1:' + server.address().port
  session.defaultSession.webRequest.onBeforeSendHeaders((details, done) => {
    const headers = details.requestHeaders
    if (details.url.startsWith(origin + '/')) headers['X-Moonfin-Local'] = key
    done({ requestHeaders: headers })
  })
  session.defaultSession.setPermissionRequestHandler((_, permission, respond) => {
    respond(['fullscreen', 'local-network-access', 'local-network', 'loopback-network'].includes(permission))
  })
  win = new BrowserWindow({
    width: 1280, height: 800, backgroundColor: '#101010',
    icon: path.join(root, 'icons/Icon-512.png'),
    webPreferences: { sandbox: true, contextIsolation: true, nodeIntegration: false }
  })
  win.removeMenu()
  const page = win.webContents
  page.on('will-navigate', event => event.preventDefault())
  page.setWindowOpenHandler(({ url }) => {
    if (/^https?:\/\//i.test(url)) shell.openExternal(url).catch(console.error)
    return { action: 'deny' }
  })
  if (smoke) page.on('console-message', event => {
    if (event.level === 'error') console.error(event.message.slice(0, 300))
  })
  await win.loadURL(origin + '/')
  if (smoke) await test(page)
}

function fail(error) {
  console.error(error)
  app.exit(1)
}
if (!app.requestSingleInstanceLock()) app.quit()
else {
  app.on('second-instance', () => win?.focus())
  app.on('window-all-closed', () => app.quit())
  app.whenReady().then(() => {
    server.on('error', fail).listen(smoke ? 0 : 38479, '127.0.0.1', () => start().catch(fail))
  }).catch(fail)
}
