import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import QtQuick.Controls as QQC
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// "Connections" panel: lists and edits NetworkManager connections (wired, Wi-Fi, VPN,
// Bluetooth networking) and manages Bluetooth devices. All the real work is
// done by backend.sh (nmcli / bluetoothctl), called with argument lists,
// never through a shell. Network and device names are untrusted text:
// every Text uses PlainText.
//
// Open:  omarchy-shell shell toggle miguel.connections
Item {
  id: root

  property var shell: null
  property var manifest: null

  property bool opened: false
  property string view: "list"          // "list" | "edit" | "ip" | "hw" | "about" | "vpnAdd" | "ethAdd"
  property var net: ({ connections: [], devices: [], bluetooth: [], wifiNetworks: [], wifiHwBlocked: false, wifiEnabled: false, wifiPresent: true, btPresent: false, btPowered: false })
  property bool loadingState: false
  property bool scanning: false
  property bool wifiScanning: false
  property string wifiAsk: ""            // SSID being connected to from the dialog (empty for a hidden network)
  // Wi-Fi connect dialog: "" (closed), "psk" (password), "eap" (enterprise,
  // 802.1X) or "hidden" (hidden network: name and security typed by hand).
  property string wifiForm: ""
  property string wifiFormSec: "wpa-psk"  // hidden network: security type
  property string wifiFormEap: "peap"
  property string wifiFormPhase2: "mschapv2"
  property bool wifiFormSystemCa: true
  property string wifiFormCa: ""          // the network's own CA file, when the system's authorities are off
  property bool pwBusy: false            // connecting with the typed password
  property string pwError: ""            // error shown inside the dialog

  function wifiIcon(signal) {
    return signal >= 75 ? "󰤨" : signal >= 50 ? "󰤥" : signal >= 25 ? "󰤢" : "󰤟"
  }

  // Visible networks not saved yet (saved ones show up as connections).
  function newNetworks() {
    return (root.net.wifiNetworks || []).filter(function(n) { return !n.saved })
  }

  function wifiSubtitle(n) {
    var parts = [n.signal + "%"]
    parts.push(n.secured ? n.security.replace(/\s+/g, " ") : root.t("openNetwork"))
    if (n.bands && n.bands.length) parts.push(n.bands.join(" / "))
    return parts.join(" · ")
  }

  // Display name of a connection: "Profile (SSID)" when the profile has another name.
  function displayName(c) {
    if (!c) return ""
    return c.kind === "wifi" && c.ssid && c.ssid !== c.name ? c.name + " (" + c.ssid + ")" : c.name
  }

  // Visible network matching a saved Wi-Fi connection (by SSID).
  function networkFor(c) {
    if (c.kind !== "wifi") return null
    var ssid = c.ssid || c.name
    return (root.net.wifiNetworks || []).filter(function(n) { return n.ssid === ssid })[0] || null
  }

  // Network info line in the password dialog (security and signal).
  function pwNetworkInfo() {
    var n = (root.net.wifiNetworks || []).filter(function(x) { return x.ssid === root.wifiAsk })[0]
    if (!n) return ""
    return root.t("networkInfo").arg(n.security.replace(/\s+/g, " ")).arg(n.signal)
  }

  // form: "psk", "eap" or "hidden" (empty ssid).
  function askPassword(ssid, form) {
    root.wifiAsk = ssid
    root.wifiForm = form || "psk"
    root.wifiFormSec = "wpa-psk"
    root.wifiFormEap = "peap"
    root.wifiFormPhase2 = "mschapv2"
    root.wifiFormSystemCa = true
    root.wifiFormCa = ""
    root.pwBusy = false
    root.pwError = ""
    pwField.text = ""; ssidField.text = ""; identityField.text = ""; domainField.text = ""
    pwShow.checked = false
    Qt.callLater(function() { var l = root.wifiFormList(); if (l.length) l[0].forceActiveFocus() })
  }

  function closePassword() {
    // While connecting: "Cancel" stops the connection in progress.
    if (root.pwBusy) { root.wifiCancel(root.wifiFormSsid()); return }
    pwField.text = ""
    root.pwError = ""
    root.wifiAsk = ""
    root.wifiForm = ""
    keyCatcher.forceActiveFocus()
  }

  function wifiFormSsid() { return root.wifiForm === "hidden" ? ssidField.text.trim() : root.wifiAsk }
  // Security of the dialog's network: chosen (hidden) or the one the network announces.
  function wifiFormSecurity() { return root.wifiForm === "hidden" ? root.wifiFormSec : root.wifiForm === "eap" ? "wpa-eap" : "wpa-psk" }

  // Visible fields of the dialog, in Tab order.
  function wifiFormList() {
    var l = []
    if (ssidField.visible) l.push(ssidField)
    if (secSelect.visible) l.push(secSelect)
    if (eapSelect.visible) l.push(eapSelect, phase2Select, identityField)
    if (pwField.visible) l.push(pwField)
    if (systemCaSwitch.visible) l.push(systemCaSwitch)
    if (caPick.visible) l.push(caPick)
    if (domainField.visible) l.push(domainField)
    return l
  }
  function wifiFormNext(item, step) {
    var l = root.wifiFormList(), i = l.indexOf(item)
    return l.length ? l[(i + step + l.length) % l.length] : item
  }
  function wifiFormReady() {
    var sec = root.wifiFormSecurity(), pw = pwField.text
    if (root.wifiFormSsid() === "" || root.wifiFormSsid().length > 32) return false
    if (sec === "open") return true
    if (sec === "wpa-eap") return identityField.text.trim() !== "" && pw !== "" && root.wifiFormServerChecked()
    return (pw.length >= 8 && pw.length <= 63) || /^[0-9A-Fa-f]{64}$/.test(pw)
  }
  // Enterprise: the password only goes to a server that proves who it is (its
  // domain, and the system's authorities or the network's own CA).
  function wifiFormServerChecked() {
    return domainField.text.trim() !== "" && (root.wifiFormSystemCa || root.wifiFormCa !== "")
  }
  function pickWifiFormCa() {
    run(["pick-file", root.t("field.wifi:ca")], function(res) {
      if (!res.ok) { root.pwError = root.messageOf(res); return }
      if (res.arg) root.wifiFormCa = res.arg
      caPick.forceActiveFocus()
    })
  }
  // Enter in a field: moves to the next one, or connects if everything is filled in.
  function wifiFieldAccepted(item) {
    var l = root.wifiFormList()
    if (root.wifiFormReady() || l.indexOf(item) === l.length - 1) root.submitPassword()
    else root.wifiFormNext(item, 1).forceActiveFocus()
  }

  // The dialog stays open while connecting: if the password is wrong, the error
  // shows inside it, clearly visible, and you can try again right there.
  function submitPassword() {
    if (root.pwBusy || !root.wifiFormReady()) return
    var ssid = root.wifiFormSsid(), sec = root.wifiFormSecurity()
    var req = {}
    if (sec !== "open") req.password = pwField.text
    if (root.wifiForm === "hidden") { req.hidden = true; req.security = sec }
    if (sec === "wpa-eap")
      req.eap = { method: root.wifiFormEap, phase2: root.wifiFormPhase2, identity: identityField.text.trim(),
                  systemCa: root.wifiFormSystemCa, ca: root.wifiFormSystemCa ? "" : root.wifiFormCa,
                  domain: domainField.text.trim() }
    pwField.text = ""
    root.pwBusy = true
    root.pwError = ""
    root.wifiAsk = ssid
    root.wifiConnect(ssid, req, function(res) {
      root.pwBusy = false
      if (res.cancelled) {
        root.closePassword()
      } else if (res.ok) {
        root.closePassword()
      } else {
        root.pwError = root.messageOf(res)
        pwShake.restart()
        Qt.callLater(function() { (pwField.visible ? pwField : root.wifiFormList()[0]).forceActiveFocus() })
      }
    })
  }

  function forgetConnection(conn) {
    var msg = root.t(conn.kind === "ethernet" ? "confirmDeleteProfile" : "confirmDelete").arg(conn.name)
    if (conn.active) msg += "\n\n" + root.t("confirmDeleteActive")
    confirm.message = msg
    confirm.pending = function() { root.action(conn.uuid, ["conn-delete", conn.uuid]) }
    confirm.opened = true
  }

  function wifiRescan() {
    if (root.wifiScanning) return
    root.wifiScanning = true
    run(["wifi-rescan"], function(res) {
      // The scan takes a few seconds to fill the list.
      wifiScanDone.restart()
    })
  }

  // req: {password, hidden, security, eap} (see wifi_connect in backend.sh).
  function wifiConnect(ssid, req, done) {
    var id = "wifi:" + ssid
    if (root.busy[id]) return
    setBusy(id, true)
    delete root.cancelled[id]
    // With the password dialog open, progress and errors show there.
    if (!done) { root.status = root.t("connectingTo").arg(ssid); root.statusError = false }
    run(["wifi-connect", ssid], function(res) {
      setBusy(id, false)
      if (root.cancelled[id]) {
        // Cancelled: the error from the interrupted connection doesn't matter.
        delete root.cancelled[id]
        res = { ok: false, cancelled: true }
        report({ ok: true, code: "connect_cancelled" })
      } else if (done) { if (res.ok) report(res) }
      else report(res)
      if (done) done(res)
      refresh()
    }, JSON.stringify(req || {}))
  }

  // Stop connecting to a new network (the profile created for it is deleted).
  function wifiCancel(ssid) {
    var id = "wifi:" + ssid
    if (!root.busy[id]) return
    root.cancelled[id] = true
    run(["wifi-cancel", ssid], function(res) {})
  }

  Timer {
    id: wifiScanDone
    interval: 4000
    onTriggered: { root.wifiScanning = false; root.refresh() }
  }
  property var busy: ({})               // id -> true while an action runs
  property string status: ""
  property bool statusError: false

  // Editor
  property var editConn: null
  readonly property bool editIsWg: root.original["connection.type"] === "wireguard"
  // Notes under a field start aligned with the inputs (label 190 + spacing 12).
  readonly property real fieldIndent: Style.space(190) + Style.space(12)
  readonly property bool editHasDns: String(root.draft["ipv4.dns"] || "") !== "" || String(root.draft["ipv6.dns"] || "") !== ""

  // ---------- WireGuard (peers, port, MTU; see wgtool.py) ----------
  // wgOrig / wgDraft: { publicKey, secretsOk, listenPort, mtu,
  //   peers: [{ origKey, publicKey, endpoint, allowed (text "a, b"), keepalive (text), hasPsk, psk: "keep"|"remove"|"set", pskValue }] }
  property var wgOrig: null
  property var wgDraft: null

  function setWgData(wg) {
    if (!wg || !wg.ok) { root.wgOrig = null; root.wgDraft = null; return }
    var o = {
      publicKey: wg.publicKey || "", secretsOk: !!wg.secretsOk,
      listenPort: wg.listenPort ? String(wg.listenPort) : "", mtu: wg.mtu ? String(wg.mtu) : "",
      peers: (wg.peers || []).map(function(p) {
        return { origKey: p.publicKey, publicKey: p.publicKey, endpoint: p.endpoint || "",
                 allowed: (p.allowedIps || []).join(", "), keepalive: p.keepalive ? String(p.keepalive) : "",
                 hasPsk: !!p.hasPsk, psk: "keep", pskValue: "" }
      })
    }
    root.wgOrig = o
    root.wgDraft = JSON.parse(JSON.stringify(o))
  }

  function wgSplit(txt) {
    return String(txt || "").split(/[\s,;]+/).filter(function(x) { return x !== "" })
  }

  // What goes to the backend (only what can be changed).
  function wgPayload(d) {
    if (!d) return null
    return {
      listenPort: Number(d.listenPort || 0), mtu: Number(d.mtu || 0),
      peers: d.peers.map(function(p) {
        return { origKey: p.origKey, publicKey: String(p.publicKey).trim(), endpoint: String(p.endpoint).trim(),
                 allowedIps: root.wgSplit(p.allowed), keepalive: Number(p.keepalive || 0),
                 psk: p.psk === "set" ? (p.pskValue !== "" ? { set: p.pskValue } : "keep") : p.psk }
      })
    }
  }

  function wgChanged() {
    return root.editIsWg && !!root.wgDraft && JSON.stringify(root.wgPayload(root.wgDraft)) !== JSON.stringify(root.wgPayload(root.wgOrig))
  }

  // Changes the backend applies by reconnecting (endpoint, all traffic through the tunnel).
  function wgNeedsReconnect() {
    if (!root.wgChanged() || !root.wgOrig) return false
    var key = function(d) {
      return JSON.stringify({ full: d.peers.some(function(p) { return root.wgFullTunnel(p) }),
                              endpoints: d.peers.map(function(p) { return String(p.endpoint).trim() }) })
    }
    return key(root.wgDraft) !== key(root.wgOrig)
  }

  function wgPeerChanged(i) {
    if (!root.wgDraft || !root.wgOrig || !root.wgOrig.peers[i]) return false
    var a = root.wgPayload(root.wgDraft).peers[i], b = root.wgPayload(root.wgOrig).peers[i]
    return JSON.stringify(a) !== JSON.stringify(b)
  }

  function setWg(field, value) {
    var d = JSON.parse(JSON.stringify(root.wgDraft))
    d[field] = value
    root.wgDraft = d
  }

  function setWgPeer(i, field, value) {
    var d = JSON.parse(JSON.stringify(root.wgDraft))
    d.peers[i][field] = value
    root.wgDraft = d
  }

  // All traffic through the tunnel = AllowedIPs with 0.0.0.0/0 (IPv4) and ::/0 (IPv6).
  function wgFullTunnel(p) {
    var l = root.wgSplit(p.allowed)
    return l.indexOf("0.0.0.0/0") >= 0 || l.indexOf("::/0") >= 0
  }

  function setWgFullTunnel(i, on) {
    var l = root.wgSplit(root.wgDraft.peers[i].allowed).filter(function(x) { return x !== "0.0.0.0/0" && x !== "::/0" })
    if (on) l = l.concat(["0.0.0.0/0", "::/0"])
    root.setWgPeer(i, "allowed", l.join(", "))
  }

  // ---------- Wi-Fi security ("wifi:<name>" keys; saved by wifi-save) ----------
  readonly property bool editIsWifi: root.original["connection.type"] === "802-11-wireless"
  // Data read from the backend (security, 802.1X, certificates, saved secrets).
  property var wifiInfo: null
  readonly property var wifiSecrets: ["wifi:psk", "wifi:password", "wifi:keypass"]

  function wifiKeys() {
    return root.schema.filter(function(f) { return f.key.indexOf("wifi:") === 0 && f.type !== "secret" }).map(function(f) { return f.key })
  }

  function wifiFields(f, info) {
    var d = info.data || {}
    root.wifiKeys().forEach(function(k) { f[k] = d[k.substring(5)] || "" })
    // Defaults for switching to enterprise (they only count if the type changes).
    if (!f["wifi:eap"]) f["wifi:eap"] = "peap"
    if (!f["wifi:phase2"]) f["wifi:phase2"] = "mschapv2"
    if (!f["wifi:systemca"]) f["wifi:systemca"] = "yes"
    root.wifiSecrets.forEach(function(k) { f[k] = "" })
  }

  function wifiPayload() {
    if (!root.editIsWifi) return null
    var set = {}, secrets = {}, changed = false
    var sec = String(root.draft["wifi:security"] || "open")
    root.wifiKeys().forEach(function(k) {
      var a = String(root.draft[k] || ""), b = String(root.original[k] || "")
      // When switching to enterprise, all 802.1X options are sent (defaults too).
      if (a === b && !(sec === "wpa-eap" && root.original["wifi:security"] !== "wpa-eap" && k !== "wifi:security")) return
      if (sec !== "wpa-eap" && k !== "wifi:security") return
      changed = true
      set[k.substring(5)] = a.trim()
    })
    root.wifiSecrets.forEach(function(k) {
      var v = String(root.draft[k] || "")
      if (v !== "") { changed = true; secrets[k.substring(5)] = v }
    })
    return changed ? { set: set, secrets: secrets } : null
  }

  function wifiChanged() { return root.wifiPayload() !== null }

  // What is missing (or wrong) to save the chosen security.
  function wifiProblem() { return root.wifiProblemInfo().msg }
  // The problem and the field it concerns (to open its group and focus it).
  function wifiProblemInfo() {
    var p = root.wifiProblemAt()
    return typeof p === "string" ? { msg: p, key: "" } : p
  }
  function wifiProblemAt() {
    if (!root.editIsWifi) return ""
    var d = root.draft, sec = String(d["wifi:security"] || "open"), info = root.wifiInfo || {}
    if (sec === "wpa-psk" || sec === "sae") {
      var psk = String(d["wifi:psk"] || "")
      if (psk === "" && !info.pskSaved) return { msg: root.t("wifi.needField").arg(root.fieldLabel("wifi:psk")), key: "wifi:psk" }
      if (psk !== "" && !(psk.length >= 8 && psk.length <= 63) && !/^[0-9A-Fa-f]{64}$/.test(psk)) return { msg: root.t("msg.wifi_password_length"), key: "wifi:psk" }
    }
    if (sec === "wpa-eap") {
      var eap = String(d["wifi:eap"] || "")
      if (String(d["wifi:identity"] || "").trim() === "") return { msg: root.t("wifi.needField").arg(root.fieldLabel("wifi:identity")), key: "wifi:identity" }
      if (eap === "tls") {
        var miss = ["wifi:clientcert", "wifi:privkey"].filter(function(k) { return String(d[k] || "") === "" })
        if (miss.length) return { msg: root.t("wifi.needField").arg(miss.map(root.fieldLabel).join(", ")), key: miss[0] }
      } else if (String(d["wifi:password"] || "") === "" && !info.passwordSaved) {
        return { msg: root.t("wifi.needField").arg(root.fieldLabel("wifi:password")), key: "wifi:password" }
      }
      // PEAP/TTLS: same rule as the backend (wifi_server_checked).
      if (/(^|,)(peap|ttls)(,|$)/.test(eap)) {
        if (String(d["wifi:domain"] || "").trim() === "") return { msg: root.t("msg.needs_server_check"), key: "wifi:domain" }
        if (String(d["wifi:systemca"] || "") !== "yes" && String(d["wifi:ca"] || "") === "")
          return { msg: root.t("msg.needs_server_check"), key: "wifi:systemca" }
      }
    }
    return ""
  }

  // Placeholder of a password field: says whether one is already saved.
  function secretHint(k) {
    var i = root.wifiInfo || {}
    var saved = k === "wifi:psk" ? i.pskSaved : k === "wifi:password" ? i.passwordSaved : i.keyPassSaved
    return saved ? root.t("wifi.secretSaved") : root.t("wifi.secretNone")
  }

  // Certificate info (OpenVPN or 802.1X) of a file field.
  function certInfoOf(k) {
    var src = k.indexOf("wifi:") === 0 ? root.wifiInfo : root.ovpnInfo
    return src && src.certs ? src.certs[k.substring(5)] || null : null
  }

  // ---------- OpenVPN ----------
  readonly property bool editIsVpn: root.original["connection.type"] === "vpn"
  // Data read from the backend (vpn.data, certificates, wired/Wi-Fi connections).
  property var ovpnInfo: null

  function ovpnKeys() {
    return root.schema.filter(function(f) { return f.key.indexOf("ovpn:") === 0 && f.type !== "readonly" && f.type !== "creds" && f.type !== "secondaries" })
      .map(function(f) { return f.key })
  }

  // Puts the OpenVPN options in the editor's format ("ovpn:<option>"; empty = not set).
  function ovpnFields(f, info) {
    var d = info.data || {}
    root.ovpnKeys().forEach(function(k) { f[k] = d[k.substring(5)] || "" })
    f["ovpn:creds"] = ""
    f["ovpn:keypass"] = ""
    f["ovpn:proxypass"] = ""
    f["ovpn:other"] = ""
    // "All traffic through the tunnel" = the opposite of never-default (IPv4 and IPv6).
    if ("ipv4.never-default" in f) f["vpn.alltraffic"] = f["ipv4.never-default"] === "yes" ? "no" : "yes"
    f["ovpn:secondaries"] = (info.bases || []).filter(function(b) { return b.on }).map(function(b) { return b.uuid }).sort().join(",")
  }

  function ovpnPayload() {
    var set = {}, remove = [], changed = false
    root.ovpnKeys().forEach(function(k) {
      var a = String(root.draft[k] || ""), b = String(root.original[k] || "")
      if (a === b) return
      changed = true
      var bool = (root.schema.filter(function(f) { return f.key === k })[0] || {}).type === "bool"
      if (a === "" || (bool && a !== "yes")) remove.push(k.substring(5))
      else set[k.substring(5)] = a.trim()
    })
    var p = { set: set, remove: remove }
    if (String(root.draft["ovpn:secondaries"] || "") !== String(root.original["ovpn:secondaries"] || "")) {
      changed = true
      p.secondaries = String(root.draft["ovpn:secondaries"] || "").split(",").filter(function(x) { return x !== "" })
    }
    return changed ? p : null
  }

  function ovpnChanged() { return root.editIsVpn && root.ovpnPayload() !== null }

  // Files missing for the chosen authentication type.
  function ovpnMissing() { return root.ovpnMissingKeys().map(function(k) { return root.fieldLabel(k) }) }
  function ovpnMissingKeys() {
    if (!root.editIsOvpn) return []
    var ct = String(root.draft["ovpn:connection-type"] || "tls")
    var need = ct === "password" ? ["ovpn:ca"] : ct === "static-key" ? ["ovpn:static-key"] : ["ovpn:ca", "ovpn:cert", "ovpn:key"]
    return need.filter(function(k) { return String(root.draft[k] || "") === "" })
  }

  // Tooltip with the whole text of a truncated label. Drawn inside the window
  // (not a popup: a popup takes the hover from the label and closes at once).
  property Item tipCandidate: null
  property Item tipFor: null
  function hoverTip(it) { root.tipCandidate = it; tipTimer.restart() }
  function unhoverTip(it) {
    if (root.tipCandidate === it) { root.tipCandidate = null; tipTimer.stop() }
    if (root.tipFor === it) root.tipFor = null
  }
  Timer { id: tipTimer; interval: 450; onTriggered: root.tipFor = root.tipCandidate }

  // Opens the editor group of a field and puts the focus on it (a field the
  // save stopped at, so the user sees where the problem is).
  function revealField(key) {
    var f = root.schema.filter(function(x) { return x.key === key })[0]
    if (!f) return
    if (!root.openSections[f.section]) {
      var o = Object.assign({}, root.openSections); o[f.section] = true; root.openSections = o
    }
    Qt.callLater(function() { root.focusField(key) })
  }
  function focusField(key) {
    var it = headerClose, n = 0
    while (it && n < 800) {
      // The field's row (in the editor) carries its key: look up from the focusable item.
      for (var p = it, d = 0; p && d < 8; p = p.parent, d++) {
        if (p.methodKey !== undefined && p.key === key) {
          if (it.visible && it.enabled !== false) { it.forceActiveFocus(Qt.TabFocusReason); return true }
          break
        }
      }
      it = it.nextItemInFocusChain(true)
      if (it === headerClose) break
      n++
    }
    return false
  }
  // The field a backend error is about: a key it names ("invalid_value ca"), or
  // a NetworkManager property in nmcli's message ("ipv4.addresses: ...").
  function errorField(res) {
    if (!res || res.ok) return ""
    var cands = []
    if ((res.code === "invalid_value" || res.code === "save_failed") && res.arg)
      cands = root.editIsWifi ? ["wifi:" + res.arg, "ovpn:" + res.arg] : ["ovpn:" + res.arg, "wifi:" + res.arg]
    var m = String(res.arg || res.error || "").match(/\b([a-z0-9-]+\.[a-z0-9-]+)\b/g) || []
    cands = cands.concat(m)
    for (var i = 0; i < cands.length; i++)
      if (root.schema.some(function(x) { return x.key === cands[i] })) return cands[i]
    return ""
  }

  // Is the private key (the saved one, not one just chosen) password protected?
  function ovpnKeyEncrypted() {
    var i = root.ovpnInfo && root.ovpnInfo.certs ? root.ovpnInfo.certs["key"] : null
    return !!i && !!i.encrypted && String(root.draft["ovpn:key"] || "") === String(root.original["ovpn:key"] || "")
  }
  // vpn.data options the editor doesn't know (from the imported file):
  // shown read-only. Internal ones (username, *-flags) are left out.
  function ovpnOther() {
    var d = root.ovpnInfo && root.ovpnInfo.data || {}
    var known = {}
    root.schema.forEach(function(f) { if (f.key.indexOf("ovpn:") === 0) known[f.key.substring(5)] = true })
    return Object.keys(d).filter(function(k) { return !known[k] && k !== "username" && !/-flags$/.test(k) })
      .sort().map(function(k) { return { key: k, value: String(d[k]) } })
  }

  function ovpnProxyPassText() {
    if (String(root.original["ovpn:proxy-type"] || "") !== "http") return root.t("ovpn.proxyPassAfterSave")
    var d = root.ovpnInfo && root.ovpnInfo.data || {}
    if (d["http-proxy-password-flags"] === "2") return root.t("ovpn.keyPassAsk")
    return root.ovpnInfo && root.ovpnInfo.proxyPassSaved ? root.t("ovpn.keyPassSaved") : root.t("ovpn.proxyPassNone")
  }
  // The "Change…" button for credentials / passwords only works on what is saved.
  function credsChangeable(key) {
    var dep = key === "ovpn:proxypass" ? "ovpn:proxy-type" : key === "ovpn:keypass" ? "ovpn:key" : "ovpn:connection-type"
    return String(root.draft[dep] || "") === String(root.original[dep] || "")
  }
  function ovpnKeyPassText() {
    var d = root.ovpnInfo && root.ovpnInfo.data || {}
    if (d["cert-pass-flags"] === "2") return root.t("ovpn.keyPassAsk")
    return root.ovpnInfo && root.ovpnInfo.certPassSaved ? root.t("ovpn.keyPassSaved") : root.t("ovpn.keyPassNone")
  }

  // This VPN's credentials: saved or asked on every connection.
  function ovpnCredsText() {
    if (String(root.draft["ovpn:connection-type"] || "") !== String(root.original["ovpn:connection-type"] || ""))
      return root.t("ovpn.credsAfterSave")
    var d = root.ovpnInfo && root.ovpnInfo.data || {}
    if (d["password-flags"] === "0" && d["username"]) return root.t("ovpn.credsSaved").arg(d["username"])
    if (d["password-flags"] === "0") return root.t("ovpn.credsSavedNoUser")
    return root.t("ovpn.credsAsk")
  }

  // Text under a file: certificate expiry, or what is going to change.
  function ovpnFileInfo(k) {
    var cur = String(root.draft[k] || ""), orig = String(root.original[k] || "")
    if (cur === "") return orig !== "" ? root.t("ovpn.fileWillRemove") : root.t("ovpn.fileNone")
    if (cur !== orig) return root.t("ovpn.fileNew")
    var i = root.certInfoOf(k)
    if (!i) return ""
    if (!i.exists) return root.t("ovpn.fileMissing")
    var parts = []
    if (i.subject) parts.push(i.subject)
    if (i.expires) parts.push((i.expired ? root.t("ovpn.expired") : root.t("ovpn.validUntil")).arg(i.expires))
    if (i.encrypted) parts.push(root.t("ovpn.keyEncrypted"))
    return parts.join(" · ")
  }
  function ovpnFileBad(k) {
    var i = root.certInfoOf(k)
    return String(root.draft[k] || "") === String(root.original[k] || "") && !!i && (!i.exists || i.expired)
  }

  function pickFile(k) {
    run(["pick-file", root.fieldLabel(k)], function(res) {
      if (!res.ok) { report(res); return }
      if (res.arg) root.setDraft(k, res.arg)
    })
  }

  function toggleSecondary(uuid) {
    var l = String(root.draft["ovpn:secondaries"] || "").split(",").filter(function(x) { return x !== "" })
    var i = l.indexOf(uuid)
    if (i >= 0) l.splice(i, 1); else l.push(uuid)
    root.setDraft("ovpn:secondaries", l.sort().join(","))
  }

  // Export the VPN being edited (WireGuard .conf or OpenVPN .ovpn).
  readonly property bool editIsOvpn: root.original["connection.type"] === "vpn" && /openvpn$/.test(String(root.original["vpn.service-type"] || ""))
  function exportWg() {
    if (!root.editConn) return
    run([root.editIsWg ? "wg-export" : "ovpn-export", root.editConn.uuid], function(res) {
      if (res.ok && !res.arg) return            // nothing chosen
      report(res, res.ok ? root.t("msg.exported").arg(res.arg) : "")
    })
  }

  function copyText(txt) {
    run(["copy"], function(res) { report(res) }, JSON.stringify(txt))
  }
  property var original: ({})
  property var live: ({})
  property var draft: ({})
  property var backups: []
  property int maxBackups: 4            // plugin setting (0 = no backups)
  property int maxBackupsDraft: 4       // chosen in the editor, saved with "Save"
  function maxBackupsEdited() { return root.view === "edit" && root.maxBackupsDraft !== root.maxBackups }
  property bool saving: false
  property var editHw: null
  property var openSections: ({})       // open editor groups (all closed by default)
  property var listOpen: ({ active: true })  // open list groups: "Active" starts open, the rest closed

  function toggleList(name) {
    var o = Object.assign({}, root.listOpen)
    o[name] = !o[name]
    root.listOpen = o
  }

  // Summary of a closed list group: what is connected, or how many there are.
  function listSummary(name) {
    var activeNames = function(kind) {
      return root.connsOf(kind).filter(function(c) { return c.active }).map(function(c) {
        var sp = root.hwSpeed(root.hwFor(c.device))
        return sp ? c.name + " · " + sp : c.name
      })
    }
    if (name === "wired" || name === "vpn" || name === "bluetooth" || name === "other") {
      var kind = name === "wired" ? "ethernet" : name
      var a = activeNames(kind)
      if (a.length) return a.join(", ")
      var n = root.connsOf(kind).length
      return n ? root.t("savedCount").arg(n) : root.t("none")
    }
    if (name === "wifi") {
      if (root.net.wifiPresent === false) return root.t("none")
      if (root.net.wifiHwBlocked) return root.t("blocked")
      if (!root.net.wifiEnabled) return root.t("off")
      var w = activeNames("wifi")
      return w.length ? w.join(", ") : root.t("notConnected")
    }
    if (name === "btDevices") {
      if (!root.net.btPresent) return root.t("none")
      if (!root.net.btPowered) return root.t("off")
      var on = (root.net.bluetooth || []).filter(function(d) { return d.connected }).map(function(d) { return d.name })
      if (on.length) return on.join(", ")
      var pd = (root.net.bluetooth || []).filter(function(d) { return d.paired }).length
      return pd ? root.t("pairedCount").arg(pd) : root.t("none")
    }
    if (name === "cards") return String((root.net.hardware || []).length)
    if (name === "active") return root.activeConns().map(function(c) {
      var ip = c.ip && c.ip.ip4.length ? c.ip.ip4[0].split("/")[0] : (c.ip && c.ip.ip6.length ? c.ip.ip6[0].split("/")[0] : "")
      return ip ? root.displayName(c) + " · " + ip : root.displayName(c)
    }).join(", ")
    return ""
  }             // details of the edited profile's card (supported speeds)

  // IP details view of an active connection
  property string ipUuid: ""

  function activeConns() {
    var list = (root.net.connections || []).filter(function(c) { return c.active && c.ip })
    // The main one (the one with the default route in use) first.
    var main = root.mainDevice()
    list.sort(function(a, b) { return (b.device === main) - (a.device === main) })
    return list
  }

  // Device of the default route in use (IPv4 first; otherwise IPv6).
  function mainDevice() {
    var used = root.defaultRoutes().filter(function(r) { return r.used })
    return used.length ? used[0].dev : ""
  }

  // Compact "Active": only the main connection and its route in use, unless
  // the rest is asked for.
  property bool activeExpanded: false

  function activeShown() {
    var all = root.activeConns()
    return root.activeExpanded ? all : all.slice(0, 1)
  }

  // Compact: only the alternative routes of hidden connections are hidden (each
  // NetworkManager connection has at most one default route per family).
  // Routes of devices outside NetworkManager (wg-quick, docker...) always show.
  function routesShown() {
    var all = root.defaultRoutes()
    if (root.activeExpanded) return all
    var shownDevs = root.activeShown().map(function(c) { return c.device })
    var hiddenDevs = root.activeConns().map(function(c) { return c.device })
      .filter(function(d) { return shownDevs.indexOf(d) < 0 })
    return all.filter(function(r) { return r.used || hiddenDevs.indexOf(r.dev) < 0 })
  }

  // Button text: counts only hidden connections (routes come along with them).
  function activeMoreText() {
    if (root.activeExpanded) return root.t("showLess")
    var conns = root.activeConns().length - root.activeShown().length
    return strings.tn("showMoreConns", conns).arg(conns)
  }


  function ipConn() {
    return (root.net.connections || []).filter(function(c) { return c.uuid === root.ipUuid })[0] || null
  }

  function openIpDetails(conn) {
    root.ipUuid = conn.uuid
    root.status = ""
    root.view = "ip"
  }

  // Default routes, sorted by priority (lowest metric first).
  // The first of each family (IPv4/IPv6) is the one in use.
  function defaultRoutes() {
    var r = (root.net.routes || []).filter(function(x) { return x.dst === "default" })
    r.sort(function(a, b) { return a.family - b.family || a.metric - b.metric })
    var seen = {}
    return r.map(function(x) {
      var used = !seen[x.family]; seen[x.family] = true
      return Object.assign({}, x, { used: used })
    })
  }

  function connByDevice(dev) {
    return (root.net.connections || []).filter(function(c) { return c.active && c.device === dev })[0] || null
  }

  // "192.168.205.254 · NIC Onboard (enp0s31f6) · metric 100"
  function routeText(x) {
    var c = root.connByDevice(x.dev)
    var parts = []
    if (x.gateway) parts.push(x.gateway)
    parts.push(c ? root.displayName(c) + " (" + x.dev + ")" : x.dev)
    parts.push(root.t("metric").arg(x.metric))
    return parts.join(" · ")
  }

  function routesFor(dev) {
    return (root.net.routes || []).filter(function(x) { return x.dev === dev })
  }

  // "default → 192.168.205.254", "192.168.205.0/24 → link"
  function routeLine(x) {
    var dst = x.dst === "default" ? root.t("defaultRoute").toLowerCase() : x.dst
    var via = x.gateway ? x.gateway : root.t("directLink")
    return dst + "  →  " + via + "   (" + root.t("metric").arg(x.metric) + (x.protocol ? ", " + x.protocol : "") + ")"
  }

  // "24" -> "255.255.255.0"
  function maskOf(prefix) {
    var p = Number(prefix), parts = []
    if (!isFinite(p) || p < 0 || p > 32) return ""
    for (var i = 0; i < 4; i++) {
      var bits = Math.max(0, Math.min(8, p - i * 8))
      parts.push(256 - Math.pow(2, 8 - bits))
    }
    return parts.join(".")
  }

  // Subtitle of the active connection: first IPv4 · device · speed
  function activeSubtitle(c) {
    var parts = []
    if (c.ip && c.ip.ip4.length) parts.push(c.ip.ip4[0])
    else if (c.ip && c.ip.ip6.length) parts.push(c.ip.ip6[0])
    if (c.device) parts.push(c.device)
    var md = root.mediumLabel(root.mediumOf(c))
    if (md) parts.push(md)
    var sp = root.hwSpeed(root.hwFor(c.device))
    if (sp) parts.push(sp)
    return parts.join(" · ")
  }

  // ---------- VPN ----------
  property var vpnTypes: []             // [{id, package, installed}] (backend vpn-types)
  property string vpnInstalling: ""     // type being installed (terminal open)
  property real vpnInstallStart: 0
  property bool vpnPicking: false       // file picker / import in progress
  property string vpnAuthUuid: ""       // VPN asking for username and password
  property string vpnAuthName: ""
  property bool vpnAuthBusy: false
  property string vpnAuthError: ""
  readonly property bool modalOpen: root.wifiForm !== "" || root.vpnAuthUuid !== "" || unsaved.opened

  function vpnTypeLabel(t) {
    return ({ wireguard: "WireGuard", openvpn: "OpenVPN", openconnect: "OpenConnect", strongswan: "IPsec / IKEv2", l2tp: "L2TP" })[t] || t || "VPN"
  }

  function vpnTypeInfo(id) {
    for (var i = 0; i < root.vpnTypes.length; i++) if (root.vpnTypes[i].id === id) return root.vpnTypes[i]
    return null
  }

  function loadVpnTypes(cb) {
    run(["vpn-types"], function(res) {
      if (res.ok) root.vpnTypes = res.types
      if (cb) cb()
    })
  }

  function openVpnAdd() {
    root.status = ""
    root.view = "vpnAdd"
    loadVpnTypes(function() { Qt.callLater(root.dataLoaded) })
  }

  // Opens a terminal installing the package; the panel checks every 2 s until it shows up.
  function installVpn(t) {
    run(["vpn-install", t], function(res) {
      report(res, res.ok && res.code === "install_started" ? root.t("msg.install_started").arg(res.arg) : "")
      if (res.ok && res.code === "install_started") { root.vpnInstalling = t; root.vpnInstallStart = Date.now() }
      else loadVpnTypes()
    })
  }

  Timer {
    interval: 2000
    repeat: true
    running: root.vpnInstalling !== ""
    onTriggered: root.loadVpnTypes(function() {
      var info = root.vpnTypeInfo(root.vpnInstalling)
      if (info && info.installed) {
        root.report({ ok: true, code: "vpn_support_installed", arg: root.vpnTypeLabel(root.vpnInstalling) })
        root.vpnInstalling = ""
      } else if (Date.now() - root.vpnInstallStart > 600000) root.vpnInstalling = ""
    })
  }

  function pickVpnFile() {
    if (root.vpnPicking) return
    root.vpnPicking = true
    root.status = ""
    run(["vpn-pick"], function(res) {
      if (!res.ok || !res.arg) { root.vpnPicking = false; if (!res.ok) report(res); return }
      run(["vpn-import", res.arg], function(r) {
        root.vpnPicking = false
        if (!r.ok) {
          if (r.code === "vpn_not_installed") { r = Object.assign({}, r, { arg: root.vpnTypeLabel(r.arg) }); loadVpnTypes() }
          report(r)
          return
        }
        var o = Object.assign({}, root.listOpen); o["vpn"] = true; root.listOpen = o
        refresh()
        root.vpnImportLocal = !!r.neverDefault
        if (r.needsAuth) askVpnAuth(r.uuid, r.arg)
        else {
          root.view = "list"
          // WireGuard: wg-quick directives NetworkManager doesn't apply (PostUp...).
          var ign = r.ignored || []
          report(r, ign.length ? root.t("msg.vpn_imported_ignored").arg(r.arg).arg(ign.join(", "))
                    : r.neverDefault ? root.t("msg.vpn_imported_local").arg(r.arg) : "")
          if (ign.length) statusTimer.stop()     // warning: stays until the next action
        }
      })
    })
  }

  // Credentials dialog. "setup": after importing (username + save the password
  // or not). "connect": when connecting a VPN that asks for something every time
  // (username/password, key password, server code), for that connection only
  // and in memory only. "keypass"/"proxypass": save or always ask for that password.
  property string vpnAuthMode: "setup"
  property bool vpnSavePw: false
  property bool vpnNeedUser: false      // "connect": ask for username and password
  property bool vpnNeedKey: false       // "connect": ask for the key password
  property bool vpnNeedProxy: false     // "connect": ask for the proxy password
  property bool vpnNeedCode: false      // "connect": ask for the code (second factor)
  property string vpnChallenge: ""      // server text asking for the code
  property var vpnCodeNeeded: ({})      // uuid -> true: the server asked for a code (this session)

  function clearVpnFields() {
    vpnUserField.text = ""; vpnPassField.text = ""; vpnKeyField.text = ""; vpnProxyField.text = ""; vpnCodeField.text = ""
  }

  function askVpnAuth(uuid, name) {
    root.vpnAuthMode = "setup"
    root.vpnSavePw = false
    root.vpnAuthName = name
    root.vpnAuthBusy = false
    root.vpnAuthError = ""
    clearVpnFields()
    root.vpnAuthUuid = uuid
    Qt.callLater(function() { vpnSaveSwitch.forceActiveFocus() })
  }

  // Private key password ("keypass") or proxy password ("proxypass"): save in the
  // profile or ask on every connection.
  readonly property bool vpnSecretMode: root.vpnAuthMode === "keypass" || root.vpnAuthMode === "proxypass"
  function askSecret(kind, uuid, name) {
    var d = root.ovpnInfo && root.ovpnInfo.data || {}
    var key = kind === "keypass" ? "cert-pass" : "http-proxy-password"
    root.vpnAuthMode = kind
    root.vpnSavePw = d[key + "-flags"] !== "2" && !!(root.ovpnInfo && root.ovpnInfo[kind === "keypass" ? "certPassSaved" : "proxyPassSaved"])
    root.vpnAuthName = name
    root.vpnAuthBusy = false
    root.vpnAuthError = ""
    clearVpnFields()
    root.vpnAuthUuid = uuid
    Qt.callLater(function() { vpnSaveSwitch.forceActiveFocus() })
  }

  // Reconnect to apply saved changes (an "always ask" VPN was connected).
  property bool vpnAuthApply: false
  // The last import turned off "All traffic through the tunnel" (no redirect-gateway).
  property bool vpnImportLocal: false

  // Does the VPN ask for something when connecting? (then open the dialog instead of connecting)
  function vpnAsks(c) {
    return c.kind === "vpn" && (c.askPassword || c.askKeyPass || c.askProxyPass || !!root.vpnCodeNeeded[c.uuid])
  }

  function askVpnConnect(c, apply) {
    root.vpnAuthApply = !!apply
    root.vpnAuthMode = "connect"
    root.vpnNeedUser = !!c.askPassword
    root.vpnNeedKey = !!c.askKeyPass
    root.vpnNeedProxy = !!c.askProxyPass
    root.vpnNeedCode = !!root.vpnCodeNeeded[c.uuid]
    if (!root.vpnNeedCode) root.vpnChallenge = ""
    root.vpnAuthName = root.displayName(c)
    root.vpnAuthBusy = false
    root.vpnAuthError = ""
    clearVpnFields()
    root.vpnAuthUuid = c.uuid
    Qt.callLater(function() { root.vpnFirstField().forceActiveFocus() })
  }

  // Visible fields of the dialog, in order (for Tab / Enter).
  function vpnFieldList() {
    var l = []
    if (root.vpnAuthMode !== "connect") l.push(vpnSaveSwitch)
    if (vpnUserField.visible) l.push(vpnUserField)
    if (vpnPassField.visible) l.push(vpnPassField)
    if (vpnKeyField.visible) l.push(vpnKeyField)
    if (vpnProxyField.visible) l.push(vpnProxyField)
    if (vpnCodeField.visible) l.push(vpnCodeField)
    return l
  }
  function vpnFirstField() {
    var l = root.vpnFieldList()
    // When connecting: the first empty field.
    for (var i = 0; i < l.length; i++) if (l[i] !== vpnSaveSwitch && l[i].text === "") return l[i]
    return l[0] || vpnSaveSwitch
  }
  function vpnNext(item, step) {
    var l = root.vpnFieldList(), i = l.indexOf(item)
    return l.length ? l[(i + step + l.length) % l.length] : item
  }
  // Enter in a field: moves to the next one, or on the last one connects/saves.
  function vpnFieldAccepted(item) {
    var l = root.vpnFieldList()
    if (l.indexOf(item) === l.length - 1 || root.vpnAuthReady()) root.submitVpnAuth()
    else root.vpnNext(item, 1).forceActiveFocus()
  }

  function closeVpnAuth() {
    var name = root.vpnAuthName, mode = root.vpnAuthMode, uuid = root.vpnAuthUuid
    // While connecting: "Cancel" stops the connection in progress.
    if (root.vpnAuthBusy) {
      if (mode !== "connect") return
      root.cancelConnect(uuid)
      root.vpnAuthBusy = false
    }
    clearVpnFields()
    root.vpnAuthUuid = ""
    keyCatcher.forceActiveFocus()
    if (mode === "setup" && root.view === "vpnAdd") { root.view = "list"; report({ ok: true, code: root.vpnImportLocal ? "vpn_imported_local" : "vpn_imported", arg: name }) }
  }

  function vpnAuthReady() {
    if (root.vpnAuthMode === "connect")
      return (!root.vpnNeedUser || (vpnUserField.text !== "" && vpnPassField.text !== ""))
        && (!root.vpnNeedKey || vpnKeyField.text !== "")
        && (!root.vpnNeedProxy || vpnProxyField.text !== "")
        && (!root.vpnNeedCode || vpnCodeField.text !== "")
    if (!root.vpnSavePw) return true
    if (root.vpnSecretMode) return vpnKeyField.text !== ""
    return vpnUserField.text !== "" && vpnPassField.text !== ""
  }

  function submitVpnAuth() {
    if (root.vpnAuthBusy || !root.vpnAuthReady()) return
    root.vpnAuthBusy = true
    root.vpnAuthError = ""
    var uuid = root.vpnAuthUuid
    if (root.vpnAuthMode === "connect") {
      var req = {}
      if (root.vpnNeedUser) { req.user = vpnUserField.text; req.password = vpnPassField.text }
      if (root.vpnNeedKey) req.certPass = vpnKeyField.text
      if (root.vpnNeedProxy) req.proxyPass = vpnProxyField.text
      if (root.vpnNeedCode) req.code = vpnCodeField.text
      vpnPassField.text = ""; vpnKeyField.text = ""; vpnProxyField.text = ""; vpnCodeField.text = ""
      delete root.cancelled[uuid]
      setBusy(uuid, true)
      root.watchSlow(uuid)
      run(["vpn-up", uuid], function(res) {
        setBusy(uuid, false)
        refresh()
        if (root.cancelled[uuid]) { delete root.cancelled[uuid]; return }
        root.vpnAuthBusy = false
        if (!res.ok) {
          // The server asks for a code: show the field and its text, and remember it.
          if (res.code === "vpn_challenge") {
            var m = Object.assign({}, root.vpnCodeNeeded); m[uuid] = true; root.vpnCodeNeeded = m
            root.vpnNeedCode = true
            root.vpnChallenge = String(res.arg || "")
          }
          root.vpnAuthError = root.messageOf(res)
          Qt.callLater(function() { root.vpnFirstField().forceActiveFocus() })
          return
        }
        vpnUserField.text = ""
        root.closeVpnAuth()
        report(res)
      }, JSON.stringify(req))
      return
    }
    if (root.vpnSecretMode) {
      var kp = JSON.stringify(root.vpnSavePw ? { save: true, password: vpnKeyField.text } : { save: false })
      vpnKeyField.text = ""
      run(["vpn-secret", uuid, root.vpnAuthMode === "keypass" ? "cert-pass" : "http-proxy-password"], function(res) {
        root.vpnAuthBusy = false
        if (!res.ok) { root.vpnAuthError = root.messageOf(res); Qt.callLater(function() { root.vpnFirstField().forceActiveFocus() }); return }
        refresh()
        if (root.view === "edit" && root.editConn && root.editConn.uuid === uuid)
          run(["conn-show", uuid], function(r) { if (r.ok && r.ovpn) root.ovpnInfo = r.ovpn })
        root.closeVpnAuth()
      }, kp)
      return
    }
    var secret = JSON.stringify(root.vpnSavePw ? { save: true, user: vpnUserField.text, password: vpnPassField.text } : { save: false })
    clearVpnFields()
    run(["vpn-auth", uuid], function(res) {
      root.vpnAuthBusy = false
      if (!res.ok) { root.vpnAuthError = root.messageOf(res); return }
      refresh()
      // In the editor: refresh only the credentials line (leaves unsaved changes alone).
      if (root.view === "edit" && root.editConn && root.editConn.uuid === uuid)
        run(["conn-show", uuid], function(r) { if (r.ok && r.ovpn) root.ovpnInfo = r.ovpn })
      root.closeVpnAuth()
    }, secret)
  }

  // "About" view: version and author (from manifest.json), tool versions, folders.
  property var aboutInfo: null
  property bool aboutLoading: false

  function openAbout() {
    root.status = ""
    root.view = "about"
    if (root.aboutInfo) { Qt.callLater(root.dataLoaded); return }
    root.aboutLoading = true
    run(["about"], function(res) {
      root.aboutLoading = false
      if (res.ok) root.aboutInfo = res
      else report(res)
      Qt.callLater(root.dataLoaded)
    })
  }

  function aboutText() {
    var a = root.aboutInfo
    if (!a) return ""
    var m = a.manifest || {}, t = a.tools || {}
    return [
      (m.name || "Connections") + " " + (m.version || "") + " (miguel.connections)",
      m.homepage || "",
      "Omarchy: " + (t.omarchy || "?"),
      "Quickshell: " + (t.quickshell || "?"),
      "NetworkManager: " + (t.networkmanager || "?"),
      "BlueZ: " + (t.bluez || "not installed"),
      "ethtool: " + (t.ethtool || "not installed"),
      "Kernel: " + (t.kernel || "?")
    ].filter(function(l) { return l !== "" }).join("\n")
  }

  function copyAbout() {
    run(["copy"], function(res) { report(res) }, JSON.stringify(root.aboutText()))
  }

  // Details view of a card
  property string hwDev: ""
  property var hwInfo: null
  property bool hwLoading: false

  readonly property string backend: Qt.resolvedUrl("backend.sh").toString().replace("file://", "")
  readonly property string fontFamily: Style.font.family
  readonly property color fg: Commons.Color.popups.text
  readonly property color bg: Commons.Color.popups.background
  readonly property color accent: Commons.Color.accent
  readonly property color urgent: Commons.Color.urgent
  readonly property color dim: Util.alpha(fg, 0.6)
  // Background of each section box: the theme's "lighter_background", or a slightly
  // lighter shade of the background if the theme doesn't have that colour.
  readonly property color sectionBg: {
    var c = root.net.sectionBg ? Qt.color(root.net.sectionBg) : null
    // Some themes (e.g. Solitude) have lighter_background equal to the background: then,
    // and in themes without that colour, a bit of the text colour is mixed in so the box shows.
    var same = !c || (Math.abs(c.r - root.bg.r) + Math.abs(c.g - root.bg.g) + Math.abs(c.b - root.bg.b)) < 0.03
    return same ? Qt.tint(root.bg, Util.alpha(root.fg, 0.06)) : c
  }
  // Background of text and choice fields (no border).
  readonly property color fieldBg: Qt.tint(root.sectionBg, Util.alpha(root.fg, 0.07))
  // "Active" box (informational only): a touch of the theme colour, unlike the groups.
  readonly property color infoBg: Qt.tint(root.bg, Util.alpha(root.accent, 0.08))
  readonly property color fieldBgHot: Qt.tint(root.sectionBg, Util.alpha(root.fg, 0.12))
  // Right-hand columns: [toggle][button]. The same in rows and section titles.
  readonly property int switchW: Style.space(42)
  readonly property int slotW: Style.space(34)
  readonly property int colGap: Style.space(6)
  readonly property int rowRightPad: Style.space(6)

  Commons.Translations { id: strings; directory: Qt.resolvedUrl("i18n") }
  function t(k) { return strings.t(k) }

  // ---------- lifecycle ----------

  // Optional payload: {"edit": "<uuid>"} opens that connection's editor right away.
  property bool closingFromHost: false

  function open(payloadJson) {
    var payload = {}
    try { payload = JSON.parse(payloadJson || "{}") || {} } catch (e) {}
    root.closingFromHost = false
    win.visible = true
    root.opened = true
    root.view = "list"
    root.status = ""
    refresh()
    // {"ip": "<uuid>"} opens the IP details; {"hw": "<device>"} the card details.
    if (/^[0-9a-fA-F-]{36}$/.test(String(payload.ip || ""))) { root.ipUuid = String(payload.ip); root.view = "ip" }
    if (/^[A-Za-z0-9._-]{1,15}$/.test(String(payload.hw || ""))) openHardware(String(payload.hw))
    if (/^[0-9a-fA-F-]{36}$/.test(String(payload.edit || ""))) {
      var uuid = String(payload.edit)
      var known = (root.net.connections || []).filter(function(c) { return c.uuid === uuid })[0]
      openEditor(known || { uuid: uuid, name: "", active: false })
    }
    root.focusFirst()
  }

  function close() {
    root.closingFromHost = true
    win.visible = false
    root.closingFromHost = false
    root.opened = false
    root.view = "list"
    root.editConn = null
    confirm.opened = false
  }

  function dismiss() {
    if (root.shell && typeof root.shell.hide === "function")
      root.shell.hide((root.manifest && root.manifest.id) || "miguel.connections")
    else close()
  }

  // ---------- keyboard ----------
  // Navigation along Qt's focus chain: ↓/Tab next, ↑/Shift+Tab previous,
  // Enter/Space activates, ←/→ folds/unfolds groups, Esc goes back or closes,
  // Ctrl+S saves in the editor, R refreshes the list.

  // The focus highlight only shows after navigating with the keyboard (like
  // browsers' :focus-visible); using the mouse hides it again.
  property bool keyboardNav: false
  // Pending initial focus: applied when the view's data arrives (otherwise it
  // would land on the only element already visible, e.g. the Backups group in the editor).
  property bool pendingFocus: false



  // Click on an element: focus moves to it (as in browsers), without highlight.
  // That way the keyboard continues from where you clicked, instead of
  // "jumping" to where the keyboard had been before.
  function mouseFocus(item) {
    root.keyboardNav = false
    if (item && item.activeFocusOnTab) item.forceActiveFocus(Qt.MouseFocusReason)
  }

  // Using the mouse: hides the keyboard highlight and takes focus off any element.
  function mouseUsed() {
    root.keyboardNav = false
    keyCatcher.forceActiveFocus()
  }

  // Enter/Space on an element: if keyboard mode wasn't active yet, only shows
  // where the focus is (doesn't activate an element that was invisible).
  function keyAct(fn) {
    if (!root.keyboardNav) { root.keyboardNav = true; return }
    fn()
  }

  function dataLoaded() {
    if (root.pendingFocus) { root.pendingFocus = false; doFocusFirst() }
  }

  function currentFlick() {
    return ({ list: listFlick, ip: ipFlick, hw: hwFlick, edit: editFlick, about: aboutFlick, vpnAdd: vpnAddFlick, ethAdd: ethAddFlick })[root.view] || null
  }

  // Scrolls so the focused element is visible.
  function ensureVisible(item) {
    var f = currentFlick()
    if (!f || !item || !item.visible) return
    var p = item.mapToItem(f.contentItem, 0, 0)
    var margin = Style.space(12)
    if (p.y < f.contentY + margin) f.contentY = Math.max(0, p.y - margin)
    else if (p.y + item.height > f.contentY + f.height - margin)
      f.contentY = Math.min(Math.max(0, f.contentHeight - f.height), p.y + item.height - f.height + margin)
  }

  // Group title ("hdr:...") that precedes the element in the focus chain.
  function focusGroupOf(item) {
    if (!item || item === keyCatcher) return ""
    var it = item, n = 0
    while (it && n < 500) {
      if (it.focusKey && String(it.focusKey).indexOf("hdr:") === 0) return it.focusKey
      it = it.nextItemInFocusChain(false)
      if (!it || it === headerClose) break
      n++
    }
    return ""
  }

  function focusByKey(key) {
    var it = headerClose, n = 0
    while (key && it && n < 500) {
      if (it.focusKey === key && it.visible) { it.forceActiveFocus(Qt.TabFocusReason); return true }
      it = it.nextItemInFocusChain(true)
      if (it === headerClose) break
      n++
    }
    return false
  }

  function restoreFocus(key, grp) {
    var cur = keyCatcher.Window.activeFocusItem
    if (cur && cur !== keyCatcher && cur.visible && (!key || cur.focusKey === key)) return
    keyCatcher.forceActiveFocus()
    // 1st the same element (same key), even if it moved;
    // 2nd the title of the group it was in; otherwise it stays on the panel (no element).
    if (focusByKey(key)) return
    focusByKey(grp)
  }

  function focusStep(forward) {
    var cur = keyCatcher.Window.activeFocusItem || keyCatcher
    var next = cur.nextItemInFocusChain(forward)
    if (next) next.forceActiveFocus(forward ? Qt.TabFocusReason : Qt.BacktabFocusReason)
  }

  // Focus on the first element of the current view (when opening the panel or changing view).
  function doFocusFirst() {
    if (root.modalOpen) return   // an open password dialog keeps the focus
    var f = currentFlick()
    if (f) f.contentY = 0
    keyCatcher.forceActiveFocus()
    var first = headerClose.nextItemInFocusChain(true)
    if (first && first !== keyCatcher && first !== headerClose) first.forceActiveFocus(Qt.TabFocusReason)
  }

  function focusFirst() {
    root.pendingFocus = true
    keyCatcher.forceActiveFocus()
    // Views with no data to load (e.g. IP details) focus right away.
    if (root.view === "ip") Qt.callLater(root.dataLoaded)
  }

  onViewChanged: if (root.opened) focusFirst()
  onOpenedChanged: if (opened) keyboardNav = false

  // ---------- backend ----------

  Component {
    id: procComponent
    Process {
      property var callback: null
      // Secret (passwords, JSON requests) written to stdin at start and forgotten right away.
      property string secret: ""
      onStarted: {
        if (stdinEnabled) {
          write(secret + "\n")
          secret = ""
        }
      }
      stdout: StdioCollector {
        id: out
        waitForEnd: true
      }
      onExited: function(exitCode) {
        var res = null
        try { res = JSON.parse(String(out.text || "").trim().split("\n").pop()) } catch (e) {}
        if (!res) res = { ok: false, error: "backend: " + exitCode }
        if (callback) callback(res)
        destroy()
      }
    }
  }

  function run(args, callback, secret) {
    var p = procComponent.createObject(root, {
      command: [root.backend].concat(args),
      callback: callback,
      stdinEnabled: secret !== undefined,
      secret: secret || ""
    })
    p.running = true
  }

  function setBusy(id, on) {
    var b = Object.assign({}, root.busy)
    if (on) b[id] = true; else delete b[id]
    root.busy = b
  }

  // Text of a backend reply in Omarchy's language ("msg.<code>").
  // Raw nmcli errors (code "nmcli") are shown as they come.
  function messageOf(res) {
    if (!res) return ""
    if (res.code === "nmcli") return String(res.arg || "")
    var key = "msg." + (res.code || "")
    var s = root.t(key)
    if (s === key) return String(res.error || res.code || "")
    if (s.indexOf("%1") < 0) return s
    // A field the backend names by its key ("proxy-port"): show the editor's label.
    if ((res.code === "invalid_value" || res.code === "save_failed") && res.arg) {
      var cands = root.editIsWifi ? ["wifi:" + res.arg, "ovpn:" + res.arg, String(res.arg)]
                                  : ["ovpn:" + res.arg, "wifi:" + res.arg, String(res.arg)]
      for (var i = 0; i < cands.length; i++)
        if (root.t("field." + cands[i]) !== "field." + cands[i]) return s.arg(root.fieldLabel(cands[i]))
    }
    // No detail to show: drop the bracketed part that would hold it ("Invalid value (expected %1)").
    if (!res.arg) return s.replace(/\s*[(（][^()（）]*%1[^()（）]*[)）]/, "").replace("%1", "")
    return s.arg(res.arg)
  }

  function report(res, okText) {
    root.statusError = !res.ok
    root.status = res.ok ? (okText || root.messageOf(res)) : root.messageOf(res)
    // Success messages disappear by themselves; errors stay until the next action.
    if (res.ok) statusTimer.restart(); else statusTimer.stop()
  }

  Timer {
    id: statusTimer
    interval: 5000
    onTriggered: if (!root.statusError) root.status = ""
  }

  function refresh() {
    if (root.loadingState) return
    root.loadingState = true
    run(["state"], function(res) {
      root.loadingState = false
      if (res.ok) {
        // Only replace when something changed: replacing recreates the rows and the
        // focused element disappears (the keyboard stopped responding).
        if (JSON.stringify(res) !== JSON.stringify(root.net)) {
          var cur = keyCatcher.Window.activeFocusItem
          var key = cur && cur.focusKey ? cur.focusKey : ""
          var grp = root.focusGroupOf(cur)
          root.net = res
          Qt.callLater(function() { root.restoreFocus(key, grp) })
        }
      }
      else report(res)
      if (root.view === "list") Qt.callLater(root.dataLoaded)
    })
  }

  function action(id, args, okText) {
    if (root.busy[id]) return
    delete root.cancelled[id]
    setBusy(id, true)
    root.status = ""
    if (args[0] === "conn-up" && root.connsOf("vpn").some(function(c) { return c.uuid === id })) root.watchSlow(id)
    run(args, function(res) {
      setBusy(id, false)
      refresh()
      // Cancelled midway: the "connect" error no longer matters.
      if (root.cancelled[id]) { delete root.cancelled[id]; return }
      // VPN whose server asks for a code: open the dialog with the code field.
      if (!res.ok && res.code === "vpn_challenge") {
        var m = Object.assign({}, root.vpnCodeNeeded); m[id] = true; root.vpnCodeNeeded = m
        var c = (root.net.connections || []).filter(function(x) { return x.uuid === id })[0]
        if (c) {
          root.askVpnConnect(c)
          root.vpnChallenge = String(res.arg || "")
          root.vpnAuthError = root.messageOf(res)
          return
        }
      }
      // Enterprise Wi-Fi that doesn't check the server: open its editor at the domain field.
      if (!res.ok && res.code === "needs_server_check_saved") {
        var w = (root.net.connections || []).filter(function(x) { return x.uuid === id })[0]
        if (w) { root.pendingReveal = "wifi:domain"; root.openEditor(w) }
      }
      report(res, okText)
    })
  }

  // VPN connecting for more than 8 s with no answer: warn (OpenVPN only gives up after 60 s,
  // and a server that ignores the connection leaves nothing in the log before that).
  property string slowUuid: ""
  property bool vpnSlow: false
  function watchSlow(uuid) {
    root.slowUuid = uuid
    root.vpnSlow = false
    slowTimer.restart()
  }
  Timer {
    id: slowTimer
    interval: 8000
    onTriggered: {
      var u = root.slowUuid
      if (!u || !root.busy[u]) return
      root.vpnSlow = true
      var c = (root.net.connections || []).filter(function(x) { return x.uuid === u })[0]
      if (root.vpnAuthUuid !== u) {
        root.statusError = false
        root.status = root.t("vpnSlow").arg(c ? root.displayName(c) : "")
        statusTimer.stop()
      }
    }
  }

  // Connections whose activation was cancelled (the "connect" result is ignored).
  property var cancelled: ({})
  // Stop a connection that is "connecting" (card, Wi-Fi or VPN).
  function cancelConnect(uuid) {
    root.cancelled[uuid] = true
    run(["conn-down", uuid], function(res) {
      refresh()
      report(res.ok ? { ok: true, code: "connect_cancelled" } : res)
    })
  }

  function startScan() {
    if (root.scanning) return
    root.scanning = true
    run(["bt-scan", "12"], function(res) {
      root.scanning = false
      refresh()
    })
  }

  Timer {
    interval: root.scanning ? 2000 : 5000
    repeat: true
    running: root.opened && root.view === "list"
    onTriggered: root.refresh()
  }

  // ---------- editor ----------

  readonly property var schema: [
    { section: "general", key: "connection.id", type: "text" },
    { section: "general", key: "802-11-wireless.ssid", type: "readonly" },
    // Card MAC (read-only): the permanent one, and the one in use when different (cloned/random).
    { section: "general", key: "medium", type: "readonly", virtual: true },
    { section: "general", key: "mac.permanent", type: "readonly", virtual: true },
    { section: "general", key: "mac.current", type: "readonly", virtual: true },
    { section: "general", key: "connection.autoconnect", type: "bool" },
    { section: "general", key: "connection.autoconnect-priority", type: "text", hint: "0", noVpn: true, noWg: true, desc: "desc.priority" },
    { section: "general", key: "connection.interface-name", type: "text", noVpn: true },
    { section: "ipv4", key: "ipv4.method", noWg: true, noVpn: true, type: "choice", options: ["auto", "manual", "link-local", "shared", "disabled"] },
    { section: "ipv4", key: "ipv4.addresses", noVpn: true, type: "text", hint: "hint.addresses4", needs: "manual" },
    { section: "ipv4", key: "ipv4.gateway", noWg: true, noVpn: true, type: "text", hint: "192.168.1.1", needs: "manual" },
    { section: "ipv4", key: "ipv4.dns", type: "text", hint: "hint.dns4" },
    { section: "ipv4", key: "ipv4.dns-search", type: "text", hint: "example.com" },
    { section: "ipv4", key: "ipv4.ignore-auto-dns", noWg: true, type: "bool" },
    { section: "ipv4", key: "ipv4.routes", noWg: true, type: "text", hint: "hint.routes4" },
    { section: "ipv4", key: "ipv4.never-default", noWg: true, noVpn: true, type: "bool" },
    { section: "ipv6", key: "ipv6.method", noWg: true, noVpn: true, type: "choice", options: ["auto", "dhcp", "manual", "link-local", "shared", "ignore", "disabled"] },
    { section: "ipv6", key: "ipv6.addresses", noVpn: true, type: "text", hint: "hint.addresses6", needs: "manual" },
    { section: "ipv6", key: "ipv6.gateway", noWg: true, noVpn: true, type: "text", hint: "2001:db8::1", needs: "manual" },
    { section: "ipv6", key: "ipv6.dns", type: "text", hint: "hint.dns6" },
    { section: "ipv6", key: "ipv6.dns-search", type: "text", hint: "example.com" },
    { section: "ipv6", key: "ipv6.ignore-auto-dns", noWg: true, type: "bool" },
    { section: "ipv6", key: "ipv6.routes", noWg: true, type: "text", hint: "hint.routes6" },
    { section: "ipv6", key: "ipv6.never-default", noWg: true, noVpn: true, type: "bool" },
    { section: "ipv6", key: "ipv6.addr-gen-mode", noWg: true, noVpn: true, type: "choice", options: ["default", "eui64", "stable-privacy", "default-or-eui64"] },
    { section: "hardware", key: "802-3-ethernet.mtu", type: "text", hint: "hint.mtu" },
    { section: "hardware", key: "802-3-ethernet.cloned-mac-address", type: "text", hint: "hint.mac" },
    { section: "hardware", key: "802-11-wireless.mtu", type: "text", hint: "hint.mtu" },
    { section: "hardware", key: "802-11-wireless.cloned-mac-address", type: "text", hint: "hint.mac" },
    // Advanced (wired). "link.mode" is virtual: it combines auto-negotiate, speed and duplex.
    { section: "advanced", key: "link.mode", type: "choice", virtual: true, options: ["default", "auto", "fixed"] },
    { section: "advanced", key: "802-3-ethernet.speed", type: "choice", options: "speeds", showIf: { key: "link.mode", value: "fixed" } },
    { section: "advanced", key: "802-3-ethernet.duplex", type: "choice", options: ["full", "half"], showIf: { key: "link.mode", value: "fixed" } },
    { section: "advanced", key: "802-3-ethernet.wake-on-lan", type: "choice", options: ["default", "ignore", "magic"] },
    { section: "advanced", key: "ethtool.feature-tso", type: "choice", options: ["", "on", "off"] },
    { section: "advanced", key: "ethtool.feature-gso", type: "choice", options: ["", "on", "off"] },
    { section: "advanced", key: "ethtool.feature-gro", type: "choice", options: ["", "on", "off"] },
    { section: "advanced", key: "ethtool.feature-rx", type: "choice", options: ["", "on", "off"] },
    { section: "advanced", key: "ethtool.feature-tx", type: "choice", options: ["", "on", "off"] },
    // Security (Wi-Fi)
    { section: "wifisec", key: "wifi:security", type: "choice", options: ["open", "wpa-psk", "sae", "wpa-eap"] },
    { section: "wifisec", key: "wifi:psk", type: "secret", virtual: true, showIfRe: { key: "wifi:security", re: "^(wpa-psk|sae)$" } },
    { section: "wifisec", key: "wifi:eap", type: "choice", options: ["peap", "ttls", "tls", "pwd"], showIf: { key: "wifi:security", value: "wpa-eap" } },
    { section: "wifisec", key: "wifi:phase2", type: "choice", options: ["mschapv2", "pap", "gtc", "mschap", "chap", "md5"],
      showIfRe: [{ key: "wifi:security", re: "^wpa-eap$" }, { key: "wifi:eap", re: "^(peap|ttls)$" }] },
    { section: "wifisec", key: "wifi:identity", type: "text", showIf: { key: "wifi:security", value: "wpa-eap" } },
    { section: "wifisec", key: "wifi:password", type: "secret", virtual: true,
      showIfRe: [{ key: "wifi:security", re: "^wpa-eap$" }, { key: "wifi:eap", re: "^(peap|ttls|pwd)$" }] },
    { section: "wifisec", key: "wifi:anonymous", type: "text", desc: "wifi.desc.anonymous",
      showIfRe: [{ key: "wifi:security", re: "^wpa-eap$" }, { key: "wifi:eap", re: "^(peap|ttls)$" }] },
    { section: "wifisec", key: "wifi:clientcert", type: "file",
      showIfRe: [{ key: "wifi:security", re: "^wpa-eap$" }, { key: "wifi:eap", re: "^tls$" }] },
    { section: "wifisec", key: "wifi:privkey", type: "file",
      showIfRe: [{ key: "wifi:security", re: "^wpa-eap$" }, { key: "wifi:eap", re: "^tls$" }] },
    { section: "wifisec", key: "wifi:keypass", type: "secret", virtual: true,
      showIfRe: [{ key: "wifi:security", re: "^wpa-eap$" }, { key: "wifi:eap", re: "^tls$" }] },
    { section: "wifisec", key: "wifi:systemca", type: "bool", desc: "wifi.desc.systemca", showIf: { key: "wifi:security", value: "wpa-eap" } },
    { section: "wifisec", key: "wifi:ca", type: "file", desc: "wifi.desc.ca", showIf: { key: "wifi:security", value: "wpa-eap" } },
    { section: "wifisec", key: "wifi:domain", type: "text", hint: "radius.example.org", desc: "wifi.desc.domain", showIf: { key: "wifi:security", value: "wpa-eap" } },
    { section: "wifisec", key: "802-11-wireless.hidden", type: "bool", desc: "wifi.desc.hidden" },
    // Advanced (Wi-Fi)
    { section: "advanced", key: "802-11-wireless.band", type: "choice", options: ["", "a", "bg"] },
    { section: "advanced", key: "802-11-wireless.powersave", type: "choice", options: ["0", "1", "2", "3"] },
    { section: "advanced", key: "802-11-wireless.mac-address-randomization", type: "choice", options: ["default", "never", "always"] },
    // ---- OpenVPN ("ovpn:<vpn.data option>" keys; saved by ovpn-save) ----
    { section: "ovpnserver", key: "ovpn:remote", type: "text", hint: "vpn.example.com:1194:udp", desc: "ovpn.desc.remote" },
    { section: "ovpnserver", key: "vpn.alltraffic", type: "bool", virtual: true },
    { section: "ovpnserver", key: "ovpn:connection-type", type: "choice", options: ["tls", "password", "password-tls", "static-key"] },
    { section: "ovpnserver", key: "ovpn:creds", type: "creds", virtual: true, showIfRe: { key: "ovpn:connection-type", re: "password" } },
    { section: "ovpncerts", key: "ovpn:ca", type: "file", desc: "ovpn.desc.ca" },
    { section: "ovpncerts", key: "ovpn:cert", type: "file" },
    { section: "ovpncerts", key: "ovpn:key", type: "file" },
    { section: "ovpncerts", key: "ovpn:keypass", type: "creds", virtual: true },
    { section: "ovpncerts", key: "ovpn:ta", type: "file", desc: "ovpn.desc.ta" },
    { section: "ovpncerts", key: "ovpn:ta-dir", type: "choice", options: ["", "0", "1"], showIfSet: "ovpn:ta" },
    { section: "ovpncerts", key: "ovpn:tls-crypt", type: "file", desc: "ovpn.desc.tlsCrypt" },
    { section: "ovpncerts", key: "ovpn:tls-crypt-v2", type: "file" },
    { section: "ovpncerts", key: "ovpn:extra-certs", type: "file" },
    { section: "ovpnsec", key: "ovpn:data-ciphers", type: "text", hint: "AES-256-GCM:AES-128-GCM:CHACHA20-POLY1305", desc: "ovpn.desc.dataCiphers" },
    { section: "ovpnsec", key: "ovpn:data-ciphers-fallback", type: "text", hint: "AES-256-CBC" },
    { section: "ovpnsec", key: "ovpn:auth", type: "choice", options: ["", "SHA1", "SHA256", "SHA384", "SHA512"] },
    { section: "ovpnsec", key: "ovpn:tls-version-min", type: "choice", options: ["", "1.0", "1.1", "1.2", "1.3"] },
    { section: "ovpnsec", key: "ovpn:tls-version-max", type: "choice", options: ["", "1.0", "1.1", "1.2", "1.3"] },
    { section: "ovpnsec", key: "ovpn:remote-cert-tls", type: "choice", options: ["", "server"], desc: "ovpn.desc.remoteCertTls" },
    { section: "ovpnsec", key: "ovpn:verify-x509-name", type: "text", hint: "name:vpn.example.com", desc: "ovpn.desc.verifyName" },
    { section: "ovpnsec", key: "ovpn:tls-cipher", type: "text", hint: "TLS-ECDHE-ECDSA-WITH-AES-256-GCM-SHA384" },
    { section: "ovpntun", key: "ovpn:dev", type: "text", hint: "tun", desc: "ovpn.desc.dev" },
    { section: "ovpntun", key: "ovpn:tunnel-mtu", type: "text", hint: "1500" },
    { section: "ovpntun", key: "ovpn:mssfix", type: "text", hint: "1450", desc: "ovpn.desc.mssfix" },
    { section: "ovpntun", key: "ovpn:fragment-size", type: "text", hint: "1300" },
    { section: "ovpntun", key: "ovpn:connect-timeout", type: "text", hint: "120" },
    { section: "ovpntun", key: "ovpn:ping", type: "text", hint: "10", desc: "ovpn.desc.ping" },
    { section: "ovpntun", key: "ovpn:ping-restart", type: "text", hint: "60" },
    { section: "ovpntun", key: "ovpn:ping-exit", type: "text", hint: "120" },
    { section: "ovpntun", key: "ovpn:reneg-seconds", type: "text", hint: "3600" },
    { section: "ovpntun", key: "ovpn:remote-random", type: "bool" },
    { section: "ovpntun", key: "ovpn:float", type: "bool", desc: "ovpn.desc.float" },
    { section: "ovpntun", key: "ovpn:allow-pull-fqdn", type: "bool" },
    { section: "ovpnproxy", key: "ovpn:proxy-type", type: "choice", options: ["", "http", "socks"] },
    { section: "ovpnproxy", key: "ovpn:proxy-server", type: "text", hint: "proxy.example.com", showIfSet: "ovpn:proxy-type" },
    { section: "ovpnproxy", key: "ovpn:proxy-port", type: "text", hint: "8080", showIfSet: "ovpn:proxy-type" },
    { section: "ovpnproxy", key: "ovpn:http-proxy-username", type: "text", showIf: { key: "ovpn:proxy-type", value: "http" } },
    { section: "ovpnproxy", key: "ovpn:proxypass", type: "creds", virtual: true, showIf: { key: "ovpn:proxy-type", value: "http" } },
    { section: "ovpnproxy", key: "ovpn:proxy-retry", type: "bool", showIfSet: "ovpn:proxy-type" },
    { section: "ovpnbehav", key: "vpn.persistent", type: "bool", desc: "ovpn.desc.persistent" },
    { section: "ovpnbehav", key: "ovpn:secondaries", type: "secondaries", virtual: true },
    { section: "ovpnother", key: "ovpn:other", type: "otherlist", virtual: true },
    { section: "ovpnold", key: "ovpn:compress", type: "choice", options: ["", "no", "lzo", "lz4", "lz4-v2", "yes"], desc: "ovpn.old.compress" },
    { section: "ovpnold", key: "ovpn:comp-lzo", type: "choice", options: ["", "no-by-default", "adaptive", "yes", "no"], desc: "ovpn.old.compLzo" },
    { section: "ovpnold", key: "ovpn:dev-type", type: "choice", options: ["", "tun", "tap"], desc: "ovpn.old.tap" },
    { section: "ovpnold", key: "ovpn:cipher", type: "text", hint: "AES-256-CBC", desc: "ovpn.old.cipher" },
    { section: "ovpnold", key: "ovpn:keysize", type: "text", hint: "256", desc: "ovpn.old.keysize" },
    { section: "ovpnold", key: "ovpn:ns-cert-type", type: "choice", options: ["", "server", "client"], desc: "ovpn.old.nsCertType" },
    { section: "ovpnold", key: "ovpn:tls-remote", type: "text", desc: "ovpn.old.tlsRemote" },
    { section: "ovpnold", key: "ovpn:static-key", type: "file", desc: "ovpn.old.staticKey" },
    { section: "ovpnold", key: "ovpn:static-key-direction", type: "choice", options: ["", "0", "1"], showIfSet: "ovpn:static-key" },
    { section: "ovpnold", key: "ovpn:local-ip", type: "text", showIfSet: "ovpn:static-key" },
    { section: "ovpnold", key: "ovpn:remote-ip", type: "text", showIfSet: "ovpn:static-key" }
  ]

  function fieldLabel(key) {
    var specific = "field." + key
    var s = root.t(specific)
    if (s !== specific) return s
    var short = key.substring(key.indexOf(".") + 1)
    if (short === "method") return root.t("field.method")
    var generic = "field." + short
    s = root.t(generic)
    return s !== generic ? s : short
  }

  function hintText(h) {
    if (!h) return ""
    var s = root.t(h)
    return s === h ? h : s
  }

  function methodLabel(m) {
    var k = "method." + m
    var s = root.t(k)
    return s === k ? m : s
  }

  property string pendingReveal: ""      // field to show once the editor has loaded
  function openEditor(conn) {
    root.editConn = conn
    root.original = ({})
    root.live = ({})
    root.editHw = null
    root.openSections = ({})
    root.maxBackupsDraft = root.maxBackups
    root.draft = ({})
    root.wgOrig = null
    root.wgDraft = null
    root.ovpnInfo = null
    root.wifiInfo = null
    root.backups = []
    root.status = ""
    root.view = "edit"
    run(["conn-show", conn.uuid], function(res) {
      if (!res.ok) { report(res); return }
      var f = res.fields
      if ("802-3-ethernet.auto-negotiate" in f) f["link.mode"] = root.linkModeOf(f)
      // The medium is computed when shown (editMediumText), because the card data
      // may not have arrived yet when the profile loads.
      if (root.editKind(f) !== "") f["medium"] = ""
      if (res.mac) {
        f["mac.permanent"] = res.mac.permanent
        if (res.mac.changed) f["mac.current"] = res.mac.current + "  (" + root.t("macSpoofed") + ")"
      }
      root.setWgData(res.wg)
      root.ovpnInfo = res.ovpn || null
      if (res.ovpn) root.ovpnFields(f, res.ovpn)
      root.wifiInfo = res.wifi || null
      if (res.wifi) root.wifiFields(f, res.wifi)
      root.original = f
      root.live = res.live || ({})
      Qt.callLater(root.dataLoaded)
      if (root.pendingReveal !== "") {
        var rk = root.pendingReveal; root.pendingReveal = ""
        Qt.callLater(function() { root.revealField(rk) })
      }
      var iface = f["connection.interface-name"] || (root.editConn && root.editConn.device) || ""
      if (f["connection.type"] === "802-3-ethernet" && iface)
        run(["hw-info", iface], function(r) { if (r.ok) root.editHw = r })
      // Opened by payload: fill in name and state from the data read.
      if (root.editConn && !root.editConn.name)
        root.editConn = Object.assign({}, root.editConn, {
          name: res.fields["connection.id"] || "",
          active: Object.keys(root.live).length > 0
        })
      root.draft = Object.assign({}, f)
    })
    loadBackups()
    loadSettings()
  }

  function loadSettings() {
    run(["settings-get"], function(res) { if (res.ok) { root.maxBackups = res.maxBackups; root.maxBackupsDraft = res.maxBackups } })
  }

  // Saves the chosen number of backups (if it changed) and then continues with next().
  function saveMaxBackups(next) {
    if (!root.maxBackupsEdited()) { if (next) next(); return }
    run(["settings-set", "maxBackups", String(root.maxBackupsDraft)], function(res) {
      if (res.ok) { root.maxBackups = res.maxBackups; root.maxBackupsDraft = res.maxBackups; loadBackups(); if (next) next() }
      else report(res)
    })
  }

  function deleteBackup(file) {
    confirm.message = root.t("confirmDeleteBackup")
    confirm.pending = function() {
      run(["backup-delete", file], function(res) { report(res); loadBackups() })
    }
    confirm.opened = true
  }

  function loadBackups() {
    if (!root.editConn) return
    run(["conn-backups", root.editConn.uuid], function(res) {
      if (res.ok) root.backups = res.backups
    })
  }

  function setDraft(key, value) {
    var d = Object.assign({}, root.draft)
    // Leaving manual mode: fixed addresses, gateway and DNS no longer make
    // sense. If they stayed, NetworkManager would keep using them alongside DHCP.
    var dot = key.indexOf(".")
    var prefix = key.substring(0, dot)
    if (key.substring(dot + 1) === "method" && d[key] === "manual" && value !== "manual") {
      var cleared = []
      ;["addresses", "gateway", "dns"].forEach(function(f) {
        var k = prefix + "." + f
        if (k in d && d[k] !== "") { d[k] = ""; cleared.push(root.fieldLabel(k)) }
      })
      if ((prefix + ".ignore-auto-dns") in d) d[prefix + ".ignore-auto-dns"] = "no"
      if (cleared.length) {
        root.statusError = false
        root.status = root.t("clearedManual").arg(cleared.join(", "))
      }
    }
    if (key === "link.mode") {
      var speeds = root.speedOptions()
      if (value === "fixed") {
        d["802-3-ethernet.auto-negotiate"] = "no"
        if (!d["802-3-ethernet.speed"] || d["802-3-ethernet.speed"] === "0") d["802-3-ethernet.speed"] = speeds[speeds.length - 1]
        if (!d["802-3-ethernet.duplex"]) d["802-3-ethernet.duplex"] = "full"
      } else {
        d["802-3-ethernet.auto-negotiate"] = value === "auto" ? "yes" : "no"
        d["802-3-ethernet.speed"] = "0"
        d["802-3-ethernet.duplex"] = ""
      }
    }
    d[key] = value
    if (key === "vpn.alltraffic")
      ["ipv4", "ipv6"].forEach(function(f) { if ((f + ".never-default") in d) d[f + ".never-default"] = value === "yes" ? "no" : "yes" })
    if (root.editIsWg && (key === "ipv4.addresses" || key === "ipv6.addresses"))
      d[prefix + ".method"] = String(value).trim() !== "" ? "manual" : "disabled"
    root.draft = d
  }

  function changedPairs() {
    var pairs = []
    for (var i = 0; i < root.schema.length; i++) {
      var k = root.schema[i].key
      if (root.schema[i].virtual || root.schema[i].type === "readonly" || !(k in root.original) || k.indexOf("ovpn:") === 0 || k.indexOf("wifi:") === 0) continue
      if (String(root.draft[k]) !== String(root.original[k])) pairs.push(k, String(root.draft[k]))
    }
    ;["802-3-ethernet.auto-negotiate"].forEach(function(k) {
      if ((k in root.original) && String(root.draft[k]) !== String(root.original[k])) pairs.push(k, String(root.draft[k]))
    })
    return pairs
  }

  // Are there unsaved changes in the editor?
  function hasUnsaved() {
    return root.view === "edit" && !!root.editConn && (root.changedPairs().length > 0 || root.wgChanged() || root.ovpnChanged() || root.wifiChanged() || root.maxBackupsEdited())
  }

  // Leaving the editor (back, Esc, close): with unsaved changes, ask first.
  function leaveView(go) {
    if (!root.hasUnsaved()) { go(); return }
    unsaved.pending = go
    unsaved.selectedIndex = 2
    unsaved.opened = true
  }

  // Confirmation dialogs: on open, focus moves to the panel (keyCatcher), which
  // forwards the keys to the dialog; otherwise Enter would go to the element that was
  // selected behind it (e.g. a switch or a text field). On close, focus
  // returns to that element, if it still exists.
  property var focusBeforeDialog: null
  function dialogOpened() {
    var f = keyCatcher.Window.activeFocusItem
    if (f && f !== keyCatcher) root.focusBeforeDialog = f
    keyCatcher.forceActiveFocus()
  }
  function dialogClosed() {
    var f = root.focusBeforeDialog
    root.focusBeforeDialog = null
    if (confirm.opened || unsaved.opened || root.modalOpen) return
    if (f && f.visible) Qt.callLater(function() { if (f.visible) f.forceActiveFocus() })
  }

  // Action to do after saving successfully ("Save" in the leave question).
  property var afterSave: null

  function requestSave() {
    var pairs = changedPairs()
    var missing = root.ovpnMissingKeys()
    if (missing.length) {
      root.statusError = true; root.status = root.t("ovpn.missingFiles").arg(missing.map(root.fieldLabel).join(", "))
      root.afterSave = null
      root.revealField(missing[0])
      return
    }
    var wifiErr = root.wifiProblemInfo()
    if (wifiErr.msg !== "" && root.wifiChanged()) {
      root.statusError = true; root.status = wifiErr.msg
      root.afterSave = null
      if (wifiErr.key) root.revealField(wifiErr.key)
      return
    }
    if (pairs.length === 0 && !root.wgChanged() && !root.ovpnChanged() && !root.wifiChanged()) {
      var then = root.afterSave; root.afterSave = null
      if (root.maxBackupsEdited()) {
        root.saveMaxBackups(function() { root.statusError = false; root.status = root.t("saved"); if (then) then() })
        return
      }
      root.statusError = false; root.status = root.t("noChanges")
      if (then) then()
      return
    }
    if (root.editConn && root.editConn.active) {
      confirm.message = root.original["connection.type"] === "vpn" ? root.t("confirmVpnReconnect")
        : root.wgNeedsReconnect() ? root.t("confirmReconnect") : root.t("confirmActive")
      confirm.pending = function() { doSave(pairs) }
      confirm.opened = true
      return
    }
    doSave(pairs)
  }

  function doSave(pairs) {
    root.saving = true
    root.status = root.t("working")
    root.statusError = false
    var wg = root.wgChanged()
    var ovpn = root.ovpnPayload()
    var wifi = root.wifiPayload()
    var uuid = root.editConn.uuid
    run([wg ? "wg-save" : ovpn ? "ovpn-save" : wifi ? "wifi-save" : "conn-set", uuid].concat(pairs), function(res) {
      root.saving = false
      report(res, res.reconnect ? "" : root.t("saved"))
      var badField = root.errorField(res)
      if (badField) root.revealField(badField)
      var then = root.afterSave
      root.afterSave = null
      if (res.ok) {
        root.saveMaxBackups(null)
        root.original = Object.assign({}, root.draft)
        if (root.draft["connection.id"]) root.editConn = Object.assign({}, root.editConn, { name: root.draft["connection.id"] })
        // Re-read WireGuard (PresharedKey, DNS priority) as it was saved.
        if (wg) run(["conn-show", uuid], function(r) {
          if (!r.ok || !root.editConn || root.editConn.uuid !== uuid) return
          root.setWgData(r.wg)
        })
        // Wi-Fi: re-read (copied certificates, saved secrets); typed passwords leave the editor.
        if (wifi) run(["conn-show", uuid], function(r) {
          if (!r.ok || !r.wifi || !root.editConn || root.editConn.uuid !== uuid) return
          var f = Object.assign({}, root.original)
          root.wifiInfo = r.wifi
          root.wifiFields(f, r.wifi)
          root.original = f
          root.draft = Object.assign({}, root.draft, f)
        })
        // OpenVPN: re-read (certificates copied to their folder, expiry...).
        if (ovpn) run(["conn-show", uuid], function(r) {
          if (!r.ok || !r.ovpn || !root.editConn || root.editConn.uuid !== uuid) return
          var f = Object.assign({}, root.original)
          root.ovpnInfo = r.ovpn
          root.ovpnFields(f, r.ovpn)
          root.original = f
          root.draft = Object.assign({}, root.draft, f)
        })
      }
      loadBackups()
      refresh()
      var conn = root.editConn
      if (res.ok && then) then()
      if (res.ok && res.reconnect && conn) root.askVpnConnect(conn, true)
    }, wg ? JSON.stringify(root.wgPayload(root.wgDraft)) : ovpn ? JSON.stringify(ovpn) : wifi ? JSON.stringify(wifi) : undefined)
  }

  function restoreBackup(file) {
    confirm.message = root.editConn && root.editConn.active ? root.t("confirmActive") : root.t("restore") + "?"
    confirm.pending = function() {
      root.saving = true
      run(["conn-restore", file], function(res) {
        root.saving = false
        report(res, root.t("restored"))
        if (res.ok && root.editConn) openEditor(root.editConn)
        if (res.ok && res.reconnect && root.editConn) root.askVpnConnect(root.editConn, true)
        refresh()
      })
    }
    confirm.opened = true
  }

  // ---------- display helpers ----------

  // "1000" -> "1 Gb/s", "100" -> "100 Mb/s"
  function speedText(mbps) {
    var n = Number(mbps)
    if (!isFinite(n) || n <= 0) return ""
    return n >= 1000 ? (Math.round(n / 100) / 10) + " Gb/s" : n + " Mb/s"
  }

  function hwFor(dev) {
    return (root.net.hardware || []).filter(function(h) { return h.device === dev })[0] || null
  }

  // Negotiated speed of a connected card: "1 Gb/s", "100 Mb/s half-duplex".
  function hwSpeed(h) {
    if (!h || !h.speed) return ""
    var t = root.speedText(h.speed)
    if (h.duplex === "half") t += " " + root.t("halfDuplex")
    return t
  }

  function hwTitle() {
    var g = root.hwInfo && root.hwInfo.general
    return g && g.product ? g.product : root.hwDev
  }

  function hwSubtitle(h) {
    var parts = [h.device, root.t("devState." + h.state) !== "devState." + h.state ? root.t("devState." + h.state) : h.state]
    var sp = root.hwSpeed(h)
    if (sp) parts.push(sp)
    return parts.join(" · ")
  }

  function openHardware(dev) {
    root.hwDev = dev
    root.hwInfo = null
    root.hwLoading = true
    root.status = ""
    root.view = "hw"
    run(["hw-info", dev], function(res) {
      root.hwLoading = false
      if (res.ok) root.hwInfo = res
      else report(res)
      Qt.callLater(root.dataLoaded)
    })
  }

  // Possible speeds for "fixed speed": the ones the card supports (ethtool),
  // or a common list if ethtool isn't installed.
  function speedOptions() {
    var list = []
    var sup = root.editHw && root.editHw.ethernet ? root.editHw.ethernet.supported : []
    sup.forEach(function(m) {
      var n = parseInt(m)
      if (n > 0 && list.indexOf(String(n)) < 0) list.push(String(n))
    })
    if (list.length === 0) list = ["10", "100", "1000", "2500", "5000", "10000"]
    return list
  }

  // Link mode (virtual field) from NetworkManager's 3 real fields.
  function linkModeOf(f) {
    if (f["802-3-ethernet.auto-negotiate"] === "yes") return "auto"
    if (f["802-3-ethernet.speed"] && f["802-3-ethernet.speed"] !== "0") return "fixed"
    return "default"
  }

  function toggleSection(name) {
    var o = Object.assign({}, root.openSections)
    o[name] = !o[name]
    root.openSections = o
  }

  // Unsaved changes in this group? (for the ● dot on the closed title)
  function sectionChanged(name) {
    if (name === "backups") return root.maxBackupsEdited()
    var keys = root.schema.filter(function(f) {
      return f.section === name && f.type !== "readonly" && f.type !== "creds" && f.type !== "otherlist"
        && !(f.noWg && root.editIsWg) && !(f.noVpn && root.editIsVpn)
    }).map(function(f) { return f.key })
    if (name === "advanced") keys.push("802-3-ethernet.auto-negotiate")
    return keys.some(function(k) { return (k in root.original) && String(root.draft[k]) !== String(root.original[k]) })
  }

  // Summary shown on the title of a closed group.
  function sectionSummary(name) {
    var d = root.draft
    if (name === "general") return d["connection.id"] || ""
    if (name === "ipv4" || name === "ipv6") {
      var m = d[name + ".method"]
      if (m === undefined) return ""
      if (root.editIsWg) return d[name + ".addresses"] || root.t("wgNoAddress")
      if (root.editIsVpn) return d[name + ".dns"] || ""
      var s = root.methodLabel(m)
      if (m === "manual" && d[name + ".addresses"]) s += " · " + d[name + ".addresses"]
      return s
    }
    if (name === "hardware") {
      var mtu = d["802-3-ethernet.mtu"] || d["802-11-wireless.mtu"]
      return mtu ? "MTU " + mtu : ""
    }
    if (name === "advanced") {
      if ("link.mode" in d) {
        var lm = root.optionLabel("link.mode", d["link.mode"])
        return d["link.mode"] === "fixed" ? lm + " · " + root.speedText(d["802-3-ethernet.speed"]) : lm
      }
      if ("802-11-wireless.band" in d) return root.optionLabel("802-11-wireless.band", d["802-11-wireless.band"])
      return ""
    }
    if (name === "backups") return root.backups.length ? String(root.backups.length) : ""
    if (name === "wifisec" && "wifi:security" in d) {
      var ws = root.optionLabel("wifi:security", d["wifi:security"])
      if (d["wifi:security"] === "wpa-eap") ws += " · " + root.optionLabel("wifi:eap", d["wifi:eap"])
      return d["802-11-wireless.hidden"] === "yes" ? ws + " · " + root.t("wifi.hiddenShort") : ws
    }
    if (name === "ovpnother") { var n = root.ovpnOther().length; return n ? root.t("ovpn.otherCount").arg(n) : "" }
    if (name === "ovpnserver")
      return (String(d["ovpn:remote"] || "").split(/[ ,]+/)[0] || "") + (d["vpn.alltraffic"] === "yes" ? " · " + root.t("wg.allTraffic") : "")
    if (name === "ovpncerts") {
      var c = root.ovpnInfo && root.ovpnInfo.certs ? (root.ovpnInfo.certs["cert"] || root.ovpnInfo.certs["ca"]) : null
      if (c && c.expires) return (c.expired ? root.t("ovpn.expired") : root.t("ovpn.validUntil")).arg(c.expires)
      return ""
    }
    return ""
  }

  function optionLabel(key, value) {
    if (key.indexOf(".method") > 0) return root.methodLabel(value)
    if (key.indexOf("ovpn:") === 0) {
      if (value === "") return root.t("ovpn.default")
      var ok = "opt." + key + "." + value, os = root.t(ok)
      return os === ok ? value : os
    }
    if (key === "802-3-ethernet.speed") return root.speedText(value) || value
    var short = key.substring(key.lastIndexOf(".") + 1)
    var k = "opt." + short + "." + (value === "" ? "default" : value)
    var s = root.t(k)
    return s === k ? value : s
  }

  function editKind(f) {
    return ({ "802-3-ethernet": "ethernet", "802-11-wireless": "wifi", "vpn": "vpn", "wireguard": "vpn", "bluetooth": "bluetooth" })[f["connection.type"]] || ""
  }

  function editMediumText() {
    var f = root.original
    var c = Object.assign({}, root.editConn || {}, { kind: root.editKind(f), iface: f["connection.interface-name"] || "" })
    return root.mediumLabel(root.mediumOf(c)) || "—"
  }

  function mediumLabel(m) {
    if (!m) return ""
    var k = "medium." + m, v = root.t(k)
    return v === k ? m : v
  }

  // Medium of a connection: by type (VPN = virtual) or by card.
  function mediumOf(c) {
    if (!c) return ""
    if (c.kind === "vpn") return "virtual"
    var h = root.hwFor(c.device || c.iface)
    if (h && h.medium) return h.medium
    return c.kind === "wifi" || c.kind === "bluetooth" ? "air" : ""
  }

  function kindIcon(kind) {
    return ({ ethernet: "󰈀", wifi: "󰖩", vpn: "󰖂", bluetooth: "󰂯" })[kind] || "󰛳"
  }

  function btIcon(icon) {
    if (/headset|headphone/.test(icon)) return "󰋋"
    if (/audio|speaker/.test(icon)) return "󰓃"
    if (/mouse/.test(icon)) return "󰍽"
    if (/keyboard/.test(icon)) return "󰌌"
    if (/phone/.test(icon)) return "󰏲"
    if (/computer/.test(icon)) return "󰟀"
    if (/joystick|gaming/.test(icon)) return "󰊴"
    return "󰂯"
  }

  function connsOf(kind) {
    return (root.net.connections || []).filter(function(c) { return c.kind === kind })
  }

  // VPN certificate expired or expiring in the next 30 days.
  function certWarn(c) {
    return c.certDays !== null && c.certDays !== undefined && c.certDays <= 30
  }

  function connSubtitle(c) {
    var parts = []
    parts.push(c.active ? root.t("active") : c.activating ? root.t("connecting") : root.t("inactive"))
    var iface = c.device || c.iface
    if (c.kind === "vpn") {
      parts.push(root.vpnTypeLabel(c.vpnType))
      if (root.certWarn(c)) parts.push(c.certDays < 0 ? root.t("vpn.certExpired") : c.certDays === 0 ? root.t("vpn.certExpiresToday")
        : c.certDays === 1 ? root.t("vpn.certExpiresIn1") : root.t("vpn.certExpiresIn").arg(c.certDays))
      return parts.join(" · ")
    }
    if (iface) parts.push(c.present === false ? root.t("ifaceMissing").arg(iface) : iface)
    if (c.active) { var sp = root.hwSpeed(root.hwFor(c.device)); if (sp) parts.push(sp) }
    var n = root.networkFor(c)
    if (n) parts.push(root.wifiSubtitle(n))
    else if (c.kind === "wifi" && root.net.wifiEnabled) parts.push(root.t("outOfRange"))
    return parts.join(" · ")
  }

  // Wired cards present, and the profiles that can be used on each
  // (bound to that card or with no card set).
  function wiredCards() {
    return (root.net.devices || []).filter(function(d) { return d.type === "ethernet" }).map(function(d) { return d.device })
  }
  function profilesFor(dev, exceptUuid) {
    return root.connsOf("ethernet").filter(function(c) { return c.uuid !== exceptUuid && (c.iface === dev || c.iface === "") })
  }

  // Wired profiles: can only be deleted if not active and every card they can be
  // used on keeps another profile (the backend checks again). Profiles of a
  // card that is no longer plugged in can always be deleted.
  function forgetBlock(c) {
    if (c.kind !== "ethernet" || c.present === false) return null
    if (c.active || c.activating) return { ok: false, code: "profile_active", arg: c.device || c.iface }
    var cards = c.iface ? [c.iface] : root.wiredCards()
    var last = cards.filter(function(d) { return root.profilesFor(d, c.uuid).length === 0 })[0]
    return last ? { ok: false, code: "last_profile", arg: last } : null
  }
  function canForget(c) { return root.forgetBlock(c) === null }

  // Wired cards to choose from when creating a profile (model and real MAC).
  function wiredHw() {
    return (root.net.hardware || []).filter(function(h) { return h.type === "ethernet" })
  }
  function openEthAdd() {
    root.status = ""
    root.view = "ethAdd"
  }

  // New wired profile for the card (DHCP, doesn't connect by itself); opens in the editor.
  function addWiredProfile(dev) {
    var names = root.connsOf("ethernet").map(function(c) { return c.name })
    var n = 1
    while (names.indexOf(root.t("wiredNew").arg(n)) >= 0) n++
    run(["eth-add", dev, root.t("wiredNew").arg(n)], function(res) {
      report(res)
      if (!res.ok || !res.uuid) return
      refresh()
      openEditor({ uuid: res.uuid, name: res.arg, kind: "ethernet", active: false, iface: dev })
    })
  }

  function btSubtitle(d) {
    var parts = [d.connected ? root.t("connected") : (d.paired ? root.t("paired") : root.t("available"))]
    if (d.battery !== null && d.battery !== undefined) parts.push(root.t("battery").arg(d.battery))
    return parts.join(" · ")
  }

  // ---------- components ----------

  component Label: Text {
    id: lbl
    textFormat: Text.PlainText
    // Set explicitly so it follows the layout direction (mirrored for right-to-left
    // languages) instead of each text's own script.
    horizontalAlignment: Text.AlignLeft
    color: root.fg
    font.family: root.fontFamily
    font.pixelSize: Style.font.body
    elide: Text.ElideRight
    // Cut short: the whole text on hover (one shared tooltip, see textTip).
    HoverHandler {
      onHoveredChanged: hovered && lbl.truncated ? root.hoverTip(lbl) : root.unhoverTip(lbl)
    }
  }

  // Box of a section, with the theme's secondary background.
  component Box: Rectangle {
    default property alias content: boxCol.data
    property int gap: Style.space(2)
    property color fill: root.sectionBg
    Layout.fillWidth: true
    implicitHeight: boxCol.implicitHeight + Style.space(16)
    color: fill
    radius: Style.cornerRadius
    ColumnLayout {
      id: boxCol
      anchors.left: parent.left
      anchors.right: parent.right
      anchors.top: parent.top
      anchors.margins: Style.space(8)
      spacing: parent.gap
    }
  }

  // Clickable group title (list and editor): arrow, name, ● if there are changes,
  // summary when closed, and extra controls on the right (e.g. the Wi-Fi toggle).
  component CollapseHeader: Item {
    id: ch
    property string focusKey: ""      // identifies the element to restore focus after refreshing
    property string title: ""
    property bool open: false
    property string summary: ""
    property bool changed: false
    property string icon: ""
    // Summary on a second line, under the title (main list), instead of beside it.
    property bool summaryBelow: false
    signal toggled()
    default property alias extra: chExtras.data
    Layout.fillWidth: true
    implicitHeight: Math.max(ch.summaryBelow && !ch.open && ch.summary !== "" ? Style.space(44) : Style.space(30), chExtras.implicitHeight)
    activeFocusOnTab: true
    onActiveFocusChanged: if (activeFocus) root.ensureVisible(ch)
    Keys.onReturnPressed: root.keyAct(ch.toggled)
    Keys.onEnterPressed: root.keyAct(ch.toggled)
    Keys.onSpacePressed: root.keyAct(ch.toggled)
    // Right-to-left layouts swap the arrows: "forward" opens the group.
    Keys.onRightPressed: if (LayoutMirroring.enabled ? ch.open : !ch.open) ch.toggled()
    Keys.onLeftPressed: if (LayoutMirroring.enabled ? !ch.open : ch.open) ch.toggled()
    // Focus highlight: background and left bar in the theme colour.
    Rectangle {
      anchors.fill: parent
      anchors.margins: -Style.space(4)
      radius: Style.cornerRadius
      visible: ch.activeFocus && root.keyboardNav
      color: Util.alpha(root.accent, 0.10)
      Rectangle { anchors.left: parent.left; width: 3; height: parent.height; color: root.accent }
    }
    // Behind the extra controls, so it doesn't steal their clicks.
    MouseArea {
      anchors.fill: parent
      cursorShape: Qt.PointingHandCursor
      onPressed: root.mouseFocus(ch)
      onClicked: ch.toggled()
    }
    RowLayout {
      anchors.fill: parent
      anchors.leftMargin: Style.space(4)
      anchors.rightMargin: root.rowRightPad
      spacing: Style.space(8)
      Label {
        text: ch.open ? "󰅀" : (LayoutMirroring.enabled ? "󰅁" : "󰅂")
        color: root.dim
        Layout.preferredWidth: Style.space(14)
      }
      Label {
        visible: ch.icon !== ""
        text: ch.icon
        color: ch.open ? root.accent : root.dim
        font.pixelSize: Style.font.icon
        Layout.preferredWidth: Style.space(18)
        horizontalAlignment: Text.AlignHCenter
      }
      ColumnLayout {
        spacing: Style.space(2)
        Layout.maximumWidth: ch.width - Style.space(120)
        Label {
          text: ch.title.toUpperCase()
          color: ch.open ? root.fg : root.dim
          font.pixelSize: Style.font.caption
          font.bold: true
          font.letterSpacing: 1.5
        }
        Label {
          visible: ch.summaryBelow && !ch.open && ch.summary !== ""
          text: ch.summary
          color: root.dim
          font.pixelSize: Style.font.caption
          Layout.fillWidth: true
        }
      }
      Label {
        visible: ch.changed
        text: "●"
        color: root.accent
        font.pixelSize: Style.font.caption
      }
      // Summary right after the title (only when the group is closed).
      Label {
        visible: !ch.summaryBelow && !ch.open && ch.summary !== ""
        text: ch.summary
        color: root.dim
        font.pixelSize: Style.font.caption
        Layout.fillWidth: true
        Layout.preferredWidth: 1
        Layout.leftMargin: Style.space(6)
      }
      Item { visible: ch.summaryBelow || ch.open || ch.summary === ""; Layout.fillWidth: true; Layout.preferredWidth: 1 }
      RowLayout { id: chExtras; spacing: root.colGap }
    }
  }

  // Borderless text field: just a background, a bit lighter on hover or focus,
  // and a thin line in the theme colour while editing.
  // Notes/warnings box: border and background derived from the theme's accent colour,
  // with margins before and after to stand out from the rest of the section.
  component NoteBox: Rectangle {
    default property alias content: noteCol.data
    Layout.fillWidth: true
    Layout.topMargin: Style.space(6)
    Layout.bottomMargin: Style.space(6)
    Layout.leftMargin: Style.space(4)
    Layout.rightMargin: Style.space(4)
    implicitHeight: noteCol.implicitHeight + Style.space(20)
    radius: Style.cornerRadius
    color: Util.alpha(root.accent, 0.07)
    border.width: 1
    border.color: Util.alpha(root.accent, 0.35)
    ColumnLayout {
      id: noteCol
      anchors.left: parent.left
      anchors.right: parent.right
      anchors.top: parent.top
      anchors.margins: Style.space(10)
      spacing: Style.space(8)
    }
  }

  // One note line: icon in the accent colour and text on the right.
  component NoteLine: RowLayout {
    property string icon: ""
    property string text: ""
    Layout.fillWidth: true
    spacing: Style.space(10)
    Label { text: parent.icon; color: root.accent; font.pixelSize: Style.font.bodySmall; Layout.alignment: Qt.AlignTop }
    Label {
      text: parent.text
      color: root.fg
      opacity: 0.85
      wrapMode: Text.Wrap
      elide: Text.ElideNone
      font.pixelSize: Style.font.bodySmall
      Layout.fillWidth: true
    }
  }

  // Label of an editor field (left column).
  component FieldLabel: Label {
    Layout.preferredWidth: Style.space(190)
    font.pixelSize: Style.font.bodySmall
    wrapMode: Text.Wrap
    elide: Text.ElideNone
  }

  // WireGuard text field: shows "value" and reports edited(text).
  component WgField: FlatField {
    id: wf
    property string value: ""
    property string hint: ""
    property bool secret: false
    property bool selectOnFocus: false
    signal edited(string v)
    onActiveFocusChanged: if (activeFocus) { root.ensureVisible(wf); if (wf.selectOnFocus) wf.selectAll() }
    Layout.fillWidth: true
    text: wf.value
    onValueChanged: if (wf.text !== wf.value) wf.text = wf.value
    echoMode: wf.secret ? TextInput.Password : TextInput.Normal
    placeholderText: wf.hint
    placeholderTextColor: Util.alpha(root.fg, 0.28)
    font.family: root.fontFamily
    font.pixelSize: Style.font.bodySmall
    onTextEdited: wf.edited(wf.text)
  }

  component FlatField: TextField {
    id: ff
    horizontalAlignment: TextInput.AlignLeft   // explicit, so it mirrors for right-to-left
    onActiveFocusChanged: if (activeFocus) root.ensureVisible(ff)
    background: Rectangle {
      radius: Style.cornerRadius
      color: ff.activeFocus || (ff.hovered && !root.keyboardNav) ? root.fieldBgHot : root.fieldBg
      Rectangle {
        visible: ff.activeFocus
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: 2
        color: root.accent
      }
    }
  }

  // Borderless choice box, with the options list in a popup.
  component FlatSelect: Rectangle {
    id: fs
    property string focusKey: ""      // identifies the element to restore focus after refreshing
    property var options: []          // [{value, label}]
    property string value: ""
    property int hi: 0                // option highlighted in the popup (keyboard)
    signal picked(string value)
    implicitHeight: Style.spacing.controlHeight
    radius: Style.cornerRadius
    color: (fsMouse.containsMouse && !root.keyboardNav) || fsPopup.opened || (fs.activeFocus && root.keyboardNav) ? root.fieldBgHot : root.fieldBg
    activeFocusOnTab: visible
    onActiveFocusChanged: if (activeFocus) root.ensureVisible(fs)
    function openPopup() {
      fs.hi = Math.max(0, fs.options.findIndex(function(o) { return String(o.value) === String(fs.value) }))
      fsPopup.open()
    }
    Keys.onReturnPressed: root.keyAct(openPopup)
    Keys.onEnterPressed: root.keyAct(openPopup)
    Keys.onSpacePressed: root.keyAct(openPopup)
    function pickIndex(i) {
      var o = fs.options[i]
      fsPopup.close()
      if (o && String(o.value) !== String(fs.value)) fs.picked(String(o.value))
    }
    function labelOf(v) {
      for (var i = 0; i < options.length; i++) if (String(options[i].value) === String(v)) return options[i].label
      return v
    }
    Label {
      anchors.left: parent.left
      anchors.right: chev.left
      anchors.verticalCenter: parent.verticalCenter
      anchors.leftMargin: Style.space(10)
      text: fs.labelOf(fs.value)
      font.pixelSize: Style.font.bodySmall
    }
    Label {
      id: chev
      anchors.right: parent.right
      anchors.rightMargin: Style.space(10)
      anchors.verticalCenter: parent.verticalCenter
      text: "󰅀"
      color: root.dim
    }
    Rectangle {
      visible: fsPopup.opened || (fs.activeFocus && root.keyboardNav)
      anchors.left: parent.left
      anchors.right: parent.right
      anchors.bottom: parent.bottom
      height: 2
      color: root.accent
    }
    MouseArea {
      id: fsMouse
      anchors.fill: parent
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      onPressed: root.mouseFocus(fs)
      onClicked: fsPopup.opened ? fsPopup.close() : fs.openPopup()
    }
    QQC.Popup {
      id: fsPopup
      y: fs.height + 2
      width: fs.width
      padding: Style.space(4)
      focus: true
      onClosed: fs.forceActiveFocus()
      // Keyboard inside the list: ↑↓ chooses, Enter confirms, Esc closes.
      background: Rectangle {
        color: Commons.Color.popups.background
        radius: Style.cornerRadius
        border.color: Commons.Color.popups.border
        border.width: 1
      }
      contentItem: Column {
        focus: true
        Keys.onUpPressed: fs.hi = Math.max(0, fs.hi - 1)
        Keys.onDownPressed: fs.hi = Math.min(fs.options.length - 1, fs.hi + 1)
        Keys.onReturnPressed: fs.pickIndex(fs.hi)
        Keys.onEnterPressed: fs.pickIndex(fs.hi)
        Keys.onSpacePressed: fs.pickIndex(fs.hi)
        Keys.onEscapePressed: fsPopup.close()
        Repeater {
          model: fs.options
          delegate: Rectangle {
            required property var modelData
            width: fsPopup.availableWidth
            height: Style.spacing.controlHeight
            radius: Style.cornerRadius
            required property int index
            readonly property bool current: String(modelData.value) === String(fs.value)
            color: (optMouse.containsMouse && !root.keyboardNav) || index === fs.hi ? root.fieldBgHot : "transparent"
            Label {
              anchors.fill: parent
              anchors.leftMargin: Style.space(8)
              verticalAlignment: Text.AlignVCenter
              text: modelData.label
              color: parent.current ? root.accent : root.fg
              font.pixelSize: Style.font.bodySmall
            }
            MouseArea {
              id: optMouse
              anchors.fill: parent
              hoverEnabled: true
              onContainsMouseChanged: if (containsMouse && !root.keyboardNav) fs.hi = index
              cursorShape: Qt.PointingHandCursor
              onClicked: fs.pickIndex(index)
            }
          }
        }
      }
    }
  }

  component SectionTitle: RowLayout {
    property string title: ""
    default property alias extra: extras.data
    Layout.fillWidth: true
    Layout.rightMargin: root.rowRightPad
    Layout.leftMargin: Style.space(4)
    Layout.topMargin: Style.space(2)
    Layout.bottomMargin: Style.space(2)
    spacing: Style.space(8)
    Label {
      text: parent.title.toUpperCase()
      color: root.dim
      font.pixelSize: Style.font.caption
      font.bold: true
      font.letterSpacing: 1.5
      Layout.fillWidth: true
    }
    RowLayout { id: extras; spacing: root.colGap }
  }

  component Row2: Rectangle {
    id: rowRoot
    property string icon: ""
    property string title: ""
    property string subtitle: ""
    property bool highlight: false
    property bool warn: false         // subtitle in the urgent colour (e.g. certificate expiring)
    default property alias actions: actionRow.data
    Layout.fillWidth: true
    implicitHeight: Style.space(52)
    radius: Style.cornerRadius
    color: hover.hovered && !root.keyboardNav ? Util.alpha(root.fg, 0.06) : "transparent"
    HoverHandler { id: hover }
    RowLayout {
      anchors.fill: parent
      anchors.leftMargin: Style.space(10)
      anchors.rightMargin: root.rowRightPad
      spacing: Style.space(12)
      Label {
        text: rowRoot.icon
        font.pixelSize: Style.font.iconLarge
        color: rowRoot.highlight ? root.accent : root.fg
        Layout.preferredWidth: Style.space(24)
        horizontalAlignment: Text.AlignHCenter
      }
      ColumnLayout {
        Layout.fillWidth: true
        spacing: 0
        Label { text: rowRoot.title; Layout.fillWidth: true; color: rowRoot.highlight ? root.accent : root.fg }
        Label { text: (rowRoot.warn ? "󰀦  " : "") + rowRoot.subtitle; Layout.fillWidth: true; color: rowRoot.warn ? root.urgent : root.dim; font.pixelSize: Style.font.caption; visible: text !== "" }
      }
      RowLayout { id: actionRow; spacing: root.colGap }
    }
  }

  // "label: value" row of the details view. The value can be selected/copied.
  component InfoRow: RowLayout {
    property string label: ""
    property string value: ""
    Layout.fillWidth: true
    Layout.leftMargin: Style.space(4)
    Layout.rightMargin: Style.space(4)
    spacing: Style.space(12)
    Label {
      text: parent.label
      color: root.dim
      font.pixelSize: Style.font.bodySmall
      wrapMode: Text.Wrap
      elide: Text.ElideNone
      Layout.preferredWidth: Style.space(170)
      Layout.alignment: Qt.AlignTop
    }
    TextEdit {
      text: parent.value
      textFormat: TextEdit.PlainText
      readOnly: true
      selectByMouse: true
      wrapMode: TextEdit.Wrap
      color: root.fg
      selectionColor: Util.alpha(root.accent, 0.4)
      font.family: root.fontFamily
      font.pixelSize: Style.font.bodySmall
      Layout.fillWidth: true
    }
  }

  component Empty: Label {
    color: root.dim
    font.pixelSize: Style.font.bodySmall
    font.italic: true
    Layout.leftMargin: Style.space(10)
    Layout.topMargin: Style.space(4)
  }

  // Switch: grey when off, the theme's main colour when on.
  // Pulses while the action runs. Follows the theme's rounding.
  component Switch: Item {
    id: sw
    // Read-only: shows the state, doesn't react to clicks or take focus.
    property bool readOnly: false
    property string focusKey: ""      // identifies the element to restore focus after refreshing
    property bool checked: false
    property bool busy: false
    property bool cancellable: false  // keeps accepting clicks while "busy" (to cancel)
    property real pulse: 1
    signal toggled()
    implicitWidth: Style.space(42)
    implicitHeight: Style.space(22)
    activeFocusOnTab: visible && !readOnly
    onActiveFocusChanged: if (activeFocus) root.ensureVisible(sw)
    Keys.onReturnPressed: root.keyAct(function() { if (!sw.busy || sw.cancellable) sw.toggled() })
    Keys.onEnterPressed: root.keyAct(function() { if (!sw.busy || sw.cancellable) sw.toggled() })
    Keys.onSpacePressed: root.keyAct(function() { if (!sw.busy || sw.cancellable) sw.toggled() })
    // Focus ring
    Rectangle {
      anchors.fill: parent
      anchors.margins: -4
      radius: Style.cornerRadius > 0 ? height / 2 : 0
      color: "transparent"
      border.color: root.fg
      border.width: 2
      visible: sw.activeFocus && root.keyboardNav
    }
    opacity: busy ? pulse : (readOnly ? 0.6 : 1)
    SequentialAnimation on pulse {
      running: sw.busy
      loops: Animation.Infinite
      NumberAnimation { to: 0.35; duration: 450 }
      NumberAnimation { to: 0.9; duration: 450 }
    }
    Rectangle {
      anchors.fill: parent
      radius: Style.cornerRadius > 0 ? height / 2 : 0
      id: swTrack
      // Read-only: its own soft background with no outline, so it doesn't look clickable.
      color: sw.readOnly ? (sw.checked ? Util.alpha(root.accent, 0.22) : Util.alpha(root.fg, 0.07))
        : (sw.checked ? root.accent : Util.alpha(root.fg, 0.18))
      border.width: sw.readOnly ? 0 : (sw.checked ? 0 : 1)
      border.color: sw.readOnly ? (sw.checked ? root.accent : Util.alpha(root.fg, 0.35)) : Util.alpha(root.fg, 0.28)
      Behavior on color { ColorAnimation { duration: Style.duration(140) } }
      Rectangle {
        width: parent.height - 8
        height: width
        radius: Style.cornerRadius > 0 ? width / 2 : 0
        y: 4
        x: (sw.checked !== sw.LayoutMirroring.enabled) ? parent.width - width - 4 : 4
        color: sw.readOnly ? (sw.checked ? root.accent : Util.alpha(root.fg, 0.35))
          : (sw.checked ? root.bg : Util.alpha(root.fg, 0.55))
        Behavior on x { NumberAnimation { duration: Style.duration(140); easing.type: Easing.OutCubic } }
        Behavior on color { ColorAnimation { duration: Style.duration(140) } }
      }
    }
    MouseArea {
      anchors.fill: parent
      anchors.margins: -Style.space(4)
      cursorShape: Qt.PointingHandCursor
      enabled: (!sw.busy || sw.cancellable) && !sw.readOnly
      onPressed: root.mouseFocus(sw)
      onClicked: sw.toggled()
    }
  }

  // Toggle in its own column, and a fixed-width icon button.
  component ColSwitch: Switch { Layout.preferredWidth: root.switchW; Layout.alignment: Qt.AlignVCenter }
  component SlotButton: SmallButton { bordered: false; Layout.preferredWidth: root.slotW; Layout.preferredHeight: root.slotW }
  // Takes the button column when there is no button (e.g. section titles).
  component SlotSpacer: Item { Layout.preferredWidth: root.slotW; Layout.preferredHeight: 1 }

  // Main button: background in the theme colour; a bit lighter on hover,
  // a bit darker when pressed. The text always keeps its contrast.
  component AccentButton: Rectangle {
    id: ab
    property string focusKey: ""      // identifies the element to restore focus after refreshing
    property string text: ""
    property string iconText: ""
    property bool spinning: false
    signal clicked()
    implicitWidth: abRow.implicitWidth + Style.space(24)
    activeFocusOnTab: visible
    onActiveFocusChanged: if (activeFocus) root.ensureVisible(ab)
    Keys.onReturnPressed: root.keyAct(ab.clicked)
    Keys.onEnterPressed: root.keyAct(ab.clicked)
    Keys.onSpacePressed: root.keyAct(ab.clicked)
    border.color: root.fg
    border.width: activeFocus && root.keyboardNav ? 2 : 0
    implicitHeight: Style.spacing.controlHeight
    radius: Style.cornerRadius
    color: abMouse.pressed ? Qt.darker(root.accent, 1.15)
      : abMouse.containsMouse && !root.keyboardNav ? Qt.lighter(root.accent, 1.15)
      : root.accent
    Behavior on color { ColorAnimation { duration: Style.duration(100) } }
    RowLayout {
      id: abRow
      anchors.centerIn: parent
      spacing: Style.space(8)
      Label {
        visible: ab.iconText !== ""
        text: ab.iconText
        color: root.bg
        font.pixelSize: Style.font.icon
        RotationAnimation on rotation {
          running: ab.spinning
          from: 0; to: 360; duration: 1000
          loops: Animation.Infinite
          onRunningChanged: if (!running) parent.rotation = 0
        }
      }
      Label { text: ab.text; color: root.bg; font.pixelSize: Style.font.bodySmall; font.bold: true }
    }
    MouseArea {
      id: abMouse
      anchors.fill: parent
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      onPressed: root.mouseFocus(ab)
      onClicked: ab.clicked()
    }
  }

  // Own button: Omarchy's always shows the mouse effect, and here mouse and
  // keyboard are exclusive (keyboard active = no mouse effects; mouse = no focus).
  component SmallButton: Rectangle {
    id: fb
    property string focusKey: ""      // identifies the element to restore focus after refreshing
    property string text: ""
    property string iconText: ""
    property string tooltipText: ""
    property bool iconSpinning: false
    property bool bordered: true
    property bool active: false
    property bool focusable: true
    property real fontSize: Style.font.bodySmall
    signal clicked()
    readonly property bool hot: fbMouse.containsMouse && !root.keyboardNav
    implicitHeight: Style.spacing.controlHeight
    implicitWidth: fb.text === "" ? implicitHeight : fbRow.implicitWidth + Style.space(20)
    radius: Style.cornerRadius
    color: fbMouse.pressed ? Util.alpha(root.fg, 0.16)
      : fb.hot ? Util.alpha(root.fg, 0.08)
      : fb.active ? Util.alpha(root.fg, 0.10)
      : "transparent"
    border.width: fb.activeFocus && root.keyboardNav ? 2 : (fb.bordered ? 1 : 0)
    border.color: fb.activeFocus && root.keyboardNav ? root.fg : Util.alpha(root.fg, fb.hot ? 0.6 : 0.35)
    activeFocusOnTab: visible && focusable
    onActiveFocusChanged: if (activeFocus) root.ensureVisible(fb)
    Keys.onReturnPressed: root.keyAct(fb.clicked)
    Keys.onEnterPressed: root.keyAct(fb.clicked)
    Keys.onSpacePressed: root.keyAct(fb.clicked)
    RowLayout {
      id: fbRow
      anchors.centerIn: parent
      spacing: Style.space(6)
      Label {
        visible: fb.iconText !== ""
        text: fb.iconText
        font.pixelSize: Style.font.icon
        RotationAnimation on rotation {
          running: fb.iconSpinning
          from: 0; to: 360; duration: 1000
          loops: Animation.Infinite
          onRunningChanged: if (!running) parent.rotation = 0
        }
      }
      Label { visible: fb.text !== ""; text: fb.text; font.pixelSize: fb.fontSize }
    }
    MouseArea {
      id: fbMouse
      anchors.fill: parent
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      onPressed: root.mouseFocus(fb)
      onClicked: fb.clicked()
    }
    QQC.ToolTip.visible: fb.hot && fb.tooltipText !== ""
    QQC.ToolTip.delay: 500
    QQC.ToolTip.text: fb.tooltipText
  }

  // ---------- window ----------

  // Regular Hyprland window (not an overlay layer): closes with Super+Q/W,
  // can stay open beside other windows, move workspace, etc.
  // The window rule (floating, centred, size) is in ~/.config/hypr.
  FloatingWindow {
    id: win
    title: "Connections"
    color: root.bg
    visible: false
    implicitWidth: 680
    implicitHeight: 820
    minimumSize: Qt.size(520, 480)

    // Closed by Hyprland (Super+Q, button, etc.): tell the shell to stay in sync.
    onVisibleChanged: {
      if (!visible && !root.closingFromHost) {
        if (root.shell && typeof root.shell.hide === "function")
          root.shell.hide((root.manifest && root.manifest.id) || "miguel.connections")
        else root.close()
      }
    }

    Item {
      id: keyCatcher
      anchors.fill: parent
      focus: true
      // Right-to-left languages read the panel mirrored, like Omarchy's own panels.
      LayoutMirroring.enabled: Commons.I18n.rightToLeft
      LayoutMirroring.childrenInherit: true
      // If the focused element disappears (e.g. row recreated), focus returns to the
      // panel so keys keep working.
      Window.onActiveFocusItemChanged: {
        var f = Window.activeFocusItem
        if (root.opened && !f) Qt.callLater(function() { keyCatcher.forceActiveFocus() })
      }
      Keys.onEscapePressed: {
        if (root.wifiForm !== "") root.closePassword()
        else if (root.vpnAuthUuid !== "") root.closeVpnAuth()
        else if (confirm.opened) confirm.opened = false
        else if (unsaved.opened) unsaved.opened = false
        else if (root.view !== "list") root.leaveView(function() { root.view = "list"; root.status = "" })
        else root.dismiss()
      }
      // Keys no element handled arrive here.
      Keys.onPressed: function(event) {
        if (confirm.opened) { confirm.handleKey(event); event.accepted = true; return }
        if (unsaved.opened) { unsaved.handleKey(event); event.accepted = true; return }
        if (event.key === Qt.Key_Tab || event.key === Qt.Key_Backtab) {
          // First Tab: only shows the focus (like the arrows).
          if (!root.keyboardNav) { root.keyboardNav = true; event.accepted = true }
          return
        }
        if (root.modalOpen) return   // in password dialogs the arrows don't leave them
        if (event.key === Qt.Key_Down || event.key === Qt.Key_Up) {
          // First arrow: only shows where the focus is, without skipping the first element.
          if (!root.keyboardNav) root.keyboardNav = true
          else root.focusStep(event.key === Qt.Key_Down)
          event.accepted = true
        }
        else if (event.key === Qt.Key_S && (event.modifiers & Qt.ControlModifier) && root.view === "edit") {
          if (!root.saving) root.requestSave(); event.accepted = true
        } else if ((event.key === Qt.Key_Question || event.text === "?" || event.key === Qt.Key_F1) && root.view === "list") {
          root.openAbout(); event.accepted = true
        } else if (event.key === Qt.Key_R && !event.modifiers && root.view === "list") {
          root.refresh(); event.accepted = true
        } else if (event.key === Qt.Key_Backspace && root.view !== "list" && !root.modalOpen) {
          root.leaveView(function() { root.view = "list"; root.status = "" }); event.accepted = true
        }
      }

      Rectangle {
        id: card
        anchors.fill: parent
        color: root.bg
        MouseArea { anchors.fill: parent; onPressed: root.mouseUsed() }
        // Moving the mouse (more than a few pixels) leaves keyboard mode.
        HoverHandler {
          property point last: Qt.point(-1, -1)
          onPointChanged: {
            var p = point.position
            if (last.x >= 0 && Math.abs(p.x - last.x) + Math.abs(p.y - last.y) > 4) root.keyboardNav = false
            last = p
          }
        }

        ColumnLayout {
          anchors.fill: parent
          anchors.margins: Style.space(18)
          spacing: Style.space(10)

          // Header
          RowLayout {
            Layout.fillWidth: true
            spacing: Style.space(8)
            SmallButton {
              visible: root.view !== "list"
              iconText: LayoutMirroring.enabled ? "󰁔" : "󰁍"
              text: root.t("back")
              onClicked: root.leaveView(function() { root.view = "list"; root.status = "" })
            }
            Label {
              text: root.view === "edit" && root.editConn ? root.displayName(root.editConn)
                : root.view === "hw" ? root.hwTitle()
                : root.view === "about" ? root.t("about")
                : root.view === "vpnAdd" ? root.t("addVpn")
                : root.view === "ethAdd" ? root.t("addProfile")
                : root.view === "ip" && root.ipConn() ? root.displayName(root.ipConn())
                : root.t("title")
              font.pixelSize: Style.font.title
              font.bold: true
              Layout.fillWidth: true
            }
            SmallButton {
              visible: root.view === "list"
              iconText: "󰑐"
              iconSpinning: root.loadingState
              tooltipText: root.t("refresh")
              onClicked: root.refresh()
            }
            SmallButton {
              visible: root.view === "list"
              focusKey: "about"
              iconText: "󰋼"
              tooltipText: root.t("about") + " (?)"
              onClicked: root.openAbout()
            }
            SmallButton { id: headerClose; iconText: "󰅖"; tooltipText: root.t("close"); onClicked: root.leaveView(root.dismiss) }
          }

          PanelSeparator { Layout.fillWidth: true }

          // ---------------- LIST ----------------
          Flickable {
            id: listFlick
            visible: root.view === "list"
            Layout.fillWidth: true
            Layout.fillHeight: true
            contentHeight: listCol.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            // Click on an empty area of the list: removes focus (the Flickable doesn't let
            // the click reach the card).
            MouseArea {
              z: -1
              width: listFlick.width
              height: Math.max(listFlick.contentHeight, listFlick.height)
              onPressed: function(mouse) { root.mouseUsed(); mouse.accepted = false }
            }

            ColumnLayout {
              id: listCol
              width: parent.width
              spacing: Style.space(10)

              // Active connections: summary with IP, always visible
              Box {
                visible: root.activeConns().length > 0
                fill: root.infoBg
                CollapseHeader {
                  title: root.t("activeConnections"); icon: "󰛳"
                  open: !!root.listOpen["active"]; summaryBelow: true; summary: root.listSummary("active")
                  onToggled: root.toggleList("active"); focusKey: "hdr:active"
                }
                ColumnLayout {
                visible: !!root.listOpen["active"]
                Layout.fillWidth: true
                spacing: Style.space(2)
                Repeater {
                  model: root.activeShown()
                  delegate: Row2 {
                    required property var modelData
                    icon: root.kindIcon(modelData.kind)
                    title: root.displayName(modelData)
                    subtitle: root.activeSubtitle(modelData)
                    highlight: true
                    SlotButton {
                      focusKey: "ip:" + modelData.uuid
                      iconText: "󰋼"
                      tooltipText: root.t("details")
                      onClicked: root.openIpDetails(modelData)
                    }
                  }
                }
                // Subtle separation between the connections and the routes.
                Rectangle {
                  visible: root.routesShown().length > 0
                  Layout.fillWidth: true
                  Layout.leftMargin: Style.space(40)
                  Layout.rightMargin: root.rowRightPad + Style.space(4)
                  Layout.topMargin: Style.space(4)
                  Layout.bottomMargin: Style.space(4)
                  implicitHeight: 1
                  color: Util.alpha(root.fg, 0.10)
                }
                // Default routes: where traffic leaves (the first of each family is the one used).
                Repeater {
                  model: root.routesShown()
                  delegate: RowLayout {
                    required property var modelData
                    Layout.fillWidth: true
                    // Routes further right than the connections; the alternative ones one step more,
                    // so they aren't confused with the connections.
                    Layout.leftMargin: modelData.used ? Style.space(40) : Style.space(76)
                    Layout.rightMargin: root.rowRightPad
                    Layout.topMargin: Style.space(2)
                    spacing: Style.space(12)
                    Label {
                      text: "󰑪"
                      color: modelData.used ? root.accent : root.dim
                      font.pixelSize: Style.font.iconLarge
                      Layout.preferredWidth: Style.space(24)
                      horizontalAlignment: Text.AlignHCenter
                    }
                    ColumnLayout {
                      spacing: 0
                      Layout.fillWidth: true
                      Label {
                        // "Default route (IPv4 · active)" / "(IPv4 · backup)"
                        text: root.t("defaultRoute") + " (IPv" + modelData.family + " · "
                          + (modelData.used ? root.t("activeRoute") : root.t("backupRoute")) + ")"
                        color: modelData.used ? root.fg : root.dim
                        font.pixelSize: Style.font.bodySmall
                        Layout.fillWidth: true
                      }
                      Label {
                        text: root.routeText(modelData)
                        color: root.dim
                        font.pixelSize: Style.font.caption
                        Layout.fillWidth: true
                      }
                    }
                  }
                }
                // Show / hide the other connections and routes
                SmallButton {
                  // There is only something to show when there are more connections (routes come with them).
                  visible: root.activeConns().length > 1
                  focusKey: "active:more"
                  bordered: false
                  Layout.leftMargin: Style.space(4)
                  iconText: root.activeExpanded ? "󰅃" : "󰅀"
                  text: root.activeMoreText()
                  onClicked: root.activeExpanded = !root.activeExpanded
                }
                }
              }

              // Wired
              Box {
              CollapseHeader {
                title: root.t("wired"); open: !!root.listOpen["wired"]; icon: "󰈀"; summaryBelow: true; summary: root.listSummary("wired"); onToggled: root.toggleList("wired"); focusKey: "hdr:wired"
                // Read-only indicator: is any wired connection active?
                ColSwitch {
                  readOnly: true
                  checked: root.connsOf("ethernet").some(function(c) { return c.active })
                }
              }
              ColumnLayout {
              visible: !!root.listOpen["wired"]
              Layout.fillWidth: true
              spacing: Style.space(2)
              Repeater {
                model: root.connsOf("ethernet")
                delegate: connDelegate
              }
              Empty { visible: root.connsOf("ethernet").length === 0; text: root.t("noConnections") }
              // More than one profile for the same card (e.g. DHCP at home, fixed IP at the office).
              RowLayout {
                visible: root.wiredHw().length > 0
                Layout.fillWidth: true
                Layout.topMargin: Style.space(4)
                Layout.bottomMargin: Style.space(4)
                // Aligned with the text of the rows (margin + icon + Row2 spacing).
                Layout.leftMargin: Style.space(46)
                AccentButton {
                  focusKey: "wired:add"
                  iconText: "󰐕"
                  text: root.t("addProfile")
                  onClicked: root.openEthAdd()
                }
              }
              }
              }

              // Wi-Fi
              Box {
              CollapseHeader {
                title: root.t("wifi"); icon: "󰖩"; open: !!root.listOpen["wifi"]; summaryBelow: true; summary: root.listSummary("wifi"); onToggled: root.toggleList("wifi"); focusKey: "hdr:wifi"
                ColSwitch {
                  focusKey: "hdr:wifi:switch"
                  visible: !root.net.wifiHwBlocked && root.net.wifiPresent !== false
                  checked: root.net.wifiEnabled
                  busy: !!root.busy["wifi"]
                  onToggled: root.action("wifi", ["wifi", root.net.wifiEnabled ? "off" : "on"])
                }
              }
              ColumnLayout {
              visible: !!root.listOpen["wifi"]
              Layout.fillWidth: true
              spacing: Style.space(2)
              Empty {
                visible: root.net.wifiHwBlocked
                text: root.t("wifiHwBlocked")
                wrapMode: Text.Wrap
                elide: Text.ElideNone
                Layout.fillWidth: true
                Layout.rightMargin: Style.space(10)
              }
              Empty {
                visible: root.net.wifiPresent === false
                text: root.t("msg.no_wifi_card")
              }
              Empty {
                visible: root.net.wifiPresent !== false && !root.net.wifiHwBlocked && !root.net.wifiEnabled
                text: root.t("wifiOff")
              }
              RowLayout {
                visible: root.net.wifiEnabled
                Layout.leftMargin: Style.space(10)
                Layout.topMargin: Style.space(4)
                Layout.bottomMargin: Style.space(4)
                AccentButton {
                  focusKey: "wifi:search"
                  iconText: "󰑐"
                  spinning: root.wifiScanning
                  text: root.wifiScanning ? root.t("scanning") : root.t("scan")
                  onClicked: root.wifiRescan()
                }
              }
              // Saved networks
              Label {
                visible: root.net.wifiEnabled && root.connsOf("wifi").length > 0
                text: root.t("savedNetworks")
                color: root.dim
                font.pixelSize: Style.font.caption
                Layout.leftMargin: Style.space(10)
                Layout.topMargin: Style.space(6)
              }
              Repeater {
                model: root.net.wifiEnabled ? root.connsOf("wifi") : []
                delegate: connDelegate
              }
              // New visible networks
              Label {
                visible: root.net.wifiEnabled && root.newNetworks().length > 0
                text: root.t("availableNetworks")
                color: root.dim
                font.pixelSize: Style.font.caption
                Layout.leftMargin: Style.space(10)
                Layout.topMargin: Style.space(6)
              }
              Repeater {
                model: root.net.wifiEnabled ? root.newNetworks() : []
                delegate: ColumnLayout {
                  id: netItem
                  required property var modelData
                  readonly property bool unsupported: modelData.wep
                  Layout.fillWidth: true
                  spacing: 0

                  Row2 {
                    icon: root.wifiIcon(netItem.modelData.signal)
                    title: netItem.modelData.ssid + (netItem.modelData.secured ? "  󰌾" : "")
                    subtitle: netItem.unsupported ? root.t("wifiUnsupported") : root.wifiSubtitle(netItem.modelData)
                    SlotSpacer { visible: !netItem.unsupported }
                    SlotSpacer { visible: !netItem.unsupported }
                    ColSwitch {
                      focusKey: "net:" + netItem.modelData.ssid
                      visible: !netItem.unsupported
                      // On while the connection is in progress or the password is being asked for.
                      checked: !!root.busy["wifi:" + netItem.modelData.ssid] || (root.wifiForm !== "" && root.wifiAsk === netItem.modelData.ssid)
                      busy: !!root.busy["wifi:" + netItem.modelData.ssid]
                      cancellable: true
                      onToggled: {
                        if (root.busy["wifi:" + netItem.modelData.ssid]) root.wifiCancel(netItem.modelData.ssid)
                        else if (netItem.modelData.enterprise) root.askPassword(netItem.modelData.ssid, "eap")
                        else if (netItem.modelData.secured) root.askPassword(netItem.modelData.ssid, "psk")
                        else root.wifiConnect(netItem.modelData.ssid, {})
                      }
                    }
                  }

                }
              }
              Empty {
                visible: root.net.wifiEnabled && root.connsOf("wifi").length === 0 && root.newNetworks().length === 0
                text: root.wifiScanning ? root.t("scanning") : root.t("noNetworks")
              }
              // Hidden network: doesn't show up in scans; name and security typed by hand.
              RowLayout {
                visible: root.net.wifiEnabled
                Layout.fillWidth: true
                Layout.topMargin: Style.space(4)
                Layout.bottomMargin: Style.space(4)
                // Aligned with the text of the rows (margin + icon + Row2 spacing).
                Layout.leftMargin: Style.space(46)
                AccentButton {
                  focusKey: "wifi:hidden"
                  iconText: "󰐕"
                  text: root.t("wifi.addHidden")
                  onClicked: root.askPassword("", "hidden")
                }
              }
              }
              }

              // VPN
              Box {
              CollapseHeader {
                title: root.t("vpn"); open: !!root.listOpen["vpn"]; icon: "󰖂"; summaryBelow: true; summary: root.listSummary("vpn"); onToggled: root.toggleList("vpn"); focusKey: "hdr:vpn"
                // Read-only indicator: is any VPN connected?
                ColSwitch {
                  readOnly: true
                  checked: root.connsOf("vpn").some(function(c) { return c.active })
                }
              }
              ColumnLayout {
              visible: !!root.listOpen["vpn"]
              Layout.fillWidth: true
              spacing: Style.space(2)
              Repeater {
                model: root.connsOf("vpn")
                delegate: connDelegate
              }
              Empty { visible: root.connsOf("vpn").length === 0; text: root.t("noConnections") }
              RowLayout {
                Layout.fillWidth: true
                Layout.topMargin: Style.space(4)
                Layout.bottomMargin: Style.space(4)
                // Aligned with the text of the rows (margin + icon + Row2 spacing).
                Layout.leftMargin: Style.space(46)
                AccentButton {
                  focusKey: "vpn:add"
                  iconText: "󰐕"
                  text: root.t("addVpn")
                  onClicked: root.openVpnAdd()
                }
              }
              }
              }

              // Bluetooth networking (only shows if present)
              Box {
              visible: root.connsOf("bluetooth").length > 0
              CollapseHeader { title: root.t("btNetwork"); open: !!root.listOpen["bluetooth"]; icon: "󰂯"; summaryBelow: true; summary: root.listSummary("bluetooth"); onToggled: root.toggleList("bluetooth"); focusKey: "hdr:bluetooth" }
              ColumnLayout {
              visible: !!root.listOpen["bluetooth"]
              Layout.fillWidth: true
              spacing: Style.space(2)
              Repeater {
                model: root.connsOf("bluetooth")
                delegate: connDelegate
              }
              }
              }

              // Other
              Box {
              visible: root.connsOf("other").length > 0
              CollapseHeader { title: root.t("other"); open: !!root.listOpen["other"]; icon: "󰛳"; summaryBelow: true; summary: root.listSummary("other"); onToggled: root.toggleList("other"); focusKey: "hdr:other" }
              ColumnLayout {
              visible: !!root.listOpen["other"]
              Layout.fillWidth: true
              spacing: Style.space(2)
              Repeater {
                model: root.connsOf("other")
                delegate: connDelegate
              }
              }
              }

              // Bluetooth devices
              Box {
              CollapseHeader {
                title: root.t("btDevices"); icon: "󰂱"; open: !!root.listOpen["btDevices"]; summaryBelow: true; summary: root.listSummary("btDevices"); onToggled: root.toggleList("btDevices"); focusKey: "hdr:btDevices"
                ColSwitch {
                  focusKey: "hdr:btDevices:switch"
                  visible: root.net.btPresent
                  checked: root.net.btPowered
                  busy: !!root.busy["bt-power"]
                  onToggled: root.action("bt-power", ["bt-power", root.net.btPowered ? "off" : "on"])
                }
              }
              ColumnLayout {
              visible: !!root.listOpen["btDevices"]
              Layout.fillWidth: true
              spacing: Style.space(2)
              RowLayout {
                visible: root.net.btPresent && root.net.btPowered
                Layout.leftMargin: Style.space(10)
                Layout.topMargin: Style.space(4)
                Layout.bottomMargin: Style.space(4)
                spacing: Style.space(10)
                AccentButton {
                  focusKey: "bt:search"
                  iconText: "󰐷"
                  spinning: root.scanning
                  text: root.scanning ? root.t("scanning") : root.t("scan")
                  onClicked: root.startScan()
                }
              }
              Empty {
                visible: !root.net.btPresent || !root.net.btPowered
                text: root.net.btPresent ? root.t("btOff") : root.t("btMissing")
              }
              Repeater {
                model: root.net.btPresent && root.net.btPowered ? root.net.bluetooth : []
                delegate: Row2 {
                  required property var modelData
                  icon: root.btIcon(modelData.icon)
                  title: modelData.name
                  subtitle: root.btSubtitle(modelData)
                  highlight: modelData.connected
                  SlotSpacer {}
                  SlotButton {
                    focusKey: "bt:" + modelData.mac + ":forget"
                    visible: modelData.paired
                    iconText: "󰆴"
                    tooltipText: root.t("forget")
                    onClicked: {
                      var mac = modelData.mac
                      confirm.message = root.t("confirmForget").arg(modelData.name)
                      confirm.pending = function() { root.action(mac, ["bt", "remove", mac]) }
                      confirm.opened = true
                    }
                  }
                  ColSwitch {
                    focusKey: "bt:" + modelData.mac + ":switch"
                    visible: modelData.paired
                    checked: modelData.connected
                    busy: !!root.busy[modelData.mac]
                    onToggled: root.action(modelData.mac, ["bt", modelData.connected ? "disconnect" : "connect", modelData.mac])
                  }
                  SmallButton {
                    focusKey: "bt:" + modelData.mac + ":pair"
                    visible: !modelData.paired
                    // Takes the [forget][toggle] columns.
                    Layout.preferredWidth: root.slotW + root.colGap + root.switchW
                    text: root.t("pair")
                    iconSpinning: !!root.busy[modelData.mac]
                    iconText: root.busy[modelData.mac] ? "󰑐" : ""
                    onClicked: root.action(modelData.mac, ["bt", "pair", modelData.mac])
                  }
                }
              }
              Empty {
                visible: root.net.btPresent && root.net.btPowered && (root.net.bluetooth || []).length === 0
                text: root.t("noDevices")
              }
              }
              }

              // Network cards
              Box {
                visible: (root.net.hardware || []).length > 0
                CollapseHeader { title: root.t("networkCards"); open: !!root.listOpen["cards"]; icon: "󰘚"; summaryBelow: true; summary: root.listSummary("cards"); onToggled: root.toggleList("cards"); focusKey: "hdr:cards" }
              ColumnLayout {
              visible: !!root.listOpen["cards"]
              Layout.fillWidth: true
              spacing: Style.space(2)
                Repeater {
                  model: root.net.hardware || []
                  delegate: Row2 {
                    required property var modelData
                    icon: modelData.type === "wifi" ? "󰖩" : "󰈀"
                    title: modelData.product || modelData.device
                    subtitle: root.hwSubtitle(modelData)
                    highlight: modelData.state === "connected"
                    SlotButton {
                      focusKey: "hw:" + modelData.device
                      iconText: "󰋼"
                      tooltipText: root.t("details")
                      onClicked: root.openHardware(modelData.device)
                    }
                  }
                }
              }
              }

              Item { Layout.preferredHeight: Style.space(8) }
            }
          }

          // ---------------- IP DETAILS ----------------
          Flickable {
            id: ipFlick
            visible: root.view === "ip"
            Layout.fillWidth: true
            Layout.fillHeight: true
            contentHeight: ipCol.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            // Click on an empty area of the list: removes focus (the Flickable doesn't let
            // the click reach the card).
            MouseArea {
              z: -1
              width: ipFlick.width
              height: Math.max(ipFlick.contentHeight, ipFlick.height)
              onPressed: function(mouse) { root.mouseUsed(); mouse.accepted = false }
            }

            ColumnLayout {
              id: ipCol
              width: parent.width
              spacing: Style.space(10)
              readonly property var c: root.ipConn()
              readonly property var ip: c && c.ip ? c.ip : null

              Empty { visible: !ipCol.ip; text: root.t("notConnected") }

              Box {
                visible: !!ipCol.ip && ipCol.ip.ip4.length > 0
                SectionTitle { title: root.t("ipv4") }
                Repeater {
                  model: ipCol.ip ? ipCol.ip.ip4 : []
                  delegate: ColumnLayout {
                    required property var modelData
                    required property int index
                    Layout.fillWidth: true
                    spacing: Style.space(2)
                    InfoRow { label: root.t("ip.address") + (ipCol.ip.ip4.length > 1 ? " " + (index + 1) : ""); value: modelData.split("/")[0] }
                    InfoRow { label: root.t("ip.mask"); value: root.maskOf(modelData.split("/")[1]) + "  (/" + modelData.split("/")[1] + ")" }
                  }
                }
                InfoRow { visible: !!ipCol.ip && ipCol.ip.gw4 !== ""; label: root.t("field.gateway"); value: ipCol.ip ? ipCol.ip.gw4 : "" }
                InfoRow { visible: !!ipCol.ip && ipCol.ip.dns4.length > 0; label: root.t("field.dns"); value: ipCol.ip ? ipCol.ip.dns4.join("\n") : "" }
                InfoRow { visible: !!ipCol.ip && ipCol.ip.domains.length > 0; label: root.t("field.dns-search"); value: ipCol.ip ? ipCol.ip.domains.join(", ") : "" }
              }

              Box {
                visible: !!ipCol.ip && ipCol.ip.ip6.length > 0
                SectionTitle { title: root.t("ipv6") }
                InfoRow { label: root.t("field.addresses"); value: ipCol.ip ? ipCol.ip.ip6.join("\n") : "" }
                InfoRow { visible: !!ipCol.ip && ipCol.ip.gw6 !== ""; label: root.t("field.gateway"); value: ipCol.ip ? ipCol.ip.gw6 : "" }
                InfoRow { visible: !!ipCol.ip && ipCol.ip.dns6.length > 0; label: root.t("field.dns"); value: ipCol.ip ? ipCol.ip.dns6.join("\n") : "" }
              }

              Box {
                visible: !!ipCol.c && root.routesFor(ipCol.c.device).length > 0
                SectionTitle { title: root.t("routes") }
                Repeater {
                  model: ipCol.c ? root.routesFor(ipCol.c.device) : []
                  delegate: InfoRow {
                    required property var modelData
                    label: modelData.family === 6 ? "IPv6" : "IPv4"
                    value: root.routeLine(modelData)
                  }
                }
              }

              Box {
                visible: !!ipCol.c
                SectionTitle { title: root.t("ip.interface") }
                InfoRow { label: root.t("hw.interface"); value: ipCol.c ? ipCol.c.device : "" }
                InfoRow { visible: !!ipCol.ip && !!ipCol.ip.server; label: root.t("vpn.server"); value: ipCol.ip && ipCol.ip.server ? ipCol.ip.server : "" }
                InfoRow { visible: !!ipCol.ip && ipCol.ip.mac !== ""; label: root.t("hw.mac"); value: ipCol.ip ? ipCol.ip.mac : "" }
                InfoRow {
                  readonly property string sp: ipCol.c ? root.hwSpeed(root.hwFor(ipCol.c.device)) : ""
                  visible: sp !== ""; label: root.t("hw.speedNow"); value: sp
                }
                InfoRow {
                  readonly property var h: ipCol.c ? root.hwFor(ipCol.c.device) : null
                  visible: !!h && !!h.product; label: root.t("hw.product"); value: h ? h.product : ""
                }
              }

              RowLayout {
                visible: !!ipCol.c
                Layout.fillWidth: true
                spacing: root.colGap
                Item { Layout.fillWidth: true }
                SmallButton {
                  iconText: "󰋼"
                  text: root.t("cardDetails")
                  visible: !!ipCol.c && !!root.hwFor(ipCol.c.device)
                  onClicked: root.openHardware(ipCol.c.device)
                }
                SmallButton {
                  iconText: "󰏫"
                  text: root.t("editProfile")
                  onClicked: root.openEditor(ipCol.c)
                }
              }

              Item { Layout.preferredHeight: Style.space(8) }
            }
          }

          // ---------------- CARD DETAILS ----------------
          Flickable {
            id: hwFlick
            visible: root.view === "hw"
            Layout.fillWidth: true
            Layout.fillHeight: true
            contentHeight: hwCol.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            // Click on an empty area of the list: removes focus (the Flickable doesn't let
            // the click reach the card).
            MouseArea {
              z: -1
              width: hwFlick.width
              height: Math.max(hwFlick.contentHeight, hwFlick.height)
              onPressed: function(mouse) { root.mouseUsed(); mouse.accepted = false }
            }

            ColumnLayout {
              id: hwCol
              width: parent.width
              spacing: Style.space(10)

              Empty { visible: root.hwLoading; text: root.t("working") }

              Box {
                visible: !!root.hwInfo
                SectionTitle { title: root.t("general") }
                Repeater {
                  model: root.hwInfo ? [
                    ["hw.vendor", root.hwInfo.general.vendor], ["hw.product", root.hwInfo.general.product],
                    ["hw.interface", root.hwInfo.device], ["field.medium", root.mediumLabel(root.hwInfo.medium)], ["hw.driver", root.hwInfo.general.driver + (root.hwInfo.general.driverVersion ? " " + root.hwInfo.general.driverVersion : "")],
                    ["hw.firmware", root.hwInfo.general.firmware],
                    ["hw.mac", root.hwInfo.mac && root.hwInfo.mac.changed ? root.hwInfo.mac.current + "  (" + root.t("macSpoofed") + ")" : root.hwInfo.general.mac],
                    ["field.mac.permanent", root.hwInfo.mac && root.hwInfo.mac.changed ? root.hwInfo.mac.permanent : ""],
                    ["hw.mtu", root.hwInfo.general.mtu], ["hw.bus", root.hwInfo.general.bus],
                    ["hw.state", root.hwInfo.general.state.replace(/^\d+ \((.*)\)$/, "$1")],
                    ["hw.connection", root.hwInfo.general.connection], ["hw.maxSpeed", root.hwInfo.general.maxSpeed]
                  ].filter(function(r) { return r[1] && r[1] !== "--" && r[1] !== "unknown" }) : []
                  delegate: InfoRow { required property var modelData; label: root.t(modelData[0]); value: modelData[1] }
                }
              }

              // Wired connection (needs ethtool)
              Box {
                visible: !!(root.hwInfo && root.hwInfo.ethernet)
                SectionTitle { title: root.t("hw.link") }
                Repeater {
                  model: root.hwInfo && root.hwInfo.ethernet ? [
                    ["hw.linkDetected", root.hwInfo.ethernet.link ? root.t("yes") : root.t("no")],
                    ["hw.speedNow", root.hwInfo.ethernet.link ? root.hwInfo.ethernet.speed.replace("Mb/s", " Mb/s") + " · " + root.hwInfo.ethernet.duplex : ""],
                    ["hw.autoneg", root.hwInfo.ethernet.autonegSupported ? root.hwInfo.ethernet.autoneg : root.t("notSupported")],
                    ["hw.port", root.hwInfo.ethernet.port],
                    ["hw.supported", root.hwInfo.ethernet.supported.join(", ")],
                    ["hw.advertised", root.hwInfo.ethernet.advertised.join(", ")],
                    ["hw.partner", root.hwInfo.ethernet.partner.join(", ")]
                  ].filter(function(r) { return r[1] }) : []
                  delegate: InfoRow { required property var modelData; label: root.t(modelData[0]); value: modelData[1] }
                }
              }

              Box {
                visible: !!(root.hwInfo && root.hwInfo.offloads)
                SectionTitle { title: root.t("hw.offloads") }
                Repeater {
                  model: root.hwInfo && root.hwInfo.offloads ? ["tso", "gso", "gro", "rx", "tx"].map(function(k) {
                    return ["field." + k, root.hwInfo.offloads[k]]
                  }).filter(function(r) { return r[1] }) : []
                  delegate: InfoRow { required property var modelData; label: root.t(modelData[0]); value: modelData[1] }
                }
              }

              // Wi-Fi
              Box {
                visible: !!(root.hwInfo && root.hwInfo.wifi)
                SectionTitle { title: root.t("wifi") }
                Repeater {
                  model: root.hwInfo && root.hwInfo.wifi ? [
                    ["hw.bands", root.hwInfo.wifi.bands.join(", ")],
                    ["hw.network", root.hwInfo.wifi.ssid], ["hw.frequency", root.hwInfo.wifi.freq ? root.hwInfo.wifi.freq + " MHz" : ""],
                    ["hw.signal", root.hwInfo.wifi.signal], ["hw.txRate", root.hwInfo.wifi.txRate], ["hw.rxRate", root.hwInfo.wifi.rxRate]
                  ].filter(function(r) { return r[1] }) : []
                  delegate: InfoRow { required property var modelData; label: root.t(modelData[0]); value: modelData[1] }
                }
              }

              Empty {
                visible: !!root.hwInfo && !root.hwInfo.ethtool
                text: root.t("noEthtool")
                wrapMode: Text.Wrap
                elide: Text.ElideNone
                Layout.fillWidth: true
              }

              Item { Layout.preferredHeight: Style.space(8) }
            }
          }

          // ---------------- ADD VPN ----------------
          Flickable {
            id: ethAddFlick
            visible: root.view === "ethAdd"
            Layout.fillWidth: true
            Layout.fillHeight: true
            contentHeight: ethAddCol.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            MouseArea {
              z: -1
              width: ethAddFlick.width
              height: Math.max(ethAddFlick.contentHeight, ethAddFlick.height)
              onPressed: function(mouse) { root.mouseUsed(); mouse.accepted = false }
            }
            ColumnLayout {
              id: ethAddCol
              width: parent.width
              spacing: Style.space(10)
              Box {
                gap: Style.space(6)
                SectionTitle { title: root.t("ethAdd.choose") }
                Label {
                  text: root.t("ethAdd.hint")
                  color: root.dim
                  wrapMode: Text.Wrap
                  font.pixelSize: Style.font.bodySmall
                  Layout.fillWidth: true
                  Layout.leftMargin: Style.space(4)
                  Layout.rightMargin: Style.space(4)
                }
                Repeater {
                  model: root.view === "ethAdd" ? root.wiredHw() : []
                  delegate: Row2 {
                    required property var modelData
                    icon: "󰈀"
                    title: modelData.product || modelData.vendor || modelData.device
                    subtitle: [modelData.device, modelData.mac,
                      root.t("devState." + modelData.state) !== "devState." + modelData.state ? root.t("devState." + modelData.state) : modelData.state,
                      root.t("ethAdd.profiles").arg(root.profilesFor(modelData.device, "").length)].filter(function(x) { return !!x }).join(" · ")
                    SmallButton {
                      focusKey: "ethadd:" + modelData.device
                      text: root.t("ethAdd.create")
                      onClicked: root.addWiredProfile(modelData.device)
                    }
                  }
                }
              }
            }
          }

          Flickable {
            id: vpnAddFlick
            visible: root.view === "vpnAdd"
            Layout.fillWidth: true
            Layout.fillHeight: true
            contentHeight: vpnAddCol.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            MouseArea {
              z: -1
              width: vpnAddFlick.width
              height: Math.max(vpnAddFlick.contentHeight, vpnAddFlick.height)
              onPressed: function(mouse) { root.mouseUsed(); mouse.accepted = false }
            }

            ColumnLayout {
              id: vpnAddCol
              width: parent.width
              spacing: Style.space(10)

              // Import from a provider's / company's file
              Box {
                gap: Style.space(6)
                SectionTitle { title: root.t("vpn.importTitle") }
                Label {
                  text: root.t("vpn.importHint")
                  color: root.dim
                  wrapMode: Text.Wrap
                  font.pixelSize: Style.font.bodySmall
                  Layout.fillWidth: true
                  Layout.leftMargin: Style.space(4)
                  Layout.rightMargin: Style.space(4)
                }
                // Notes: where certificates are kept, and the file is only read on import.
                NoteBox {
                  NoteLine { icon: "󰌾"; text: root.t("vpn.certNotice") }
                  NoteLine { icon: "󰈙"; text: root.t("vpn.fileNotice") }
                }
                RowLayout {
                  Layout.fillWidth: true
                  Layout.topMargin: Style.space(4)
                  Layout.bottomMargin: Style.space(4)
                  AccentButton {
                    focusKey: "vpn:pick"
                    iconText: "󰈔"
                    spinning: root.vpnPicking
                    text: root.vpnPicking ? root.t("vpn.choosing") : root.t("vpn.chooseFile")
                    onClicked: root.pickVpnFile()
                  }
                }
              }

              // Support installed for each type
              Box {
                gap: Style.space(2)
                SectionTitle { title: root.t("vpn.support") }
                Repeater {
                  model: root.vpnTypes.filter(function(t) { return t.id === "wireguard" || t.id === "openvpn" })
                  delegate: Row2 {
                    id: vtRow
                    required property var modelData
                    readonly property bool installing: root.vpnInstalling === modelData.id
                    icon: modelData.installed ? "󰄬" : "󰏔"
                    title: root.vpnTypeLabel(modelData.id)
                    subtitle: modelData.installed ? (modelData.package ? root.t("vpn.installed") + " · " + modelData.package : root.t("vpn.builtin"))
                      : vtRow.installing ? root.t("vpn.installing")
                      : root.t("vpn.notInstalled").arg(modelData.package)
                    SmallButton {
                      visible: !vtRow.modelData.installed
                      focusKey: "vpn:install:" + vtRow.modelData.id
                      iconText: vtRow.installing ? "󰑐" : "󰇚"
                      iconSpinning: vtRow.installing
                      text: root.t("vpn.install")
                      onClicked: root.installVpn(vtRow.modelData.id)
                    }
                  }
                }
                Empty { visible: root.vpnTypes.length === 0; text: root.t("working") }
              }

              Item { Layout.preferredHeight: Style.space(8) }
            }
          }

          // ---------------- ABOUT ----------------
          Flickable {
            id: aboutFlick
            visible: root.view === "about"
            Layout.fillWidth: true
            Layout.fillHeight: true
            contentHeight: aboutCol.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            MouseArea {
              z: -1
              width: aboutFlick.width
              height: Math.max(aboutFlick.contentHeight, aboutFlick.height)
              onPressed: function(mouse) { root.mouseUsed(); mouse.accepted = false }
            }

            ColumnLayout {
              id: aboutCol
              width: parent.width
              spacing: Style.space(10)

              Empty { visible: root.aboutLoading; text: root.t("working") }

              // Name, version, author and licence
              Box {
                visible: !!root.aboutInfo
                gap: Style.space(4)
                RowLayout {
                  Layout.fillWidth: true
                  Layout.margins: Style.space(6)
                  spacing: Style.space(14)
                  Label {
                    text: "󰛳"
                    color: root.accent
                    font.pixelSize: Style.font.title * 2.2
                    Layout.alignment: Qt.AlignVCenter
                  }
                  ColumnLayout {
                    Layout.fillWidth: true
                    spacing: Style.space(2)
                    Label {
                      text: root.aboutInfo ? (root.aboutInfo.manifest.name || "Connections") : ""
                      font.pixelSize: Style.font.title
                      font.bold: true
                    }
                    Label {
                      text: root.aboutInfo ? root.t("about.version").arg(root.aboutInfo.manifest.version || "?") : ""
                      color: root.dim
                      font.pixelSize: Style.font.bodySmall
                    }
                    Label {
                      text: root.t("about.description")
                      wrapMode: Text.Wrap
                      elide: Text.ElideNone
                      font.pixelSize: Style.font.bodySmall
                      Layout.fillWidth: true
                      Layout.topMargin: Style.space(4)
                    }
                    Label {
                      text: root.aboutInfo ? "© 2026 " + (root.aboutInfo.manifest.author || "") + " · " + root.t("about.license").arg(root.aboutInfo.manifest.license || "MIT") : ""
                      color: root.dim
                      font.pixelSize: Style.font.caption
                      Layout.topMargin: Style.space(4)
                    }
                  }
                }
                // Links (only show when the manifest has "homepage")
                RowLayout {
                  visible: !!(root.aboutInfo && root.aboutInfo.manifest.homepage)
                  Layout.fillWidth: true
                  Layout.margins: Style.space(6)
                  spacing: Style.space(8)
                  SmallButton {
                    focusKey: "about:home"
                    iconText: "󰌹"
                    text: root.t("about.homepage")
                    onClicked: root.run(["open-url", root.aboutInfo.manifest.homepage], function(res) { if (!res.ok) root.report(res) })
                  }
                  SmallButton {
                    visible: /github\.com|codeberg\.org|gitlab\.com/.test(String(root.aboutInfo && root.aboutInfo.manifest.homepage || ""))
                    focusKey: "about:issues"
                    iconText: "󰃤"
                    text: root.t("about.reportIssue")
                    onClicked: root.run(["open-url", String(root.aboutInfo.manifest.homepage).replace(/\/$/, "") + "/issues"], function(res) { if (!res.ok) root.report(res) })
                  }
                  Item { Layout.fillWidth: true }
                }
                Label {
                  visible: !!(root.aboutInfo && root.aboutInfo.manifest.homepage)
                  text: String(root.aboutInfo && root.aboutInfo.manifest.homepage || "").replace(/^https:\/\//, "")
                  color: root.dim
                  font.pixelSize: Style.font.caption
                  Layout.leftMargin: Style.space(6)
                  Layout.bottomMargin: Style.space(4)
                }
              }

              // Tools the panel uses
              Box {
                visible: !!root.aboutInfo
                SectionTitle { title: root.t("about.system") }
                Repeater {
                  model: root.aboutInfo ? [
                    ["Omarchy", root.aboutInfo.tools.omarchy],
                    ["Quickshell", root.aboutInfo.tools.quickshell],
                    ["NetworkManager", root.aboutInfo.tools.networkmanager],
                    ["BlueZ", root.aboutInfo.tools.bluez || root.t("about.missingBluez")],
                    ["ethtool", root.aboutInfo.tools.ethtool || root.t("about.missingEthtool")],
                    ["Kernel", root.aboutInfo.tools.kernel]
                  ].filter(function(r) { return r[1] }) : []
                  delegate: InfoRow { required property var modelData; label: modelData[0]; value: modelData[1] }
                }
              }

              // Where the plugin keeps things
              Box {
                visible: !!root.aboutInfo
                SectionTitle { title: root.t("about.files") }
                Repeater {
                  model: root.aboutInfo ? [
                    ["about.pluginDir", root.aboutInfo.paths.plugin],
                    ["about.settingsFile", root.aboutInfo.paths.settings],
                    ["about.backupsDir", root.aboutInfo.paths.backups]
                  ] : []
                  delegate: InfoRow { required property var modelData; label: root.t(modelData[0]); value: modelData[1] }
                }
              }

              RowLayout {
                visible: !!root.aboutInfo
                Layout.fillWidth: true
                Item { Layout.fillWidth: true }
                SmallButton {
                  focusKey: "about:copy"
                  iconText: "󰆏"
                  text: root.t("about.copy")
                  onClicked: root.copyAbout()
                }
              }

              Item { Layout.preferredHeight: Style.space(8) }
            }
          }

          // ---------------- EDITOR ----------------
          Flickable {
            id: editFlick
            visible: root.view === "edit"
            Layout.fillWidth: true
            Layout.fillHeight: true
            contentHeight: editCol.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            // Click on an empty area of the list: removes focus (the Flickable doesn't let
            // the click reach the card).
            MouseArea {
              z: -1
              width: editFlick.width
              height: Math.max(editFlick.contentHeight, editFlick.height)
              onPressed: function(mouse) { root.mouseUsed(); mouse.accepted = false }
            }

            ColumnLayout {
              id: editCol
              width: parent.width
              spacing: Style.space(10)

              // An editor section (fields come from "schema").
              Component {
                id: sectionDelegate
                Box {
                    id: sectionCol
                    required property string modelData
                    readonly property bool open: !!root.openSections[modelData]
                    gap: open ? Style.space(10) : Style.space(2)
                    readonly property var items: root.schema.filter(function(f) {
                      return f.section === sectionCol.modelData && (f.key in root.original)
                        && !(f.noWg && root.editIsWg) && !(f.noVpn && root.editIsVpn)
                      && (!f.showIfSet || String(root.draft[f.showIfSet] || "") !== "")
                        && (!f.showIfRe || [].concat(f.showIfRe).every(function(c) { return new RegExp(c.re).test(String(root.draft[c.key] || "")) }))
                        && (f.key !== "ovpn:keypass" || root.ovpnKeyEncrypted())
                        && (f.key !== "ovpn:other" || root.ovpnOther().length > 0)
                        && (!f.showIf || root.draft[f.showIf.key] === f.showIf.value)
                    })
                    visible: items.length > 0

                    CollapseHeader {
                      title: root.t(sectionCol.modelData)
                      icon: ({ general: "󰒓", wifisec: "󰒃", ipv4: "󰩟", ipv6: "󰩠", hardware: "󰘚", advanced: "󰒔",
                               ovpnserver: "󰒍", ovpncerts: "󰄤", ovpnsec: "󰒃", ovpntun: "󰛳", ovpnproxy: "󰖟", ovpnbehav: "󰑓", ovpnother: "󰈙", ovpnold: "󰀦" })[sectionCol.modelData] || ""
                      open: sectionCol.open
                      summaryBelow: true
                      summary: root.sectionSummary(sectionCol.modelData)
                      changed: root.sectionChanged(sectionCol.modelData)
                      onToggled: root.toggleSection(sectionCol.modelData)
                    }

                    NoteBox {
                      visible: sectionCol.open && sectionCol.modelData === "ovpnother"
                      NoteLine { icon: "󰋽"; text: root.t("ovpn.otherIntro") }
                    }
                    NoteBox {
                      visible: sectionCol.open && sectionCol.modelData === "ovpnold"
                      NoteLine { icon: "󰀦"; text: root.t("ovpn.oldIntro") }
                    }
                    NoteBox {
                      visible: sectionCol.open && sectionCol.modelData === "advanced" && root.original["connection.type"] === "802-3-ethernet"
                      NoteLine { icon: "󰋽"; text: root.net.ethtool ? root.t("advancedNote") : root.t("advancedNoEthtool") }
                    }

                    NoteBox {
                      visible: sectionCol.open && root.editIsWg && (sectionCol.modelData === "ipv4" || sectionCol.modelData === "ipv6")
                      NoteLine { icon: "󰋽"; text: root.t("wgIpNote") }
                    }

                    // Values the connection is actually using (e.g. obtained by DHCP),
                    // in a box aligned with the inputs column.
                    NoteBox {
                      id: liveBox
                      readonly property string fam: sectionCol.modelData
                      readonly property var parts: (fam === "ipv4" || fam === "ipv6") ? [
                        root.live[fam + ".address"], root.live[fam + ".gateway"] ? "gw " + root.live[fam + ".gateway"] : "",
                        root.live[fam + ".dns"] ? "DNS " + root.live[fam + ".dns"] : ""
                      ].filter(function(x) { return !!x }) : []
                      visible: sectionCol.open && parts.length > 0
                      Layout.leftMargin: root.fieldIndent
                      NoteLine { icon: "󰐾"; text: root.t("liveNow").arg(liveBox.parts.join(" · ")) }
                    }

                    Repeater {
                      model: sectionCol.open ? sectionCol.items : []
                      delegate: ColumnLayout {
                        id: fieldWrap
                        required property var modelData
                        Layout.fillWidth: true
                        spacing: Style.space(4)
                      RowLayout {
                        id: fieldRow
                        readonly property var modelData: fieldWrap.modelData
                        readonly property string key: modelData.key
                        readonly property string methodKey: key.split(".")[0] + ".method"
                        // Fields only useful in manual mode are dimmed in other modes.
                        readonly property bool relevant: !modelData.needs || root.editIsWg || root.editIsVpn || root.draft[methodKey] === modelData.needs
                        Layout.fillWidth: true
                        Layout.minimumHeight: Style.spacing.controlHeight
                        spacing: Style.space(12)
                        opacity: relevant ? 1 : 0.45

                        Label {
                          visible: fieldRow.modelData.type !== "otherlist"
                          text: root.fieldLabel(fieldRow.key)
                          Layout.preferredWidth: Style.space(190)
                          // Connection list: label level with the first row.
                          Layout.alignment: fieldRow.modelData.type === "secondaries" ? Qt.AlignTop : Qt.AlignVCenter
                          Layout.topMargin: fieldRow.modelData.type === "secondaries" ? Style.space(6) : 0
                          font.pixelSize: Style.font.bodySmall
                          wrapMode: Text.Wrap
                          elide: Text.ElideNone
                        }

                        TextEdit {
                          visible: fieldRow.modelData.type === "readonly"
                          Layout.fillWidth: true
                          text: fieldRow.key === "medium" ? root.editMediumText()
                            : root.draft[fieldRow.key] !== undefined ? String(root.draft[fieldRow.key]) : ""
                          textFormat: TextEdit.PlainText
                          wrapMode: TextEdit.Wrap
                          readOnly: true
                          selectByMouse: true
                          color: root.fg
                          selectionColor: Util.alpha(root.accent, 0.4)
                          font.family: root.fontFamily
                          font.pixelSize: Style.font.bodySmall
                        }

                        FlatField {
                          id: textInput
                          visible: fieldRow.modelData.type === "text"
                          Layout.fillWidth: true
                          text: root.draft[fieldRow.key] !== undefined ? root.draft[fieldRow.key] : ""
                          // Examples clearly different from real values: "e.g." and a very faint colour.
                          placeholderText: fieldRow.modelData.hint ? root.t("example").arg(root.hintText(fieldRow.modelData.hint)) : ""
                          placeholderTextColor: Util.alpha(root.fg, 0.28)
                          font.family: root.fontFamily
                          font.pixelSize: Style.font.bodySmall
                          onTextEdited: root.setDraft(fieldRow.key, text)
                          // "Cancel" and "Restore" change the draft from outside: follow it.
                          Connections {
                            target: root
                            function onDraftChanged() {
                              var v = root.draft[fieldRow.key] !== undefined ? String(root.draft[fieldRow.key]) : ""
                              if (textInput.text !== v) textInput.text = v
                            }
                          }
                        }

                        // New password (Wi-Fi): empty = the saved one stays.
                        FlatField {
                          id: secretInput
                          visible: fieldRow.modelData.type === "secret"
                          Layout.fillWidth: true
                          password: true
                          echoMode: TextInput.Password
                          text: ""
                          placeholderText: fieldRow.modelData.type === "secret" ? root.secretHint(fieldRow.key) : ""
                          placeholderTextColor: Util.alpha(root.fg, 0.4)
                          font.family: root.fontFamily
                          font.pixelSize: Style.font.bodySmall
                          onTextEdited: root.setDraft(fieldRow.key, text)
                          Connections {
                            target: root
                            function onDraftChanged() {
                              if (fieldRow.modelData.type !== "secret") return
                              var v = String(root.draft[fieldRow.key] || "")
                              if (secretInput.text !== v) secretInput.text = v
                            }
                          }
                        }

                        Switch {
                          visible: fieldRow.modelData.type === "bool"
                          checked: root.draft[fieldRow.key] === "yes"
                          onToggled: root.setDraft(fieldRow.key, root.draft[fieldRow.key] === "yes" ? "no" : "yes")
                        }
                        Item { visible: fieldRow.modelData.type === "bool"; Layout.fillWidth: true }

                        FlatSelect {
                          visible: fieldRow.modelData.type === "choice"
                          Layout.fillWidth: true
                          value: root.draft[fieldRow.key] || ""
                          options: {
                            var opts = fieldRow.modelData.options === "speeds" ? root.speedOptions() : (fieldRow.modelData.options || [])
                            var cur = root.draft[fieldRow.key]
                            // Current value not in the list (e.g. Wake-on-LAN combinations): show it anyway.
                            if (cur !== undefined && opts.indexOf(String(cur)) < 0) opts = [String(cur)].concat(opts)
                            return opts.map(function(m) { return { value: m, label: root.optionLabel(fieldRow.key, m) } })
                          }
                          onPicked: function(v) { root.setDraft(fieldRow.key, v) }
                        }

                        // File (certificate/key): name, expiry and buttons.
                        ColumnLayout {
                          visible: fieldRow.modelData.type === "file"
                          Layout.fillWidth: true
                          spacing: Style.space(2)
                          Label {
                            visible: String(root.draft[fieldRow.key] || "") !== ""
                            text: { var v = String(root.draft[fieldRow.key] || ""); return v.substring(v.lastIndexOf("/") + 1) }
                            font.pixelSize: Style.font.bodySmall
                            elide: Text.ElideMiddle
                            Layout.fillWidth: true
                          }
                          Label {
                            visible: text !== ""
                            text: fieldRow.modelData.type === "file" ? root.ovpnFileInfo(fieldRow.key) : ""
                            color: root.ovpnFileBad(fieldRow.key) ? root.urgent : root.dim
                            font.pixelSize: Style.font.caption
                            wrapMode: Text.Wrap
                            elide: Text.ElideNone
                            Layout.fillWidth: true
                          }
                        }
                        SmallButton {
                          visible: fieldRow.modelData.type === "file"
                          text: String(root.draft[fieldRow.key] || "") === "" ? root.t("ovpn.choose") : root.t("ovpn.replace")
                          onClicked: root.pickFile(fieldRow.key)
                        }
                        SmallButton {
                          visible: fieldRow.modelData.type === "file" && String(root.draft[fieldRow.key] || "") !== ""
                          iconText: "󰆴"
                          tooltipText: root.t("ovpn.removeFile")
                          onClicked: root.setDraft(fieldRow.key, "")
                        }

                        // Credentials: saved or asked, and a button to change.
                        Label {
                          visible: fieldRow.modelData.type === "creds"
                          text: fieldRow.modelData.type !== "creds" ? "" : fieldRow.key === "ovpn:keypass" ? root.ovpnKeyPassText()
                            : fieldRow.key === "ovpn:proxypass" ? root.ovpnProxyPassText() : root.ovpnCredsText()
                          font.pixelSize: Style.font.bodySmall
                          wrapMode: Text.Wrap
                          elide: Text.ElideNone
                          Layout.fillWidth: true
                        }
                        SmallButton {
                          visible: fieldRow.modelData.type === "creds" && root.credsChangeable(fieldRow.key)
                          text: root.t("ovpn.changeCreds")
                          onClicked: if (root.editConn) {
                            if (fieldRow.key === "ovpn:keypass") root.askSecret("keypass", root.editConn.uuid, root.displayName(root.editConn))
                            else if (fieldRow.key === "ovpn:proxypass") root.askSecret("proxypass", root.editConn.uuid, root.displayName(root.editConn))
                            else root.askVpnAuth(root.editConn.uuid, root.displayName(root.editConn))
                          }
                        }

                        // Other options (read-only): one "option value" line each, as in the .ovpn file.
                        ColumnLayout {
                          visible: fieldRow.modelData.type === "otherlist"
                          Layout.fillWidth: true
                          spacing: Style.space(8)
                          Repeater {
                            model: fieldRow.modelData.type === "otherlist" ? root.ovpnOther() : []
                            delegate: TextEdit {
                              required property var modelData
                              Layout.fillWidth: true
                              text: modelData.key + " " + modelData.value
                              textFormat: TextEdit.PlainText
                              wrapMode: TextEdit.WrapAnywhere
                              readOnly: true
                              selectByMouse: true
                              color: root.fg
                              selectionColor: Util.alpha(root.accent, 0.4)
                              font.family: root.fontFamily
                              font.pixelSize: Style.font.bodySmall
                            }
                          }
                        }

                        // Connect with these networks: one row per saved wired/Wi-Fi connection.
                        ColumnLayout {
                          visible: fieldRow.modelData.type === "secondaries"
                          Layout.fillWidth: true
                          spacing: Style.space(6)
                          Repeater {
                            model: fieldRow.modelData.type === "secondaries" && root.ovpnInfo ? root.ovpnInfo.bases : []
                            delegate: RowLayout {
                              required property var modelData
                              Layout.fillWidth: true
                              spacing: Style.space(10)
                              Label {
                                text: (modelData.kind === "wifi" ? "󰖩  " : "󰈀  ") + modelData.name
                                font.pixelSize: Style.font.bodySmall
                                Layout.fillWidth: true
                              }
                              Switch {
                                checked: String(root.draft["ovpn:secondaries"] || "").split(",").indexOf(modelData.uuid) >= 0
                                onToggled: root.toggleSecondary(modelData.uuid)
                              }
                            }
                          }
                          Label {
                            visible: fieldRow.modelData.type === "secondaries" && root.ovpnInfo && root.ovpnInfo.bases.length === 0
                            text: root.t("ovpn.noBases")
                            color: root.dim
                            font.pixelSize: Style.font.bodySmall
                          }
                        }
                      }

                      // Explanation of the option (for obsolete ones: why they are).
                      Label {
                        visible: !!fieldWrap.modelData.desc || fieldWrap.modelData.key === "vpn.alltraffic"
                        text: fieldWrap.modelData.key === "vpn.alltraffic"
                          ? root.t(root.draft["vpn.alltraffic"] === "yes" ? "ovpn.allTrafficOn" : "ovpn.allTrafficOff")
                          : fieldWrap.modelData.desc ? root.t(fieldWrap.modelData.desc) : ""
                        color: fieldWrap.modelData.section === "ovpnold" ? root.urgent : root.dim
                        font.pixelSize: Style.font.caption
                        wrapMode: Text.Wrap
                        elide: Text.ElideNone
                        Layout.fillWidth: true
                        Layout.leftMargin: root.fieldIndent
                        Layout.bottomMargin: Style.space(4)
                      }
                      // Authentication type without the files it needs.
                      NoteBox {
                        visible: fieldWrap.modelData.key === "ovpn:connection-type" && root.ovpnMissing().length > 0
                        Layout.leftMargin: root.fieldIndent
                        NoteLine { icon: "󰀦"; text: root.t("ovpn.missingFiles").arg(root.ovpnMissing().join(", ")) }
                      }
                      // Connecting with a network on a VPN that asks for credentials: it won't manage.
                      NoteBox {
                        visible: fieldWrap.modelData.type === "secondaries" && String(root.draft["ovpn:secondaries"] || "") !== ""
                          && !!root.ovpnInfo && root.ovpnInfo.data["password-flags"] === "2"
                        Layout.leftMargin: root.fieldIndent
                        NoteLine { icon: "󰀦"; text: root.t("ovpn.secondariesAsk") }
                      }
                      }
                    }

                    // WireGuard: our public key (to give to the server) and export.
                    RowLayout {
                      visible: sectionCol.open && sectionCol.modelData === "general" && root.editIsWg && !!root.wgDraft
                      Layout.fillWidth: true
                      spacing: Style.space(12)
                      FieldLabel { text: root.t("wg.myKey") }
                      TextEdit {
                        Layout.fillWidth: true
                        text: root.wgDraft ? (root.wgDraft.publicKey || (root.wgDraft.secretsOk ? "—" : root.t("wg.keyUnavailable"))) : ""
                        textFormat: TextEdit.PlainText
                        wrapMode: TextEdit.WrapAnywhere
                        readOnly: true
                        selectByMouse: true
                        color: root.fg
                        selectionColor: Util.alpha(root.accent, 0.4)
                        font.family: root.fontFamily
                        font.pixelSize: Style.font.bodySmall
                        leftPadding: Style.space(10)
                      }
                      SmallButton {
                        visible: !!root.wgDraft && root.wgDraft.publicKey !== ""
                        iconText: "󰆏"
                        tooltipText: root.t("copy")
                        onClicked: root.copyText(root.wgDraft.publicKey)
                      }
                    }
                    RowLayout {
                      visible: sectionCol.open && sectionCol.modelData === "general" && ((root.editIsWg && !!root.wgDraft) || root.editIsOvpn)
                      Layout.fillWidth: true
                      spacing: Style.space(12)
                      Item { Layout.preferredWidth: Style.space(190) }
                      SmallButton {
                        iconText: "󰈝"
                        text: root.editIsOvpn ? root.t("ovpn.export") : root.t("wg.export")
                        onClicked: root.exportWg()
                      }
                      Item { Layout.fillWidth: true }
                    }
                    Label {
                      visible: sectionCol.open && sectionCol.modelData === "general" && ((root.editIsWg && !!root.wgDraft) || root.editIsOvpn)
                      text: root.editIsOvpn ? root.t("ovpn.exportNote") : root.t("wg.exportNote")
                      color: root.dim
                      font.pixelSize: Style.font.caption
                      wrapMode: Text.Wrap
                      elide: Text.ElideNone
                      Layout.fillWidth: true
                      Layout.leftMargin: root.fieldIndent
                    }
                  }
              }

              Repeater { model: ["general", "wifisec", "ovpnserver", "ovpncerts"]; delegate: sectionDelegate }

              // WireGuard: one group per server (peer).
              Repeater {
                model: root.editIsWg && root.wgDraft ? root.wgDraft.peers.length : 0
                delegate: Box {
                  id: peerBox
                  required property int index
                  readonly property var peer: root.wgDraft ? root.wgDraft.peers[index] : null
                  readonly property string secKey: "wgpeer" + index
                  readonly property bool open: !!root.openSections[secKey]
                  gap: open ? Style.space(10) : Style.space(2)
                  visible: !!peer

                  CollapseHeader {
                    title: root.t("wg.peer") + (root.wgDraft && root.wgDraft.peers.length > 1 ? " " + (peerBox.index + 1) : "")
                    icon: "󰒍"
                    open: peerBox.open
                    summaryBelow: true
                    summary: peerBox.peer ? (peerBox.peer.endpoint || "—") + (root.wgFullTunnel(peerBox.peer) ? " · " + root.t("wg.allTraffic") : "") : ""
                    changed: root.wgPeerChanged(peerBox.index)
                    onToggled: root.toggleSection(peerBox.secKey)
                  }

                  RowLayout {
                    visible: peerBox.open
                    Layout.fillWidth: true
                    spacing: Style.space(12)
                    FieldLabel { text: root.t("wg.endpoint") }
                    WgField {
                      value: peerBox.peer ? peerBox.peer.endpoint : ""
                      hint: root.t("example").arg("vpn.example.com:51820")
                      onEdited: function(v) { root.setWgPeer(peerBox.index, "endpoint", v) }
                    }
                  }
                  RowLayout {
                    visible: peerBox.open
                    Layout.fillWidth: true
                    spacing: Style.space(12)
                    FieldLabel { text: root.t("wg.serverKey") }
                    WgField {
                      value: peerBox.peer ? peerBox.peer.publicKey : ""
                      hint: root.t("wg.keyHint")
                      onEdited: function(v) { root.setWgPeer(peerBox.index, "publicKey", v) }
                    }
                  }
                  RowLayout {
                    visible: peerBox.open
                    Layout.fillWidth: true
                    spacing: Style.space(12)
                    FieldLabel { text: root.t("wg.allTraffic") }
                    Switch {
                      checked: peerBox.peer ? root.wgFullTunnel(peerBox.peer) : false
                      onToggled: root.setWgFullTunnel(peerBox.index, !checked)
                    }
                    Item { Layout.fillWidth: true }
                  }
                  Label {
                    visible: peerBox.open
                    text: !peerBox.peer || !root.wgFullTunnel(peerBox.peer) ? root.t("wg.allTrafficOff")
                      : root.editHasDns ? root.t("wg.allTrafficOn") : root.t("wg.allTrafficOnNoDns")
                    color: root.dim
                    font.pixelSize: Style.font.caption
                    wrapMode: Text.Wrap
                    elide: Text.ElideNone
                    Layout.fillWidth: true
                    Layout.leftMargin: root.fieldIndent
                  }
                  RowLayout {
                    visible: peerBox.open
                    Layout.fillWidth: true
                    spacing: Style.space(12)
                    FieldLabel { text: root.t("wg.allowedIps") }
                    WgField {
                      value: peerBox.peer ? peerBox.peer.allowed : ""
                      hint: root.t("example").arg("10.0.0.0/24, 192.168.1.0/24")
                      onEdited: function(v) { root.setWgPeer(peerBox.index, "allowed", v) }
                    }
                  }
                  RowLayout {
                    visible: peerBox.open
                    Layout.fillWidth: true
                    spacing: Style.space(12)
                    FieldLabel { text: root.t("wg.keepalive") }
                    WgField {
                      value: peerBox.peer ? peerBox.peer.keepalive : ""
                      hint: root.t("wg.keepaliveHint")
                      onEdited: function(v) { root.setWgPeer(peerBox.index, "keepalive", v.replace(/[^0-9]/g, "")) }
                    }
                  }
                  RowLayout {
                    visible: peerBox.open
                    Layout.fillWidth: true
                    spacing: Style.space(12)
                    FieldLabel { text: root.t("wg.psk") }
                    WgField {
                      secret: false
                      enabled: !peerBox.peer || peerBox.peer.psk !== "remove"
                      // Existing: shown masked (********); entering the field selects it all,
                      // and typing replaces it. The real key never reaches the panel.
                      readonly property string mask: "********"
                      selectOnFocus: true
                      value: !peerBox.peer ? ""
                        : peerBox.peer.psk === "set" ? peerBox.peer.pskValue
                        : peerBox.peer.psk === "keep" && peerBox.peer.hasPsk ? mask : ""
                      hint: !peerBox.peer ? ""
                        : peerBox.peer.psk === "remove" ? root.t("wg.pskWillRemove") : root.t("wg.pskNone")
                      onEdited: function(v) {
                        var clean = v.replace(/\*/g, "")
                        root.setWgPeer(peerBox.index, "pskValue", clean)
                        root.setWgPeer(peerBox.index, "psk", clean !== "" ? "set" : "keep")
                      }
                    }
                    SmallButton {
                      visible: !!peerBox.peer && peerBox.peer.hasPsk
                      text: peerBox.peer && peerBox.peer.psk === "remove" ? root.t("wg.pskUndo") : root.t("wg.pskRemove")
                      onClicked: {
                        var rm = peerBox.peer.psk !== "remove"
                        root.setWgPeer(peerBox.index, "pskValue", "")
                        root.setWgPeer(peerBox.index, "psk", rm ? "remove" : "keep")
                      }
                    }
                  }
                }
              }

              Repeater { model: ["ipv4", "ipv6", "hardware", "advanced", "ovpnsec", "ovpntun", "ovpnproxy", "ovpnbehav", "ovpnother", "ovpnold"]; delegate: sectionDelegate }

              // WireGuard: advanced (MTU and local port).
              Box {
                id: wgAdvBox
                visible: root.editIsWg && !!root.wgDraft
                readonly property bool open: !!root.openSections["wgadv"]
                gap: open ? Style.space(10) : Style.space(2)
                CollapseHeader {
                  title: root.t("advanced")
                  icon: "󰒔"
                  open: wgAdvBox.open
                  summaryBelow: true
                  summary: root.wgDraft ? [root.wgDraft.mtu ? "MTU " + root.wgDraft.mtu : "", root.wgDraft.listenPort ? root.t("wg.port") + " " + root.wgDraft.listenPort : ""].filter(function(x) { return !!x }).join(" · ") : ""
                  changed: !!root.wgDraft && !!root.wgOrig && (root.wgDraft.mtu !== root.wgOrig.mtu || root.wgDraft.listenPort !== root.wgOrig.listenPort)
                  onToggled: root.toggleSection("wgadv")
                }
                RowLayout {
                  visible: !!root.openSections["wgadv"]
                  Layout.fillWidth: true
                  spacing: Style.space(12)
                  FieldLabel { text: "MTU" }
                  WgField {
                    value: root.wgDraft ? root.wgDraft.mtu : ""
                    hint: root.t("wg.autoHint").arg("1420")
                    onEdited: function(v) { root.setWg("mtu", v.replace(/[^0-9]/g, "")) }
                  }
                }
                RowLayout {
                  visible: !!root.openSections["wgadv"]
                  Layout.fillWidth: true
                  spacing: Style.space(12)
                  FieldLabel { text: root.t("wg.listenPort") }
                  WgField {
                    value: root.wgDraft ? root.wgDraft.listenPort : ""
                    hint: root.t("wg.portAuto")
                    onEdited: function(v) { root.setWg("listenPort", v.replace(/[^0-9]/g, "")) }
                  }
                }
                Label {
                  visible: !!root.openSections["wgadv"]
                  text: root.t("wg.listenPortNote")
                  color: root.dim
                  font.pixelSize: Style.font.caption
                  wrapMode: Text.Wrap
                  elide: Text.ElideNone
                  Layout.fillWidth: true
                  Layout.leftMargin: root.fieldIndent
                }
              }

              // Backups
              Box {
              gap: root.openSections["backups"] ? Style.space(8) : Style.space(2)
              CollapseHeader {
                title: root.t("backups")
                icon: "󰁯"
                open: !!root.openSections["backups"]
                summaryBelow: true
                summary: root.sectionSummary("backups")
                onToggled: root.toggleSection("backups")
              }
              // How many backups to keep (applies to all connections)
              RowLayout {
                visible: !!root.openSections["backups"]
                Layout.fillWidth: true
                Layout.leftMargin: Style.space(4)
                Layout.rightMargin: root.rowRightPad
                spacing: Style.space(12)
                Label {
                  text: root.t("keepBackups")
                  font.pixelSize: Style.font.bodySmall
                  Layout.preferredWidth: Style.space(190)
                }
                FlatSelect {
                  Layout.fillWidth: true
                  value: String(root.maxBackupsDraft)
                  options: {
                    var o = ["0", "1", "2", "4", "8", "16"]
                    if (o.indexOf(String(root.maxBackupsDraft)) < 0) o.push(String(root.maxBackupsDraft))
                    return o.map(function(v) { return { value: v, label: v === "0" ? root.t("backupsOff") : root.t("lastN").arg(v) } })
                  }
                  onPicked: function(v) { root.maxBackupsDraft = Number(v) }
                }
              }
              Empty {
                visible: !!root.openSections["backups"] && root.backups.length === 0
                text: root.maxBackups === 0 ? root.t("backupsDisabled") : root.t("noBackups")
                wrapMode: Text.Wrap
                elide: Text.ElideNone
                Layout.fillWidth: true
              }
              Repeater {
                model: root.openSections["backups"] ? root.backups : []
                delegate: Row2 {
                  required property var modelData
                  icon: "󰁯"
                  title: String(modelData.time).replace(/^(\d{4})(\d{2})(\d{2})-(\d{2})(\d{2})(\d{2})$/, "$3/$2/$1 $4:$5:$6")
                  SmallButton {
                    text: root.t("restore")
                    onClicked: root.restoreBackup(modelData.file)
                  }
                  SlotButton {
                    iconText: "󰆴"
                    tooltipText: root.t("deleteBackup")
                    onClicked: root.deleteBackup(modelData.file)
                  }
                }
              }
              }

              Item { Layout.preferredHeight: Style.space(8) }
            }
          }

          // Footer: status + save
          RowLayout {
            Layout.fillWidth: true
            spacing: Style.space(8)
            ColumnLayout {
              Layout.fillWidth: true
              spacing: Style.space(2)
              // Message (connected, saved, error...) above the keys hint.
              // In a box with its own background (theme accent colour; errors in the urgent colour).
              Rectangle {
                visible: root.status !== ""
                Layout.fillWidth: true
                implicitHeight: statusLabel.implicitHeight + Style.space(14)
                radius: Style.cornerRadius
                color: Util.alpha(root.statusError ? root.urgent : root.accent, 0.10)
                border.color: Util.alpha(root.statusError ? root.urgent : root.accent, 0.45)
                border.width: 1
                // Errors: warning icon on the left (some themes' urgent colour looks like the accent).
                Label {
                  id: statusIcon
                  visible: root.statusError
                  anchors.left: parent.left
                  anchors.leftMargin: Style.space(10)
                  anchors.top: statusLabel.top
                  text: "󰀦"
                  color: root.urgent
                  font.pixelSize: Style.font.bodySmall
                }
                Label {
                  id: statusLabel
                  anchors.left: root.statusError ? statusIcon.right : parent.left
                  anchors.right: parent.right
                  anchors.verticalCenter: parent.verticalCenter
                  anchors.leftMargin: Style.space(root.statusError ? 8 : 10)
                  anchors.rightMargin: Style.space(10)
                  text: root.status
                  color: root.statusError ? root.urgent : root.fg
                  font.pixelSize: Style.font.bodySmall
                  wrapMode: Text.Wrap
                  maximumLineCount: 3
                }
              }
              Label {
                text: root.t("keysHint")
                color: root.dim
                opacity: 0.6
                font.pixelSize: Style.font.caption
                Layout.fillWidth: true
              }
            }
            SmallButton {
              visible: root.view === "edit"
              text: root.t("cancel")
              onClicked: {
                root.draft = Object.assign({}, root.original)
                if (root.wgOrig) root.wgDraft = JSON.parse(JSON.stringify(root.wgOrig))
                root.maxBackupsDraft = root.maxBackups
                root.status = ""
              }
            }
            SmallButton {
              visible: root.view === "edit"
              text: root.saving ? root.t("working") : root.t("save")
              active: true
              onClicked: if (!root.saving) root.requestSave()
            }
          }
        }

        // Wi-Fi connect dialog: fixed box in the centre, independent from the list
        // (which keeps updating behind it without touching what you are typing).
        Item {
          anchors.fill: parent
          visible: root.wifiForm !== ""
          z: 10
          Rectangle {
            anchors.fill: parent
            radius: Style.cornerRadius
            color: Util.alpha(root.bg, 0.75)
            MouseArea { anchors.fill: parent; onClicked: root.closePassword() }
          }
          Rectangle {
            id: pwBox
            anchors.centerIn: parent
            anchors.horizontalCenterOffset: pwBox.shakeX
            property real shakeX: 0
            width: Math.min(parent.width - Style.space(40), Style.space(420))
            implicitHeight: pwCol.implicitHeight + Style.space(36)
            height: implicitHeight
            color: root.sectionBg
            radius: Style.cornerRadius
            border.color: root.pwError !== "" ? root.urgent : root.accent
            border.width: Style.normalBorderWidth
            MouseArea { anchors.fill: parent }
            // Short shake when the password is rejected.
            SequentialAnimation {
              id: pwShake
              NumberAnimation { target: pwBox; property: "shakeX"; to: -10; duration: 45 }
              NumberAnimation { target: pwBox; property: "shakeX"; to: 10; duration: 70 }
              NumberAnimation { target: pwBox; property: "shakeX"; to: -6; duration: 60 }
              NumberAnimation { target: pwBox; property: "shakeX"; to: 0; duration: 45 }
            }
            ColumnLayout {
              id: pwCol
              anchors.left: parent.left
              anchors.right: parent.right
              anchors.top: parent.top
              anchors.margins: Style.space(18)
              spacing: Style.space(12)
              Label {
                text: root.wifiForm === "hidden" ? root.t("wifi.hiddenTitle") : root.t("connectTo").arg(root.wifiAsk)
                font.bold: true
                Layout.fillWidth: true
              }
              // Message area with a fixed height: the dialog doesn't change size when
              // "connecting…" or an error shows. At rest it shows the security and signal.
              Item {
                // Same width and height as the password field (without the eye button).
                Layout.preferredWidth: pwField.width
                Layout.preferredHeight: pwField.height

                Label {
                  anchors.verticalCenter: parent.verticalCenter
                  width: parent.width
                  visible: !root.pwBusy && root.pwError === ""
                  text: root.wifiForm === "hidden" ? root.t("wifi.hiddenHint") : root.pwNetworkInfo()
                  elide: Text.ElideRight
                  color: root.dim
                  font.pixelSize: Style.font.caption
                }

                RowLayout {
                  anchors.verticalCenter: parent.verticalCenter
                  width: parent.width
                  visible: root.pwBusy
                  spacing: Style.space(8)
                  Label {
                    text: "󰑐"
                    color: root.accent
                    font.pixelSize: Style.font.caption
                    RotationAnimation on rotation { running: root.pwBusy; from: 0; to: 360; duration: 1000; loops: Animation.Infinite }
                  }
                  Label { text: root.t("connectingTo").arg(root.wifiAsk); elide: Text.ElideRight; color: root.dim; font.pixelSize: Style.font.caption; Layout.fillWidth: true }
                }

                // Error (e.g. wrong password): subtle rectangle, no border.
                Rectangle {
                  anchors.fill: parent
                  visible: root.pwError !== "" && !root.pwBusy
                  radius: Style.cornerRadius
                  color: Util.alpha(root.urgent, 0.14)
                  RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: Style.space(10)
                    anchors.rightMargin: Style.space(10)
                    spacing: Style.space(8)
                    Label { text: "󰀦"; color: root.urgent; font.pixelSize: Style.font.caption }
                    Label {
                      text: root.pwError
                      color: root.urgent
                      font.pixelSize: Style.font.caption
                      elide: Text.ElideRight
                      Layout.fillWidth: true
                    }
                  }
                }
              }
              // Hidden network: name and security type.
              FlatField {
                id: ssidField
                visible: root.wifiForm === "hidden"
                Layout.fillWidth: true
                enabled: !root.pwBusy
                maximumLength: 32
                placeholderText: root.t("wifi.ssid")
                font.family: root.fontFamily
                font.pixelSize: Style.font.bodySmall
                KeyNavigation.tab: root.wifiFormNext(ssidField, 1)
                KeyNavigation.backtab: root.wifiFormNext(ssidField, -1)
                onAccepted: root.wifiFieldAccepted(ssidField)
                Keys.onEscapePressed: root.closePassword()
              }
              FlatSelect {
                id: secSelect
                visible: root.wifiForm === "hidden"
                enabled: !root.pwBusy
                Layout.fillWidth: true
                value: root.wifiFormSec
                options: ["open", "wpa-psk", "sae", "wpa-eap"].map(function(m) { return { value: m, label: root.optionLabel("wifi:security", m) } })
                onPicked: function(v) { root.wifiFormSec = v }
                KeyNavigation.tab: root.wifiFormNext(secSelect, 1)
                KeyNavigation.backtab: root.wifiFormNext(secSelect, -1)
                Keys.onEscapePressed: root.closePassword()
              }
              // Enterprise (802.1X): method, inner authentication and username.
              RowLayout {
                visible: root.wifiFormSecurity() === "wpa-eap"
                Layout.fillWidth: true
                spacing: root.colGap
                FlatSelect {
                  id: eapSelect
                  enabled: !root.pwBusy
                  Layout.fillWidth: true
                  value: root.wifiFormEap
                  options: ["peap", "ttls"].map(function(m) { return { value: m, label: root.optionLabel("wifi:eap", m) } })
                  onPicked: function(v) { root.wifiFormEap = v }
                  KeyNavigation.tab: root.wifiFormNext(eapSelect, 1)
                  KeyNavigation.backtab: root.wifiFormNext(eapSelect, -1)
                  Keys.onEscapePressed: root.closePassword()
                }
                FlatSelect {
                  id: phase2Select
                  enabled: !root.pwBusy
                  Layout.fillWidth: true
                  value: root.wifiFormPhase2
                  options: ["mschapv2", "pap", "gtc", "mschap", "chap", "md5"].map(function(m) { return { value: m, label: root.optionLabel("wifi:phase2", m) } })
                  onPicked: function(v) { root.wifiFormPhase2 = v }
                  KeyNavigation.tab: root.wifiFormNext(phase2Select, 1)
                  KeyNavigation.backtab: root.wifiFormNext(phase2Select, -1)
                  Keys.onEscapePressed: root.closePassword()
                }
              }
              FlatField {
                id: identityField
                visible: root.wifiFormSecurity() === "wpa-eap"
                Layout.fillWidth: true
                enabled: !root.pwBusy
                placeholderText: root.t("vpnAuth.user")
                font.family: root.fontFamily
                font.pixelSize: Style.font.bodySmall
                KeyNavigation.tab: root.wifiFormNext(identityField, 1)
                KeyNavigation.backtab: root.wifiFormNext(identityField, -1)
                onAccepted: root.wifiFieldAccepted(identityField)
                Keys.onEscapePressed: root.closePassword()
              }
              RowLayout {
                visible: root.wifiFormSecurity() !== "open"
                Layout.fillWidth: true
                spacing: root.colGap
                FlatField {
                  id: pwField
                  Layout.fillWidth: true
                  enabled: !root.pwBusy
                  password: true
                  echoMode: pwShow.checked ? TextInput.Normal : TextInput.Password
                  placeholderText: root.wifiFormSecurity() === "wpa-eap" ? root.t("field.wifi:password") : root.t("password")
                  font.family: root.fontFamily
                  font.pixelSize: Style.font.bodySmall
                  KeyNavigation.tab: root.wifiFormNext(pwField, 1)
                  KeyNavigation.backtab: root.wifiFormNext(pwField, -1)
                  onAccepted: root.wifiFieldAccepted(pwField)
                  Keys.onEscapePressed: root.closePassword()
                }
                Item {
                  id: pwShow
                  property bool checked: false
                  Layout.preferredWidth: root.slotW
                  Layout.preferredHeight: root.slotW
                  SlotButton {
                    anchors.fill: parent
                    iconText: pwShow.checked ? "󰈉" : "󰈈"
                    tooltipText: root.t("showPassword")
                    onClicked: { pwShow.checked = !pwShow.checked; pwField.forceActiveFocus() }
                  }
                }
              }
              // Enterprise: check the server (system certificates) and its domain.
              RowLayout {
                visible: root.wifiFormSecurity() === "wpa-eap"
                Layout.fillWidth: true
                spacing: Style.space(10)
                Switch {
                  id: systemCaSwitch
                  checked: root.wifiFormSystemCa
                  onToggled: root.wifiFormSystemCa = !root.wifiFormSystemCa
                  KeyNavigation.tab: root.wifiFormNext(systemCaSwitch, 1)
                  KeyNavigation.backtab: root.wifiFormNext(systemCaSwitch, -1)
                }
                Label { text: root.t("wifi.systemCaShort"); font.pixelSize: Style.font.bodySmall; Layout.fillWidth: true; wrapMode: Text.Wrap }
              }
              // System authorities off: the network's own CA certificate.
              RowLayout {
                visible: root.wifiFormSecurity() === "wpa-eap" && !root.wifiFormSystemCa
                Layout.fillWidth: true
                spacing: root.colGap
                Label {
                  text: root.wifiFormCa !== "" ? root.wifiFormCa.replace(/^.*\//, "") : root.t("field.wifi:ca")
                  color: root.wifiFormCa !== "" ? root.fg : root.dim
                  font.pixelSize: Style.font.bodySmall
                  elide: Text.ElideMiddle
                  Layout.fillWidth: true
                }
                SmallButton {
                  id: caPick
                  enabled: !root.pwBusy
                  text: root.wifiFormCa === "" ? root.t("ovpn.choose") : root.t("ovpn.replace")
                  onClicked: root.pickWifiFormCa()
                  KeyNavigation.tab: root.wifiFormNext(caPick, 1)
                  KeyNavigation.backtab: root.wifiFormNext(caPick, -1)
                  Keys.onEscapePressed: root.closePassword()
                }
              }
              FlatField {
                id: domainField
                visible: root.wifiFormSecurity() === "wpa-eap"
                Layout.fillWidth: true
                enabled: !root.pwBusy
                placeholderText: root.t("field.wifi:domain")
                font.family: root.fontFamily
                font.pixelSize: Style.font.bodySmall
                KeyNavigation.tab: root.wifiFormNext(domainField, 1)
                KeyNavigation.backtab: root.wifiFormNext(domainField, -1)
                onAccepted: root.wifiFieldAccepted(domainField)
                Keys.onEscapePressed: root.closePassword()
              }
              Label {
                visible: root.wifiFormSecurity() === "wpa-eap" && !root.wifiFormServerChecked()
                text: root.t("msg.needs_server_check")
                color: root.dim
                font.pixelSize: Style.font.caption
                wrapMode: Text.Wrap
                Layout.fillWidth: true
              }
              RowLayout {
                Layout.fillWidth: true
                spacing: root.colGap
                Item { Layout.fillWidth: true }
                SmallButton { text: root.t("cancel"); onClicked: root.closePassword() }
                AccentButton {
                  text: root.t("connect")
                  opacity: root.wifiFormReady() && !root.pwBusy ? 1 : 0.4
                  onClicked: root.submitPassword()
                }
              }
            }
          }
        }

        // VPN credentials: on import (username, save the password or not)
        // or when connecting an "always ask" VPN (password only, memory only).
        Item {
          anchors.fill: parent
          visible: root.vpnAuthUuid !== ""
          z: 10
          Rectangle {
            anchors.fill: parent
            radius: Style.cornerRadius
            color: Util.alpha(root.bg, 0.75)
            MouseArea { anchors.fill: parent; onClicked: root.closeVpnAuth() }
          }
          Rectangle {
            anchors.centerIn: parent
            width: Math.min(parent.width - Style.space(40), Style.space(440))
            height: vaCol.implicitHeight + Style.space(36)
            color: root.sectionBg
            radius: Style.cornerRadius
            border.color: root.vpnAuthError !== "" ? root.urgent : root.accent
            border.width: Style.normalBorderWidth
            MouseArea { anchors.fill: parent }
            ColumnLayout {
              id: vaCol
              anchors.left: parent.left
              anchors.right: parent.right
              anchors.top: parent.top
              anchors.margins: Style.space(18)
              spacing: Style.space(12)
              Label {
                text: (root.vpnAuthMode === "connect" ? root.t("connectTo") : root.vpnAuthMode === "keypass" ? root.t("keyPass.title") : root.vpnAuthMode === "proxypass" ? root.t("proxyPass.title") : root.t("vpnAuth.title")).arg(root.vpnAuthName)
                font.bold: true
                elide: Text.ElideRight
                Layout.fillWidth: true
              }
              Label {
                text: root.vpnAuthError !== "" ? root.vpnAuthError
                  : root.vpnAuthBusy && root.vpnAuthMode === "connect" ? root.t(root.vpnSlow ? "vpnAuth.slow" : "vpnAuth.connecting")
                  : root.vpnAuthMode === "connect" ? (root.vpnAuthApply ? root.t("vpnAuth.applyHint") + " " : "") + root.t("vpnAuth.memoryOnly")
                  : root.vpnAuthMode === "keypass" ? root.t("keyPass.hint")
                  : root.vpnAuthMode === "proxypass" ? root.t("proxyPass.hint")
                  : root.t("vpnAuth.hint")
                color: root.vpnAuthError !== "" ? root.urgent : root.dim
                wrapMode: Text.Wrap
                font.pixelSize: Style.font.caption
                Layout.fillWidth: true
              }
              // Save credentials? (off = always ask, nothing saved)
              RowLayout {
                visible: root.vpnAuthMode !== "connect"
                Layout.fillWidth: true
                spacing: Style.space(10)
                ColumnLayout {
                  Layout.fillWidth: true
                  spacing: Style.space(2)
                  Label { text: root.vpnSecretMode ? root.t("keyPass.save") : root.t("vpnAuth.saveCreds"); font.pixelSize: Style.font.bodySmall }
                  Label {
                    text: root.vpnSavePw ? root.t("vpnAuth.savedWhere") : root.t("vpnAuth.askEveryTime")
                    color: root.dim
                    wrapMode: Text.Wrap
                    font.pixelSize: Style.font.caption
                    Layout.fillWidth: true
                  }
                }
                ColSwitch {
                  id: vpnSaveSwitch
                  checked: root.vpnSavePw
                  onToggled: root.vpnSavePw = !root.vpnSavePw
                  KeyNavigation.tab: root.vpnNext(vpnSaveSwitch, 1)
                  KeyNavigation.backtab: root.vpnNext(vpnSaveSwitch, -1)
                }
              }
              FlatField {
                id: vpnUserField
                visible: root.vpnAuthMode === "connect" ? root.vpnNeedUser : (root.vpnAuthMode === "setup" && root.vpnSavePw)
                Layout.fillWidth: true
                enabled: !root.vpnAuthBusy
                placeholderText: root.t("vpnAuth.user")
                font.family: root.fontFamily
                font.pixelSize: Style.font.bodySmall
                KeyNavigation.tab: root.vpnNext(vpnUserField, 1)
                KeyNavigation.backtab: root.vpnNext(vpnUserField, -1)
                onAccepted: root.vpnFieldAccepted(vpnUserField)
                Keys.onEscapePressed: root.closeVpnAuth()
              }
              FlatField {
                id: vpnPassField
                visible: vpnUserField.visible
                Layout.fillWidth: true
                enabled: !root.vpnAuthBusy
                password: true
                echoMode: TextInput.Password
                placeholderText: root.t("vpnAuth.password")
                font.family: root.fontFamily
                font.pixelSize: Style.font.bodySmall
                KeyNavigation.tab: root.vpnNext(vpnPassField, 1)
                KeyNavigation.backtab: root.vpnNext(vpnPassField, -1)
                onAccepted: root.vpnFieldAccepted(vpnPassField)
                Keys.onEscapePressed: root.closeVpnAuth()
              }
              // Private key password (key file protected by a password).
              FlatField {
                id: vpnKeyField
                visible: root.vpnAuthMode === "connect" ? root.vpnNeedKey : (root.vpnSecretMode && root.vpnSavePw)
                Layout.fillWidth: true
                enabled: !root.vpnAuthBusy
                password: true
                echoMode: TextInput.Password
                placeholderText: root.t(root.vpnAuthMode === "proxypass" ? "vpnAuth.proxyPass" : "vpnAuth.keyPass")
                font.family: root.fontFamily
                font.pixelSize: Style.font.bodySmall
                KeyNavigation.tab: root.vpnNext(vpnKeyField, 1)
                KeyNavigation.backtab: root.vpnNext(vpnKeyField, -1)
                onAccepted: root.vpnFieldAccepted(vpnKeyField)
                Keys.onEscapePressed: root.closeVpnAuth()
              }
              // HTTP proxy password (when connecting, if it is asked on every connection).
              FlatField {
                id: vpnProxyField
                visible: root.vpnAuthMode === "connect" && root.vpnNeedProxy
                Layout.fillWidth: true
                enabled: !root.vpnAuthBusy
                password: true
                echoMode: TextInput.Password
                placeholderText: root.t("vpnAuth.proxyPass")
                font.family: root.fontFamily
                font.pixelSize: Style.font.bodySmall
                KeyNavigation.tab: root.vpnNext(vpnProxyField, 1)
                KeyNavigation.backtab: root.vpnNext(vpnProxyField, -1)
                onAccepted: root.vpnFieldAccepted(vpnProxyField)
                Keys.onEscapePressed: root.closeVpnAuth()
              }
              // Code asked by the server (second factor), with the text it sent.
              Label {
                visible: vpnCodeField.visible && root.vpnChallenge !== ""
                text: root.t("vpnAuth.serverSays").arg(root.vpnChallenge)
                wrapMode: Text.Wrap
                font.pixelSize: Style.font.caption
                Layout.fillWidth: true
              }
              FlatField {
                id: vpnCodeField
                visible: root.vpnAuthMode === "connect" && root.vpnNeedCode
                Layout.fillWidth: true
                enabled: !root.vpnAuthBusy
                placeholderText: root.t("vpnAuth.code")
                font.family: root.fontFamily
                font.pixelSize: Style.font.bodySmall
                KeyNavigation.tab: root.vpnNext(vpnCodeField, 1)
                KeyNavigation.backtab: root.vpnNext(vpnCodeField, -1)
                onAccepted: root.vpnFieldAccepted(vpnCodeField)
                Keys.onEscapePressed: root.closeVpnAuth()
              }
              RowLayout {
                Layout.fillWidth: true
                spacing: root.colGap
                Item { Layout.fillWidth: true }
                SmallButton {
                  visible: root.vpnAuthMode === "connect"
                  text: root.t("cancel")
                  onClicked: root.closeVpnAuth()
                }
                AccentButton {
                  text: root.vpnAuthBusy ? root.t("working") : root.vpnAuthMode === "connect" ? root.t("connect") : root.vpnSavePw ? root.t("save") : root.t("vpnAuth.done")
                  spinning: root.vpnAuthBusy
                  iconText: root.vpnAuthBusy ? "󰑓" : ""
                  opacity: root.vpnAuthReady() && !root.vpnAuthBusy ? 1 : 0.4
                  onClicked: root.submitVpnAuth()
                }
              }
            }
          }
        }

        // Leaving with unsaved changes: Cancel (stay) / Leave without saving / Save.
        Item {
          id: unsaved
          property bool opened: false
          onOpenedChanged: opened ? root.dialogOpened() : root.dialogClosed()
          property var pending: null
          property int selectedIndex: 2
          anchors.fill: parent
          visible: opened
          z: 20
          readonly property var labels: [root.t("cancel"), root.t("unsaved.discard"), root.t("save")]

          function act(i) {
            var go = unsaved.pending
            unsaved.opened = false
            unsaved.pending = null
            if (i === 1 && go) {
              root.draft = Object.assign({}, root.original)
              if (root.wgOrig) root.wgDraft = JSON.parse(JSON.stringify(root.wgOrig))
              root.maxBackupsDraft = root.maxBackups
              go()
            } else if (i === 2 && go) {
              root.afterSave = go
              root.requestSave()
            }
          }
          function handleKey(event) {
            if (event.key === Qt.Key_Escape) unsaved.act(0)
            else if (event.key === (unsaved.LayoutMirroring.enabled ? Qt.Key_Left : Qt.Key_Right) || event.key === Qt.Key_Tab) unsaved.selectedIndex = (unsaved.selectedIndex + 1) % 3
            else if (event.key === (unsaved.LayoutMirroring.enabled ? Qt.Key_Right : Qt.Key_Left) || event.key === Qt.Key_Backtab) unsaved.selectedIndex = (unsaved.selectedIndex + 2) % 3
            else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) unsaved.act(unsaved.selectedIndex)
          }

          Rectangle {
            anchors.fill: parent
            color: Util.alpha(root.bg, 0.7)
            MouseArea { anchors.fill: parent; onClicked: unsaved.act(0) }

            BorderSurface {
              id: unsavedCard
              width: Math.min(parent.width - Style.space(32), Style.space(440))
              height: unsavedCard.contentTopInset + unsavedCard.contentBottomInset + unsavedText.implicitHeight + Style.space(20) + Style.space(34)
              anchors.centerIn: parent
              color: root.bg
              borderSpec: Border.flat(root.accent, Style.normalBorderWidth)
              padding: Style.space(18)
              radius: Style.cornerRadius
              MouseArea { anchors.fill: parent; onClicked: {} }

              Item {
                anchors.fill: parent
                anchors.topMargin: unsavedCard.contentTopInset
                anchors.rightMargin: unsavedCard.contentRightInset
                anchors.bottomMargin: unsavedCard.contentBottomInset
                anchors.leftMargin: unsavedCard.contentLeftInset

                Text {
                  id: unsavedText
                  textFormat: Text.PlainText
                  anchors.left: parent.left
                  anchors.right: parent.right
                  anchors.top: parent.top
                  text: root.t("unsaved.message")
                  color: root.fg
                  font.family: root.fontFamily
                  font.pixelSize: Style.font.title
                  wrapMode: Text.WordWrap
                }

                Row {
                  anchors.right: parent.right
                  anchors.bottom: parent.bottom
                  spacing: Style.space(10)
                  Repeater {
                    model: unsaved.labels
                    BorderSurface {
                      required property int index
                      required property string modelData
                      readonly property bool selected: unsaved.selectedIndex === index
                      readonly property bool destructive: index === 1
                      width: Math.max(Style.space(88), ulabel.implicitWidth + Style.space(24))
                      height: Style.space(34)
                      color: selected ? (destructive ? Util.alpha(root.urgent, 0.22) : Util.alpha(root.fg, 0.08)) : "transparent"
                      borderSpec: Border.flat(destructive
                        ? (selected ? root.urgent : Util.alpha(root.urgent, 0.56))
                        : (selected ? root.accent : Util.alpha(root.fg, 0.38)), Style.normalBorderWidth)
                      radius: 0
                      Text {
                        id: ulabel
                        textFormat: Text.PlainText
                        anchors.centerIn: parent
                        text: modelData
                        color: destructive ? (selected ? root.urgent : root.fg) : (selected ? root.accent : root.fg)
                        font.family: root.fontFamily
                        font.pixelSize: Style.font.caption
                      }
                      MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onEntered: unsaved.selectedIndex = index
                        onClicked: unsaved.act(index)
                      }
                    }
                  }
                }
              }
            }
          }
        }

        ConfirmDialog {
          id: confirm
          property var pending: null
          onOpenedChanged: opened ? root.dialogOpened() : root.dialogClosed()
          anchors.fill: parent
          onCanceled: { confirm.opened = false; root.afterSave = null }
          onConfirmed: {
            confirm.opened = false
            if (confirm.pending) confirm.pending()
          }
        }
      }

      // Shared tooltip for truncated labels (see hoverTip).
      Rectangle {
        id: textTip
        readonly property Item target: root.tipFor
        readonly property point at: target ? target.mapToItem(keyCatcher, 0, target.height + 4) : Qt.point(0, 0)
        visible: !!target && target.visible
        z: 1000
        width: Math.min(tipText.implicitWidth, keyCatcher.width - 24) + 2 * Style.spacing.controlPaddingX
        height: tipText.implicitHeight + 2 * Style.spacing.controlPaddingY
        x: Math.max(12, Math.min(at.x, keyCatcher.width - width - 12))
        y: at.y + height > keyCatcher.height - 8 && target ? at.y - target.height - height - 8 : at.y
        radius: Style.cornerRadius
        color: Commons.Color.tooltip.background
        border.width: Style.normalBorderWidth
        border.color: Commons.Color.tooltip.border
        Text {
          id: tipText
          x: Style.spacing.controlPaddingX
          y: Style.spacing.controlPaddingY
          width: Math.min(implicitWidth, keyCatcher.width - 24)
          textFormat: Text.PlainText
          text: textTip.target ? textTip.target.text : ""
          wrapMode: Text.WrapAnywhere
          color: Commons.Color.tooltip.text
          font.family: Style.font.family
          font.pixelSize: Style.font.bodySmall
        }
      }
    }
  }

  Component {
    id: connDelegate
    Row2 {
      required property var modelData
      icon: modelData.kind === "wifi" && root.networkFor(modelData) ? root.wifiIcon(root.networkFor(modelData).signal) : root.kindIcon(modelData.kind)
      title: root.displayName(modelData)
      subtitle: root.connSubtitle(modelData)
      highlight: modelData.active
      warn: root.certWarn(modelData)
      SlotButton {
        focusKey: "conn:" + modelData.uuid + ":edit"
        iconText: "󰏫"
        tooltipText: root.t("edit")
        onClicked: root.openEditor(modelData)
      }
      SlotButton {
        readonly property var block: root.forgetBlock(modelData)
        visible: modelData.kind === "ethernet" || root.canForget(modelData)
        opacity: block ? 0.35 : 1
        focusKey: "conn:" + modelData.uuid + ":forget"
        iconText: "󰆴"
        tooltipText: block ? root.messageOf(block) : root.t(modelData.kind === "ethernet" ? "deleteProfile" : "forget")
        onClicked: block ? report(block) : root.forgetConnection(modelData)
      }
      SlotSpacer { visible: modelData.kind !== "ethernet" && !root.canForget(modelData) }
      ColSwitch {
        focusKey: "conn:" + modelData.uuid + ":switch"
        checked: modelData.active || modelData.activating
        busy: !!root.busy[modelData.uuid] || modelData.activating
        // While connecting it keeps responding: pressing cancels the connection.
        cancellable: true
        onToggled: {
          if (!modelData.active && (modelData.activating || root.busy[modelData.uuid])) root.cancelConnect(modelData.uuid)
          // VPN that asks for something on every connection: opens the dialog before connecting.
          else if (!modelData.active && root.vpnAsks(modelData)) root.askVpnConnect(modelData)
          else root.action(modelData.uuid, [modelData.active ? "conn-down" : "conn-up", modelData.uuid])
        }
      }
    }
  }
}
